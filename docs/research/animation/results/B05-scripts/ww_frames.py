"""B05: medians of Wuthering Waves move timings, from WuWaSim's extracted montage data.

Usage: python3 -I ww_frames.py <WuWaSim/data dir>
All output in frames at 60 per second (seconds x 60).
"""
import json, re, sys, statistics as st, collections

D = sys.argv[1]
at = json.load(open(f"{D}/actionable-times.json"))["actionableTimes"]
wd = json.load(open(f"{D}/wuwa-data.json"))
res = {str(r["id"]): r for r in wd["resonators"]}

F = lambda s: None if s is None else s * 60.0


def med(xs):
    xs = [x for x in xs if x is not None]
    if not xs:
        return "-"
    xs.sort()
    q1 = xs[len(xs) // 4]
    q3 = xs[(3 * len(xs)) // 4]
    return f"{st.median(xs):.0f} ({q1:.0f}-{q3:.0f}) n={len(xs)}"


def row(e):
    mt = e.get("montageTimes") or {}
    hs = e.get("hitStopSeconds") or 0.0
    first = e.get("firstDamageAt")
    nxt = mt.get("nextAttAt", e.get("nextAttAt"))
    end = e.get("skillEndAt")
    if end is not None and e.get("hitStopSeconds"):
        end = end - hs  # approx back to montage time
    return dict(
        first=F(first), last=F(e.get("resolvesAt") if not mt else mt.get("resolvesAt")),
        nxt=F(nxt), end=F(end), idle=F(e.get("idleReturnAt")), seq=F(e.get("sequenceLength")),
        hs=F(hs) if e.get("hitStopSeconds") is not None else None,
        hits=len(e.get("damageAt") or []), rule=e.get("stepDurationRule"),
        freeze=F(e.get("freezeTime")), absfreeze=F(e.get("freezeAnimationTime")),
        montage=e.get("sourceMontage"), interrupt=e.get("interruptLevel"),
    )


by_w = collections.defaultdict(lambda: collections.defaultdict(list))
chains = {}
for rid, keys in at.items():
    r = res.get(rid)
    if not r:
        continue
    w = r["weaponTypeName"]
    basics = sorted([k for k in keys if re.fullmatch(r"basic_\d+", k)], key=lambda k: int(k.split("_")[1]))
    chain = [row(keys[k]) for k in basics]
    chains[r["name"]] = (w, chain)
    for i, c in enumerate(chain):
        tag = "basic_first" if i == 0 else ("basic_last" if i == len(chain) - 1 else "basic_mid")
        by_w[w][tag].append(c)
        by_w["ALL"][tag].append(c)
    for k in ("skill", "heavy", "basic_dodge_counter", "intro", "liberation", "__tunebreak__"):
        if k in keys and isinstance(keys[k], dict):
            by_w[w][k].append(row(keys[k]))
            by_w["ALL"][k].append(row(keys[k]))

fields = ["first", "nxt", "end", "idle", "seq", "hs", "freeze", "absfreeze"]
for w in ["Sword", "Broadblade", "Pistols", "Gauntlets", "Rectifier", "ALL"]:
    print(f"\n### {w}")
    for tag, rows in by_w[w].items():
        print(f"  {tag:22s} n={len(rows)}")
        for f in fields:
            print(f"     {f:10s} {med([x[f] for x in rows])}")

# chain shape per resonator
ratios_hit, ratios_rest, nhits = [], [], []
for name, (w, ch) in chains.items():
    if len(ch) < 2:
        continue
    nhits.append(len(ch))
    a, b = ch[0], ch[-1]
    if a["first"] and b["first"]:
        ratios_hit.append(b["first"] / a["first"])
    if a["first"] and b["first"] and a["end"] and b["end"]:
        ra = a["end"] - a["first"]
        rb = b["end"] - b["first"]
        if ra > 0:
            ratios_rest.append(rb / ra)
print("\nchain length median", st.median(nhits), collections.Counter(nhits))
print("last/first hit-frame ratio", f"{st.median(ratios_hit):.2f}", "n", len(ratios_hit))
print("last/first (skillEnd - hit) ratio", f"{st.median(ratios_rest):.2f}", "n", len(ratios_rest))

# tail after skill end until FightStand, and FightStand to sequence end
tail1, tail2 = [], []
for w, tags in by_w.items():
    if w != "ALL":
        continue
    for tag, rows in tags.items():
        for x in rows:
            if x["end"] and x["idle"]:
                tail1.append(x["idle"] - x["end"])
            if x["idle"] and x["seq"]:
                tail2.append(x["seq"] - x["idle"])
print("skillEnd -> FightStand (frames)", med(tail1))
print("FightStand -> montage end (frames)", med(tail2))

# hit stop share: how many basic steps have any
hsall = [x["hs"] for tag in ("basic_first", "basic_mid", "basic_last") for x in by_w["ALL"][tag] if x["hs"] is not None]
print("basic steps with hit stop > 0:", sum(1 for h in hsall if h > 0.5), "of", len(hsall))

if len(sys.argv) > 2:
    for name in sys.argv[2:]:
        w, ch = chains[name]
        print(f"\n{name} ({w})")
        for i, c in enumerate(ch, 1):
            print("  basic", i, {k: (round(v, 1) if isinstance(v, float) else v) for k, v in c.items()})

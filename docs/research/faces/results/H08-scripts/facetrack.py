#!/usr/bin/env python3
"""Named face beats -> full face curves -> checks. Plain Python, no packages.
  python3 facetrack.py build track.json marks.json   writes track.curves.json and prints the checks
Frames are at 60 a second, 0 = the hit. A channel is one shape or one of: gaze_yaw gaze_pitch head_tilt head_nod head_turn (degrees),
eye_shut_l eye_shut_r (the switch that paints a shut eye)."""
import json, sys, os, random
HERE = os.path.dirname(os.path.abspath(__file__))
FPS = 60
# frames each part needs to travel, by speed; numbers from 32 hand-made anime clips (medians: brow 20, mouth 19, lids 10, gaze 26)
TRAVEL = {"snap": {"gaze": 3, "lids": 5, "brow": 7, "mouth": 7, "head": 14},
          "normal": {"gaze": 4, "lids": 9, "brow": 14, "mouth": 14, "head": 24},
          "slow": {"gaze": 4, "lids": 12, "brow": 20, "mouth": 19, "head": 32}}
# how many frames after the beat's frame each part starts, by which part leads
START = {"eyes": {"gaze": 0, "lids": 2, "brow_L": 3, "brow_R": 3, "mouth": 6, "head": 4},
         "brow": {"brow_L": 0, "brow_R": 0, "gaze": 2, "lids": 3, "mouth": 6, "head": 4},
         "mouth": {"mouth": 0, "gaze": 2, "lids": 4, "brow_L": 4, "brow_R": 4, "head": 3}}
SNAP_SCALE = 0.5                # a snap beat squeezes the delays
BLINK = (4, 2, 7)               # frames shutting, shut, opening
BLINK_EVERY = (110, 230)        # frames between blinks while the eyes are open
STILL = 45                      # after this many frames with nothing moving the script adds a glance or a head drift

def lib(path=None): return json.load(open(path or os.path.join(HERE, "alice_beats.json")))
def ease(u): u = min(1.0, max(0.0, u)); return u * u * (3 - 2 * u)
def part_of(ch):
    if ch.startswith("Mouth"): return "mouth"
    if ch.startswith("Eye_"): return "lids"
    if ch.startswith("eye_shut"): return "shut"
    if ch.startswith("Brow"): return "brow_L" if ch.endswith("_L") else "brow_R"
    return ch.split("_")[0]

def check_beats(doc, L, marks):
    """Checks on the short file itself, before anything is built. Every message says what to write instead."""
    bad = []; beats = doc.get("beats")
    if not isinstance(beats, list) or not beats: return ["file: 'beats' must be a list with at least one beat"]
    last = None
    for i, b in enumerate(beats):
        w = "beat %d" % (i + 1)
        if not isinstance(b, dict): bad.append(w + ": must be an object"); continue
        for k in b:
            if k not in ("at", "beat", "strength", "look", "head_tilt"): bad.append("%s: unknown field '%s'; allowed: at, beat, strength, look, head_tilt" % (w, k))
        if b.get("beat") not in L["beats"]: bad.append("%s: no beat '%s'; use one of: %s" % (w, b.get("beat"), ", ".join(L["beats"])))
        at = b.get("at")
        if not isinstance(at, int) or isinstance(at, bool): bad.append(w + ": 'at' must be a whole frame number"); continue
        s = b.get("strength", 1.0)
        if not isinstance(s, (int, float)) or not 0.4 <= s <= 1.0: bad.append("%s: strength %s; use 0.4 to 1.0" % (w, s))
        if b.get("look", "keep") not in L["looks"]: bad.append("%s: look '%s'; use one of: %s" % (w, b.get("look"), ", ".join(L["looks"])))
        if abs(b.get("head_tilt", 0) or 0) > 12: bad.append("%s: head_tilt %s; keep within -12 to 12 degrees" % (w, b["head_tilt"]))
        if not marks["start"] <= at <= marks["end"] - 30: bad.append("%s: frame %d; the move runs %d to %d and the last beat needs 30 frames" % (w, at, marks["start"], marks["end"]))
        for a, z in marks.get("fast", []):
            if a <= at < z: bad.append("%s: frame %d is inside the fast part %d to %d, where a face cannot be read; use %d or %d" % (w, at, a, z, a - 24, z))
            if 0 < a - at < 12: bad.append("%s: frame %d is too close before the fast part %d to %d, the face would change inside it; use %d" % (w, at, a, z, a - 24))
        if last is not None and at - last[0] < 45: bad.append("%s: only %d frames after beat %d; leave 45 or more" % (w, at - last[0], i))
        if last is not None and b.get("beat") == last[1]: bad.append("%s: same beat as the one before; change it or delete it" % w)
        last = (at, b.get("beat"))
    n = len(beats); sec = (marks["end"] - marks["start"]) / FPS
    if n / max(sec, .5) > 1.5: bad.append("file: %d beats in %.1f seconds; keep at most %d" % (n, sec, int(1.5 * sec)))
    return bad

def target(b, L):
    s = float(b.get("strength", 1.0)); d = L["beats"][b["beat"]]; t = {}
    for g in ("mouth", "lids", "brow"):
        for k, v in d[g].items():
            w = v if "Wink" in k and v >= .95 else v * s          # a shut eye is shut; it is never 0.8 shut
            if g == "lids" and not k.endswith(("_L", "_R")): t[k] = w
            else: t[k] = w
    lk = L["looks"].get(b.get("look", "keep"))
    if lk is not None: t["gaze_yaw"], t["gaze_pitch"] = lk
    h = dict(d.get("head", {}))
    t["head_tilt"] = b["head_tilt"] if "head_tilt" in b else h.get("tilt", 0) * s
    t["head_nod"] = h.get("nod", 0) * s
    if lk is not None: t["head_turn"] = lk[0] * .35
    return t

def shut_side(t, side, L):
    return any("Wink" in k and k.endswith("_" + side) and v >= .95 for k, v in t.items())

def build(doc, marks, L=None, seed=None):
    L = L or lib(); rnd = random.Random(seed if seed is not None else doc.get("move", "x"))
    a, z = marks["start"], marks["end"]; n = z - a + 1
    names = {"gaze_yaw", "gaze_pitch", "head_tilt", "head_nod", "head_turn"}
    for d in L["beats"].values():
        for g in ("mouth", "lids", "brow"): names |= set(d[g])
    cur = {c: 0.0 for c in names}; C = {c: [0.0] * n for c in names}; moves = []
    def go(c, f0, dur, v):
        i0 = max(0, f0 - a); v0 = C[c][i0]
        if abs(v - v0) < 1e-6: return
        for i in range(i0, n): C[c][i] = v0 + (v - v0) * ease((i - i0) / dur)
        moves.append((c, f0, f0 + dur))
    B = doc["beats"]; shut = []            # (side, from, to)
    for i, b in enumerate(B):
        d = L["beats"][b["beat"]]; t = target(b, L); sp = d["speed"]; k = SNAP_SCALE if sp == "snap" else 1
        gap = (B[i + 1]["at"] if i + 1 < len(B) else z) - b["at"]
        fit = min(1.0, gap * .55 / (max(START[d["lead"]].values()) * k + TRAVEL[sp]["head"]))     # a short beat arrives by 55% of its time
        for c in sorted(names):
            p = part_of(c); v = t.get(c, cur[c] if p in ("gaze",) or c == "head_turn" else 0.0)
            kind = "brow" if p.startswith("brow") else p
            dur = TRAVEL[sp][kind]
            if "Wink" in c: dur = min(dur, 6)          # lids fall fast; a slow half-shut wink looks broken
            go(c, b["at"] + round(START[d["lead"]][p] * k * fit), max(2, round(dur * fit)), v); cur[c] = v
    # the beat's own shut eyes, read back from the curves
    # blinks: mixed TOWARD shut, never added on top
    eye = lambda s: [max([C[c][i] for c in names if "Wink" in c and c.endswith("_" + s)] or [0]) for i in range(n)]
    el, er = eye("L"), eye("R"); blink = [0.0] * n
    busy = [b["at"] for b in B]; f = a + rnd.randint(40, 90); nob = marks.get("no_blink", [])
    def can(f):
        i = f - a; e = i + sum(BLINK)
        return i > 0 and e < n and max(el[i:e + 1] + er[i:e + 1]) < .05 and all(not (-3 < f - x < 22 or -14 < f - x <= -3) for x in busy) and all(not (p - sum(BLINK) < f < q) for p, q in nob)
    # a big eye jump takes a blink with it
    while f < z:
        g = f
        while g < z and not can(g): g += 1
        if g >= z: break
        i = g - a; p, h, q = BLINK
        for j in range(p): blink[i + j] = ease((j + 1) / p)
        for j in range(h): blink[i + p + j] = 1.0
        for j in range(q): blink[i + p + h + j] = 1 - ease((j + 1) / q)
        f = g + rnd.randint(*BLINK_EVERY)
    for c in list(C):
        if c.startswith("Eye_"): C[c] = [v * (1 - blink[i]) * (1 if "Wink" in c else 1 - max(el[i], er[i])) for i, v in enumerate(C[c])]
    for s in "LR": C["Eye_WinkB_" + s] = list(blink)
    # life in long holds: a small glance or head drift wherever nothing has moved for STILL frames
    i = 1; still = 0
    while i < n:
        still = 0 if any(abs(C[c][i] - C[c][i - 1]) > (.05 if c[:4] in ("gaze", "head") else .003) for c in C) else still + 1
        if still >= STILL and i < n - 20:
            f0 = i; shut_now = el[i] > .5 and er[i] > .5; left = n - i
            ch, amt, dur, back = ("head_tilt", rnd.choice((-1, 1)) * 2.0, 22, 0) if shut_now else ("gaze_yaw", rnd.choice((-1, 1)) * rnd.uniform(4, 6), 3, rnd.randint(16, 26))
            for j in range(i, n):
                u = ease((j - i) / dur) - (ease((j - i - back) / dur) if back else 0); C[ch][j] += amt * u
            still = 0; i += 1; continue
        i += 1
    for s in "LR":
        C["eye_shut_" + s.lower()] = [1.0 if sum(C[c][i] for c in C if "Wink" in c and c.endswith("_" + s)) >= .95 else 0.0 for i in range(n)]
    return {"move": doc.get("move"), "start": a, "end": z, "fps": FPS, "curves": {c: [round(v, 4) for v in x] for c, x in C.items() if any(x)}}

# ---------------------------------------------------------------- checks on the finished curves
NONFACE = ("gaze", "head")
def moves_of(x, eps):
    """(start, end, from, to) of each travel in a curve."""
    out = []; i = 1; n = len(x)
    while i < n:
        if abs(x[i] - x[i - 1]) > eps:
            s = i - 1; sg = x[i] > x[i - 1]
            while i < n and abs(x[i] - x[i - 1]) > eps * .2 and (x[i] > x[i - 1]) == sg: i += 1
            if abs(x[i - 1] - x[s]) > eps * 8: out.append((s, i - 1, x[s], x[i - 1]))
        else: i += 1
    return out

LIM = dict(max_w=1.0, mouth_sum=1.0, lid=1.45, pop=0.30, still_warn=72, still_fail=110, hold_warn=30, hold_fail=12, per_s=8, per_s_fail=12, together=0.5, no_blink=360, linear=0.6, sliver=6)

def lint(T, L=None, marks=None, doc=None, lim=LIM, generic=False):
    """Returns [(level, code, frame, message)]. generic=True runs only the checks that fit any face, not Alice's own limits."""
    L = L or lib(); C = T["curves"]; a = T["start"]; n = len(next(iter(C.values()))); out = []
    add = lambda lv, code, i, msg: out.append((lv, code, a + int(i), msg))
    eps = lambda c: .04 if c[:4] in NONFACE else .002
    M = {c: moves_of(x, eps(c)) for c, x in C.items() if not c.startswith("eye_shut")}
    wink = {s: [sum(max(0, x[i]) for c, x in C.items() if "Wink" in c and c.endswith("_" + s)) for i in range(n)] for s in "LR"}
    blinkish = set()                         # frames that belong to a quick shut-and-open
    for s in "LR":
        i = 0
        while i < n:
            if wink[s][i] > .02:
                j = i
                while j < n and wink[s][j] > .02: j += 1
                if j - i <= 24: blinkish |= set(range(i - 2, j + 2))
                i = j
            else: i += 1
    if not generic:
        for c, x in C.items():
            if c[:4] in NONFACE: continue
            top = max(x); low = min(x); cap = lim["max_w"]
            if top > cap + .01: add("FAIL", "WEIGHT", x.index(top), "%s reaches %.2f; the largest allowed is %.1f" % (c, top, cap))
            if low < (-.8 if c == "Mouth_Line01" else 0) - .01: add("FAIL", "WEIGHT", x.index(low), "%s goes to %.2f; only Mouth_Line01 may go below 0, to -0.8" % (c, low))
        s = [sum(max(0, x[i]) for c, x in C.items() if c.startswith("Mouth")) for i in range(n)]
        if max(s) > lim["mouth_sum"] + .02: i = s.index(max(s)); add("FAIL", "MOUTH", i, "mouth shapes add up to %.2f; above 1.0 the lips fold" % s[i])
        for side in "LR":
            q = [sum(x[i] * L["lid_close"].get(c[:-2] if c.endswith(("_L", "_R")) else c, 0) for c, x in C.items() if c.startswith("Eye_") and (not c.endswith(("_L", "_R")) or c.endswith("_" + side))) for i in range(n)]
            if max(q) > lim["lid"]: i = q.index(max(q)); add("FAIL", "LIDS", i, "%s eye is closed %.2f times over (limit %.2f); mix the blink toward shut, do not add it" % (side, q[i], lim["lid"]))
            sw = C.get("eye_shut_" + side.lower(), [0] * n); run = 0; r2 = 0
            for i in range(n):
                miss = (wink[side][i] >= .95) != (sw[i] >= .95); run = run + 1 if miss else 0
                if run == 2: add("FAIL", "SHUT_SWITCH", i, "%s eye: lid at %.2f but the shut-eye paint is %.0f; set eye_shut to 1 exactly while the lid is at 0.95 or more" % (side, wink[side][i], sw[i])); break
            for i in range(n):
                half = .45 < wink[side][i] < .95; r2 = r2 + 1 if half else 0
                if r2 == lim["sliver"] + 1: add("FAIL", "HALF_SHUT", i, "%s eye stays part shut for more than %d frames; only a sliver of the iris shows" % (side, lim["sliver"])); break
    for c, ms in M.items():
        if c[:4] in NONFACE: continue
        x = C[c]; lidc = c.startswith("Eye_")
        for i in range(1, n):
            d = abs(x[i] - x[i - 1])
            if d > lim["pop"] and not (lidc and d < .75): add("FAIL", "POP", i, "%s jumps %.2f in one frame (limit %.2f)" % (c, d, lim["pop"])); break
    # face events: moves of different parts whose starts lie within 12 frames
    P = {}
    for c, ms in M.items():
        for s, e, v0, v1 in ms:
            if c.startswith("Eye_") and s in blinkish: continue
            P.setdefault(part_of(c).split("_")[0], []).append((s, e))
    alls = sorted((s, e, p) for p, l in P.items() for s, e in l); ev = []
    for s, e, p in alls:
        if ev and s - ev[-1][0][0] <= 14: ev[-1].append((s, e, p))
        else: ev.append([(s, e, p)])
    big = [v for v in ev if len({p for _, _, p in v}) >= 2 and any(p in ("mouth", "brow", "lids") for _, _, p in v)]
    same = [v for v in big if max(s for s, _, _ in v) - min(s for s, _, _ in v) <= 1 and max(e for _, e, _ in v) - min(e for _, e, _ in v) <= 1]
    if len(same) >= 2 and len(same) / len(big) > lim["together"]: add("FAIL", "TOGETHER", same[0][0][0], "%d of %d face changes start and arrive with all parts on the same frame; one is fine, most of them looks like a switch" % (len(same), len(big)))
    # stillness, everything that can move counted
    mv = [i > 0 and any(abs(x[i] - x[i - 1]) > eps(c) * (.5 if c[:4] in NONFACE else 1) for c, x in C.items() if not c.startswith("eye_shut")) for i in range(n)]
    i = 0; worst = (0, 0)
    while i < n:
        if not mv[i]:
            j = i
            while j < n and not mv[j]: j += 1
            if j - i > worst[0]: worst = (j - i, i)
            i = j
        else: i += 1
    if worst[0] > lim["still_warn"]: add("FAIL" if worst[0] > lim["still_fail"] else "WARN", "STILL", worst[1], "nothing on the face, eyes or head moves for %d frames (warn %d, fail %d)" % (worst[0], lim["still_warn"], lim["still_fail"]))
    # short holds of the mouth
    m = sorted((s, e, c) for c, ms in M.items() if c.startswith("Mouth") for s, e, _, _ in ms); g = []
    for s, e, c in m:
        if g and s <= g[-1][1] + 1: g[-1][1] = max(g[-1][1], e)
        else: g.append([s, e])
    for p, q in zip(g, g[1:]):
        h = q[0] - p[1]
        if h < lim["hold_warn"]: add("FAIL" if h < lim["hold_fail"] else "WARN", "SHORT_HOLD", p[1], "the mouth holds for only %d frames before it changes again (warn %d, fail %d)" % (h, lim["hold_warn"], lim["hold_fail"]))
    # busy: part moves in any one second
    st = sorted(s for p, l in P.items() if p not in ("head",) for s in {round(s / 4) * 4 for s, _ in l})
    for i, s in enumerate(st):
        k = sum(1 for t in st[i:] if t < s + FPS)
        if k > lim["per_s"]: add("FAIL" if k > lim["per_s_fail"] else "WARN", "BUSY", s, "%d part changes in one second (warn %d, fail %d)" % (k, lim["per_s"], lim["per_s_fail"])); break
    # straight lines
    lin = tot = 0
    for c, ms in M.items():
        if c[:4] in NONFACE or c.startswith("Eye_"): continue
        for s, e, v0, v1 in ms:
            if e - s < 5: continue
            q = s + (e - s) / 4; i = int(q); u = (C[c][i] + (C[c][min(n - 1, i + 1)] - C[c][i]) * (q - i) - v0) / (v1 - v0); tot += 1; lin += abs(u - .25) < .04
    if tot >= 3 and lin / tot > lim["linear"]: add("WARN", "STRAIGHT", 0, "%d of %d moves run in a straight line; ease in and out" % (lin, tot))
    # blinks
    shut = [max(wink["L"][i], wink["R"][i]) > .6 for i in range(n)]; since = 0; w = (0, 0)
    for i in range(n):
        since = 0 if shut[i] else since + 1
        if since > w[0]: w = (since, i - since + 1)
    if not generic and w[0] > lim["no_blink"]: add("FAIL", "NO_BLINK", w[1], "the eyes stay open for %d frames without a blink (limit %d)" % (w[0], lim["no_blink"]))
    if marks:
        for p, q in marks.get("fast", []):
            for c, ms in M.items():
                if part_of(c) in ("mouth", "brow_L", "brow_R"):
                    for s, e, v0, v1 in ms:
                        if p <= a + s < q and abs(v1 - v0) > .2: add("FAIL", "FAST_PART", s, "%s starts to change inside the fast part %d to %d" % (c, p, q)); break
        for p, q in marks.get("no_blink", []):
            for i in range(max(0, p - a), min(n, q - a)):
                if i in blinkish and shut[i]: add("FAIL", "BLINK_ON_HIT", i, "a blink hides the eyes in the hit freeze %d to %d" % (p, q)); break
    if doc:
        B = doc["beats"]
        for i, b in enumerate(B):
            if b.get("beat") not in L["beats"]: continue
            end = B[i + 1]["at"] if i + 1 < len(B) else T["end"]; k = min(n - 1, max(0, end - 3 - a))
            while k > 0 and k in blinkish: k -= 1
            got = {c: x[k] for c, x in C.items() if c[:4] not in NONFACE and not c.startswith("eye_shut")}
            def dist(nm):
                t = {c: v for c, v in target({"beat": nm, "strength": b.get("strength", 1)}, L).items() if c[:4] not in NONFACE}
                return sum((got.get(c, 0) - t.get(c, 0)) ** 2 for c in set(got) | set(t)) ** .5
            d = dist(b["beat"]); near = min(L["beats"], key=dist)
            if d > .25: add("FAIL", "WRONG_FACE", k, "beat %d should end as '%s' but the finished curves are nearest to '%s' (off by %.2f)" % (i + 1, b["beat"], near, d))
            if L["beats"][b["beat"]].get("one_sided"):
                pr = {c[:-2] for c in got if c.endswith(("_L", "_R"))}; df = max(abs(got.get(p + "_L", 0) - got.get(p + "_R", 0)) for p in pr) if pr else 0
                if df < .25: add("FAIL", "TOO_EVEN", k, "'%s' needs a left-right difference of 0.25 or more, has %.2f" % (b["beat"], df))
    return out

def keys(x, a, tol=.004):
    """The fewest straight-line keys that stay within tol of the curve."""
    def rdp(i, j):
        m = 0; k = None
        for q in range(i + 1, j):
            e = abs(x[q] - (x[i] + (x[j] - x[i]) * (q - i) / (j - i)))
            if e > m: m, k = e, q
        return rdp(i, k)[:-1] + rdp(k, j) if m > tol else [i, j]
    return [[a + i, x[i]] for i in rdp(0, len(x) - 1)]

if __name__ == "__main__":
    from repair import repair
    doc = json.load(open(sys.argv[2])); marks = json.load(open(sys.argv[3])); L = lib(); doc, fixed = repair(doc, L, marks); bad = check_beats(doc, L, marks)
    for m in fixed: print("FIXED", m)
    for m in bad: print("FAIL BEATS", m)
    if not bad:
        T = build(doc, marks, L); json.dump(T, open(sys.argv[2].replace(".json", ".curves.json"), "w"))
        r = lint(T, L, marks, doc)
        for x in r: print(*x)
        if not r: print("OK", len(T["curves"]), "channels,", sum(len(keys(x, T["start"])) for x in T["curves"].values()), "keys")

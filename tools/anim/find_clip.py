"""Search the clip index for each beat of a move form (tools/anim/move.sh <id> find <Name>).

The index (tools/anim/index/*.json) describes every clip in numbers: which limb is fast when, how low the hips
go, when the feet leave the floor. Each beat of the form (an A row) becomes a question; a clip gets points for
every answer that matches. Under 2 of 3 points nothing fits, and the tool says so instead of guessing.
"""
import glob
import json
import os
import re

import gesture_words

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
KEPT = "custom/"    # an index id "<id>/custom/<clip>" is a clip this hero already keeps (move.sh reindex)
LIMITS = json.load(open(os.path.join(HERE, "move_limits.json"), encoding="utf-8"))
REACTION = re.compile(r"Hit_|HitReact|Die|Death|Stun|Break|Fall|Defeat|_hit|stagger|Smashed|Dying")
RECORDED = ("Stock_", "Mix_", "Shared_stock_")    # real people recorded: slower than game heroes
WAY = {"left": "to its left", "right": "to its right"}
LEAN = {"back": -15, "slight": 10, "lean": 20, "deep": 35, "flat": 45}
HIGH = (("overhead", r"overhead|above (his|her|the) head|over (his|her|the) head"), ("head", r"\bchin\b|\bface\b|head height|\bear\b"),
        ("chest", r"chest|shoulder|collarbone"), ("waist", r"waist|\bhip\b|belt"), ("knee", r"\bknees?\b"))
SLOW = ("wait", "hold")
F = 60.0


def height(text):
    """The height a pose sentence names first, or None"""
    return next((name for name, words in HIGH if re.search(words, text)), None)


def frames(row):
    a, b = row[0].split(">")
    return int(a), int(b)


def beats(rows):
    """The A rows as dicts."""
    out = []
    for r in rows["A"]:
        a, b = frames(r)
        out.append({"a": a, "b": b, "n": b - a, "verb": r[1], "lead": r[2], "way": r[3], "stance": r[4], "lean": r[5], "feet": r[6],
                    "speed": r[7], "pose": r[8], "hint": r[9], "label": "%s %s" % (r[1], r[0])})
    return out


def says_recipe(b):
    """The last field asks for a recipe: "recipe", "recipe, held", or "<clip>, arms from a recipe" on planted feet (a recipe
    makes the whole body, so that clip is not used). With moving feet the legs need the clip: that stays a search."""
    return b["hint"].lower().startswith("recipe") or (b["feet"] == "planted" and re.search(r"\brecipe\b", b["hint"], re.I) is not None)


def groups(all_beats):
    """Beats that must come from one clip: a strike takes the wind-up and wait before it and the follow and hold after.
    A cast is a recipe of its own, with the follow and hold after it. use: idle | battle | recipe | clip"""
    use = ["battle" if b["verb"] == "vanish" else "idle" if b["verb"] in ("ready", "settle", "home") else "recipe" if says_recipe(b)
           else "clip" for b in all_beats]
    out, i = [], 0
    while i < len(all_beats):
        j = i + 1
        if use[i] == "recipe":
            while j < len(all_beats) and use[j] == "recipe" and (all_beats[i]["verb"] != "cast" or all_beats[j]["verb"] in ("follow", "hold")):
                j += 1
        elif use[i] == "clip":
            k = i
            while k < len(all_beats) and use[k] == "clip" and all_beats[k]["verb"] in ("gather", "wait"):
                k += 1
            if k < len(all_beats) and use[k] == "clip" and all_beats[k]["verb"] in ("strike", "toss"):
                j = k + 1
                while j < len(all_beats) and use[j] == "clip" and all_beats[j]["verb"] == "follow":
                    j += 1
            while j < len(all_beats) and use[j] == "clip" and all_beats[j]["verb"] in SLOW:
                j += 1
        out.append({"use": use[i], "beats": all_beats[i:j]})
        i = j
    for g in out:
        g["main"] = next((b for b in g["beats"] if b["verb"] in ("strike", "toss")), g["beats"][0])
    return out


def question(g):
    """What to look for, from the main beat of a group."""
    b = g["main"]
    q = {"blow": b["verb"] in ("strike", "toss")}
    if b["lead"][:2] in ("R_", "L_") and q["blow"]:
        q["limb"] = b["lead"][0]
        q["kind"] = "kick" if b["lead"].endswith("foot") else "arm swing"
    elif b["lead"] in ("both_hands", "blade") and q["blow"]:
        q["kind"] = "arm swing"
    if q["blow"] and b["way"] != "none":
        q["way"] = {WAY.get(w, w) for w in b["way"].split("_")}
        high = [name for name, words in HIGH if re.search(words, b["pose"])]
        if high:
            q["high"] = high[0]
    if b["stance"] == "air" or b["verb"] in ("rise", "air", "fall", "pounce"):
        q["air"] = True
    if b["stance"] in ("deep", "kneel"):
        q["low"] = True
    if b["lean"] in LEAN:
        q["lean"] = LEAN[b["lean"]]
    if b["verb"] in ("run", "step"):
        q["travel"] = True
    if q["blow"] and any(x["verb"] == "hold" for x in g["beats"]):
        q["held"] = True
    return q


def score(e, b, q):
    """-> (points, [reasons]) of one clip (and one of its fast beats) for a question"""
    points, why = 0, []
    pose = b["pose"] if b else e["lowest"]

    def add(ok, p, text):
        nonlocal points
        if ok:
            points += p
            why.append(text)
    if b:
        add("limb" in q and b["limb"][0] == q["limb"], 1, b["limb"])
        add("way" in q and q["way"] <= set(b["way"]), 3, "goes " + " and ".join(b["way"]))
        add("high" in q and q["high"] in (b["highest"], b["ends"]), 2, "%s high" % q.get("high"))
        add("held" in q and b["hold"] >= .15, 1, "held %s s" % b["hold"])
    add("air" in q and (pose["height"] == "in the air" if b else bool(e["air"])), 3, "in the air")
    add("low" in q and pose["drop"] > .25, 3, "hips low (%s)" % pose["height"])
    add("lean" in q and abs(pose["lean"] - q["lean"]) <= 10, 2, "body leans %d degrees" % pose["lean"])
    add("travel" in q and e["travel"] > .8, 2, "covers ground")
    return points, why


def full(q):
    return ("limb" in q) + 3 * ("way" in q) + 2 * ("high" in q) + ("held" in q) + 3 * ("air" in q) + 3 * ("low" in q) + 2 * ("lean" in q) + 2 * ("travel" in q)


def load_index(cid=None, folder=None):
    """Every entry; the clips of another hero's own index (own_<id>.json) are left out."""
    out = []
    for f in sorted(glob.glob(os.path.join(folder or os.path.join(HERE, "index"), "*.json"))):
        own = re.match(r"own_(.*)\.json$", os.path.basename(f))
        if not own or own[1] == cid:
            with open(f, encoding="utf-8") as fh:
                out += json.load(fh)
    return out


def own_clips(cid):
    """-> {(source hero, source clip): (own clip name, seconds cut off its start, last second or None)}, set of own clip names"""
    path = os.path.join(ROOT, "pipeline", cid, "clips.json")
    if not os.path.isfile(path):
        return {}, set()
    with open(path, encoding="utf-8") as f:
        clips = json.load(f)["clips"]
    made, names = {}, set()
    for name, c in clips.items():
        opt = c.get("options") or {}
        if c.get("library") != "imported":
            continue
        names.add(name)
        src = str(c.get("source_file", ""))
        base = os.path.basename(src)
        hero = base.split("__")[0] if "__" in base else os.path.basename(os.path.dirname(src))
        if "segments" in opt:
            continue
        cut = [float(x) for x in str(opt["trim"]).split(",")] if "trim" in opt else [0.0, None]
        key = (hero, c.get("source_animation"))
        if key not in made or (made[key][1:] != (0.0, None) and cut == [0.0, None]):
            made[key] = (name, cut[0], cut[1])
    return made, names


def idle_clip(cid, names=None):
    """The idle to start and end on: the skin's own when it can be used as a part, else an own clip called ...Idle."""
    names = own_clips(cid)[1] if names is None else names
    skin = os.path.join(ROOT, "content/skins", cid + "_default.tres")
    if os.path.isfile(skin):
        with open(skin, encoding="utf-8") as f:
            m = re.search(r'^anim_idle = &"(imported/[^"]+)"', f.read(), re.M)
        if m:
            return m[1]
    found = sorted((n for n in names if n.lower().endswith("idle")), key=lambda n: (n != "Mix_Idle", n))
    return "imported/" + found[0] if found else None


def as_part(name):
    """How a join file names one of the hero's own clips."""
    return name if name.startswith(KEPT) else "imported/" + name


def named(g, entries, names, made):
    """The clip the form names itself in the last field ("HSR_Draw_Stand 0.10-0.15"):
    -> (own clip or None, index id or None, {beat number: (from, to)}) or None"""
    by_id = {e["id"] for e in entries}
    own = src = None
    spans = {}
    for b in [g["main"]] + g["beats"]:
        for word in re.findall(r"[A-Za-z0-9_]+(?:/[A-Za-z0-9_]+)?", b["hint"]):
            if own or src:
                break
            if "/" in word:
                src = word if word in by_id else None
                own = made.get(tuple(word.split("/", 1)), [None])[0]
            elif word in names:
                own = word
                src = next(("%s/%s" % k for k, v in made.items() if v[0] == own), None)
    if not own and not src:
        return None
    for i, b in enumerate(g["beats"]):
        m = re.search(r"%s\D{0,3}(\d+\.\d+)-(\d+\.\d+)" % re.escape(own or src), b["hint"])
        if m:
            spans[i] = (float(m[1]), float(m[2]))
    return own, src, spans


def search(g, entries, cid, before=None, count=3):
    """-> up to `count` candidates [{clip or None, id, why, points, full, entry, blow, offset, end, bring}], best first"""
    made, names = own_clips(cid)
    out, seen = [], set()
    said = named(g, entries, names, made)
    if said:
        own, src, spans = said
        e = next((e for e in entries if e["id"] == src), None)
        cut = next((v for v in made.values() if v[0] == own), (own, 0.0, None))
        out.append({"clip": "imported/" + own if own else None, "id": own or src, "source": src, "why": ["the form names it"], "points": 0, "full": 0, "entry": e,
                    "blow": _best_blow(e, question(g)) if e else None, "offset": cut[1], "end": cut[2], "spans": spans, "there": bool(own) or has_library(src)})
        seen.add(own or src)
    q = question(g)
    most = full(q)
    rows = []
    for e in entries if most >= LIMITS["find"]["least_points"] else []:
        if REACTION.search(e["id"]):
            continue
        for b in (e["blows"] if q["blow"] else [None]):
            if b and "kind" in q and b["kind"] != q["kind"]:
                continue
            points, why = score(e, b, q)
            if points < LIMITS["find"]["fits_share"] * most:
                continue
            hero, clip = e["id"].split("/", 1)
            own = (clip, 0.0, None) if hero == cid else made.get((hero, clip))
            if own and own[2] is not None and b and not own[1] <= b["contact"] <= own[2]:
                own = None    # the cut-down copy does not hold this moment
            rank = points + (LIMITS["find"]["own_bonus"] if own else 0) + (LIMITS["find"]["same_as_before_bonus"] if own and as_part(own[0]) == before else 0)
            there = bool(own) or has_library(e["id"])
            rank -= 0 if there else LIMITS["find"]["not_here_penalty"]
            rows.append({"clip": as_part(own[0]) if own else None, "id": own[0] if own else e["id"], "source": e["id"], "why": why, "points": points, "full": most,
                         "entry": e, "blow": b, "offset": own[1] if own else 0.0, "end": own[2] if own else None, "spans": {}, "rank": rank, "there": there})
    for r in sorted(rows, key=lambda r: (-r["rank"], r["entry"]["length"], r["id"])):
        if r["id"] not in seen:
            seen.add(r["id"])
            out.append(r)
    return out[:count]


def has_library(index_id):
    hero = index_id.split("/", 1)[0]
    return os.path.isfile(os.path.join(ROOT, "assets/characters", hero, hero + "_imported.res"))


def _best_blow(e, q):
    return max(e["blows"], key=lambda b: (score(e, b, q)[0], b["speed"])) if e["blows"] else None


def trims(g, c, contact):
    """Which piece of the clip each beat plays: [{beat, from, to, speed, short}]. `short` = frames the clip could not fill.
    contact: form frame of the hit inside this group, or None."""
    J = LIMITS["join"]
    e, blow = c["entry"], c["blow"]
    end = (c["end"] - c["offset"]) if c["end"] is not None else e["length"] - c["offset"] if e else None
    out = {}
    main = g["main"]
    at = g["beats"].index(main)
    fast = J["recorded_strike_speed"] if c["id"].startswith(RECORDED) else 1.0
    if c["spans"]:
        at = at if at in c["spans"] else min(c["spans"], key=lambda i: abs(i - at))
        a, b = c["spans"][at]
        low, high = 0.0, end if end is not None else 1e9
        out[at] = {"from": a, "to": b, "speed": max(0.2, min(4.0, (b - a) * F / g["beats"][at]["n"])), "short": 0}
    elif blow and main["verb"] in ("strike", "toss"):
        hit = blow["contact"] - c["offset"]
        f = contact if contact is not None and main["a"] <= contact <= main["b"] else main["b"]
        a, b = max(0.0, hit + (main["a"] - f) / F * fast), hit + (main["b"] - f) / F * fast
        blows = [x["contact"] - c["offset"] for x in e["blows"]]
        low = max([x for x in blows if x < hit - 0.02] + [0.0])
        nxt = [x["fast"] - c["offset"] - 0.1 for x in e["blows"] if x["contact"] - c["offset"] > hit + 0.02]
        high = min([x for x in nxt if x > b] + [end])
        out[at] = {"from": a, "to": b, "speed": (b - a) * F / main["n"], "short": 0}
    else:
        a, b, sp = _window(g, c, end, J)
        low, high = 0.0, end if end is not None else 1e9
        out[at] = {"from": a, "to": b, "speed": sp, "short": max(0, main["n"] - round((b - a) / sp * F))}
    src = out[at]["from"]
    for i in range(at - 1, -1, -1):    # backwards from the strike
        d, slow = g["beats"][i]["n"] / F, g["beats"][i]["verb"] in SLOW
        sp = J["slow_speed"] if slow else 1.0
        room = max(0.0, src - low)
        if room < d * sp:
            sp = max(0.3 if slow else J["speed_low"], room / d)
        size = min(room, d * sp)
        out[i] = {"from": src - size, "to": src, "speed": sp, "short": round(g["beats"][i]["n"] - size / sp * F)}
        src -= size
    src = out[at]["to"]
    for i in range(at + 1, len(g["beats"])):
        d, slow = g["beats"][i]["n"] / F, g["beats"][i]["verb"] in SLOW
        sp = J["slow_speed"] if slow else 1.0
        room = max(0.0, high - src)
        if room < d * sp:
            sp = max(0.2 if slow else J["speed_low"], room / d)
        size = min(room, d * sp)
        out[i] = {"from": src, "to": src + size, "speed": sp, "short": round(g["beats"][i]["n"] - size / sp * F)}
        src += size
    return [dict(out[i], beat=b) for i, b in enumerate(g["beats"])]


def _window(g, c, end, J):
    """The piece for a beat without a blow: jumps from the airborne seconds, held poses from the lowest or stillest moment."""
    b, e = g["main"], c["entry"]
    d = b["n"] / F
    off = c["offset"]
    slow = b["verb"] in SLOW
    sp = J["slow_speed"] if slow else 1.0
    a = 0.0
    if e and b["verb"] in ("rise", "air", "fall", "land", "pounce") and e["air"]:
        air = max(e["air"], key=lambda x: x["t1"] - x["t0"])
        t0, t1 = air["t0"] - off, air["t1"] - off
        top = (t0 + t1) / 2
        first, last = {"rise": (t0, top), "fall": (top, t1), "air": (top - d / 2, top + d / 2), "land": (t1, t1 + d), "pounce": (t0, t1)}[b["verb"]]
        a, sp = first, max(J["speed_low"], min(J["speed_high"], (last - first) / d))
    elif e and (b["stance"] in ("deep", "kneel") or slow):
        a = e["lowest"]["t"] - off - (0 if slow else d)
    a = max(0.0, a)
    z = a + d * sp
    if end is not None and z > end:
        a, z = max(0.0, end - d * sp), end
    return a, z, sp


def hand_move(g):
    return g["main"]["lead"].endswith("finger")


def by_hand(g, weapon):
    """The beats a small hand-made recipe can do when no clip fits."""
    b = g["main"]
    if b["verb"] == "cast" and weapon.lower().startswith("none"):
        return b["lead"] in ("both_hands", "R_hand", "L_hand")
    return hand_move(g) or (b["lead"].endswith("hand") and b["verb"] in ("gather", "strike", "toss", "follow", "gesture") and weapon.lower().startswith("none"))


def bring(cid, index_id):
    if not has_library(index_id):
        return ["NOT IN THE PROJECT: only its numbers are here. Take another one, or ask the main session to fetch the motion file"]
    return ["this hero does not have it yet. To use it, first run: tools/anim/move.sh %s bring %s" % (cid, index_id)]


def brought_name(index_id):
    return "Shared_" + index_id.replace("/", "_")


def contact_in(rows, g):
    """The form frame of the hit (or release) inside the group's strike."""
    m = g["main"]
    for c in rows["C"]:
        if m["a"] <= int(c[0]) <= m["b"]:
            return int(c[0])
    return None


def answers(rows, cid, entries=None):
    """-> the groups, each with `found` (candidates with `pieces`)"""
    entries = load_index(cid) if entries is None else entries
    out, before = groups(beats(rows)), None
    for g in out:
        g["found"] = []
        if g["use"] == "clip" and not hand_move(g):
            g["found"] = search(g, entries, cid, before)
            for c in g["found"]:
                c["pieces"] = trims(g, c, contact_in(rows, g))
            before = next((c["clip"] for c in g["found"][:1]), before)
    return out


def by_recipe(g, weapon):
    """Will `plan` write a recipe for this group without being asked with --pick?"""
    return g["use"] == "recipe" or (g["use"] == "clip" and not g["found"] and by_hand(g, weapon))


def gestures(rows, cid, sentence, weapon="none", entries=None):
    """What `form` prints about gestures: every beat that becomes a recipe, and which known gesture it is."""
    return ["%-7s %s" % line for g in answers(rows, cid, entries) if by_recipe(g, weapon) for line in gesture_words.tell(g, sentence)]


def say(rows, cid, weapon="none", entries=None, sentence=""):
    """The printout of `find`."""
    out = []
    idle = idle_clip(cid)
    for n, g in enumerate(answers(rows, cid, entries), 1):
        title = "BEATS " if len(g["beats"]) > 1 else "BEAT "
        out.append("%d. %s%s" % (n, title, ", ".join(b["label"] for b in g["beats"])))
        if g["use"] == "idle":
            out.append("   the idle clip: %s" % (idle or "none found; name one"))
            if g["main"]["verb"] == "home":
                out.append("   getting back across the floor is the game's work, not the clip's")
        elif g["use"] == "battle":
            out.append("   no clip: hiding her is battle work. Write it in the report")
        elif g["use"] == "recipe":
            other = next((b["hint"] for b in g["beats"] if not b["hint"].lower().startswith("recipe")), None)
            out.append("   a recipe: the form says so" + ("; the index knows nothing about single fingers" if hand_move(g) else "")
                       + ('. The recipe makes the whole body, so the clip in "%s" is not used' % other if other else ""))
        elif not g["found"]:
            out.append("   NOTHING FITS. " + ("`plan` makes a small recipe for it" if by_hand(g, weapon) else "Stop and report this beat; do not take the nearest one"))
        if by_recipe(g, weapon):
            out += ["   %-7s %s" % line for line in gesture_words.tell(g, sentence)]
        for k, c in enumerate(g["found"], 1):
            score_text = "" if not c["full"] else "  (%d of %d points)" % (c["points"], c["full"])
            out.append("   %d) %s%s: %s" % (k, c["clip"] or c["id"], score_text, ", ".join(c["why"])))
            for p in c["pieces"]:
                note = "; the clip is %d frames too short here" % p["short"] if p["short"] > 1 else ""
                out.append("        %-18s from %.2f to %.2f, speed %.2f%s" % (p["beat"]["label"], p["from"], p["to"], p["speed"], note))
            if not c["clip"]:
                out += ["      " + x for x in bring(cid, c["source"])]
    return out

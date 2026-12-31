"""Search the clip index for each beat of a move form (tools/anim/move.sh <id> find <Name>).

The index (tools/anim/index/*.json) describes every clip in numbers: which limb is fast when, how low the hips
go, when the feet leave the floor. Each beat of the form (an A row) becomes a question; a clip gets points for
every answer that matches. Under 2 of 3 points nothing fits, and the tool says so instead of guessing.
"""
import difflib
import glob
import json
import math
import os
import re
import sys

import clip_tags
import gesture_words
import travel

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
HIP = 0.95    # metres: a grown Star Rail hero, for one who is not measured yet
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
    return b["hint"].lower().startswith("recipe") or (b.get("feet") == "planted" and re.search(r"\brecipe\b", b["hint"], re.I) is not None)


def named_clip(b):
    """The clip a row names together with a piece of it ("HSR_Draw_Stand 0.60-0.90"), or None"""
    m = re.search(r"([A-Za-z]\w*(?:/\w+)?)\s+\d+\.\d+-\d+\.\d+", b["hint"])
    return m[1] if m else None


def resolve(word, ids, names):
    """A clip name with or without its folder -> the hero's own name or the index id it means, or the word as it was.
    Also -> the ids to choose from, when several fit."""
    if word in names or word in ids:
        return word, []
    if word.startswith("Shared_"):    # the name a fetched clip gets: the hero who has not fetched it yet
        hits = sorted(i for i in ids if brought_name(i) == word)
        return (hits[0], []) if len(hits) == 1 else (word, hits)
    folder, _, bare = word.rpartition("/")
    if folder == "imported" and bare in names:
        return bare, []
    if folder not in ("", "imported", "custom") or not (folder or "_" in bare):    # a plain word of the sentence is no clip
        return word, []
    hits = sorted(i for i in ids if i.split("/")[-1] == bare and (folder != "custom" or "/custom/" in i))
    return (hits[0], []) if len(hits) == 1 else (word, hits)


def clip_words(b):
    """The words of a row's last field that name a clip: one with seconds, a folder/Name, or a name like Ani_..., Shared_..."""
    found = [named_clip(b)] if named_clip(b) else []
    return list(dict.fromkeys(found + re.findall(r"\b(?:Shared|Ani|HSR|Stock|Mix|Avatar)_\w+|\b[a-z0-9_]+/(?=\w*[A-Z])\w+", b["hint"])))


def unknown_clip(g, cid, entries):
    """The reason when a row names a clip that no list knows, with the closest names; else None. A row that asks for a recipe
    uses no clip."""
    made, names = own_clips(cid)
    ids = [e["id"] for e in (load_index(cid) if entries is None else entries)]
    for b in g["beats"]:
        for typed in [] if says_recipe(b) else clip_words(b):
            said, choices = resolve(typed, ids, names)
            if choices:
                return 'the form names "%s", which fits several clips.  Fix: in the form, write one of %s' % (said, ", ".join(choices))
            if said in names or said in ids or said.startswith("imported/") and said[9:] in names:
                continue
            bare = {}
            for full in sorted(names) + ids:
                for key in (full.split("/")[-1], brought_name(full) if "/" in full else full):
                    bare.setdefault(key.lower(), []).append(full)
            like = list(dict.fromkeys(x for k in difflib.get_close_matches(said.split("/")[-1].lower(), bare, n=3, cutoff=0.6) for x in bare[k]))[:3]
            return 'the form names "%s", which no list knows.  Fix: in the form, write %s' % (said, "one of these, the closest names: " + ", ".join(like) if like
                    else "a clip from this list, with its folder (stock/Stock_Slash)")
    return None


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
        if use[i] == "clip":    # rows that name different clips cannot come from one
            said = named_clip(all_beats[i])
            for k in range(i + 1, j):
                now = named_clip(all_beats[k])
                if now and said and now != said:
                    j = k
                    break
                said = said or now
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
    way = b.get("travels") or b["verb"]
    if b["verb"] == "step" and b.get("brakes"):
        q["kinds"] = ["walk_stop" if b["brakes"] == "walk" else "stop"]    # the last step of a run is the start of that run's own stop
        q.pop("lean", None)
    elif b["verb"] == "step" and way == "step":
        q["travel"] = True    # one step: any clip whose body moves, not a piece of a walk
    elif b["verb"] in travel.ON_FOOT:
        q["kinds"] = {"walk": ["walk"], "run": ["run", "dash"], "dash": ["dash", "run"]}.get(way, ["run", "dash"])
        lean = q.pop("lean", None)    # a run leans as fast as it goes: the lean only decides between two that fit
        q["pace"] = b["metres"] / b["n"] * F / b["hip"] if b.get("metres") else 0
        return q if lean is None else dict(q, leans=lean)
    if b["verb"] in ("draw", "sheathe"):
        return {"blow": False, "kinds": [b["verb"]]}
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
    add("travel" in q and e["travel"] > .8 and not is_loop(e), 2, "covers ground")
    if "kinds" in q:
        is_a = clip_tags.tags(e)
        kind = next((k for k in q["kinds"] if k in is_a and (k not in travel.CYCLES or "cycle" in e)), None)
        add(kind is not None, 3 if kind == q["kinds"][0] else 2, "a %s" % kind)
    return points, why


def is_loop(e):
    """A walk or run made to go round and round: no use for one step."""
    return "cycle" in e or bool(e.get("loop"))


def full(q):
    return ("limb" in q) + 3 * ("way" in q) + 2 * ("high" in q) + ("held" in q) + 3 * ("air" in q) + 3 * ("low" in q) + 2 * ("lean" in q) + 2 * ("travel" in q) + 3 * ("kinds" in q)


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
    stock = {path: tuple(i.split("/", 1)) for i, (_, path) in clip_tags.stock_files().items()}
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
        key = stock.get(src) or (hero, c.get("source_animation"))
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


def several(g, cid, entries):
    """unknown_clip's words when the name a row writes fits several clips, else None"""
    said = unknown_clip(g, cid, entries)
    return said if said and "fits several" in said else None


def named(g, entries, names, made):
    """The clip the form names itself in the last field ("HSR_Draw_Stand 0.10-0.15"):
    -> (own clip or None, index id or None, {beat number: (from, to)}) or None"""
    by_id = {e["id"] for e in entries}
    own = src = None
    spans = {}
    said = [resolve(named_clip(b), by_id, names)[0] for b in g["beats"] if named_clip(b)]
    for b in [dict(g["main"], hint=said[0])] if said and (said[0] in names or said[0] in by_id) else [g["main"]] + g["beats"]:
        for typed in re.findall(r"[A-Za-z0-9_]+(?:/[A-Za-z0-9_]+)?", b["hint"]):
            if own or src:
                break
            word = resolve(typed, by_id, names)[0]
            if "/" in word:
                src = word if word in by_id else None
                own = made.get(tuple(word.split("/", 1)), [None])[0]
            elif word in names:
                own = word
                src = next(("%s/%s" % k for k, v in made.items() if v[0] == own), None)
    if not own and not src:
        return None
    for i, b in enumerate(g["beats"]):
        typed = [t for row in g["beats"] for t in re.findall(r"[A-Za-z0-9_]+(?:/[A-Za-z0-9_]+)?", row["hint"]) if resolve(t, by_id, names)[0] in (own, src)]
        names_it = "|".join(re.escape(x) for x in [own, src] + typed if x)
        m = re.search(r"(%s)\D{0,3}(\d+\.\d+)-(\d+\.\d+)" % names_it, b["hint"])
        if m:    # seconds of the source clip: a cut-down own copy starts later
            cut = made.get(tuple(src.split("/", 1)), (None, 0.0))[1] if src and own and m[1] == src else 0.0
            spans[i] = (float(m[2]) - cut, float(m[3]) - cut)
    return own, src, spans


def needs(g, weapon):
    """What the hands of this beat hold, or None when it does not matter: kicks, steps and jumps fit every weapon."""
    b = g["main"]
    if b["lead"] == "blade" or b["verb"] in ("draw", "sheathe"):
        held = clip_tags.wanted(weapon)
        return "one_hand" if held == "bare" else held
    return "bare" if b["verb"] in ("strike", "toss") and b["lead"] in ("R_hand", "L_hand", "both_hands") else None


def search(g, entries, cid, before=None, count=3, weapon=None, used=None):
    """-> up to `count` candidates [{clip or None, id, why, points, full, entry, blow, offset, end, bring}], best first"""
    made, names = own_clips(cid)
    out, seen = [], set()
    said = named(g, entries, names, made)
    if said:
        own, src, spans = said
        e = next((e for e in entries if e["id"] == src), None)
        cut = next((v for v in made.values() if v[0] == own), (own, 0.0, None))
        out.append({"clip": "imported/" + own if own else None, "id": own or src, "source": src, "why": ["the form names it"], "points": 0, "full": 0, "entry": e,
                    "blow": _best_blow(e, question(g), (used or {}).get(src)) if e else None, "offset": cut[1], "end": cut[2], "spans": spans, "there": bool(own) or (e is not None and clip_tags.can_fetch(e))})
        seen.add(own or src)
    q = question(g)
    most = full(q)
    rows, hold = [], needs(g, weapon)
    for e in entries if most >= LIMITS["find"]["least_points"] else []:
        if REACTION.search(e["id"]) or not clip_tags.can_fetch(e) or not clip_tags.suits(e, cid):
            continue
        fit = clip_tags.fits(clip_tags.weapon(e), hold)
        for b in (e["blows"] if q["blow"] else [None]):
            if b and "kind" in q and b["kind"] != q["kind"]:
                continue
            points, why = score(e, b, q)
            if points < LIMITS["find"]["fits_share"] * most:
                continue
            hero, clip = e["id"].split("/", 1)
            if b and (used or {}).get(e["id"]) is not None and b["contact"] <= used[e["id"]] < e["blows"][-1]["contact"]:
                continue    # an earlier strike of this move plays that blow: this one gets the next
            own = owned(e, cid, made, names)
            if own and own[2] is not None and b and not own[1] <= b["contact"] <= own[2]:
                own = None    # the cut-down copy does not hold this moment
            rank = points + (LIMITS["find"]["own_bonus"] if own else 0) + (LIMITS["find"]["same_as_before_bonus"] if own and as_part(own[0]) == before else 0)
            rank -= LIMITS["find"]["other_source_penalty"] if clip_tags.source(e["id"]).get("index") == "packs.json" else 0    # Star Rail first
            rank -= LIMITS["find"]["pace_penalty"] * abs(math.log2(q["pace"] / e["cycle"]["speed"])) if q.get("pace") and "cycle" in e else 0
            rank += LIMITS["find"]["same_as_before_bonus"] if "stop" in q.get("kinds", ()) and e["id"].endswith("Stop_R") else 0    # the Star Rail loops end where the _R stop starts
            rank -= abs(e["start"].get("lean", 0) - q["leans"]) / LIMITS["find"]["lean_apart_deg"] if "leans" in q else 0
            if hold:
                rank += {1: LIMITS["find"]["own_bonus"], 0: -LIMITS["find"]["wrong_weapon_penalty"]}.get(fit, 0)
                why = why + ["made for %s" % clip_tags.weapon(e).replace("_", " ")]
            rows.append({"clip": as_part(own[0]) if own else None, "id": own[0] if own else e["id"], "source": e["id"], "why": why, "points": points, "full": most,
                         "entry": e, "blow": b, "offset": own[1] if own else 0.0, "end": own[2] if own else None, "spans": {}, "rank": rank, "there": True, "fit": fit})
    if any(r["fit"] for r in rows):    # a clip made for another weapon only when there is nothing else
        rows = [r for r in rows if r["fit"]]
    for r in sorted(rows, key=lambda r: (-r["rank"], r["entry"]["length"], r["id"])):
        if r["id"] not in seen:
            seen.add(r["id"])
            out.append(r)
    return out[:count]


def owned(e, cid, made, names):
    """The hero's own copy of an index entry as (clip name, seconds cut off its start, last second or None), or None."""
    hero, clip = e["id"].split("/", 1)
    src = clip_tags.source(e["id"]) if clip_tags.raw(e) else {}
    if hero == cid and not src or src.get("hero") == cid and clip in names:
        return (clip, 0.0, None)
    return made.get((hero, clip)) or ((brought_name(e["id"]), 0.0, None) if brought_name(e["id"]) in names else None)


def _best_blow(e, q, after=None):
    """The blow that fits best; after: the contact second an earlier strike of this move took from the same clip."""
    blows = [b for b in e["blows"] if after is None or b["contact"] > after] or e["blows"]
    return max(blows, key=lambda b: (score(e, b, q)[0], b["speed"])) if blows else None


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
    if c["spans"]:    # every row that names a piece plays exactly that piece; the rows between take what is left
        for i, (a, b) in c["spans"].items():
            out[i] = {"from": a, "to": b, "speed": (b - a) * F / g["beats"][i]["n"], "short": 0}
        at = min(c["spans"])
        low, high = 0.0, end if end is not None else 1e9
    elif e and "cycle" in e and main["verb"] in travel.ON_FOOT and main.get("metres"):
        speed, pieces, steps = travel.cycle_pieces(e, main["metres"], main["n"], c["hip"])
        left, all_pieces = main["n"], []
        for a, b in pieces:
            n = left if (a, b) == pieces[-1] and len(all_pieces) == len(pieces) - 1 else round((b - a) / speed * F)
            all_pieces.append({"from": a - c["offset"], "to": b - c["offset"], "speed": speed, "short": 0, "beat": main, "n": n, "wrap": bool(all_pieces), "steps": steps})
            left -= n
        return all_pieces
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
        if i in out:
            src = out[i]["to"]
            continue
        top = min([out[k]["from"] for k in out if k > i and out[k]["from"] >= src] + [high])
        d, slow = g["beats"][i]["n"] / F, g["beats"][i]["verb"] in SLOW
        sp = J["slow_speed"] if slow else 1.0
        room = max(0.0, top - src)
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


def on_hero(cid, index_id):
    """The hero's own name for this clip of the index when the whole clip is already on him, else None."""
    made, names = own_clips(cid)
    name, start, end = made.get(tuple(index_id.split("/", 1)), (None, 0.0, None))
    return name if name and not start and end is None else brought_name(index_id) if brought_name(index_id) in names else None


def bring(cid, index_id):
    if on_hero(cid, index_id):
        return ["ALREADY THERE as imported/%s: write that name in the form" % on_hero(cid, index_id)]
    if not fetchable(index_id):
        return ["NOT IN THE PROJECT: only its numbers are here. Take another one of the list"]
    return ["this hero does not have it yet. To use it, first run: tools/anim/move.sh %s bring %s" % (cid, index_id)]


def fetchable(index_id):
    return any(e["id"] == index_id and clip_tags.can_fetch(e) for e in load_index())


def brought_name(index_id):
    return "Shared_" + re.sub(r"\W+", "_", index_id)


def contact_in(rows, g):
    """The form frame of the hit (or release) inside the group's strike."""
    m = g["main"]
    for c in rows["C"]:
        if m["a"] <= int(c[0]) <= m["b"]:
            return int(c[0])
    return None


def answers(rows, cid, entries=None, weapon=None):
    """-> the groups, each with `found` (candidates with `pieces`)"""
    entries = load_index(cid) if entries is None else entries
    all_beats = beats(rows)
    hip = hip_height(cid)
    for last, b in zip([None] + all_beats, all_beats):
        if b["verb"] in travel.ON_FOOT:
            b["hip"], b["brakes"] = hip, last["verb"] if last and last["verb"] in ("walk", "run") else None
            b["metres"] = travel.metres(rows, b["a"], b["b"])
            b["travels"] = travel.way(b["metres"], b["n"]) if b["metres"] else None
    out, before, used, hip = groups(all_beats), None, {}, hip
    for g in out:
        g["found"] = []
        if g["use"] == "clip" and not hand_move(g):
            g["found"] = search(g, entries, cid, before, weapon=weapon, used=used)
            if g["found"] and g["found"][0]["blow"] and not g["found"][0]["spans"]:
                used[g["found"][0]["source"]] = g["found"][0]["blow"]["contact"]
            for c in g["found"]:
                c["hip"] = hip
                c["pieces"] = trims(g, c, contact_in(rows, g))
            before = next((c["clip"] for c in g["found"][:1]), before)
    return out


def hip_height(cid):
    """How high this hero's hips stand, in metres (the measured body), or a grown hero's."""
    path = os.path.join(HERE, "bodies", cid + ".json")
    if os.path.isfile(path):
        with open(path, encoding="utf-8") as f:
            return float(json.load(f).get("hip") or HIP)
    return HIP


def by_recipe(g, weapon):
    """Will `plan` write a recipe for this group without being asked with --pick?"""
    return g["use"] == "recipe" or (g["use"] == "clip" and not g["found"] and by_hand(g, weapon))


def gestures(rows, cid, sentence, weapon="none", entries=None):
    """What `form` prints about gestures: every beat that becomes a recipe, and which known gesture it is."""
    return ["%-7s %s" % line for g in answers(rows, cid, entries, weapon) if by_recipe(g, weapon) for line in gesture_words.tell(g, sentence)]


def hand_rows(rows, cid, weapon="none", entries=None):
    """A WARN when H rows lie on clips: the fingers come from the clip there."""
    clips = [b for g in answers(rows, cid, entries, weapon) if g["use"] not in ("idle", "battle") and not by_recipe(g, weapon) for b in g["beats"]]
    out = []
    for r in rows["H"]:
        a, b = frames(r)
        under = [c["label"] for c in clips if min(b, c["b"]) > max(a, c["a"])]
        if under:
            out.append("%s (on %s)" % (r[0], under[0] if len(under) == 1 else "%d beats" % len(under)))
    return ["WARN    H rows %s: no effect where a clip plays, its own fingers stay. An H row only shapes the hands of a recipe" % ", ".join(out)] if out else []


def say(rows, cid, weapon="none", entries=None, sentence=""):
    """The printout of `find`."""
    out = []
    idle = idle_clip(cid)
    for n, g in enumerate(answers(rows, cid, entries, weapon), 1):
        title = "BEATS " if len(g["beats"]) > 1 else "BEAT "
        out.append("%d. %s%s" % (n, title, ", ".join(b["label"] for b in g["beats"])))
        if g["use"] == "idle":
            out.append("   the idle clip: %s" % (idle or "none found; name one"))
            if g["main"]["verb"] == "home":
                out.append("   getting back across the floor is the game's work, not the clip's")
        elif g["use"] == "battle":
            out.append("   no clip: the battle hides the hero, `wire` writes it")
        elif g["use"] == "recipe":
            other = next((b["hint"] for b in g["beats"] if not b["hint"].lower().startswith("recipe")), None)
            out.append("   a recipe: the form says so" + ("; the index knows nothing about single fingers" if hand_move(g) else "")
                       + ('. The recipe makes the whole body, so the clip in "%s" is not used' % other if other else ""))
        elif not g["found"]:
            lost = unknown_clip(g, cid, entries)
            out.append("   NOTHING FITS. " + (lost + ". " if lost else "") + ("`plan` makes a small recipe for it" if by_hand(g, weapon) else "Stop and report this beat; do not take the nearest one"))
        if g["found"] and several(g, cid, entries):
            out.append("   FIX " + several(g, cid, entries))
        if by_recipe(g, weapon):
            out += ["   %-7s %s" % line for line in gesture_words.tell(g, sentence)]
        for k, c in enumerate(g["found"], 1):
            out.append("   %d) %s: %s" % (k, c["clip"] or c["id"], ", ".join(c["why"])))
            if c["pieces"] and "steps" in c["pieces"][0]:
                b = g["main"]
                out.append("        %s: %.1f m in %d frames = %.1f steps, the loop plays at speed %.2f" % (b["label"], b["metres"], b["n"], c["pieces"][0]["steps"], c["pieces"][0]["speed"]))
                c = dict(c, pieces=[])
            for p in c["pieces"]:
                note = "; the clip is %d frames too short here" % p["short"] if p["short"] > 1 else ""
                out.append("        %-18s from %.2f to %.2f, speed %.2f%s" % (p["beat"]["label"], p["from"], p["to"], p["speed"], note))
            if not c["clip"]:
                out += ["      " + x for x in bring(cid, c["source"])]
    return out


# ---- Search by words over pipeline/clip_index.json (tools/anim/find_clip.sh "hook punch") ----
SAME = {"punch": ("punch", "jab", "fist"), "sword": ("sword", "slash", "blade", "katana"), "slash": ("slash", "sword cut"), "hurt": ("hurt", "hit", "stagger"),
        "death": ("death", "die", "defeat"), "run": ("run", "sprint", "dash", "jog"), "idle": ("idle", "standby", "stand by", "waiting"),
        "cast": ("cast", "magic", "spell", "summon"), "uppercut": ("uppercut", "upper cut")}
FIELD_POINTS = (("name", 5), ("hero", 4), ("kind", 3), ("words", 2), ("skeleton", 1))    # where a word was found: the name counts most


def word_search(rows, query, hero=None, kind=None):
    """-> (rows that match, best first; True when only some words matched). A word matches at the start of a word ("hook" finds "hooks")."""
    terms = re.findall(r"[a-z0-9_]+", query.lower())
    hits = []
    for r in rows:
        if hero and r["hero"] != hero or kind and r["kind"] != kind:
            continue
        text = {f: clip_tags.name_words(r.get(f) or "") + " " + str(r.get(f) or "").lower() for f, _ in FIELD_POINTS}
        found, points = 0, 0
        for t in terms:
            best = max((p for f, p in FIELD_POINTS for w in SAME.get(t, (t,)) if re.search(r"(?<![a-z])" + re.escape(w), text[f])), default=0)
            found += bool(best)
            points += best
        if found or not terms:
            hits.append((-found, -points, not r["in_game"], r["hero"], r["name"], r))
    hits.sort(key=lambda h: h[:5])
    partial = bool(hits) and -hits[0][0] < len(terms)
    return [h[5] for h in hits if h[0] == hits[0][0]], partial


def main(argv):
    import argparse
    a = argparse.ArgumentParser(description="Search every clip of every hero and pack by words.")
    a.add_argument("query", nargs="*")
    a.add_argument("--hero")
    a.add_argument("--kind", choices=clip_tags.KINDS)
    a.add_argument("-n", type=int, default=25, help="how many to print")
    args = a.parse_args(argv)
    path = os.path.join(ROOT, "pipeline", "clip_index.json")
    if not os.path.isfile(path):
        sys.exit("no %s yet: build it with tools/anim/clip_index.sh" % path)
    with open(path, encoding="utf-8") as f:
        rows, partial = word_search(json.load(f)["clips"], " ".join(args.query), args.hero, args.kind)
    if partial:
        print("No clip has all the words; these have the most of them.")
    # the same clip carried by many heroes is one line
    same = {}
    for r in rows:
        same.setdefault((r["name"], r["length"]), []).append(r)
    for group in list(same.values())[:args.n]:
        r = group[0]
        length = "%5.2fs" % r["length"] if r["length"] is not None else "    ? "
        also = sorted({x["hero"] for x in group} - {r["hero"]})
        print("%-18s %-44s %s %-6s %-7s %s%s" % (r["hero"], r["name"], length, r["kind"], "in game" if r["in_game"] else "pack", r["file"],
                                                "  (also: %s)" % ", ".join(also) if also else ""))
    print("%d different clips, %d places%s" % (len(same), len(rows), " (first %d shown, -n for more)" % args.n if len(same) > args.n else ""))


if __name__ == "__main__":
    main(sys.argv[1:])

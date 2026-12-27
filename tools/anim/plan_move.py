"""Turn a move form plus the clips `find` chose into a join file, and print the frames for effects and sound
(tools/anim/move.sh <id> plan <form>). All frame arithmetic happens here, with the numbers in move_limits.json.

Each beat lasts N frames in the form. The blend into it takes B of them, so its piece of clip starts B frames
later and lasts N - B. That way the whole move is exactly as long as the form says.
"""
import json
import math
import os
import re

import camera_pick
import check_form
import find_clip as fc
import gesture_words
import hit_clock
import reading
import travel

J = fc.LIMITS["join"]
F = 60.0


class CannotPlan(Exception):
    pass


def arms_of(beat):
    """The recipe that holds the arms while the legs run or crouch, when the words ask for it ("both arms straight back"), or None.
    A run with "sword low" holds only the arm with the sword; its words mean nothing else while he stands."""
    words = dict(travel.LIMITS["arms_on_foot"]) if beat["verb"] in travel.ON_FOOT else {}
    if words or beat["verb"] in ("gather", "wait"):
        words.update((k, v) for k, v in travel.LIMITS["arms"].items() if k != "sway")
        return next((name for name, say in words.items() if re.search(say, beat["pose"], re.I)), None)


def leaves(e):
    """True for a clip that walks or flies away from its own spot; the form's path says where the hero goes, not the clip."""
    return bool(e) and (abs(e["travel"]) > travel.LIMITS["home_from_m"] or bool(e["air"]))


PLACES = (("right_hand", r"\b(in|to) the right hand|\bboth hands"), ("left_hand", r"\b(in|to) the left hand"), ("hip", r"\b(at|on|to) the hip\b|\bhip\b"))


def weapon_places(cid, weapon):
    """The form's WEAPON line -> {weapon: [(frame or None, place)]} for the weapons that lie in one place; one that is drawn from its
    sheath is left to the clips. "none" keeps every weapon at its own place."""
    path = os.path.join(fc.ROOT, "pipeline", cid, "weapons.json")
    if not os.path.exists(path):
        return {}
    cfg = json.load(open(path, encoding="utf-8"))
    if re.match(r"\s*none\b", weapon, re.I):
        return {w: [(None, cfg["default"])] for w in cfg["weapons"]}
    out = {}
    for text in weapon.split(";"):
        w = next((w for w in cfg["weapons"] if re.search(r"\b%s\b" % w, text, re.I)), None)
        if not w or re.search(r"\b(drawn|draws?|finger|sheathed|sheathes)\b", text, re.I):
            continue
        keys = []
        for step in text.split(">"):
            place = next((p for p, words in PLACES if p in cfg["places"] and re.search(words, step, re.I)), None)
            at = re.search(r"\((-?\+?\d+)\)", step)
            if place and (at or not keys):
                if at and not keys:
                    keys.append((None, cfg["default"]))    # before the first change it is where it always is
                keys.append((int(at.group(1)) if at else None, place))
        if keys:
            out[w] = keys
    return out


def mark_weapons(parts, table, places, beats):
    """"weapons": where each weapon is during a part. Every change after the first needs its frame in the WEAPON line."""
    first = beats[0]["a"]
    for part, row in zip(parts, table):
        if "legs" in part or not part["clip"].startswith(("imported/", "custom/")):
            continue
        now, where = first + (row[1] + row[2] / 2) * F, {}
        for w, keys in places.items():
            for f, place in keys:
                if f is None or now >= f:
                    where[w] = place
        if where:
            part["weapons"] = where


def segments(rows, cid, picks, weapon, name, entries=None):
    """The form as a list of pieces to play -> (segments, notes). picks: {group number: candidate number or "recipe"}"""
    idle, segs, notes, stops = fc.idle_clip(cid), [], [], []
    hidden, recipes = 0, 0
    found = fc.answers(rows, cid, entries, weapon)
    if set(picks) - set(range(1, len(found) + 1)):
        raise CannotPlan("--pick names beat number %s; the form has 1 to %d (see find)" % (max(picks), len(found)))
    for n, g in enumerate(found, 1):
        label, size = ", ".join(b["label"] for b in g["beats"]), g["beats"][-1]["b"] - g["beats"][0]["a"]
        use, pick = g["use"], picks.get(n)
        if use == "battle":
            hidden += size
            notes.append("%s: the battle hides the hero, `wire` writes it." % label)
            continue
        lost = fc.unknown_clip(g, cid, entries) if pick is None else None    # never another clip in place of a named one
        if lost:
            stops.append("%s: %s" % (label, lost))
            continue
        if use == "idle":
            if not idle:
                stops.append("%s: no idle clip found for this hero" % label)
                continue
            new = [{"clip": idle, "from": None, "speed": 1.0, "n": size, "kind": "idle", "label": label, "short": 0}]
        elif use == "recipe" or pick == "recipe" or (not g["found"] and fc.by_hand(g, weapon)):
            recipes += 1
            hand = name + "_hand" + (str(recipes) if recipes > 1 else "")
            lead_in = g["beats"][0]["n"] if g["beats"][0]["verb"] == "gather" and len(g["beats"]) > 1 else 0
            new = [{"clip": hand, "from": None, "speed": 1.0, "n": size, "kind": "recipe", "label": label, "short": 0, "lead_in": lead_in, "group": g,
                    "cold": 0 if lead_in or g["beats"][0]["verb"] not in ("strike", "toss") else g["beats"][0]["n"],
                    "legs": idle if all(b["feet"] == "planted" for b in g["beats"]) else None}]
        elif not g["found"]:
            stops.append("%s: NOTHING FITS. Stop and report this beat; do not take the nearest clip" % label)
            continue
        else:
            if pick and pick > len(g["found"]):
                raise CannotPlan("--pick %d=%d: find gave only %d for that beat" % (n, pick, len(g["found"])))
            usable = [k for k, c in enumerate(g["found"], 1) if c["there"]]
            c = g["found"][(pick or (usable[0] if usable else 1)) - 1]
            if not c["there"]:
                stops.append("%s: %s is not in the project, only its numbers are. Ask the main session to fetch it, or change the row" % (label, c["id"]))
                continue
            clip = c["clip"] or "imported/" + fc.brought_name(c["source"])
            if not c["clip"]:
                notes.append("%s plays %s, which this hero does not have yet. BEFORE try:\n    %s" % (label, c["id"], "\n    ".join(fc.bring(cid, c["source"]))))
            new = [{"clip": clip, "from": p["from"], "to": p["to"], "speed": p["speed"], "n": p.get("n", p["beat"]["n"]), "kind": p["beat"]["verb"],
                    "label": p["beat"]["label"], "short": max(0, p["short"]), "wrap": p.get("wrap", False), "last_stride": bool(p["beat"].get("brakes")) and p["beat"]["verb"] == "step" and not leaves(c["entry"]), "arms": arms_of(p["beat"]), "home": "steps" not in p and p["beat"]["verb"] != "step" and leaves(c["entry"])} for p in c["pieces"]]
        new[0]["hidden"] = hidden
        hidden = 0
        segs += new
    if stops:
        raise CannotPlan("\n  ".join(stops))
    if idle and segs[0]["kind"] == "recipe" and not segs[0]["cold"] and not segs[0].get("hidden"):
        # no `ready` row: a recipe starts with the hand already up, so the way there needs a moment of idle to come from
        n = J["idle_tail_min_frames"]
        segs[0]["n"] -= n
        segs[0]["lead_in"] = max(0, segs[0]["lead_in"] - n)
        segs.insert(0, {"clip": idle, "from": None, "speed": 1.0, "n": n, "kind": "idle", "label": "the idle it starts from", "short": 0})
    return segs, notes


def blend_frames(prev, seg):
    """How many frames the change from prev into seg takes."""
    n = seg["n"]
    if seg.get("hidden"):
        return seg["hidden"]
    if seg.get("last_stride"):    # out of a run into a clip that stands: the change is the stride, else he glides on two flat feet
        return max(1, n - 2)    # two frames of the clip itself: a shorter piece counts as empty
    if seg.get("wrap"):    # the loop starts again: its last picture is its first
        return J["same_clip_frames"]
    if seg["from"] is not None and prev["clip"] == seg["clip"] and prev.get("to") is not None and abs(prev["to"] - seg["from"]) < 0.002:
        return J["same_clip_frames"]
    if seg.get("landing"):
        return seg["landing"]
    if seg["kind"] == "strike":
        return min(J["strike_in_frames"], n - 1)
    if seg["kind"] == "recipe" and seg["lead_in"]:
        return seg["lead_in"]
    if seg["kind"] == "recipe" and seg.get("cold"):
        return seg.get("borrowed", 0) + max(1, round(J["cold_share"] * seg["cold"]))
    if seg["kind"] == "idle":
        return max(1, min(round(J["recipe_blend_max_s"] * F) if prev["kind"] == "recipe" else J["idle_out_frames"], n - J["idle_tail_min_frames"]))
    want = J["idle_in_frames"] if prev["kind"] == "idle" else J["attack_frames"]
    return max(1, min(want, max(n // 2, min(9, n - 2))))


def join(segs):
    """-> (parts for the join file, table [(label, first second, seconds, frames of change before it, part)], notes)"""
    parts, table, notes = [], [], []
    for a, b in zip(segs, segs[1:]):    # a gesture that starts on its strike: the arm goes back during the end of the clip before it
        if a["kind"] == "step" and b.get("legs") and "borrowed" not in b and not b.get("hidden"):    # the foot is down when the step beat ends
            b["borrowed"] = b["landing"] = max(1, min(J["step_land_frames"], a["n"] - J["step_up_frames"]))
            a["n"] -= b["landing"]
            b["n"] += b["landing"]
        elif b.get("cold") and "borrowed" not in b and a["kind"] != "recipe" and not b.get("hidden"):
            b["borrowed"] = max(0, min(J["cold_borrow"], a["n"] - J["cold_keep"]))
            a["n"] -= b["borrowed"]
            b["n"] += b["borrowed"]
    for a, b in zip(segs, segs[1:]):    # the next beat goes on in the same clip a moment before or after: play straight on, a change would freeze the body
        if a.get("to") is not None and b["from"] is not None and a["clip"] == b["clip"] and not b.get("hidden") and not b.get("wrap") and 0.002 <= abs(b["from"] - a["to"]) <= J["same_clip_gap_s"]:
            b["to"] += max(0, a["to"] - b["from"])
            b["from"] = a["to"]
    clock, carry, last = 0, 0, None    # clock and carry in frames
    for i, s in enumerate(segs):
        hidden = s.get("hidden", 0)
        n = s["n"] + hidden + carry
        b = blend_frames(last, s) if last else 0
        same = b == J["same_clip_frames"] and last is not None and last["clip"] == s["clip"]
        b += carry
        gap = 0
        if last and not same and s["short"]:    # a clip too short for its beat: stretch the change into it
            gap = min(s["short"], max(0, J["stretch_blend_frames"] - b))
            b += gap
        play = n - b - (s["short"] - gap)
        after = segs[i + 1] if i + 1 < len(segs) else {}
        if play < J["loop_piece_least"] and after.get("wrap") and not s.get("wrap") and s["n"] > 1:    # the tail of a loop is over before the change into it: change into its start
            carry, after["wrap"], after["landing"] = n, False, 1
            continue
        if play < 1:    # nothing left to show: the change into the next beat takes its time
            carry = n
            notes.append("%s: its clip has nothing to show here, so the next change covers it. Look at it, or pick another clip." % s["label"])
            continue
        carry = s["short"] - gap    # what is still missing goes into the next change
        if carry > 1:
            notes.append("%s: the clip is %d frames shorter than the row; the change after it is longer." % (s["label"], carry))
        part = {"clip": s["clip"]}
        if s["kind"] == "idle":
            part["to"] = round(play / F, 2)
        elif s["kind"] == "recipe":
            s["length"] = play / F
            if s.get("legs"):
                part["legs"] = s["legs"]
        else:
            a = s["from"] + max(0, b - hidden - gap - (n - s["n"] - hidden)) / F * s["speed"]
            part["from"], part["to"] = round(a, 3), round(a + play / F * s["speed"], 3)
            if abs(s["speed"] - 1) > 0.005:
                part["speed"] = round(s["speed"], 2 if s["speed"] >= 0.1 else 4)    # a nearly still piece: two digits would play another length
                if part["speed"] < fc.LIMITS["check"]["speed_low_fail"]:    # so the check never fails what was planned here
                    part["planned_speed"] = part["speed"]
            if s["kind"] == "step":
                part["floor"] = True
            if s.get("home"):
                part["at_home"] = True
            if s.get("arms"):
                part["arms"] = s["arms"]
            recorded = s["clip"].split("/")[1].startswith(fc.RECORDED)
        if parts:
            parts[-1]["blend"] = 0 if same and b == 1 else round(max(b / F, 0.05) if hidden else b / F, 3)
        table.append((s["label"], (clock + b) / F, play / F, b, part))
        clock += b + play
        parts.append(part)
        last = s
    return parts, table, notes


def mark_swaps(parts, table, weapon, beats):
    """"swap": true on the change where the form's WEAPON line changes, and on both sides of a draw or sheathe beat."""
    first = beats[0]["a"]
    times = [(int(f) - first) / F for f in re.findall(r"\((-?\+?\d+)\)", weapon)]
    work = {b["label"] for b in beats if b["verb"] in ("draw", "sheathe")}
    for i in range(len(parts) - 1):
        a, b = table[i][1] + table[i][2], table[i + 1][1]    # the change between part i and the next
        if work & {table[i][0], table[i + 1][0]} or any(a - J["swap_near_s"] <= t <= b + J["swap_near_s"] for t in times):
            parts[i]["swap"] = True


def mark_wave(parts, beats):
    """"hand flutters down in two small waves": the acting hand waves on the way back to the idle."""
    m = re.search(BODY["wave"]["words"], beats[-1]["pose"], re.I)
    lead = [b["lead"][0] for b in beats if b["lead"][:2] in ("R_", "L_")]
    if m and lead and len(parts) > 1 and parts[-2].get("legs"):
        parts[-2]["wave"] = {"hand": lead[-1], "times": BODY["wave"]["count"][m.group(1).lower()], "deg": BODY["wave"]["deg"]}


def move_text(parts):
    return '{"parts": [\n  %s\n]}\n' % ",\n  ".join(json.dumps(p) for p in parts)


# --- the starter recipe for one hand (the finger flick of the animate-moves skill, references/gestures.md) ---

POSES, BODY = fc.LIMITS["gestures"], fc.LIMITS["body"]
ARM = ("UpperArm", "LowerArm", "Hand")
EASE_POWER = 3    # the same as in pose_lib.gd
SHADE_FRAMES = 12    # raising the hand to the eyes


def mirrored(keys):
    """The same keys for the other side: a position flips x, a turn flips y and z."""
    return {("L_" + k[2:] if k.startswith("R_") else k):
            [[v[0]] + ([-v[1] or 0, v[2], v[3]] if k == "Hips_pos" else [v[1], -v[2] or 0, -v[3] or 0]) + v[4:] for v in line] for k, line in keys.items()}


def arm_keys(steps):
    """steps: [(second, [upper arm, lower arm, hand], ease or None)] -> keys of the right arm"""
    return {"R_" + bone: [[t] + pose[i] + ([ease] if ease else []) for t, pose, ease in steps] for i, bone in enumerate(ARM)}


# --- the body that goes with the hand ---
# A body pose is a dict: side, fwd, down (hip heights), hips_turn, hips_tilt, chest_turn, chest_tilt, shoulder, lean (degrees).

SIZES = ("side", "fwd", "down", "hips_turn", "hips_tilt", "chest_turn", "chest_tilt", "shoulder")


def strength(head, planted=True):
    """The named strength the FEEL words choose, made larger for a heavier KIND -> (name, {what: size})"""
    found = sorted((m.start(), name) for name, words in BODY["words"].items() for m in [re.search(r"\b(%s)" % words, head.get("FEEL", ""), re.I)] if m)
    name = found[0][1] if found else BODY["default"]
    scale = BODY["kind_scale"].get(head.get("KIND", ""), 1.0)
    return name, {k: min(v * scale, BODY["planted_most"][k]) if planted else v * scale for k, v in BODY[name].items()}


def asked(text):
    """What the words of a pose sentence change -> {what: factor}"""
    out = {}
    for name, ask in BODY["asks"].items():
        if name != "from" and re.search(ask["words"], text, re.I):
            out.update({k: v for k, v in ask.items() if k != "words"})
    return out


def pose_of(name, size, lean, asks):
    share = BODY["poses"][name]
    out = {k: share[k] * size[k] * asks.get(k, 1.0) for k in SIZES}
    # "none" in the lean column still leans a little with the weight
    out["lean"] = POSES["lean"].get(lean) or share["lean"]
    return out


def moved(pose, by=0.0, drift=0.0):
    """The same pose, `by` further from standing and `drift` times the small wandering of a held pose."""
    return {k: v if k == "lean" else v * (1 + by) + drift * BODY["drift"].get(k, 0) for k, v in pose.items()}


def turn(x, y, z):
    """Degrees -> turn matrix, in the order pose_lib.gd uses (z, then y, then x)."""
    (a, b), (c, d), (e, f) = [(math.cos(math.radians(v)), math.sin(math.radians(v))) for v in (x, y, z)]
    return [[c * e, -c * f, d], [a * f + b * d * e, a * e - b * d * f, -b * c], [b * f - a * d * e, b * e + a * d * f, a * c]]


def times(*all_turns):
    out = all_turns[0]
    for m in all_turns[1:]:
        out = [[sum(out[i][k] * m[k][j] for k in range(3)) for j in range(3)] for i in range(3)]
    return out


def back(m):
    return [list(r) for r in zip(*m)]


def degrees(m, near=(0, 0, 0)):
    """Turn matrix -> [x, y, z] degrees, each as close to `near` as a full circle allows."""
    v = [math.degrees(math.atan2(-m[1][2], m[2][2])), math.degrees(math.asin(max(-1, min(1, m[0][2])))), math.degrees(math.atan2(-m[0][1], m[0][0]))]
    return [round(a + 360 * round((n - a) / 360), 1) for a, n in zip(v, near)]


def bones_of(pose):
    """A body pose as recipe values. The back twists no further than a real one, and the chest turns no further than the neck can look back over."""
    most = BODY["most"]
    chest = max(-most["chest_turn"], min(most["chest_turn"], pose["chest_turn"]))
    pose = dict(pose, chest_turn=chest, hips_turn=max(chest - most["twist"], min(chest + most["twist"], pose["hips_turn"])))
    y, z = pose["chest_turn"] - pose["hips_turn"], pose["chest_tilt"]
    give = BODY["knee_give"]
    down = max(pose["down"], 0) + give["still"] + give["side"] * pose["side"] ** 2 + give["fwd"] * pose["fwd"] ** 2
    return {"Hips_pos": [round(v * BODY["recipe_hip_m"], 3) for v in (pose["side"], -down, pose["fwd"])], "Hips": [0, round(pose["hips_turn"], 1), round(pose["hips_tilt"], 1)],
            "Spine": [pose["lean"] / 2] + [round(v * 0.4, 1) for v in (y, z)], "Chest": [pose["lean"] / 2] + [round(v * 0.6, 1) for v in (y, z)],
            "R_Shoulder": [0, round(pose["chest_turn"] * 0.15, 1), round(5 - pose["shoulder"], 1)],
            **({"L_Shoulder": [0, round(pose["chest_turn"] * 0.15, 1), round(pose["shoulder_l"] - 5, 1)]} if "shoulder_l" in pose else {})}


def ease(name, u):
    return {"in": u ** EASE_POWER, "out": 1 - (1 - u) ** EASE_POWER}.get(name, u * u * (3 - 2 * u))


def at_time(line, t):
    """The value of a line of keys at a second, eased as pose_lib.gd does it."""
    if t <= line[0][0]:
        return line[0][1:4]
    for a, b in zip(line, line[1:]):
        if t <= b[0]:
            u = ease(b[4] if len(b) > 4 else "inout", (t - a[0]) / (b[0] - a[0]))
            return [p + (q - p) * u for p, q in zip(a[1:4], b[1:4])]
    return line[-1][1:4]


def chest_at(keys, t, shoulder=False):
    return times(*[turn(*at_time(keys[k], t)) for k in ("Hips", "Spine", "Chest") + (("R_Shoulder",) if shoulder else ())])


def body_keys(marks, end):
    """marks: [(second it leaves the last pose, second it is there, body pose, ease)] -> keys. The chest follows the hips a little later."""
    keys, late = {}, BODY["times"]["chest_late"] / F
    for i, (go, there, pose, how) in enumerate(marks):
        for bone, v in bones_of(pose).items():
            lag = 0 if bone in ("Hips_pos", "Hips") or i == 0 else late
            line = keys.setdefault(bone, [])
            if not line:
                line.append([0] + v)
                continue
            a, b = min(go + lag, end), min(there + lag, end)
            if a > line[-1][0] + 0.5 / F:
                line.append([round(a, 3)] + line[-1][1:4] + ["inout"])
            if b > line[-1][0] + 0.5 / F:
                line.append([round(b, 3)] + v + [how])
    for line in keys.values():
        if line[-1][0] < end:
            line.append([end] + line[-1][1:4] + ["inout"])
    return keys


def look(rows, frame, beat_text=""):
    """The F rows at a form frame -> (nod in degrees, tilt in degrees, plus = to the hero's right)"""
    H, row = BODY["head"], next((r for r in rows["F"] if int(r[0].split(">")[0]) <= frame < int(r[0].split(">")[1])), None)
    if not row:
        return 0, 0
    m = re.search(r"tilts? (\d+) degrees to (?:her|his|its|their) (left|right)", row[3], re.I)
    tilt = (int(m.group(1)) * (1 if m.group(2).lower() == "right" else -1)) if m else 0
    text = row[3] + " " + beat_text
    nod = H["chin_up"] if re.search(r"chin (tipped |lifted )?up|looks up", text, re.I) else H["chin_down"] if re.search(r"chin down|looks down", text, re.I) and row[2] != "prop" else 0
    return (H["prop_down"] if row[2] == "prop" else nod), tilt


def head_keys(keys, beats, rows, sec, end, flip=1):
    """The head keeps its look (the F rows) while the chest turns under it: a key at every key of the chest and at every change of look."""
    H, spots, slow = BODY["head"], [], BODY["times"]["arrive"] / F
    for f in sorted({b["a"] for b in beats} | {int(r[0].split(">")[0]) for r in rows["F"]}):
        if beats[0]["a"] <= f and sec(f) < end:
            nod, tilt = look(rows, f, next((b["pose"] for b in beats if b["a"] <= f < b["b"]), ""))
            if not spots:
                spots = [[0, nod, tilt * flip, 0]]
            elif [nod, tilt * flip] != spots[-1][1:3]:
                spots += [[max(sec(f), spots[-1][0])] + spots[-1][1:], [round(min(sec(f) + slow, end), 3), nod, tilt * flip, 0]]
    out = {"Neck": [], "Head": []}
    eases = {k[0]: k[4:] for k in keys["Chest"]}
    for t in sorted(set(eases) | {k[0] for k in spots}):
        nod, tilt, _ = at_time(spots, t)
        chest = chest_at(keys, t)
        x, y, z = [v * H["goes_along"] for v in degrees(chest)]
        v = degrees(times(back(chest), turn(nod + x, y, tilt + z)))
        for bone, part in (("Neck", H["neck_share"]), ("Head", 1 - H["neck_share"])):
            out[bone].append([t] + [round(a * part, 1) for a in v] + (eases.get(t, ["inout"]) if t else []))
    keys.update(out)


def steady_arm(keys, steps):
    """The arm keys, with the turn of the body taken out of the upper arm: the hand keeps the pose and aim it was made with."""
    out, near = arm_keys([s[:3] for s in steps]), [0, 0, 0]
    for line, (t, _, _, aim) in zip(out["R_UpperArm"], steps):
        lean = at_time(keys["Spine"], t)[0]
        was = times(turn(lean, aim / 2, 0), turn(lean, aim / 2, 0), turn(0, 0, 5))
        near = degrees(times(back(chest_at(keys, t, True)), was, turn(*line[1:4])), near)
        line[1:4] = near
    return out


def free_pose(name, size):
    """Between the arm at rest and the drawn answer, as far as the strength says."""
    A = BODY["free_arm"]
    return [[round(r + (v - r) * size["free_arm"], 1) for r, v in zip(a, b)] for a, b in zip(A["rest"], A[name])]


def held(marks, pose, t, until):
    """A held pose keeps wandering: a slow sway to one side and back, until it is left."""
    every, n, sign = BODY["times"]["sway_every"] / F, 0, 1
    n = max(1, round((until - t) / every))
    if until - t < 4 / F:
        return
    for i in range(n):
        a, b = t + (until - t) * i / n, t + (until - t) * (i + 1) / n
        marks.append((a, b, moved(pose, drift=sign), "inout"))
        sign = 0 if sign else 1


def cast_recipe(name, g, rows, length, head, body=None):
    """Hands meet at the chest, then are pushed apart while something grows between them."""
    b, end = g["main"], round(length, 3)
    start = g["beats"][-1]["b"] - round(length * F)
    grown = min(end, round((b["b"] - start) / F, 3))
    first, last = round(grown * 0.2, 3), POSES["cast"]["follow"]
    steps = [(0, POSES["cast"]["wait"], None), (first, POSES["cast"]["wait"], "inout"), (grown, last, "inout")] + ([(end, last, "inout")] if grown < end else [])
    def sec(f):
        return round((f - start) / F, 3)
    size, asks = strength(head, b["feet"] == "planted")[1], asked(b["pose"])
    opened = pose_of("open", size, b["lean"], asks)
    marks = [(0, 0, pose_of("in", size, "none", asks), None), (first, grown, opened, "inout")]
    held(marks, opened, grown, end)
    keys = body_keys(marks, end)
    keys.update(mirrored({"R_Shoulder": keys["R_Shoulder"]}))
    head_keys(keys, g["beats"], rows, sec, end)
    if body:    # the hands meet on arms of any length
        touch = gesture_chain.touch(POSES["cast"], "wait", "R")
        steps = [(t, gesture_fit.pose(body, touch, keys, t, p) if p is POSES["cast"]["wait"] else p, how) for t, p, how in steps]
    right = arm_keys(steps)
    if not b["lead"].startswith("L_"):
        keys.update(right)
    if not b["lead"].startswith("R_"):
        keys.update(mirrored(right))
    for col, side in ((1, "R"), (2, "L")):
        works = side + "_UpperArm" in keys
        keys[side + "_hand_shape"] = shapes(rows["H"], col, start, 0, 0, end, b, POSES["cast"]["hands"] if works else ("relaxed", "relaxed"))
    return {"name": name, "gesture": "cast", "length": end, "loop": False, "hold_end": True, "interp": "eased", "side": "left" if b["lead"].startswith("L_") else "right",
            "base": "stance_relaxed", "keys": keys}


def lean_recipe(name, g, rows, length, head):
    """Only the body acts: it leans while both arms hang (a blast, a gust, a fright), and the held pose keeps wandering."""
    b, end = g["main"], round(length, 3)
    start = g["beats"][-1]["b"] - round(length * F)

    def sec(f):
        return round((f - start) / F, 3)
    size, there = strength(head, b["feet"] == "planted")[1], round(min(BODY["times"]["arrive"] / F, end / 2), 3)
    pose = pose_of("hold", size, b["lean"], asked(b["pose"]))
    marks = [(0, 0, pose_of("hold", size, "none", {}), None), (0, there, pose, "out")]
    held(marks, pose, there, end)
    keys = body_keys(marks, end)
    keys.update(mirrored({"R_Shoulder": keys["R_Shoulder"]}))
    head_keys(keys, g["beats"], rows, sec, end)
    arms = arm_keys([(0, free_pose("hold", size), None), (end, free_pose("hold", size), "inout")])
    keys.update(arms)
    keys.update(mirrored(arms))
    for col, side in ((1, "R"), (2, "L")):
        keys[side + "_hand_shape"] = shapes(rows["H"], col, start, 0, 0, end, b, ("relaxed", "relaxed"))
    return {"name": name, "gesture": "lean", "length": end, "loop": False, "hold_end": True, "interp": "eased", "side": "right", "base": "stance_relaxed", "keys": keys}


def hand_recipe(name, g, rows, sentence, length, after_cast=False, head=None, body=None):
    """-> the recipe dict, or None when no gesture is known for it. after_cast: the other hand still holds what both hands made.
    head: the first lines of the form; FEEL and KIND choose how far the body goes. body: the measured hero (gesture_fit.load), or None."""
    head = head or {}
    acts = [gesture_words.acts(b, sentence) for b in g["beats"]]
    if any(level == "FAIL" for level, _ in gesture_words.tell(g, sentence)):
        return None
    if g["main"]["verb"] == "hold" and len(g["beats"]) == 1 and g["main"]["lean"] in ("back", "forward") and set(acts[0].values()) == {"rest"}:
        return lean_recipe(name, g, rows, length, head)
    if gesture_chain.needed(g, acts):
        return gesture_chain.recipe(name, g, acts, rows, length, after_cast, head, body)
    if g["main"]["verb"] == "cast":
        return cast_recipe(name, g, rows, length, head, body)
    beats = g["beats"][1:] if g["beats"][0]["verb"] == "gather" and len(g["beats"]) > 1 else g["beats"]
    hits = [b for b in beats if b["verb"] in ("strike", "toss")]
    if len(hits) != 1 or hits[0] is beats[0]:
        return None
    hit, start, end = hits[0], beats[0]["a"], round(length, 3)
    kind = acts[g["beats"].index(hit)][gesture_words.leads(hit) or "R"]
    if not gesture_words.KNOWN.get(kind):
        return None

    def sec(f):
        return round((f - start) / F, 3)
    t1, t2 = max(sec(hit["a"]), round(sec(hit["b"]) - BODY["times"]["blow_most"] / F, 3)), sec(hit["b"])
    after = [b for b in beats if b["verb"] == "follow" and b["a"] >= hit["b"] and sec(b["b"]) < end]
    t3 = sec(after[0]["b"]) if after else round((t2 + end) / 2, 3)
    p = POSES[kind]
    aim = BODY["arm_turn"]
    steps = [(0, p["wait"], None, aim["wait"]), (t1, p["wait"], "inout", aim["wait"]), (t2, p["hit"], "in", aim["hit"]), (t3, p["follow"], "out", aim["hit"])]
    shade = next((b for b in beats if b["verb"] == "gesture" and "shade" in gesture_words.acts(b).values() and sec(b["a"]) >= t3), None)
    if shade:
        up = round(sec(shade["a"]) + SHADE_FRAMES / F, 3)
        steps += [(sec(shade["a"]), p["follow"], "inout", aim["hit"])] * (sec(shade["a"]) > t3) + [(up, POSES["shade"]["follow"], "inout", aim["hit"])]
    steps += [(end, steps[-1][1], "inout", aim["hit"])] * (steps[-1][0] < end)

    T, size = BODY["times"], strength(head, all(b["feet"] == "planted" for b in beats))[1]
    early = asked(" ".join(b["pose"] for b in fc.beats(rows) if b["a"] < hit["a"]))
    late = asked(" ".join(b["pose"] for b in beats if b["a"] >= hit["a"] and b["verb"] in ("strike", "toss", "follow")))
    go, top = round(max(t1 - T["hips_early"] / F, 0), 3), round(t2 + T["over_frames"] / F, 3)
    wind, through, over = pose_of("wind", size, beats[0]["lean"], early), pose_of("through", size, hit["lean"], late), T["over"] * late.get("over", 1)
    marks = [(0, 0, wind, None), (0, go, moved(wind, T["wait_more"]), "inout"), (go, t2, through, "inout"), (t2, top, moved(through, over), "out")]
    clock = top
    if "over" in late:    # a bounce: back past the place where it will rest
        clock = round(top + T["arrive"] / F / 2, 3)
        marks.append((top, clock, moved(pose_of("hold", size, hit["lean"], {}), -over), "inout"))
    for b in [b for b in beats if b["a"] >= hit["b"]]:
        pose, a, z = pose_of("back" if b is shade else "hold", size, b["lean"], asked(b["pose"])), max(sec(b["a"]), clock), min(sec(b["b"]), end)
        there = min(z, a + T["arrive"] / F)
        if z - a > 1 / F:
            marks.append((a, there, pose, "inout"))
            held(marks, pose, there, z)
            clock = z
    left = hit["lead"].startswith("L_")
    keys = body_keys(marks, end)
    head_keys(keys, beats, rows, sec, end, -1 if left else 1)
    keys.update(steady_arm(keys, steps))
    lag, rest = T["arm_late"] / F, free_pose("hold", size)
    if after_cast:    # it lets go after the strike and sinks to her side
        both = POSES["cast"]["follow"]
        other = [(0, both, None), (t2, both, "inout"), (max(t3, round(t2 + 0.35, 3)), rest, "inout")]
    else:
        other = [(0, free_pose("wind", size), None), (round(go + lag, 3), free_pose("wind", size), "inout"), (round(top + lag, 3), free_pose("through", size), "inout"),
                 (round(max(t3, top) + 2 * lag + T["arrive"] / F, 3), rest, "inout")]
    keys.update({"L_" + k[2:]: v for k, v in mirrored(arm_keys([x for x in other if x[0] < end] + [(end, rest, "inout")])).items()})
    if left:
        swap = mirrored({k: v for k, v in keys.items() if not k.startswith("L_")})
        swap.update({"R_" + k[2:]: v for k, v in mirrored({"R_" + k[2:]: v for k, v in keys.items() if k.startswith("L_")}).items()})
        keys = swap
    for col, side in ((1, "R"), (2, "L")):
        works = (side == "L") == left
        keys[side + "_hand_shape"] = shapes(rows["H"], col, start, t1, t2, end, hit, p["hands"] if works else ("relaxed", "relaxed"))
    return {"name": name, "gesture": kind, "length": end, "loop": False, "hold_end": True, "interp": "eased", "side": "left" if left else "right", "base": "stance_relaxed", "keys": keys}


def shapes(h_rows, col, start, t1, t2, end, hit, default):
    """The H rows as keys: a shape is held until the next row starts, then reached in 4 frames (in the strike: at its end)."""
    spans = [(int(r[0].split(">")[0]), r[col]) for r in h_rows]
    if not spans:
        a, b = default
        return [[0, a], [end, a]] if a == b else [[0, a], [t1, a], [t2, b, "in"], [end, b]]
    now = next((s for f, s in reversed(spans) if f <= start), spans[0][1])
    keys = [[0, now]]
    for f, s in spans:
        t = round((f - start) / F, 3)
        if t <= 0 or t >= end or s == now:
            continue
        there, ease = (t2, "in") if hit["a"] <= f < hit["b"] else (round(min(t + 4 / F, end), 3), "inout")
        if t > keys[-1][0]:
            keys.append([t, now])
        if there > keys[-1][0]:
            keys.append([there, s, ease])
        now = s
    if keys[-1][0] < end:
        keys.append([end, now])
    return keys


def recipe_text(r):
    head = {k: v for k, v in r.items() if k != "keys"}
    lines = ",\n".join('  "%s": %s' % (k, json.dumps(v)) for k, v in r["keys"].items())
    return json.dumps(head)[:-1] + ',\n "keys": {\n' + lines + "\n }}\n"


# --- frames for effects, sound and camera ---

LEVEL = hit_clock.LEVEL
LIMB_BONES = {"R_hand": "RightHand", "L_hand": "LeftHand", "R_foot": "RightFoot", "L_foot": "LeftFoot"}
OLD_WORDS = (("glitter", "embers"), ("projectile", "bolt_small"), ("charge_gather", "charge_gather"), ("slash_arc", "slash_arc"), ("blunt_hit", "hit_blunt"))


def preset(text, thrown):
    """-> (shelf name of a V row or None, is it on disk)"""
    low = text.lower()
    if low.startswith("missing:"):    # the form says there is no such effect yet
        return None, False
    folder = os.path.join(fc.ROOT, "content/presentation/fx_presets")
    names = sorted(f[:-5] for f in os.listdir(folder) if f.endswith(".tres")) if os.path.isdir(folder) else []
    for name in names:
        if re.search(r"\b%s\b" % re.escape(name), low):
            return name, True
    marked = re.match(r"(\w+).*\(missing\)", low)    # a shelf name whose file is not made yet
    if marked:
        return marked[1], False
    for word, name in OLD_WORDS:
        if word in low:
            name = "hit_burst" if name == "hit_blunt" and thrown else name
            return name, name in names
    return None, False


def place(text):
    """Where a V row puts its effect, when that is not the effect's own place: `on hand`, and `at 1.2,0,-0.5` metres from
    there (to the side, up, on along the hit). The words are FxPreset.PLACES; the content check names a wrong one.
    `on R_foot` (L_foot, R_hand, L_hand) puts it on that limb: a blade trail then follows the foot instead of the weapon.
    -> the entry's extra fields"""
    out = {}
    on = re.search(r"\bon (\w+)", text)
    if on and on[1] in LIMB_BONES:
        out["bone"] = LIMB_BONES[on[1]]
        if not re.match(r"\s*blade_trail\b", text):
            out["on"] = "hand"    # the game's word for "on a bone of the hero"
    elif on:
        out["on"] = on[1]
    at = re.search(r"\bat (-?[\d.]+), ?(-?[\d.]+), ?(-?[\d.]+)", text)
    if at:
        out["offset"] = tuple(float(x) for x in at.groups())
    return out


def place_lines(entry):
    """The same as lines of the schedule file."""
    return ('\non = &"%s"' % entry["on"] if "on" in entry else "") + ('\nbone = &"%s"' % entry["bone"] if "bone" in entry else "") + ("\noffset = Vector3(%g, %g, %g)" % entry["offset"] if "offset" in entry else "")


def cues(head, rows):
    """-> [(form frame, what, detail)], [rows only game code can do], contact_frame"""
    C = fc.LIMITS["cues"]
    kind, beats = head["KIND"], fc.beats(rows)
    first = beats[0]["a"]
    out, code = [], []
    hits = [c for c in rows["C"] if c[3] in ("hit", "give")]
    limbs = ("R_hand", "L_hand", "both_hands", "R_foot", "L_foot", "blade", "body", "head", "R_finger", "L_finger")
    thrown = all(c[1] not in limbs for c in hits)
    clock = hit_clock.Clock(rows, limbs)
    for b in beats:
        if b["verb"] in ("strike", "toss") and b["lead"] not in ("body", "head", "none") and not b["lead"].endswith("finger"):
            c = next((int(c[0]) for c in rows["C"] if b["a"] <= int(c[0]) <= b["b"]), b["b"])
            out.append((max(first, c - C["whoosh_lead"][kind]), "whoosh", "the swing sound of %s starts" % b["label"]))
            if not thrown:
                out.append((max(first, b["a"] - C["trail_before_fast"]), "trail_on", b["lead"]))
                out.append((min(max(b["b"], c) + C["trail_after"], c + C["trail_after_max"]), "trail_off", b["lead"]))
        if b["verb"] == "home":
            out.append((b["a"], "return", "scope 2"))
        if b["verb"] == "vanish":
            code.append("A %s: hide the hero" % b["label"])
    for c in rows["C"]:
        f = int(c[0])
        if c[3] == "release":
            out.append((f, "release", "%s leaves %s. Sound: %s" % (c[2], c[1], c[8])))
        elif c[3] == "miss":
            code.append("C %s: a miss" % c[0])
        else:
            tier = LEVEL.get(c[5])
            each = ", flash" if f in check_form.flurry(head, rows)[0] else ", flash, hitstop, shake"      # a flurry hit does not freeze
            out.append((f, "number, sfx" + (each if c[3] == "hit" else ""), ('tier = &"%s". ' % tier if tier else "") + "Sound: " + c[8]))
    for v in rows["V"]:
        f = int(v[0].split(">")[0])
        name, there = preset(v[1], thrown)
        at = "contact" if name == "bolt_small" or name == "glint" and thrown else clock.contact(f)
        if there:
            out.append((f, "effect " + name, 'in the schedule file: at = "%s", weight = &"light"  (%s)' % (at, v[1])))
        else:
            out.append((f, "effect missing", "%s  (%s)" % (name or "no shelf name for this row", v[1])))
    shot = camera_pick.pick(kind, thrown, rows)
    if shot["name"]:
        out.append((2 * shot["frame"], "camera_move", 'name = &"%s", path = %s' % (shot["name"], json.dumps(shot["times"]))))
    for s in shot["shots"]:
        out.append((2 * s["frame"], "camera_move", 'name = &"%s", path = %s' % (s["name"], json.dumps(s["times"]))))
    for i, m in enumerate(rows["M"]):
        if m[2] == "return":
            out.append((int(m[0].split(">")[0]), "camera_shot", 'name = &"idle", scope 3'))
        elif shot["rows"].get(i, "") is not None:
            code.append("M %s: %s" % (m[0], shot["rows"].get(i, "%s %s" % (m[1], m[2]))))
    for lane, what in (("F", "face"), ("P", "prop"), ("W", "surroundings"), ("T", "time"), ("D", "cloth and hair")):
        if rows[lane]:
            code.append("%s rows (%s): %s" % (lane, what, "; ".join(r[0] for r in rows[lane])))
    return sorted(out, key=lambda x: x[0]), code, int(-first / 2)


def recipes_of(segs, rows, head, body):
    """[(piece of the move, its recipe or None)]"""
    parts, out = [s for s in segs if s.get("length")], []
    for i, s in enumerate(parts):
        main = parts[i - 1]["group"]["main"] if i else None
        out.append((s, hand_recipe(s["clip"], s["group"], rows, head["SENTENCE"], s["length"], bool(main) and main["verb"] == "cast" and main["lead"] == "both_hands", head, body)))
    return out


def face_lines(body, recipes):
    """A WARN for every recipe whose hand or arm hides the face for too long, before any picture is made"""
    out, most = [], fc.LIMITS["look"]["face_s"]
    for s, r in recipes:
        if not body or not r:
            continue
        seconds, t, side, view = gesture_fit.hidden(body, r)
        if seconds > most:
            beats = s["group"]["beats"]
            f = beats[-1]["b"] - round(s["length"] * F) + t * F
            b = next((b for b in beats if b["a"] <= f < b["b"]), beats[-1])
            out.append("WARN  beat %s: the %s arm of \"%s\" hides the face for %.2f s, seen from the %s (at most %.2f s).  Fix: another height or side for the hand in that row, or another gesture."
                       % (b["label"], side.lower(), r["gesture"], seconds, view, most))
    return out


def arm_lines(body, recipes, head):
    """What the hands do in the recipes, in numbers, then a WARN for a hand that travels too much for the hero's temper (calm.py)"""
    motions = [gesture_fit.motion(body, r) for _, r in recipes if body and r]
    if not motions or head.get("KIND") not in reading.R["after_hit"]:
        return []
    said, warns = calm.recipe_lines(head, motions)
    return [said] + warns


def look_ahead(cid, name, head, rows, picks, entries=None):
    """The WARN lines of `form`: the gestures are worked out, nothing is written."""
    try:
        segs = segments(rows, cid, picks, head["WEAPON"], name, entries)[0]
    except CannotPlan:    # `plan` says why
        return []
    join(segs)
    body = gesture_fit.load(cid)
    recipes = recipes_of(segs, rows, head, body)
    return face_lines(body, recipes) + arm_lines(body, recipes, head)[1:] if body else []


def keep_old(folder, name, text):
    """A copy of an old file that never overwrites another one: name, name.2, name.3 ... The newest one is used again when
    it holds the same text. -> its path"""
    path, newest, n = os.path.join(folder, name), None, 1
    while os.path.exists(path):
        newest, n = path, n + 1
        path = os.path.join(folder, "%s.%d" % (name, n))
    if newest:
        with open(newest, encoding="utf-8") as f:
            if f.read() == text:
                return newest
    os.makedirs(folder, exist_ok=True)
    write(path, text)
    return path


def refresh(cid, path, text, dry=False):
    """Writes the new plan over the file that is there; a different old one is copied to work/before_plan/ first. -> the line to print
    dry: writes nothing."""
    if not os.path.exists(path):
        if dry:
            return "DRY RUN, would write " + path
        write(path, text)
        return "WROTE  " + path
    with open(path, encoding="utf-8") as f:
        old = f.read()
    if old == text:
        return "SAME   %s: the file that is there already fits this plan. Nothing to do." % path
    if dry:
        return "DRY RUN, would replace " + path
    folder = os.path.join(fc.ROOT, "pipeline", cid, "work", "before_plan")
    backup = keep_old(folder, os.path.basename(path), old)
    write(path, text)
    return "REPLACED %s: it follows the form again. The old one (with anything changed in it by hand) is %s. Nothing to do." % (path, backup)


def plan(cid, name, head, rows, picks, entries=None, dry=False):
    """Writes the files. -> (exit code, printed lines)"""
    try:
        segs, notes = segments(rows, cid, picks, head["WEAPON"], name, entries)
    except CannotPlan as e:
        return 1, ["STOP  plan %s: Nothing was written: %s. Next: stop and report this line." % (name, str(e).rstrip("."))]
    parts, table, more = join(segs)
    notes += more
    mark_swaps(parts, table, head["WEAPON"], fc.beats(rows))
    mark_wave(parts, fc.beats(rows))
    mark_weapons(parts, table, weapon_places(cid, head["WEAPON"]), fc.beats(rows))
    folder = os.path.join(fc.ROOT, "pipeline", cid, "recipes")
    out = []
    body = gesture_fit.load(cid)
    if not body:
        notes.append("%s is not measured, so hands may miss what they touch.  Fix: tools/anim/move.sh %s reindex" % (cid, cid))
    recipes, seen = recipes_of(segs, rows, head, body), []
    missing = [(s, os.path.join(folder, s["clip"] + ".json")) for s, r in recipes if not r and not os.path.exists(os.path.join(folder, s["clip"] + ".json"))]
    if missing:
        return 1, ["STOP  plan %s: Nothing was written, a gesture is missing (MISSING lines below). Next: stop and report them; do not write the poses yourself." % name] + ["MISSING %s: gesture missing for %s. The recipe would last %.3f s." % (p, s["label"], s["length"]) for s, p in missing]
    if not dry:
        os.makedirs(folder, exist_ok=True)
    for s, r in recipes:
        path = os.path.join(folder, s["clip"] + ".json")
        if r:
            out.append(refresh(cid, path, recipe_text(r), dry) + "  (poses from the gesture library)")
            seen += face_lines(body, [(s, r)])
        else:
            out.append("KEPT   %s: no gesture is known for %s, so the file that is there stays. It must last %.3f s. Nothing to do." % (path, s["label"], s["length"]))
    path, text = os.path.join(folder, name + ".move.json"), move_text(parts)
    out += [refresh(cid, path, text, dry), text.rstrip()]
    out.append("Beats (where each A row lands in the finished clip, in seconds; nothing to do):")
    out += ["  %5.2f to %5.2f  %s   %s%s" % (a, a + d, label, p["clip"], "   after a change of %d frames" % b if b > 1 else "") for label, a, d, b, p in table]
    out.append("  length %.2f s" % (table[-1][1] + table[-1][2]))
    out += arm_lines(body, recipes, head)
    out += seen + ["NOTE  " + n for n in notes]
    todo, code, contact = cues(head, rows)
    todo += [(f, "gesture", "the hit of " + text) for s, _ in recipes for f, text in gesture_chain.peaks(s["group"], [gesture_words.acts(b, head["SENTENCE"]) for b in s["group"]["beats"]])]
    todo.sort(key=lambda x: x[0])
    out.append("Effects, sound and camera. contact_frame = %d. The first number is the form's frame (60 a second); the second is the timeline's, ALREADY HALVED (30 a second): use that one." % contact)
    out += ["  form %4d  timeline %4d  %s: %s" % (f, int(f / 2), what, detail) for f, what, detail in todo]
    if code:
        out.append("Not in this clip. `wire` writes what the battle can do and lists the rest as NOT IN THE GAME YET; only those go in the report:")
        out += ["  " + c for c in code]
    out.append("Next: tools/anim/move.sh %s try %s --moment %s" % (cid, name, {"followup": "light"}.get(head["KIND"], head["KIND"])))
    return 0, out


import calm  # noqa: E402  (at the end: they use the pose tools above)
import gesture_chain  # noqa: E402
import gesture_fit  # noqa: E402


def write(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True)    # a hero without an earlier move has no recipes folder
    with open(path, "w", encoding="utf-8") as f:
        f.write(text)

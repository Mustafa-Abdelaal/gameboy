"""Turn a move form plus the clips `find` chose into a join file, and print the frames for effects and sound
(tools/anim/move.sh <id> plan <form>). All frame arithmetic happens here, with the numbers in move_limits.json.

Each beat lasts N frames in the form. The blend into it takes B of them, so its piece of clip starts B frames
later and lasts N - B. That way the whole move is exactly as long as the form says.
"""
import json
import os
import re

import find_clip as fc

J = fc.LIMITS["join"]
F = 60.0


class CannotPlan(Exception):
    pass


def segments(rows, cid, picks, weapon, name, entries=None):
    """The form as a list of pieces to play -> (segments, notes). picks: {group number: candidate number or "recipe"}"""
    idle, segs, notes, stops = fc.idle_clip(cid), [], [], []
    hidden, recipes = 0, 0
    found = fc.answers(rows, cid, entries)
    if set(picks) - set(range(1, len(found) + 1)):
        raise CannotPlan("--pick names beat number %s; the form has 1 to %d (see find)" % (max(picks), len(found)))
    for n, g in enumerate(found, 1):
        label, size = ", ".join(b["label"] for b in g["beats"]), g["beats"][-1]["b"] - g["beats"][0]["a"]
        use, pick = g["use"], picks.get(n)
        if use == "battle":
            hidden += size
            notes.append("%s: hiding the hero is battle work. Write it in the report." % label)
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
            new = [{"clip": clip, "from": p["from"], "to": p["to"], "speed": p["speed"], "n": p["beat"]["n"], "kind": p["beat"]["verb"],
                    "label": p["beat"]["label"], "short": max(0, p["short"])} for p in c["pieces"]]
        new[0]["hidden"] = hidden
        hidden = 0
        segs += new
    if stops:
        raise CannotPlan("\n  ".join(stops))
    return segs, notes


def blend_frames(prev, seg):
    """How many frames the change from prev into seg takes."""
    n = seg["n"]
    if seg.get("hidden"):
        return seg["hidden"]
    if seg["from"] is not None and prev["clip"] == seg["clip"] and prev.get("to") is not None and abs(prev["to"] - seg["from"]) < 0.002:
        return J["same_clip_frames"]
    if seg["kind"] == "strike":
        return min(J["strike_in_frames"], n - 1)
    if seg["kind"] == "recipe" and seg["lead_in"]:
        return seg["lead_in"]
    if seg["kind"] == "idle":
        return max(1, min(round(J["recipe_blend_max_s"] * F) if prev["kind"] == "recipe" else J["idle_out_frames"], n - J["idle_tail_min_frames"]))
    want = J["idle_in_frames"] if prev["kind"] == "idle" else J["attack_frames"]
    return max(1, min(want, max(n // 2, min(9, n - 2))))


def join(segs):
    """-> (parts for the join file, table [(label, first second, seconds, frames of change before it, part)], notes)"""
    parts, table, notes = [], [], []
    clock, carry, last = 0, 0, None    # clock and carry in frames
    for s in segs:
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
                part["speed"] = round(s["speed"], 2)
            recorded = s["clip"].split("/")[1].startswith(fc.RECORDED)
            if not J["speed_low"] - 0.01 <= s["speed"] <= J["speed_high"] + 0.01 and s["kind"] not in fc.SLOW and not (s["kind"] == "strike" and recorded):
                notes.append("%s: speed %.2f, outside %.2f to %.2f. Pick a longer or shorter piece if it looks odd." % (s["label"], s["speed"], J["speed_low"], J["speed_high"]))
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


def move_text(parts):
    return '{"parts": [\n  %s\n]}\n' % ",\n  ".join(json.dumps(p) for p in parts)


# --- the starter recipe for one hand (the finger flick of the animate-moves skill, references/gestures.md) ---

POSES = fc.LIMITS["gestures"]
GESTURES = (("palm", r"\bopen palm|\bpalm (push|thrust|out)|\bstop\b"), ("snap", r"\bsnaps? (her |his |the )?(two )?fingers\b(?! open)"),
            ("boop", r"\bboops?\b|\bpokes?\b|\bnudges?\b|\btaps?\b|\bgentle push"), ("point", r"\bpoints?\b"), ("flick", r"\bflicks?\b|fingers? (snap|spring)s? open"))
SHADE = r"\bshad(e|es|ing)\b.*\beyes?\b"
ARM = ("UpperArm", "LowerArm", "Hand")
SHADE_FRAMES = 12    # raising the hand to the eyes


def gesture(g, sentence):
    if g["main"]["verb"] == "cast":
        return "cast"
    for words in (" ".join(b["pose"] for b in g["beats"]), sentence):
        for name, pattern in GESTURES:
            if re.search(pattern, words, re.I):
                return name
    return "flick" if fc.hand_move(g) else None


def mirrored(keys):
    """The same keys for the other side: a position flips x, a turn flips y and z."""
    return {("L_" + k[2:] if k.startswith("R_") else k):
            [[v[0]] + ([-v[1] or 0, v[2], v[3]] if k == "Hips_pos" else [v[1], -v[2] or 0, -v[3] or 0]) + v[4:] for v in line] for k, line in keys.items()}


def arm_keys(steps):
    """steps: [(second, [upper arm, lower arm, hand], ease or None)] -> keys of the right arm"""
    return {"R_" + bone: [[t] + pose[i] + ([ease] if ease else []) for t, pose, ease in steps] for i, bone in enumerate(ARM)}


def lean_into(keys, beats, sec, end):
    """The form's lean column as Spine and Chest x, half each. "none" keeps the gesture's own small turns."""
    marks = []
    for b in beats:
        if b["verb"] in ("strike", "toss"):
            t, ease = sec(b["b"]), "in"
        else:
            t, ease = sec(min(b["b"], b["a"] + POSES["lean_frames"])), "inout"
        marks.append((max(0, sec(b["a"])), min(t, end), ease, POSES["lean"].get(b["lean"])))
    if not any(m[3] for m in marks):
        return
    for bone in ("Spine", "Chest"):
        old, line = keys[bone], []
        for t0, t1, ease, lean in marks:
            near = next((k for k in reversed(old) if k[0] <= t1), old[0])
            x = lean / 2 if lean else near[1]
            if not line:
                line.append([0, x] + near[2:4])
                continue
            if t0 > line[-1][0]:
                line.append([t0] + line[-1][1:4] + ["inout"])
            if t1 > line[-1][0]:
                line.append([t1, x] + near[2:4] + [ease])
        if line[-1][0] < end:
            line.append([end] + line[-1][1:4] + ["inout"])
        keys[bone] = line


def cast_recipe(name, g, rows, length):
    """Hands meet at the chest, then are pushed apart while something grows between them."""
    b, end = g["main"], round(length, 3)
    start = g["beats"][-1]["b"] - round(length * F)
    grown = min(end, round((b["b"] - start) / F, 3))
    first, last = round(grown * 0.2, 3), POSES["cast"]["follow"]
    steps = [(0, POSES["cast"]["wait"], None), (first, POSES["cast"]["wait"], "inout"), (grown, last, "inout")] + ([(end, last, "inout")] if grown < end else [])
    keys = {"Spine": [[0, -1, 0, 0], [grown, -3, 0, 0, "inout"]], "Chest": [[0, -1, 0, 0], [grown, -3, 0, 0, "inout"]], "Head": [[0, 10, 0, 0], [grown, 2, 0, 4, "inout"]]}
    lean_into(keys, g["beats"], lambda f: round((f - start) / F, 3), end)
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


def hand_recipe(name, g, rows, sentence, length, after_cast=False):
    """-> the recipe dict, or None when no gesture is known for it. after_cast: the other hand still holds what both hands made."""
    kind = gesture(g, sentence)
    if kind == "cast":
        return cast_recipe(name, g, rows, length)
    beats = g["beats"][1:] if g["beats"][0]["verb"] == "gather" and len(g["beats"]) > 1 else g["beats"]
    hits = [b for b in beats if b["verb"] in ("strike", "toss")]
    if not kind or len(hits) != 1 or hits[0] is beats[0]:
        return None
    hit, start, end = hits[0], beats[0]["a"], round(length, 3)

    def sec(f):
        return round((f - start) / F, 3)
    t1, t2 = sec(hit["a"]), sec(hit["b"])
    after = [b for b in beats if b["verb"] == "follow" and b["a"] >= hit["b"] and sec(b["b"]) < end]
    t3 = sec(after[0]["b"]) if after else round((t2 + end) / 2, 3)
    p = POSES[kind]
    steps = [(0, p["wait"], None), (t1, p["wait"], "inout"), (t2, p["hit"], "in"), (t3, p["follow"], "out")]
    shade = next((b for b in beats if b["verb"] == "gesture" and re.search(SHADE, b["pose"], re.I) and sec(b["a"]) >= t3), None)
    if shade:
        up = round(sec(shade["a"]) + SHADE_FRAMES / F, 3)
        steps += [(sec(shade["a"]), p["follow"], "inout")] * (sec(shade["a"]) > t3) + [(up, POSES["shade"]["follow"], "inout")]
    steps += [(end, steps[-1][1], "inout")] * (steps[-1][0] < end)
    keys = {
        "Hips_pos": [[0, -0.03, -0.02, -0.01], [t1, -0.03, -0.021, -0.01, "inout"], [t2, -0.03, -0.02, 0, "in"], [end, -0.03, -0.02, 0, "inout"]],
        "Spine": [[0, -3, -4, 0], [t1, -3.5, -4, 0, "inout"], [t2, 0, 1, 0, "in"], [end, 1, 1, 0, "inout"]],
        "Chest": [[0, -3, -4, 0], [t1, -3.5, -4, 0, "inout"], [t2, 0, 2, 0, "in"], [end, 1, 2, 0, "inout"]],
        "Head": [[0, 2, 4, 12], [t1, 2, 4, 13, "inout"], [t2, 0, -2, 12, "in"], [end, 1, -2, 11, "inout"]],
    }
    lean_into(keys, beats, sec, end)
    keys.update(arm_keys(steps))
    if after_cast:    # it lets go after the strike and sinks to her side
        both, rest = POSES["cast"]["follow"], [[-4, 0, 54], [-16, 0, 0], [0, 0, 0]]
        keys.update({"L_" + k[2:]: v for k, v in mirrored(arm_keys([(0, both, None), (t2, both, "inout"), (max(t3, round(t2 + 0.35, 3)), rest, "inout")])).items()})
    left = hit["lead"].startswith("L_")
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

CAMERA = {("basic", True): "basic_strike", ("light", True): "light_strike", ("followup", True): "light_strike", ("heavy", True): "heavy_strike",
          ("basic", False): "light_shot", ("light", False): "light_shot", ("followup", False): "light_shot", ("heavy", False): "heavy_shot"}
LEVEL = {"L1": "light", "L2": "heavy", "L3": "ultimate", "L4": "ultimate"}
WEIGHT = {"L1": "light", "L2": "heavy", "L3": "finisher", "L4": "finisher"}
OLD_WORDS = (("glitter", "embers"), ("projectile", "bolt_small"), ("charge_gather", "charge_gather"), ("slash_arc", "slash_arc"), ("blunt_hit", "hit_blunt"))


def preset(text, thrown):
    """-> (shelf name of a V row or None, is it on disk)"""
    low = text.lower()
    folder = os.path.join(fc.ROOT, "content/presentation/fx_presets")
    names = sorted(f[:-5] for f in os.listdir(folder) if f.endswith(".tres")) if os.path.isdir(folder) else []
    for name in names:
        if re.search(r"\b%s\b" % re.escape(name), low):
            return name, True
    for word, name in OLD_WORDS:
        if word in low:
            name = "hit_burst" if name == "hit_blunt" and thrown else name
            return name, name in names
    return None, False


def cues(head, rows):
    """-> [(form frame, what, detail)], [rows only game code can do], contact_frame"""
    C = fc.LIMITS["cues"]
    kind, beats = head["KIND"], fc.beats(rows)
    first = beats[0]["a"]
    out, code = [], []
    hits = [c for c in rows["C"] if c[3] in ("hit", "give")]
    limbs = ("R_hand", "L_hand", "both_hands", "R_foot", "L_foot", "blade", "body", "head", "R_finger", "L_finger")
    thrown = all(c[1] not in limbs for c in hits)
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
            out.append((f, "number, sfx" + (", flash, hitstop, shake" if c[3] == "hit" else ""), ('tier = &"%s". ' % tier if tier else "") + "Sound: " + c[8]))
    level = next((c[5] for c in hits if int(c[0]) == 0), "L1")
    for v in rows["V"]:
        f = int(v[0].split(">")[0])
        name, there = preset(v[1], thrown)
        at = "contact" if f == 0 or name in ("bolt_small", "glint") else "contact%+d" % f
        if there:
            out.append((f, "effect " + name, 'in the schedule file: at = "%s", weight = &"%s"  (%s)' % (at, WEIGHT.get(level, "light"), v[1])))
        else:
            out.append((f, "effect missing", "%s  (%s)" % (name or "no shelf name for this row", v[1])))
    moved = False
    for m in rows["M"]:
        f = int(m[0].split(">")[0])
        if m[2] in ("push", "follow") and not moved and (kind, not thrown) in CAMERA:
            moved = True
            out.append((f, "camera_move", 'name = &"%s"' % CAMERA[(kind, not thrown)]))
        elif m[2] == "return":
            out.append((f, "camera_shot", 'name = &"idle", scope 2'))
        else:
            code.append("M %s: %s %s" % (m[0], m[1], m[2]))
    for lane, what in (("F", "face"), ("P", "prop"), ("W", "surroundings"), ("T", "time"), ("D", "cloth and hair")):
        if rows[lane]:
            code.append("%s rows (%s): %s" % (lane, what, "; ".join(r[0] for r in rows[lane])))
    return sorted(out, key=lambda x: x[0]), code, int(-first / 2)


def plan(cid, name, head, rows, picks, force=False, entries=None):
    """Writes the files. -> (exit code, printed lines)"""
    try:
        segs, notes = segments(rows, cid, picks, head["WEAPON"], name, entries)
    except CannotPlan as e:
        return 1, ["FAIL  plan %s. Nothing was written.\n  %s" % (name, e)]
    parts, table, more = join(segs)
    notes += more
    mark_swaps(parts, table, head["WEAPON"], fc.beats(rows))
    folder = os.path.join(fc.ROOT, "pipeline", cid, "recipes")
    os.makedirs(folder, exist_ok=True)
    out, ok = [], True
    recipes = [s for s in segs if s.get("length")]
    for i, s in enumerate(recipes):
        path = os.path.join(folder, s["clip"] + ".json")
        r = hand_recipe(s["clip"], s["group"], rows, head["SENTENCE"], s["length"],
                        i > 0 and recipes[i - 1]["group"]["main"]["verb"] == "cast" and recipes[i - 1]["group"]["main"]["lead"] == "both_hands")
        if os.path.exists(path) and not force:
            out.append("KEPT   %s was already there; it must last %.3f s" % (path, s["length"]))
        elif r:
            write(path, recipe_text(r))
            out.append("WROTE  %s  (the hand, from the starter gesture)" % path)
        else:
            ok = ok and os.path.exists(path)
            out.append("%s %s: gesture missing for %s. It must last %.3f s, start already in the gathered pose and have \"hold_end\": true"
                       % ("KEPT  " if os.path.exists(path) else "MISSING", path, s["label"], s["length"]))
    path, text = os.path.join(folder, name + ".move.json"), move_text(parts)
    if os.path.exists(path) and not force and open(path, encoding="utf-8").read() != text:
        out += ["KEPT   %s was already there. The new plan is below, NOT written (the main session can replace the old one with --force)." % path, text.rstrip()]
    else:
        write(path, text)
        out += ["WROTE  " + path, text.rstrip()]
    out.append("Beats (seconds in the finished clip):")
    out += ["  %5.2f to %5.2f  %s   %s%s" % (a, a + d, label, p["clip"], "   after a change of %d frames" % b if b > 1 else "") for label, a, d, b, p in table]
    out.append("  length %.2f s" % (table[-1][1] + table[-1][2]))
    out += ["NOTE  " + n for n in notes]
    todo, code, contact = cues(head, rows)
    out.append("Effects, sound and camera. contact_frame = %d. The first number is the form's frame (60 a second); the second is the timeline's, ALREADY HALVED (30 a second): use that one." % contact)
    out += ["  form %4d  timeline %4d  %s: %s" % (f, int(f / 2), what, detail) for f, what, detail in todo]
    if code:
        out.append("Needs game code, write these in the report:")
        out += ["  " + c for c in code]
    out.append("Next: tools/anim/move.sh %s try %s --moment %s" % (cid, name, {"followup": "light"}.get(head["KIND"], head["KIND"])) if ok else "Next: write the missing recipe, then try.")
    return 0 if ok else 1, out


def write(path, text):
    with open(path, "w", encoding="utf-8") as f:
        f.write(text)

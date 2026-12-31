#!/usr/bin/env python3
"""tools/anim/move.sh: from a filled move form to a clip in the game.

  move.sh <id> form <form>                    check the form; <form> is pipeline/<id>/forms/<Name>.form.md
  move.sh <id> find <form>                    up to three clips for every beat, or NOTHING FITS
  move.sh <id> plan <form>                    write the join file, print the frames for effects and sound
                                              (--pick 2=3: for beat 2 use clip 3; --pick 2=recipe)
  move.sh <id> try <Name> --moment <moment>   check and picture it; writes only in pipeline/<id>/work/
  move.sh <id> keep <Name>                    put the tried clip into the character's library
  move.sh <id> bring <hero>/<Clip> [more]     copy other heroes' clips onto this body, as `find` asks (all in one command)
  move.sh <id> show <hero>/<Clip>             a picture of that clip on this body, before choosing it (also imported/<Clip>, custom/<Clip>);
                                              nothing is imported
  move.sh <id> reindex                        let `find` know the clips this character has kept

<Name> is pipeline/<id>/recipes/<Name>.json (a recipe) or <Name>.move.json (parts joined together).
Exit code: 0 PASS, 1 FAIL, 2 could not run (a STOP line says what next), 3 not enough memory (a WAIT memory line).
Lines that start with PASS, FAIL, FIX, WARN, STOP or WAIT are the ones to act on.
"""
import argparse
import glob
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import camera_pick  # noqa: E402
import check_form  # noqa: E402
import clip_check  # noqa: E402
import clip_tags  # noqa: E402
import corrections  # noqa: E402
import find_clip  # noqa: E402
import index_own  # noqa: E402
import lint_recipe  # noqa: E402
import move_checks  # noqa: E402
import move_look  # noqa: E402
import plan_move  # noqa: E402
import wire_move  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
MIN_FREE_MB = 2000
MOVE_KEYS = {"parts", "blend", "loop", "hold_end", "over"}
OVER_KEYS = {"Hips_pos", "Hips", "Spine", "Chest", "UpperChest", "Neck", "Head"}    # the only bones an "over" recipe may move
PART_KEYS = {"clip", "from", "to", "speed", "hold", "blend", "swap", "drift", "legs", "arms", "wave", "floor", "weapons", "at_home", "planned_speed"}
LIBRARIES = {"imported": "_imported.res", "custom": "_anims.res"}    # what comes before the / in a part's clip
# QA message -> what to do about it
QA_FIXES = (
    ("inside", "move that hand out (offset z +0.05; right hand x minus, left hand x plus) or turn that UpperArm out."),
    ("foot sinks", "bring Hips_pos y closer to 0."),
    ("below the floor", "bring Hips_pos y closer to 0."),
    ("elbow bends backwards", "LowerArm x must be negative."),
    ("knee bends backwards", "move that FootPos closer to the body."),
    ("bend", "use smaller Spine / Chest / Neck / Head numbers."),
    ("loop does not close", "make the last key equal the first key."),
)


class Stop(Exception):
    pass


class WaitMemory(Stop):
    pass


def stop_line(what, e):
    """-> the one line a stopped command prints: STOP and the next action, or WAIT memory"""
    if isinstance(e, WaitMemory):
        return "WAIT memory: %s Next: wait a minute, then run the same command again." % e
    said = "STOP  %s: %s" % (what, " ".join(str(e).split("\n")))
    return said if "Fix:" in said or "Next:" in said else said + " Next: stop and report this line."


def res(path):
    return "res://" + os.path.relpath(path, ROOT)


def godot(script, *args):
    cmd = [os.path.join(ROOT, "tools/godot.sh"), "headless", "--script", "res://tools/anim/" + script, "--", *args]
    for _ in range(2):
        p = subprocess.run(cmd, capture_output=True, text=True, errors="replace", timeout=600)
        out = p.stdout + p.stderr
        if p.returncode != 5:    # 5 happens now and then; a second run is fine
            break
    bad = [x for x in out.splitlines() if re.search("SCRIPT ERROR|Parse Error", x)]
    if bad:
        raise Stop("Godot script error in %s: %s" % (script, bad[0]))
    return p.returncode, out


def fingerprint(files):
    h = hashlib.sha1()
    for f in files:
        with open(f, "rb") as fh:
            h.update(fh.read())
    return h.hexdigest()


def read_json(path):
    try:
        with open(path) as f:
            return json.load(f)
    except (OSError, ValueError) as e:
        raise Stop("cannot read %s: %s. Fix: check commas and brackets." % (path, e))


def recipe_path(cid, name):
    for folder in ("pipeline/%s/recipes" % cid, "tools/anim/recipes"):
        p = os.path.join(ROOT, folder, name + ".json")
        if os.path.isfile(p):
            return p
    return None


def load_move(cid, name):
    """-> (move dict, files it is made of, {recipe name: path})"""
    move_file = os.path.join(ROOT, "pipeline", cid, "recipes", name + ".move.json")
    single = recipe_path(cid, name)
    if os.path.isfile(move_file):
        if single:
            raise Stop("both %s.json and %s.move.json exist. Fix: give the .move.json its own name." % (name, name))
        move, files = read_json(move_file), [move_file]
    elif single:
        move, files = {"parts": [{"clip": name}]}, []
    else:
        raise Stop("no pipeline/%s/recipes/%s.json or %s.move.json. Fix: write one, and check the spelling."
                   % (cid, name, name))
    parts = move.get("parts") if isinstance(move, dict) else None
    if not parts or set(move) - MOVE_KEYS or not all(isinstance(p, dict) and "clip" in p and not set(p) - PART_KEYS
                                                     for p in parts):
        raise Stop('%s.move.json is shaped wrong. Fix: {"parts": [{"clip": "..."}]}; a part may have %s; '
                   "the file may have %s." % (name, ", ".join(sorted(PART_KEYS - {"clip"})), ", ".join(sorted(MOVE_KEYS))))
    recipes = {}
    for p in parts:
        if p["clip"] == "custom/" + name:
            raise Stop("part %r is this move itself. Fix: use the clips it was made from." % p["clip"])
        if p["clip"].split("/")[0] not in LIBRARIES:
            path = recipe_path(cid, p["clip"])
            if not path:
                raise Stop("part %r is not a recipe. Fix: a part is a recipe name, imported/<clip name> or custom/<kept clip name>." % p["clip"])
            recipes[p["clip"]] = path
        if "legs" in p and p["legs"].split("/")[0] not in LIBRARIES:
            raise Stop('"legs" on part %r. Fix: it is written imported/<idle clip>.' % p["clip"])
        if "arms" in p:
            if p["clip"] in recipes or not recipe_path(cid, p["arms"]):
                raise Stop('"arms" on part %r. Fix: only a real clip takes "arms", and it names a recipe such as Arms_Back.' % p["clip"])
            recipes[p["arms"]] = recipe_path(cid, p["arms"])
    if "over" in move:
        path = recipe_path(cid, move["over"])
        if not path or set(read_json(path)["keys"]) - OVER_KEYS:
            raise Stop('"over": %r. Fix: it names a recipe of this hero that only has keys for %s.' % (move["over"], ", ".join(sorted(OVER_KEYS))))
        recipes[move["over"]] = path
    files += sorted(recipes.values())
    for kind, end in LIBRARIES.items():
        if any(c.startswith(kind + "/") for p in parts for c in (p["clip"], p.get("legs", ""))):
            files.append(os.path.join(ROOT, "assets/characters", cid, cid + end))
    return move, files, recipes


def lint(move, recipes, moment):
    problems = []
    for i, p in enumerate(move["parts"]):
        if p["clip"] not in recipes:
            continue
        path = recipes[p["clip"]]
        last = i == len(move["parts"]) - 1
        rep = lint_recipe.lint(read_json(path), moment, p["clip"], os.path.basename(os.path.dirname(path)),
                               part=not last or bool(move.get("hold_end")))
        for line in rep.lines:
            level, text = line.split("  ", 1)
            if level in ("FAIL", "WARN"):
                problems.append((level, "%s: %s" % (p["clip"], text)))
    return problems


def check_memory():
    with open("/proc/meminfo") as f:
        for line in f:
            if line.startswith("MemAvailable:") and int(line.split()[1]) // 1024 < MIN_FREE_MB:
                raise WaitMemory("not enough free memory to start Godot (%d MB free, %d needed)."
                                 % (int(line.split()[1]) // 1024, MIN_FREE_MB))


def build(cid, name, move, recipes, work, problems):
    """Builds the scratch library. Returns (library path, fastest second, length) or None on FAIL."""
    model = "res://assets/characters/%s/%s_model.tscn" % (cid, cid)
    parts_lib = os.path.join(work, "parts.res")
    out_lib = os.path.join(work, name + ".res")
    for f in (parts_lib, out_lib):
        if os.path.exists(f):
            os.remove(f)
    if recipes:
        code, out = godot("build_library.gd", "--model", model, "--out", res(parts_lib),
                          "--recipes", ",".join(recipes), "--library-name", "custom")
        for line in out.splitlines():
            if line.startswith("WARNING ") and ":" in line:
                problems.append(("WARN", line[8:] + "  Fix: move the hand closer / point the blade less along the arm."))
        if code != 0 or not os.path.exists(parts_lib):
            tail = [x for x in out.splitlines() if x.startswith(("build_library", "ERROR", "usage"))]
            raise Stop("the build failed: %s" % " | ".join(tail[:4] or out.splitlines()[-4:]))
    spec = {"name": name, "loop": move.get("loop", False), "drift_speed": find_clip.LIMITS["join"]["drift_speed"], "flow": find_clip.LIMITS["body"]["flow"], "home_most": find_clip.LIMITS["travel"]["home_most_m"], "home_lift": find_clip.LIMITS["travel"]["home_from_m"], "parts": []}
    if "blend" in move:
        spec["blend"] = move["blend"]
    if "over" in move:
        spec.update(over=move["over"], over_lib=res(parts_lib), over_keys=sorted(read_json(recipes[move["over"]])["keys"]))
    for p in move["parts"]:
        clip = p["clip"]
        end = LIBRARIES.get(clip.split("/")[0])
        lib = "res://assets/characters/%s/%s%s" % (cid, cid, end) if end else res(parts_lib)
        part = dict(p, clip=clip.split("/", 1)[1] if end else clip, lib=lib, real=bool(end))
        if "legs" in p:
            kind, part["legs"] = p["legs"].split("/", 1)
            part["legs_lib"] = "res://assets/characters/%s/%s%s" % (cid, cid, LIBRARIES[kind])
        if "arms" in p:
            part.update(arms_lib=res(parts_lib), arms_sway=find_clip.LIMITS["travel"]["arms"]["sway"], arms_keys=sorted(read_json(recipes[p["arms"]])["keys"]))
        spec["parts"].append(part)
    spec_file = os.path.join(work, "spec.json")
    with open(spec_file, "w") as f:
        json.dump(spec, f)
    dump = os.path.join(work, "motion.json")
    code, out = godot("move_clip.gd", "--mode=make", "--model=" + model, "--spec=" + res(spec_file), "--out=" + res(out_lib), "--dump=" + res(dump))
    fastest = length = None
    spans = []
    for line in out.splitlines():
        if line.startswith("PROBLEM "):
            _, level, text = line.split(" ", 2)
            problems.append((level, text))
        elif line.startswith("SPAN "):
            _, a, b, c, real, clip = line.split(" ", 5)
            spans.append((float(a), float(b), float(c), real == "1", clip))
        elif line.startswith("FASTEST "):
            fastest = float(line.split()[1])
        elif line.startswith("LENGTH "):
            length = float(line.split()[1])
    if not os.path.exists(out_lib) or length is None:
        if any(level == "FAIL" for level, _ in problems):
            return None
        raise Stop("the clip was not made: %s" % " | ".join(out.splitlines()[-5:]))
    return out_lib, fastest or 0.0, length, spans, read_json(dump)


def only_rests(text, resting):
    """Is this "arm inside body" just a hand that a gesture rests on the body on purpose (on the hip)? resting: {"Right", "Left"}"""
    m = re.match(r"arm inside body: .* up to (\d+\.\d+) m \((.*)\)", text)
    return bool(m) and float(m[1]) <= move_checks.C["rest_in_m"] and all(p.split(" ")[0] in resting and p.split(" ")[1] == "hand" for p in m[2].split(", "))


def qa(cid, name, lib, spans, problems, resting=()):
    _, out = godot("qa_library.gd", "--model", "res://assets/characters/%s/%s_model.tscn" % (cid, cid),
                   "--lib", res(lib), "--clips", name)
    if "SUMMARY:" not in out:
        raise Stop("the number check did not finish: %s" % " | ".join(out.splitlines()[-5:]))
    for line in out.splitlines():
        m = re.match(r"(FAIL|WARN)\s+%s\s+(.*)" % re.escape(name), line)
        if m and not m.group(2).startswith(("pop:", "very fast move:")):    # move_checks.py looks for jumps
            level, text = m.group(1), m.group(2)
            if only_rests(text, resting):
                continue
            fix = next((f for key, f in QA_FIXES if key in text), "look at that moment in the pictures.")
            when = re.search(r"at (\d+\.\d+)s\)", text)
            for i, (a, b, c, real, clip) in enumerate(spans if when else []):
                t = float(when.group(1))
                if a - 0.005 <= t <= b + 1 / move_checks.F and real:    # one frame after its end is still the clip's own pose; the check names the last bad frame
                    level, fix = "WARN", ("it is inside the real clip %s as made; only if the pictures look wrong, "
                                          "cut it with 'from'/'to'." % clip)
                elif b < t < c:
                    fix = ("it is in the blend between part %d and %d: \"blend\": %.2f on part %d (now %.2f)."
                           % (i + 1, i + 2, c - b + 0.1, i + 1, c - b))
            problems.append((level, text + "  Fix: " + fix))


def joints(cid, name, lib, spans, problems):
    """Every picture of the built clip against the joint limits. A game's own part, as it is, only warns."""
    _, out = godot("clip_check.gd", "--id=" + cid, "--lib=" + res(lib), "--clips=" + name)
    clips, err = clip_check.parse(out)
    if not clips:
        raise Stop("the joint check did not finish: %s" % err)
    real = [(a, b) for a, b, _, is_real, _ in spans if is_real]
    for f in clips[0]["faults"]:
        ours = [r for r in f["ranges"] if not any(a - 0.005 <= r[0] and r[1] <= b + 1 / move_checks.F for a, b in real)]
        broken = any(r[2] > f["broken"] for r in ours)
        fix = "turn that bone less at that moment." if ours else "it is inside a real clip as made; change it only if the pictures look wrong."
        problems.append(("FAIL" if broken else "WARN", "%s.  Fix: %s" % (clip_check.line(f), fix)))


def joints(cid, name, lib, spans, problems):
    """Every picture of the built clip against the joint limits. A game's own part, as it is, only warns."""
    _, out = godot("clip_check.gd", "--id=" + cid, "--lib=" + res(lib), "--clips=" + name)
    clips, err = clip_check.parse(out)
    if not clips:
        raise Stop("the joint check did not finish: %s" % err)
    real = [(a, b) for a, b, _, is_real, _ in spans if is_real]
    for f in clips[0]["faults"]:
        ours = [r for r in f["ranges"] if not any(a - 0.005 <= r[0] and r[1] <= b + 1 / move_checks.F for a, b in real)]
        broken = any(r[2] > f["broken"] for r in ours)
        fix = "turn that bone less at that moment." if ours else "it is inside a real clip as made; change it only if the pictures look wrong."
        problems.append(("FAIL" if broken else "WARN", "%s.  Fix: %s" % (clip_check.line(f), fix)))


def hand_span(recipes, spans, fastest):
    """-> (bone, from, to) for the close-up of the hand, or None when no recipe shapes the fingers. The recipe with the strike goes first."""
    for a, b, _, _, clip in sorted(spans, key=lambda s: not s[0] - 0.1 <= fastest <= s[1]):
        r = read_json(recipes[clip]) if clip in recipes else {}
        hands = [side for side in ("L", "R") if side + "_hand_shape" in r.get("keys", {})]
        if hands:
            left = r.get("side") == "left" if len(hands) == 2 else hands == ["L"]
            return ("LeftHand" if left else "RightHand", max(0.0, a - 0.1), min(b, a + 0.4))
    return None


def body_height(cid):
    """The hero's height in metres as the battle's camera uses it, or None."""
    model = "res://assets/characters/%s/%s_model.tscn" % (cid, cid)
    for path in glob.glob(os.path.join(ROOT, "content/body_profiles/*.tres")):
        with open(path, encoding="utf-8") as f:
            text = f.read()
        tall = re.search(r"^height = ([\d.]+)", text, re.M)
        if tall and 'model_scene = "%s"' % model in text:
            return float(tall[1])
    return None


def battle_camera(cid, name, where):
    """-> (the sheet.gd args for what the battle's camera sees, words for it), or ([], None) for a move without a form.
    A move the game already plays: the camera move in its timeline. Else the one `wire` would choose."""
    if not os.path.isfile(os.path.join(ROOT, "pipeline", cid, "forms", name + ".form.md")):
        return [], None
    head, rows, _ = load_form(cid, name)
    kind = "light" if head.get("KIND") == "followup" else head.get("KIND")
    if not rows or kind not in ("basic", "light", "heavy"):
        return [], None
    slot = "%s_%s" % (cid, kind)
    repeat = wire_move.is_repeat(head)
    skin, timeline = "content/skins/%s_default.tres" % cid, "content/presentation/timelines/%s%s.tres" % (slot, "_repeat" if repeat else "")
    cues = []
    if os.path.isfile(os.path.join(ROOT, timeline)) and os.path.isfile(os.path.join(ROOT, skin)):
        cues = wire_move.old_cues(wire_move.read(timeline))
        if "custom/%s\"" % name not in (wire_move.dict_get(wire_move.read(skin), "repeat_move_anims" if repeat else "move_anims", slot) or ""):
            cues = [c for c in cues if c["kind"] == '&"travel"']    # another clip plays there now; `wire` keeps its run to the enemy
    wired = next((c for c in cues if c["kind"] == '&"camera_move"'), None)
    if wired:
        shot = dict(name=wired["name"].strip('&"'), frame=int(wired.get("frame", 0)), times=re.findall(r'"([^"]+)"', wired.get("path", "")))
        words = "the camera move %s, as wired" % shot["name"]
    else:
        limbs = check_form.LIST["lead"]
        shot = camera_pick.pick(kind, all(c[1] not in limbs for c in rows["C"] if c[3] in ("hit", "give")), rows)
        words = "the camera move %s, which wire will choose" % shot["name"] if shot["name"] else "the resting view: no camera move fits the M rows"
        if not shot["name"] and shot["shots"]:    # every row its own shot; one picture row shows one of them: the last before the hit
            shot = max((s for s in shot["shots"] if s["frame"] <= 0), key=lambda s: s["frame"], default=shot["shots"][0])
            words = "the shot %s, one of those which wire will choose; `watch` shows them all" % shot["name"]
    sec = lambda frame: where.sec(frame * 2)    # timeline frames (30 a second, 0 = the hit) to seconds of the clip
    out = ["--cam-move=" + (shot["name"] or ""), "--cam-times=" + ",".join(shot["times"]), "--cam-start=%.3f" % (sec(shot["frame"]) if shot["name"] else 0)]
    run = next((c for c in cues if c["kind"] == '&"travel"'), None)
    if run:
        out.append("--cam-dash=%.3f,%.3f,%s" % (sec(int(run.get("frame", 0))), sec(0), run.get("distance", "0")))
    elif rows["G"]:    # frame, hero x, enemy x, enemy height, hero height
        out.append("--cam-path=" + ";".join("%.3f,%g,%g" % (where.sec(int(g[0])), float(g[1]), float(g[4]) if len(g) > 4 else 0) for g in rows["G"]))
        if any(float(g[1]) for g in rows["G"]):    # a hero who goes to the enemy: the two stand as far apart as the form says
            out.append("--cam-enemy=%g" % float(rows["G"][0][2]))
    tall = body_height(cid)
    return out + (["--cam-height=%g" % tall] if tall else []), words


def skin_weapon(cid, name):
    """The sheet.gd args that put the skin's weapon in the hand, as the battle does. A weapon that is part of the model needs none.
    A skin with weapon_shown_in shows it only in those kinds of move (the numbers of MoveData.Kind)."""
    skin = "content/skins/%s_default.tres" % cid
    text = wire_move.read(skin) if wire_move.exists(skin) else ""
    if not re.search(r"^weapon_scene = ", text, re.M):
        return []
    only = re.search(r"^weapon_shown_in = Array\[int\]\(\[(.*?)\]\)", text, re.M)
    kind = {"basic": "0", "light": "1", "followup": "1", "heavy": "2", "ultimate": "3"}.get(form_kind(cid, name))
    return ["--skin=res://" + skin] if not only or kind in re.findall(r"\d+", only[1]) else []


def pictures(cid, name, lib, work, fastest, length, hand=None, camera=()):
    """-> (whole move, fastest part, its start and end, the hand or None, where the battle's camera stands or None)"""
    full = os.path.join(work, name + "_full.png")
    zoom = os.path.join(work, name + "_fast.png")
    lo = max(0.0, min(fastest - 0.25, length - 0.4))
    close = os.path.join(work, name + "_hand.png")
    more = ["--out3=" + close, "--focus3=" + hand[0], "--from3=%.2f" % hand[1], "--to3=%.2f" % hand[2]] if hand else []
    stands = os.path.join(work, "camera.json")
    more += [*camera, "--cam-out=" + stands] if camera else []
    more += skin_weapon(cid, name)
    for path in (full, zoom, close, stands):
        if os.path.exists(path):
            os.remove(path)
    # both pictures in one Godot start: loading the hero is the slow part
    p = subprocess.run([os.path.join(ROOT, "tools/anim/sheet.sh"), "assets/characters/%s/%s_model.tscn" % (cid, cid),
                        os.path.relpath(lib, ROOT), name, os.path.relpath(full, ROOT), str(12 if length > 2.0 else 8), "front,side," + ("battle" if camera else "three"),
                        "--out2=" + zoom, "--frames2=8", "--from2=%.2f" % lo, "--to2=%.2f" % min(length, lo + 0.4), *more],
                       cwd=ROOT, capture_output=True, text=True, errors="replace", timeout=600)
    if not (os.path.exists(full) and os.path.exists(zoom) and (not hand or os.path.exists(close)) and (not camera or os.path.exists(stands))):
        raise Stop("no picture was made: %s" % " | ".join((p.stdout + p.stderr).splitlines()[-4:]))
    return full, zoom, lo, min(length, lo + 0.4), close if hand else None, read_json(stands)["at"] if camera else None


def name_parts(text, parts, where=None):
    """Every "part N" (counted from 1) gets its rows of the form, their frames and its clip."""
    def full(m):
        i = int(m[1]) - 1
        if not 0 <= i < len(parts):
            return m[0]
        rows = []
        if where and where.spans and i < len(where.spans) and where.beats:
            a, b = where.spans[i][0], where.spans[i][1]
            rows = [x["label"] for x in where.beats if where.sec(x["a"]) < b - 0.04 and where.sec(x["b"]) > a + 0.04] or [where.beat((a + b) / 2)["label"]]
        clip = parts[i]["clip"]
        more = m[2] if m[2] and m[2] != "(%s)" % clip else ""
        return "part %d (%s)%s" % (i + 1, ", ".join(rows + [clip]), " " + more if more else "")
    return re.sub(r"\bpart (\d+)\b(?: (\([^()]*\)))?", full, text)


def no_task(line):
    """A line with nothing to repair must not read like one: what to change is cut off."""
    return re.sub(r"\s*\b(?:Fix|FIX):.*$", "", line)


def report(name, problems, parts=(), where=None):
    problems = [(level, name_parts(t, parts, where)) for level, t in problems]
    seen = list(dict.fromkeys(problems))
    fails = [t for level, t in seen if level == "FAIL"]
    warns = [t for level, t in seen if level == "WARN"]
    print("%s  %s: %d problem(s) to fix, %d thing(s) to look at%s" % ("FAIL" if fails else "PASS", name, len(fails), len(warns),
                                                                    "" if fails else ". Next: open the pictures; no line here asks for a change"))
    for t in fails:
        print("  FIX  " + t)
    for t in warns[:5]:
        print("  LOOK " + no_task(t))
    if len(warns) > 5:
        print("  (%d more LOOK lines not shown)" % (len(warns) - 5))
    return not fails


def load_form(cid, name, search=False):
    """The form as (head, rows, lines of the check). name: a path or a move name."""
    path = name if name.endswith(".md") else os.path.join("pipeline", cid, "forms", name + ".form.md")
    path = path if os.path.isabs(path) or os.path.isfile(path) else os.path.join(ROOT, path)
    if not os.path.isfile(path):
        raise Stop("there is no form %s. Fix: check the spelling." % path)
    blocks = check_form.forms(path)
    if len(blocks) != 1:
        raise Stop("%s must hold exactly one ```form block, it has %d." % (path, len(blocks)))
    blocks[0] = corrections.corrected(cid, form_name(path), blocks[0])    # the sums `build` corrected by itself
    lines = check_form.check(blocks[0], search, path)
    head, rows = check_form.parse(blocks[0]) if not any(x.startswith("FAIL") for x in lines) else ({}, {})
    if head.get("MOVE") and head["MOVE"] != form_name(path):
        lines.insert(0, "FAIL MOVE is %s, but the file is called %s.form.md. Fix: give both the same name." % (head["MOVE"], form_name(path)))
    lines += wire_move.size_faults(rows) + corrections.piece_faults(rows)
    return head, rows, lines


def form_name(path):
    return re.sub(r"(\.form)?\.md$", "", os.path.basename(path))


def other_entries(cid, name):
    """The clip index without the kept version of this same move."""
    return [e for e in find_clip.load_index(cid) if e["id"] != "%s/custom/%s" % (cid, name)]


def do_form(cid, command, path, picks, dry=False):
    head, rows, lines = load_form(cid, path, command == "find")
    failed = any(x.startswith("FAIL") for x in lines)
    if command == "form" and not failed:
        said = find_clip.gestures(rows, cid, head["SENTENCE"], head.get("WEAPON") or "none", other_entries(cid, form_name(path)))
        failed = any(x.startswith("FAIL") for x in said)
        if not failed:
            said += find_clip.hand_rows(rows, cid, head.get("WEAPON") or "none", other_entries(cid, form_name(path)))
        lines += said + ([] if failed else plan_move.look_ahead(cid, form_name(path), head, rows, picks, other_entries(cid, form_name(path))))
    if command == "form" or failed:
        print("\n".join(lines))
        if failed:
            print("STOP  the form has a FAIL line, so nothing was done. Next: report the FAIL lines; the form's writer fixes the form.")
        return 1 if failed else 0
    name = form_name(path)
    if command == "find":
        print("\n".join(find_clip.say(rows, cid, head.get("WEAPON") or "none", other_entries(cid, name), head["SENTENCE"])))
        return 0
    code, out = plan_move.plan(cid, name, head, rows, picks, other_entries(cid, name), dry)
    print("\n".join(out))
    return code


def bring_name(cid, clip):
    """The name another hero's clip gets on this body. Stop when it cannot or need not be brought."""
    e = next((e for e in find_clip.load_index() if e["id"] == clip), None)
    if e is None or clip.split("/")[0] == cid and not clip_tags.raw(e):
        raise Stop("%s is not a clip of another hero that `find` knows. Copy the name from `find`, like hero/Clip." % (clip or "(no name)"))
    if not clip_tags.can_fetch(e):
        raise Stop("%s is not in the project, only its numbers are." % clip)
    name = find_clip.brought_name(clip)
    path = os.path.join(ROOT, "pipeline", cid, "clips.json")
    if os.path.isfile(path) and name in read_json(path)["clips"]:
        raise Stop("imported/%s is already there. Use it." % name)
    return name


def fetch_jobs(cid, names, folder="shared"):
    """names: {hero/Clip: its new name}. -> (clips Godot must first write out of a library, the import jobs): one import job for every source file.
    A Star Rail export is turned into one .glb per hero here, without Godot."""
    entries = {e["id"]: e for e in find_clip.load_index()}
    exports, jobs, raws = [], [], {}
    shared = "pipeline/%s/work/%s" % (cid, folder)
    os.makedirs(os.path.join(ROOT, shared), exist_ok=True)
    for clip, name in names.items():
        hero, source = clip.split("/", 1)
        src = clip_tags.source(clip) if clip_tags.raw(entries[clip]) else {}
        if src.get("kind") in ("unity", "glb"):
            raws.setdefault(hero, []).append((source, name, bool(entries[clip].get("cycle"))))
            continue
        if src and clip in clip_tags.stock_files():    # from the file itself: Gintoki's library has these clips without fingers
            row, path = clip_tags.stock_files()[clip]
            how = {k: v for k, v in row.get("import", {}).items() if k in ("in_place", "trim")}
            if "source_turn_y" in row.get("import", {}):
                how["turn_y"] = row["import"]["source_turn_y"]
            jobs.append({"character": cid, "file": "res://" + path, "source_label": path,
                         "clips": [dict({"anim": "mixamo_com", "name": name, "loop": bool(row.get("loop")), "no_root_motion": True}, **how)]})
            continue
        if hero == "stock":
            print("NOTE  %s has no file of its own any more, so it comes without fingers: a fist arrives open." % clip)
        body = src.get("hero", hero)    # whose body the clip is on
        glb = "%s/%s__%s.glb" % (shared, hero, re.sub(r"\W+", "_", source))
        model = "res://assets/characters/%s/%s" % (body, body)
        exports.append({"model": model + "_model.tscn", "lib": "res://" + src["library"] if src else model + "_imported.res", "clip": source, "out": "res://" + glb})
        jobs.append({"character": cid, "file": "res://" + glb, "source_label": glb, "source_profile": body, "clips": [{"anim": source, "name": name}]})
    for hero, clips in raws.items():
        src = clip_tags.SOURCES["sources"][hero]
        glb, files = src["rig"], {}
        for path in clip_tags.raw_files(src):
            files.setdefault(clip_tags.name_of(path, src), path)
        if src["kind"] == "unity":
            glb = "%s/%s__%s.glb" % (shared, hero, "_".join(re.sub(r"\W+", "_", c[0]) for c in clips)[:80])
            lost = [c[0] for c in clips if c[0] not in files]
            if lost:
                raise Stop("%s: the export has no %s any more." % (hero, ", ".join(lost)))
            p = subprocess.run([sys.executable, "-I", os.path.join(HERE, "unity_anim_to_glb.py"), os.path.join(ROOT, src["rig"]), os.path.join(ROOT, glb),
                                *[files[c[0]] for c in clips], "--fps", "60", "--strip-prefix", src.get("strip", clip_tags.PREFIX)], capture_output=True, text=True)
            if p.returncode or not os.path.isfile(os.path.join(ROOT, glb)):
                raise Stop("%s: the export could not be read: %s" % (hero, " | ".join((p.stdout + p.stderr).splitlines()[-3:])))
        profile = src.get("profile", hero)
        jobs.append(dict({"character": cid, "file": "res://" + glb, "source_label": glb, "bonemap": "res://" + src["bonemap"],
                          "clips": [dict({"anim": full_name(src, c[0]), "name": c[1]}, **({"loop": True, "no_root_motion": True} if c[2] else {})) for c in clips]},
                         **({"source_profile": profile} if os.path.isfile(os.path.join(ROOT, "content/body_profiles", profile + ".tres")) else {})))
    return exports, [dict(j, fit_body=True, fingers=True, library="imported") for j in jobs]


def full_name(src, clip):
    """The clip's name inside its own file. Only a .glb still has the hero's prefix on it."""
    if src["kind"] == "unity" or "strip" not in src:
        return clip
    with open(os.path.join(ROOT, src["rig"]), "rb") as f:
        size = int.from_bytes(f.read(16)[12:16], "little")
        f.read(4)
        inside = [a.get("name", "") for a in json.loads(f.read(size))["animations"]]
    return next((n for n in inside if re.sub(src["strip"], "", n) == clip), clip)


def do_show(cid, clip):
    """One clip on this hero, as a picture. Nothing of the hero changes: a clip he does not have goes into a library that is thrown away."""
    folder = os.path.join(ROOT, "pipeline", cid, "work", "show")
    shutil.rmtree(os.path.join(folder, "parts"), ignore_errors=True)
    os.makedirs(os.path.join(folder, "parts"))
    mine = clip if clip.startswith(("imported/", "custom/")) else None
    if not mine and "/" in clip:
        e = next((e for e in find_clip.load_index() if e["id"] == clip), None)
        there = find_clip.on_hero(cid, clip) or (e and clip.startswith(cid + "/") and not clip_tags.raw(e) and clip.split("/", 1)[1])
        mine = "imported/" + there if there else None
    try:
        if mine:
            kind, name = mine.split("/", 1)
            lib = os.path.join(ROOT, "assets/characters", cid, cid + ("_anims.res" if kind == "custom" else "_imported.res"))
            if not os.path.isfile(lib):
                raise Stop("%s has no %s clips yet." % (cid, kind))
        else:
            name, lib = bring_name(cid, clip), os.path.join(folder, "parts", "lib.res")
            exports, jobs = fetch_jobs(cid, {clip: name}, "show/parts")
            lists = {k: os.path.join(folder, "parts", k + ".json") for k in ("exports", "imports")}
            for key, rows in (("exports", exports), ("imports", {"jobs": [dict(j, out_lib=res(lib)) for j in jobs]})):
                with open(lists[key], "w") as f:
                    json.dump(rows, f)
            out = ""
            check_memory()
            if exports:
                _, out = godot("export_clip.gd", "--jobs=" + res(lists["exports"]))
            out += godot("import_clips_batch.gd", "--spec=" + res(lists["imports"]))[1]
            if not os.path.isfile(lib):
                raise Stop("%s did not go onto this body: %s" % (clip, " | ".join(([x for x in out.splitlines() if x.startswith("import_clip")] or out.splitlines())[-3:])))
        check_memory()
        full, close = (os.path.join(folder, re.sub(r"\W+", "_", clip) + x) for x in (".png", "_hand.png"))
        for path in (full, close):
            if os.path.exists(path):
                os.remove(path)
        p = subprocess.run([os.path.join(ROOT, "tools/anim/sheet.sh"), "assets/characters/%s/%s_model.tscn" % (cid, cid), os.path.relpath(lib, ROOT), name,
                            os.path.relpath(full, ROOT), "8", "front,side", "--out3=" + close, "--focus3=RightHand"], cwd=ROOT, capture_output=True, text=True, errors="replace", timeout=600)
        if not os.path.isfile(full):
            raise Stop("no picture was made: %s" % " | ".join((p.stdout + p.stderr).splitlines()[-4:]))
    finally:
        shutil.rmtree(os.path.join(folder, "parts"), ignore_errors=True)
    print("SHOWN  %s on %s%s. Look at: %s%s" % (clip, cid, " (he has it as %s)" % mine if mine and mine != clip else "", full, " and, the right hand up close, %s" % close if os.path.isfile(close) else ""))
    return 0


def do_bring(cid, clips):
    there = {c: find_clip.on_hero(cid, c) for c in clips}
    for name in filter(None, there.values()):
        print("ALREADY THERE  imported/%s. Nothing to bring: write this name in the form." % name)
    if clips and all(there.values()):
        return 0
    names = {c: bring_name(cid, c) for c in [c for c in clips if not there[c]] or [""]}
    exports, jobs = fetch_jobs(cid, names)
    work = os.path.join(ROOT, "pipeline", cid, "work", "shared")
    lists = {k: os.path.join(work, k + ".json") for k in ("exports", "imports", "report")}
    for path in [lists["report"]] + [os.path.join(ROOT, e["out"][6:]) for e in exports]:
        if os.path.exists(path):
            os.remove(path)
    for key, rows in (("exports", exports), ("imports", {"jobs": jobs})):
        with open(lists[key], "w") as f:
            json.dump(rows, f)
    out = ""
    if exports:
        check_memory()
        _, out = godot("export_clip.gd", "--jobs=" + res(lists["exports"]))
        lost = [e["clip"] for e in exports if not os.path.exists(os.path.join(ROOT, e["out"][6:]))]
        if lost:
            raise Stop("%s could not be written to a file: %s" % (", ".join(lost), " | ".join(out.splitlines()[-3:])))
    check_memory()
    _, out = godot("import_clips_batch.gd", "--spec=" + res(lists["imports"]), "--report=" + res(lists["report"]))
    done = {r["name"] for r in read_json(lists["report"])["results"] if r["ok"]} if os.path.isfile(lists["report"]) else set()
    done &= find_clip.own_clips(cid)[1]
    for clip, name in names.items():
        if name in done:
            print("BROUGHT imported/%s" % name)
    lost = [clip for clip, name in names.items() if name not in done]
    if lost:
        said = [x for x in out.splitlines() if x.startswith("import_clip")] or out.splitlines()
        raise Stop("%s did not go onto this body: %s" % (", ".join(lost), " | ".join(said[-3:])))
    if not os.path.isfile(os.path.join(ROOT, "tools/anim/bodies/%s.json" % cid)):
        do_measure(cid)
    return 0


def do_measure(cid):
    """The hero's arms, face and trunk, so that `plan` can fit the hand gestures (gesture_fit.py)."""
    check_memory()
    path = "tools/anim/bodies/%s.json" % cid
    os.makedirs(os.path.join(ROOT, "tools/anim/bodies"), exist_ok=True)
    code, out = godot("measure_reach.gd", "--model=res://assets/characters/%s/%s_model.tscn" % (cid, cid), "--out=res://" + path)
    if code or "REACH" not in out:
        raise Stop("the body could not be measured: %s" % " | ".join(out.splitlines()[-3:]))


def do_reindex(cid):
    lib = os.path.join(ROOT, "assets/characters", cid, cid + "_anims.res")
    if not os.path.isfile(lib):    # nothing kept yet, but `plan` still needs the body
        do_measure(cid)
        print("%s has no kept clips yet. Its body is measured, so `plan` can fit gestures to it." % cid)
        return 0
    check_memory()
    work = os.path.join(ROOT, "pipeline", cid, "work")
    os.makedirs(work, exist_ok=True)
    dump = os.path.join(work, "kept_motion.json")
    if os.path.exists(dump):
        os.remove(dump)
    _, out = godot("move_clip.gd", "--mode=probe", "--model=res://assets/characters/%s/%s_model.tscn" % (cid, cid), "--lib=" + res(lib), "--dump=" + res(dump))
    if not os.path.exists(dump):
        raise Stop("the kept clips could not be read: %s" % " | ".join(out.splitlines()[-4:]))
    entries = index_own.entries(cid, read_json(dump))
    path = os.path.join(ROOT, "tools/anim/index", "own_%s.json" % cid)
    with open(path, "w", encoding="utf-8") as f:
        f.write("[\n" + ",\n".join(json.dumps(e) for e in entries) + "\n]\n")
    os.remove(dump)
    do_measure(cid)
    print("Indexed %d kept clips in %s. `find` offers them as custom/<name>." % (len(entries), path))
    return 0


def idle_and_weapon(cid, name):
    """-> (the hero's idle clip, the form's WEAPON line or "none")"""
    head = {}
    if os.path.isfile(os.path.join(ROOT, "pipeline", cid, "forms", name + ".form.md")):
        head = load_form(cid, name)[0]
    weapon = head.get("WEAPON") or "none"
    return find_clip.idle_clip(cid), "none" if weapon.startswith("none") else weapon


def where_of(cid, name, spans):
    """-> (what turns seconds into beats and parts, form frames of the hits)"""
    if not os.path.isfile(os.path.join(ROOT, "pipeline", cid, "forms", name + ".form.md")):
        return move_checks.Where(spans), []
    _, rows, _ = load_form(cid, name)
    if not rows:
        return move_checks.Where(spans), []
    return move_checks.Where(spans, find_clip.beats(rows)), [int(c[0]) for c in rows["C"]]


def length_line(where, length, parts):
    """-> ("PASS" or "FAIL", words) comparing the built clip with the form's A rows, or None without a form"""
    if not where.beats:
        return None
    planned = (where.beats[-1]["b"] - where.first) / 60.0
    off = length - planned
    ok = abs(off) <= planned * 0.1
    words = ("length: the built clip is %.2f s, the form's A rows (first to last frame, divided by 60) are %.2f s; at most 10%% apart "
             "(impact freeze frames are in neither number)." % (length, planned))
    if not ok:
        words += "  Fix: %s \"to\" of part %d (the last part) by %.2f s; never change the strike." % ("lower" if off > 0 else "raise", parts, abs(off))
    return "PASS" if ok else "FAIL", words


def do_try(cid, name, moment, work, said=None):
    began = time.time()
    if form_kind(cid, name) == "buff":    # whatever was typed: a buff must never end up in the slot of the hero's light
        said = "buff"
    stamp = os.path.join(work, "passed.json")
    if os.path.exists(stamp):
        os.remove(stamp)
    move, files, recipes = load_move(cid, name)
    problems = lint(move, recipes, moment)
    spans = move_checks.rough_spans(move["parts"], {clip: float(read_json(path).get("length", 0)) for clip, path in recipes.items()}, move.get("blend", 0.15))
    problems += move_checks.join_checks(move, where_of(cid, name, spans)[0] if spans else None)
    if any(level == "FAIL" for level, _ in problems):
        report(name, problems, move["parts"], where_of(cid, name, spans)[0] if spans else None)
        print("Nothing was built. Fix the FIX lines and run try again.")
        return 1
    check_memory()
    mark = fingerprint(files)
    built = build(cid, name, move, recipes, work, problems)
    if built is None:
        report(name, problems, move["parts"], where_of(cid, name, spans)[0] if spans else None)
        return 1
    lib, fastest, length, spans, motion = built
    where, contacts = where_of(cid, name, spans)
    motion["companion_strikes"] = companion_strikes(cid, name)
    found, poses = move_checks.motion_checks(motion, moment, where, contacts, move["parts"])
    problems += found
    hand = hand_span(recipes, spans, fastest)
    camera, seen_by = battle_camera(cid, name, where)
    full, zoom, lo, hi, close, stands = pictures(cid, name, lib, work, fastest, length, hand, camera)
    answered, found = move_look.answers(motion, moment, move_look.Files(
        move, "pipeline/%s/recipes/%s.move.json" % (cid, name), {k: (os.path.relpath(v, ROOT), read_json(v)) for k, v in recipes.items()}, where),
        *idle_and_weapon(cid, name), cameras=stands)
    problems += found
    qa(cid, name, lib, spans, problems, {{"R": "Right", "L": "Left"}[s] for path in recipes.values() for s in read_json(path).get("touch", {})})
    joints(cid, name, lib, spans, problems)
    joints(cid, name, lib, spans, problems)
    said_length = length_line(where, length, len(move["parts"]))
    if said_length and said_length[0] == "FAIL":
        problems.append(said_length)
    ok = report(name, problems, move["parts"], where)
    answered = [name_parts(x, move["parts"], where) for x in answered]
    if said_length and said_length[0] == "PASS":
        print("PASS  " + said_length[1])
    print("\n".join(answered))
    if poses:
        print("What the body does at the end of each beat (compare with the form):")
        print("\n".join("  " + x for x in poses))
    print("Took %.0f s. Length %.2f s. Open ALL pictures with Read (rows: front, side, %s):" % (
        time.time() - began, length, "what the player sees in the battle with the hero enlarged below it" if camera else "from the front and a little aside"))
    if camera:
        print("  third row: " + seen_by)
    print("  whole move:            " + full)
    print("  fastest part %.2f-%.2f: %s" % (lo, hi, zoom))
    if close:
        print("  the hand    %.2f-%.2f: %s" % (hand[1], hand[2], close))
    if ok:
        with open(stamp, "w") as f:
            json.dump({"moment": "buff" if said == "buff" else moment, "files": files, "mark": mark, "lib": fingerprint([lib])}, f)
        print("If the pictures look right: tools/anim/move.sh %s keep %s" % (cid, name))
    return 0 if ok else 1


def form_kind(cid, name):
    """The KIND of the move's form, or None for a move without one."""
    if not os.path.isfile(os.path.join(ROOT, "pipeline", cid, "forms", name + ".form.md")):
        return None
    return load_form(cid, name)[0].get("KIND")


def companion_strikes(cid, name):
    """True when every hit of the move's form is the companion's (C rows with "companion"), so the hero may stand still."""
    if not os.path.isfile(os.path.join(ROOT, "pipeline", cid, "forms", name + ".form.md")):
        return False
    hits = [c for c in (load_form(cid, name)[1] or {}).get("C", []) if len(c) > 3 and c[3] == "hit"]
    return bool(hits) and all(c[1] == "companion" for c in hits)


def hit_note(cid, name):
    """What to do about the hit time of a kept move, as printed lines. A hand-made gesture has the form's own time, and
    detect_hits only finds the stop of an arm, never the flick of a finger."""
    if not os.path.isfile(os.path.join(ROOT, "pipeline", cid, "forms", name + ".form.md")):
        return []
    _, rows, _ = load_form(cid, name)
    contacts = [c for kind in ("release", "hit", "give") for c in (rows or {}).get("C", []) if c[3] == kind]
    if not contacts:
        return []
    beats, frame = find_clip.beats(rows), int(contacts[0][0])
    planned = (frame - beats[0]["a"]) / 60.0
    move, _, recipes = load_move(cid, name)
    spans = move_checks.rough_spans(move["parts"], {c: float(read_json(p).get("length", 0)) for c, p in recipes.items()}, move.get("blend", 0.15)) or []
    # the part that plays at that time; a change into the next part (the third number) still belongs to the part before it
    clip = next((s[4] for s in spans if planned <= s[1] + 0.001), spans[-1][4] if spans else "")
    lead = next((b["lead"] for b in beats if b["a"] < frame <= b["b"]), "")
    if clip in recipes or "finger" in lead:
        why = "%s is a recipe" % clip if clip in recipes else "a finger leads it"
        return ["HIT TIME  from the form, %.2f s (%s). Do not run detect_hits.sh. Write \"hit time from the form\" in the report." % (planned, why)]
    return ["HIT TIME  planned %.2f s. Measure it: tools/anim/detect_hits.sh assets/characters/%s/%s_model.tscn custom/%s --lib=assets/characters/%s/%s_anims.res"
            % (planned, cid, cid, name, cid, cid),
            "  It prints several stops. Compare only the one nearest to %.2f s: within 0.03 s is good." % planned]


def with_custom(text, cid):
    """The model scene's text with the hero's own clip library loaded under the name `custom`: two lines more, nothing else."""
    path = 'res://assets/characters/%s/%s_anims.res' % (cid, cid)
    lines = text.split("\n")
    ext = [i for i, x in enumerate(lines) if x.startswith("[ext_resource ")]
    player = [i for i, x in enumerate(lines) if x.startswith('[node name="AnimationPlayer" type="AnimationPlayer"')]
    if not ext or len(player) != 1 or "libraries/custom" in text:
        raise Stop("%s_model.tscn cannot take the library by itself. Next: stop and report this line." % cid)
    at = player[0] + 1
    while at < len(lines) and lines[at] and not lines[at].startswith(("[", "libraries/imported", "libraries/stock")):
        at += 1
    lines.insert(at, 'libraries/custom = ExtResource("custom_lib")')
    lines.insert(ext[-1] + 1, '[ext_resource type="AnimationLibrary" path="%s" id="custom_lib"]' % path)
    return "\n".join(lines)


def do_keep(cid, name, work):
    stamp = os.path.join(work, "passed.json")
    lib = os.path.join(work, name + ".res")
    if not os.path.isfile(stamp) or not os.path.isfile(lib):
        raise Stop("%s has no passing try. Fix: run try first and get PASS." % name)
    s = read_json(stamp)
    _, files, _ = load_move(cid, name)
    if files != s["files"] or fingerprint(files) != s["mark"] or fingerprint([lib]) != s["lib"]:
        raise Stop("something changed since the last try. Fix: run try again.")
    check_memory()
    into = "assets/characters/%s/%s_anims.res" % (cid, cid)
    scene = os.path.join(ROOT, "assets/characters", cid, cid + "_model.tscn")
    with open(scene, encoding="utf-8", newline="") as f:
        text = f.read()
    wired = None if into in text else with_custom(text, cid)    # stops here when the scene cannot take it, before anything is written
    code, out = godot("move_clip.gd", "--mode=keep", "--from=" + res(lib), "--into=res://" + into, "--clip=" + name)
    kept = [x for x in out.splitlines() if x.startswith(("KEPT ", "move_clip:"))]
    print("\n".join(kept) or "\n".join(out.splitlines()[-5:]))
    if code != 0:
        print("STOP  keep %s: the clip was not saved. Next: stop and report the lines above." % name)
        return 1
    if wired:    # the library was just made (`keep` starts an empty one when there is none)
        with open(scene, "w", encoding="utf-8", newline="") as f:
            f.write(wired)
        print("MADE  %s's own clip library %s and loaded it in %s_model.tscn as `custom`." % (cid, into, cid))
    print("To let `find` offer it for later moves: tools/anim/move.sh %s reindex" % cid)
    clip = '&"custom/%s"' % name
    moment = lint_recipe.ALIASES.get(s["moment"], s["moment"])
    if moment == "buff" or form_kind(cid, name) == "buff":
        print("Saved in %s. The game has no slot for a buff on an ally yet. Change NOTHING in content/skins: %s_light stays as it is." % (into, cid))
        return 0
    if os.path.isfile(os.path.join(ROOT, "pipeline", cid, "forms", name + ".form.md")) and wire_move.is_repeat(load_form(cid, name)[0] or {}):
        print("Saved in %s. It is a repeat look: change NOTHING in content/skins by hand, run wire on its form." % into)
        print("\n".join(hit_note(cid, name)))
        return 0
    print("Saved in %s. To make the game play it, edit content/skins/%s_default.tres (change only these lines):" % (into, cid))
    if moment in ("basic", "light", "heavy", "ultimate"):
        print('  inside move_anims = { ... }:  &"%s_%s": [%s]   (add the line if it is not there)' % (cid, moment, clip))
        extra = {"basic": "anim_attack", "ultimate": "anim_ultimate"}.get(moment)
        if extra:
            print("  %s = %s" % (extra, clip))
    elif moment in ("idle", "defeat"):
        print("  anim_%s = %s" % (moment, clip))
    else:
        print('  inside moments = { ... }:  &"%s": %s   (add `moments = {...}` if it is not there)' % (moment, clip))
        if moment == "light_hit":
            print("  anim_hit = %s" % clip)
    print("\n".join(hit_note(cid, name)))
    return 0


def main(argv=None):
    p = argparse.ArgumentParser(prog="tools/anim/move.sh", description=__doc__,
                                formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("id")
    p.add_argument("command", choices=("form", "find", "plan", "try", "keep", "bring", "show", "reindex"))
    p.add_argument("name", nargs="?", default="")
    p.add_argument("more", nargs="*", default=[], help="bring: more clips")
    p.add_argument("--moment", help=", ".join(lint_recipe.MOMENTS) + "; followup counts as light, buff (on an ally) is checked like light")
    p.add_argument("--pick", action="append", default=[], metavar="BEAT=CLIP")
    p.add_argument("--force", action="store_true", help="not needed any more: plan always refreshes its files")
    p.add_argument("--dry-run", action="store_true", help="plan: print the plan, write nothing")
    p.error = lambda message: p.exit(2, "STOP  %s. Next: check the command's spelling (tools/anim/move.sh --help).\n" % message)
    a = p.parse_args(argv)
    try:
        if not re.fullmatch(r"[a-z0-9_]+", a.id):
            raise Stop("id is lower case letters, numbers, _.")
        if a.more and a.command != "bring":
            raise Stop("%s takes one name." % a.command)
        if a.command in ("form", "find", "plan"):
            if not a.name:
                raise Stop("%s needs the form: pipeline/%s/forms/<Name>.form.md" % (a.command, a.id))
            if not all(re.fullmatch(r"\d+=(\d+|recipe)", x) for x in a.pick):
                raise Stop("--pick is written like 2=3 (beat 2, clip 3 of find) or 2=recipe.")
            picks = {int(x.split("=")[0]): x.split("=")[1] if x.endswith("recipe") else int(x.split("=")[1]) for x in a.pick}
            return do_form(a.id, a.command, a.name, picks, a.dry_run)
        if a.command not in ("bring", "show", "reindex") and not re.fullmatch(r"\w+", a.name):
            raise Stop("Name is letters, numbers, _ (no .json).")
        if not os.path.isfile(os.path.join(ROOT, "assets/characters", a.id, a.id + "_model.tscn")):
            raise Stop("no assets/characters/%s/%s_model.tscn: the character has not been imported." % (a.id, a.id))
        if a.command == "bring":
            return do_bring(a.id, [x for x in [a.name] + a.more if x])
        if a.command == "show":
            return do_show(a.id, a.name)
        if a.command == "reindex":
            return do_reindex(a.id)
        work = os.path.join(ROOT, "pipeline", a.id, "work", "try", a.name)
        os.makedirs(work, exist_ok=True)
        if a.command == "keep":
            return do_keep(a.id, a.name, work)
        moment = "light" if a.moment in ("followup", "buff") else lint_recipe.ALIASES.get(a.moment, a.moment)
        if moment not in lint_recipe.MOMENTS:
            raise Stop("try needs --moment, one of: %s, buff" % ", ".join(lint_recipe.MOMENTS))
        return do_try(a.id, a.name, moment, work, a.moment)
    except (Stop, subprocess.TimeoutExpired) as e:
        if a.command == "bring" and not isinstance(e, WaitMemory):
            print("STOP  FAILED: %s Next: take the next clip `find` gave for that beat; none left: report \"needs import\"." % " ".join(str(e).split("\n")))
        else:
            print(stop_line(a.name or a.command, e))
        return 3 if isinstance(e, WaitMemory) else 2


if __name__ == "__main__":
    sys.exit(main())

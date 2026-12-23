#!/usr/bin/env python3
"""tools/anim/move.sh: try one move safely, then keep it.

  move.sh <id> try <Name> --moment <moment>   check and picture it; writes only in pipeline/<id>/work/
  move.sh <id> keep <Name>                    put the tried clip into the character's library

<Name> is pipeline/<id>/recipes/<Name>.json (a recipe) or <Name>.move.json (parts joined together).
Exit code: 0 PASS, 1 FAIL, 2 could not run.
"""
import argparse
import hashlib
import json
import os
import re
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import lint_recipe  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
MIN_FREE_MB = 2000
MOVE_KEYS = {"parts", "blend", "loop", "hold_end"}
PART_KEYS = {"clip", "from", "to", "speed", "hold", "blend", "swap"}
# QA message -> what to do about it
QA_FIXES = (
    ("inside", "move that hand out (offset z +0.05; right hand x minus, left hand x plus) or turn that UpperArm out."),
    ("foot sinks", "bring Hips_pos y closer to 0."),
    ("below the floor", "bring Hips_pos y closer to 0."),
    ("elbow bends backwards", "LowerArm x must be negative."),
    ("knee bends backwards", "move that FootPos closer to the body."),
    ("bend", "use smaller Spine / Chest / Neck / Head numbers."),
    ("loop does not close", "make the last key equal the first key."),
    ("fast", "look at that moment in the zoomed picture; if it jumps, put those keys further apart."),
    ("pop", "put the keys around that time further apart."),
)


class Stop(Exception):
    pass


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
        if not p["clip"].startswith("imported/"):
            path = recipe_path(cid, p["clip"])
            if not path:
                raise Stop("part %r is not a recipe. Fix: a part is a recipe name or imported/<clip name>." % p["clip"])
            recipes[p["clip"]] = path
    files += sorted(recipes.values())
    if any(p["clip"].startswith("imported/") for p in parts):
        files.append(os.path.join(ROOT, "assets/characters", cid, cid + "_imported.res"))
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
                raise Stop("not enough free memory to start Godot (%d MB free). Wait, then run this again."
                           % (int(line.split()[1]) // 1024))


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
    spec = {"name": name, "loop": move.get("loop", False), "parts": []}
    if "blend" in move:
        spec["blend"] = move["blend"]
    for p in move["parts"]:
        clip = p["clip"]
        real = clip.startswith("imported/")
        lib = "res://assets/characters/%s/%s_imported.res" % (cid, cid) if real else res(parts_lib)
        spec["parts"].append(dict(p, clip=clip.split("/", 1)[1] if real else clip, lib=lib))
    spec_file = os.path.join(work, "spec.json")
    with open(spec_file, "w") as f:
        json.dump(spec, f)
    code, out = godot("move_clip.gd", "--mode=make", "--model=" + model, "--spec=" + res(spec_file), "--out=" + res(out_lib))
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
    return out_lib, fastest or 0.0, length, spans


def qa(cid, name, lib, spans, problems):
    _, out = godot("qa_library.gd", "--model", "res://assets/characters/%s/%s_model.tscn" % (cid, cid),
                   "--lib", res(lib), "--clips", name)
    if "SUMMARY:" not in out:
        raise Stop("the number check did not finish: %s" % " | ".join(out.splitlines()[-5:]))
    for line in out.splitlines():
        m = re.match(r"(FAIL|WARN)\s+%s\s+(.*)" % re.escape(name), line)
        if m:
            level, text = m.group(1), m.group(2)
            fix = next((f for key, f in QA_FIXES if key in text), "look at that moment in the pictures.")
            when = re.search(r"at (\d+\.\d+)s\)", text)
            for i, (a, b, c, real, clip) in enumerate(spans if when else []):
                t = float(when.group(1))
                if a <= t <= b and real:
                    level, fix = "WARN", ("it is inside the real clip %s as made; only if the pictures look wrong, "
                                          "cut it with 'from'/'to'." % clip)
                elif b < t < c:
                    fix = ("it is in the blend between part %d and %d: change 'to' / 'from' there so the two poses "
                           "are closer, or raise \"blend\"." % (i + 1, i + 2))
            problems.append((level, text + "  Fix: " + fix))


def pictures(cid, name, lib, work, fastest, length):
    full = os.path.join(work, name + "_full.png")
    zoom = os.path.join(work, name + "_fast.png")
    lo = max(0.0, min(fastest - 0.25, length - 0.4))
    for path, frames, extra in ((full, 12 if length > 2.0 else 8, []),
                                (zoom, 8, ["--from=%.2f" % lo, "--to=%.2f" % min(length, lo + 0.4)])):
        if os.path.exists(path):
            os.remove(path)
        p = subprocess.run([os.path.join(ROOT, "tools/anim/sheet.sh"), "assets/characters/%s/%s_model.tscn" % (cid, cid),
                            os.path.relpath(lib, ROOT), name, os.path.relpath(path, ROOT), str(frames), "front,side", *extra],
                           cwd=ROOT, capture_output=True, text=True, errors="replace", timeout=600)
        if not os.path.exists(path):
            raise Stop("no picture was made: %s" % " | ".join((p.stdout + p.stderr).splitlines()[-4:]))
    return full, zoom, lo, min(length, lo + 0.4)


def report(name, problems):
    seen = list(dict.fromkeys(problems))
    fails = [t for level, t in seen if level == "FAIL"]
    warns = [t for level, t in seen if level == "WARN"]
    print("%s  %s: %d problem(s) to fix, %d thing(s) to look at" % ("FAIL" if fails else "PASS", name, len(fails), len(warns)))
    for t in fails:
        print("  FIX  " + t)
    for t in warns[:8]:
        print("  LOOK " + t)
    if len(warns) > 8:
        print("  (%d more LOOK lines not shown)" % (len(warns) - 8))
    return not fails


def do_try(cid, name, moment, work):
    stamp = os.path.join(work, "passed.json")
    if os.path.exists(stamp):
        os.remove(stamp)
    move, files, recipes = load_move(cid, name)
    problems = lint(move, recipes, moment)
    if any(level == "FAIL" for level, _ in problems):
        report(name, problems)
        print("Nothing was built. Fix the FIX lines and run try again.")
        return 1
    check_memory()
    mark = fingerprint(files)
    built = build(cid, name, move, recipes, work, problems)
    if built is None:
        report(name, problems)
        return 1
    lib, fastest, length, spans = built
    qa(cid, name, lib, spans, problems)
    full, zoom, lo, hi = pictures(cid, name, lib, work, fastest, length)
    ok = report(name, problems)
    print("Length %.2f s. Open BOTH pictures with Read (top row front, bottom row side):" % length)
    print("  whole move:            " + full)
    print("  fastest part %.2f-%.2f: %s" % (lo, hi, zoom))
    if ok:
        with open(stamp, "w") as f:
            json.dump({"moment": moment, "files": files, "mark": mark, "lib": fingerprint([lib])}, f)
        print("If the pictures look right: tools/anim/move.sh %s keep %s" % (cid, name))
    return 0 if ok else 1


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
    with open(os.path.join(ROOT, "assets/characters", cid, cid + "_model.tscn")) as f:
        if into not in f.read():
            raise Stop("the model does not load %s yet. Fix: run tools/pipeline.sh anims %s ONCE (only for a "
                       "character without this file), then keep again." % (into, cid))
    code, out = godot("move_clip.gd", "--mode=keep", "--from=" + res(lib), "--into=res://" + into, "--clip=" + name)
    kept = [x for x in out.splitlines() if x.startswith(("KEPT ", "move_clip:"))]
    print("\n".join(kept) or "\n".join(out.splitlines()[-5:]))
    if code != 0:
        return 1
    clip = '&"custom/%s"' % name
    moment = lint_recipe.ALIASES.get(s["moment"], s["moment"])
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
    return 0


def main(argv=None):
    p = argparse.ArgumentParser(prog="tools/anim/move.sh", description=__doc__,
                                formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("id")
    p.add_argument("command", choices=("try", "keep"))
    p.add_argument("name")
    p.add_argument("--moment", help=", ".join(lint_recipe.MOMENTS))
    a = p.parse_args(argv)
    try:
        if not re.fullmatch(r"[a-z0-9_]+", a.id) or not re.fullmatch(r"\w+", a.name):
            raise Stop("id is lower case letters, numbers, _; Name is letters, numbers, _ (no .json).")
        if not os.path.isfile(os.path.join(ROOT, "assets/characters", a.id, a.id + "_model.tscn")):
            raise Stop("no assets/characters/%s/%s_model.tscn: the character has not been imported." % (a.id, a.id))
        work = os.path.join(ROOT, "pipeline", a.id, "work", "try", a.name)
        os.makedirs(work, exist_ok=True)
        if a.command == "keep":
            return do_keep(a.id, a.name, work)
        if lint_recipe.ALIASES.get(a.moment, a.moment) not in lint_recipe.MOMENTS:
            raise Stop("try needs --moment, one of: %s" % ", ".join(lint_recipe.MOMENTS))
        return do_try(a.id, a.name, lint_recipe.ALIASES.get(a.moment, a.moment), work)
    except (Stop, subprocess.TimeoutExpired) as e:
        print("FAIL  %s: %s" % (a.name, e))
        return 2


if __name__ == "__main__":
    sys.exit(main())

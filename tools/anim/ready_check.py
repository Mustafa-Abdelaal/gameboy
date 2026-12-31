#!/usr/bin/env python3
"""Can this character go into the game? Run it through tools/anim/ready_check.sh.

    tools/anim/ready_check.sh <id> [--moves] [--no-overview] [--no-rehearsal] [--out-dir DIR]

--moves prints only the "custom moves" section (can this hero get his own moves?); exit code 1 when a required line
there is MISSING. Without it the section comes after the game checks and does not change the exit code.
Checks, each printed as PASS / WARN / FAIL: the model scene loads and has an AnimationPlayer; the skin
content/skins/<id>_default.tres exists; every clip the skin names (anim_idle, anim_attack, anim_hit, anim_defeat,
anim_ultimate, every move_anims entry ...) exists in the model's libraries; qa_library.gd passes on those clips; every
attack clip has hit marks (content/clip_marks/<id>.tres or _stock.tres; none yet = WARN); no joint past its limit (clip_check.py: a clip the skin plays
FAILs, a game's own unchanged clip or one it does not play only WARNs); docs/assets/<id>.md (or a row in
another file in docs/assets/) lists the character. Also one overview picture: one frame of each slot clip in a grid, labelled with the slot name.
Exit code 1 when any check FAILs.
"""
import json
import os
import re
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))    # run with python3 -I
import clip_check  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
ORDER = ["anim_idle", "anim_attack", "anim_hit", "anim_defeat", "anim_victory", "anim_ultimate"]
ATTACK_SLOTS = ("anim_attack", "anim_ultimate")
TEMPERS = ("", "relaxed", "cool", "playful", "fierce", "frantic")    # "" = from the form's FEEL word
MIN_FREE_MB = 5000
LOW_MEMORY = "not enough memory now, try again: under %d MB free" % MIN_FREE_MB


def godot(args):
    r = subprocess.run([os.path.join(ROOT, "tools", "godot.sh"), "headless"] + args, capture_output=True, text=True, cwd=ROOT)
    return (r.stdout + r.stderr).replace("\r", "")


def parse_marks(path):
    """clip key -> number of marks, from a ClipMarks .tres (read as text, so it works before the class exists)."""
    if not os.path.exists(path):
        return None
    text = open(path).read()
    out = {}
    for m in re.finditer(r'"([^"]+)"\s*:\s*PackedFloat32Array\(([^)]*)\)', text):
        out[m.group(1)] = len([x for x in m.group(2).split(",") if x.strip()])
    return out


def read(*parts):
    path = os.path.join(ROOT, *parts)
    if not os.path.isfile(path):
        return ""
    with open(path, encoding="utf-8") as f:
        return f.read()


def free_mb():
    m = re.search(r"^MemAvailable:\s+(\d+)", open("/proc/meminfo").read(), re.M)
    return int(m[1]) // 1024 if m else 0


def rehearse(cid):
    """-> "" when the hero practises alone in the real battle (headless) without trouble, else what went wrong."""
    r = subprocess.run([os.path.join(ROOT, "tools", "godot.sh"), "headless", "--quit-after", "300", "res://game/battle/battle.tscn", "--",
                        "--rehearse=" + cid, "--rehearse-move=basic"], capture_output=True, text=True, errors="replace", cwd=ROOT, timeout=240)
    out = (r.stdout + r.stderr).replace("\r", "")
    bad = [l for l in out.splitlines() if "rehearsal:" in l or "SCRIPT ERROR" in l]
    return bad[0].strip() if bad else ("Godot exit code %d" % r.returncode if r.returncode else "")


def idle_rule(cid):
    """The idle the move tools would use (find_clip.idle_clip, their own rule)."""
    if HERE not in sys.path:    # python3 -I leaves the script's folder out
        sys.path.insert(0, HERE)
    import find_clip
    return find_clip.idle_clip(cid)


def move_checks(cid, info, rehearsal=True):
    """-> [(state, required, name, detail)]; state is PASS, MISSING or SKIP. detail of MISSING = what fixes it."""
    rows = []

    def add(ok, required, name, good, fix):
        rows.append(("PASS" if ok else "MISSING", required, name, good if ok else fix))
    skin = read("content", "skins", cid + "_default.tres")
    path = "pipeline/%s/hero.json" % cid
    try:
        hero = json.loads(read(path) or "{}")
    except ValueError:
        hero = {}
    scene = read("assets", "characters", cid, cid + "_model.tscn")
    own = cid + "_anims.res" in scene
    add(own or "libraries/custom" not in scene, True, "own clips", "library `custom`" if own else "none yet: `keep` makes it",
        "%s_model.tscn loads another library as `custom`: stop and report" % cid)
    add(hero, True, "settings file", path, "tools/pipeline.sh hero %s  (writes %s)" % (cid, path))
    libs = {ln: {c["name"] for c in v["clips"]} for ln, v in info["libs"].items()}
    try:
        idle = idle_rule(cid)
    except Exception as e:    # the move tools are broken, not the hero
        idle = None
        rows.append(("SKIP", True, "idle", "tools/anim/find_clip.py could not be asked: %s" % e))
    else:
        lib, _, name = (idle or "").rpartition("/")
        add(idle and name in libs.get(lib, ()), True, "idle", idle,
            "no idle the move tools accept (an imported/ clip). Run: tools/pipeline.sh idle %s" % cid)
    temper = hero.get("temper")
    say = lambda key: "%s%s" % (hero.get(key), " (default, please check: %s)" % path if key in hero.get("_defaults", ()) else "")
    add(temper in TEMPERS, True, "temper", temper or "from the form's FEEL word", 'set "temper" in %s to "" or one of %s' % (path, ", ".join(TEMPERS[1:])))
    add(hero.get("acting_hand") in ("right", "left"), True, "acting hand", say("acting_hand"), 'set "acting_hand" in %s to right or left' % path)
    add(hero.get("face_can_show") in (True, False), False, "face can be shown", "yes" if hero.get("face_can_show") else "no: build no face shot",
        'look at the head (pipeline/%s/work/inspect_renders/front.png or tools/viewer.sh %s), then set "face_can_show" in %s to true or false' % (cid, cid, path))
    family = hero.get("run_clips")
    women = json.loads(read("tools", "anim", "clip_sources.json") or "{}").get("women", [])
    add(family == ("female" if cid in women else "male"), True, "run clips", say("run_clips"),
        'set "run_clips" in %s to male or female; a female hero also goes in "women" in tools/anim/clip_sources.json' % path)
    if hero.get("sword_side"):
        add(hero["sword_side"] in ("right", "left"), False, "sword side", say("sword_side"), 'set "sword_side" in %s to right or left, or take it out: he has no sword' % path)
    add(read("tools", "anim", "bodies", cid + ".json"), True, "body measured", "tools/anim/bodies/%s.json" % cid, "tools/anim/move.sh %s reindex" % cid)
    kept = sorted(n for n in libs.get("custom", ()) if n.lower().startswith(cid.lower() + "_") and not n.endswith("Idle"))
    try:
        listed = len(json.loads(read("tools", "anim", "index", "own_%s.json" % cid) or "[]"))
    except ValueError:
        listed = 0
    add(listed or not kept, False, "clip index", "%d of his own clips measured, %d of them kept moves" % (listed, len(kept)) if listed else "none yet, and no kept move to measure",
        "tools/anim/move.sh %s reindex" % cid)
    has_weapon = "weapon_scene" in skin or os.path.isfile(os.path.join(ROOT, "pipeline", cid, "clip_weapons.json"))
    weapons = os.path.isfile(os.path.join(ROOT, "pipeline", cid, "weapons.json"))
    add(weapons or not has_weapon, False, "weapon places", "pipeline/%s/weapons.json" % cid if weapons else "no weapon to move",
        "write pipeline/%s/weapons.json (copy pipeline/gintoki/weapons.json), then tools/anim/weapons.sh %s" % (cid, cid))
    add(os.path.isfile(os.path.join(ROOT, "assets", "characters", cid, cid + "_face.res")), False, "face shapes", "%s_face.res" % cid,
        "write pipeline/%s/face_shapes.json, then tools/anim/face_shapes.sh %s (docs/pipeline/face-expressions.md)" % (cid, cid))
    for field, what in (("soot_meshes", "soot"), ("hat_bones", "crooked hat")):
        add(re.search(r"^%s = " % field, skin, re.M), False, what, field + " in the skin",
            "only for a hero who gets this joke: name %s in content/skins/%s_default.tres (see alice_default.tres)" % (field, cid))
    if not read("content", "characters", cid + ".tres"):
        add(False, True, "rehearsal", "", "no content/characters/%s.tres: the owner designs stats and moves, then tools/pipeline.sh wire %s" % (cid, cid))
    elif not rehearsal or free_mb() < MIN_FREE_MB:
        rows.append(("SKIP", True, "rehearsal", "not run (%s)" % ("--no-rehearsal" if not rehearsal else LOW_MEMORY)))
    else:
        said = rehearse(cid)
        add(not said, True, "rehearsal", "--rehearse=%s plays in the real battle" % cid, said)
    return rows


def print_moves(cid, rows):
    """Indented, so the tools that read this output's PASS/WARN/FAIL lines do not count them. -> required lines MISSING"""
    print("custom moves:")
    for state, required, name, detail in rows:
        print("  %-7s  %-8s  %-18s %s" % (state, "required" if required else "optional", name, detail))
    missing = sum(1 for r in rows if r[0] == "MISSING" and r[1])
    skipped = sum(1 for r in rows if r[0] == "SKIP" and r[1])
    low = skipped == 1 and any(r[0] == "SKIP" and LOW_MEMORY in r[3] for r in rows)
    print("custom moves %s: %s" % (cid, "NOT READY (%d required MISSING)" % missing if missing else
                                  "NOT PROVEN: not enough memory now, try again (nothing is wrong with the hero)" if low else
                                  "NOT PROVEN (%d required check(s) skipped)" % skipped if skipped else "READY"))
    return missing


def main(argv):
    args = [a for a in argv if not a.startswith("--")]
    opt_out = None
    if "--out-dir" in argv:
        opt_out = argv[argv.index("--out-dir") + 1]
        args.remove(opt_out)
    if len(args) != 1:
        print(__doc__)
        return 2
    cid = args[0]
    outdir = os.path.abspath(opt_out or os.path.join(ROOT, "reports", "ready_check", cid))
    os.makedirs(outdir, exist_ok=True)
    results = []

    def res(level, name, detail=""):
        results.append((level, name, detail))
        print("%-4s  %-28s %s" % (level, name, detail), flush=True)

    out = godot(["--script", "res://tools/anim/ready_check.gd", "--", "--id=" + cid])
    info = None
    for line in out.splitlines():
        if line.startswith("RC_JSON "):
            info = json.loads(line[8:])
    if info is None:
        res("FAIL", "godot facts", "ready_check.gd printed nothing; run `tools/godot.sh headless --script res://tools/anim/ready_check.gd -- --id=%s` and read the errors" % cid)
        return 1
    if "--moves" in argv:
        return 1 if print_moves(cid, move_checks(cid, info, "--no-rehearsal" not in argv)) else 0
    # 1. model
    if not info["model_path"]:
        res("FAIL", "model scene", "assets/characters/%s/%s_model.tscn not found. Run: tools/pipeline.sh model %s" % (cid, cid, cid))
        return 1
    if not info["model_loads"]:
        res("FAIL", "model scene", "%s does not load" % info["model_path"])
        return 1
    if info["players"] < 1:
        res("FAIL", "model AnimationPlayer", "the model scene has no AnimationPlayer. Run: tools/pipeline.sh model %s --redo" % cid)
    else:
        n = sum(len(v["clips"]) for v in info["libs"].values())
        res("PASS", "model scene", "%s loads, AnimationPlayer with %d libraries (%s), %d clips" % (info["model_path"], len(info["libs"]), ", ".join(info["libs"]), n))
    # 2. skin
    if not info["skin_exists"]:
        res("FAIL", "skin", "%s is missing. Run: tools/pipeline.sh wire %s" % (info["skin_path"], cid))
    elif not info["skin_loads"]:
        res("FAIL", "skin", "%s does not load" % info["skin_path"])
    else:
        res("PASS", "skin", info["skin_path"])
    # 3. slot clips exist
    clips_of = {ln: {c["name"]: c["length"] for c in v["clips"]} for ln, v in info["libs"].items()}

    def exists(full):
        lib, _, name = full.rpartition("/")
        return name in clips_of.get(lib, {})
    slots = []        # (slot label, full clip, is attack)
    for k in sorted(info["slots"], key=lambda s: ORDER.index(s) if s in ORDER else 99):
        v = info["slots"][k]
        if v:
            slots.append((k[5:], v, k in ATTACK_SLOTS))
        elif k in ("anim_idle", "anim_attack", "anim_hit", "anim_defeat"):
            res("WARN", "slot " + k, "not set in the skin (the battle falls back to tween motion)")
    for mv, lst in info["move_anims"].items():
        for c in lst:
            slots.append(("move " + mv, c, True))
    missing = [(s, c) for s, c, _ in slots if not exists(c)]
    if info["skin_loads"]:
        if missing:
            for s, c in missing:
                res("FAIL", "clip " + s, "'%s' is not in the model's libraries (have: %s)" % (c, ", ".join(sorted(info["libs"]))))
        else:
            res("PASS", "slot clips exist", "%d clip(s) named by the skin all exist" % len({c for _, c, _ in slots}))
    # 4. QA on the slot clips
    verdict = {}
    by_lib = {}
    for s, c, _ in slots:
        if exists(c):
            lib, _, name = c.rpartition("/")
            by_lib.setdefault(lib, set()).add(name)
    for lib, names in by_lib.items():
        path = info["libs"][lib]["path"] or ""
        if not path.startswith("res://"):
            res("WARN", "QA library " + lib, "library is not a saved file, QA skipped")
            continue
        q = godot(["--script", "res://tools/anim/qa_library.gd", "--", "--model", info["model_path"], "--lib", path, "--clips", ",".join(sorted(names))])
        for line in q.splitlines():
            m = re.match(r"^(PASS|WARN|FAIL)\s+(\S+)\s+(.*)$", line)
            if m:
                lv, clip, msg = m.groups()
                cur = verdict.setdefault(lib + "/" + clip, ["PASS", []])
                if lv == "FAIL" or (lv == "WARN" and cur[0] == "PASS"):
                    cur[0] = lv
                if lv != "PASS":
                    cur[1].append(msg)
    if slots and info["skin_loads"]:
        bad = {c: v for c, v in verdict.items() if v[0] != "PASS"}
        worst = "FAIL" if any(v[0] == "FAIL" for v in bad.values()) else ("WARN" if bad else "PASS")
        if not bad:
            res("PASS", "QA on slot clips", "%d clip(s) checked, no problem" % len(verdict))
        for c, v in sorted(bad.items()):
            res(v[0], "QA " + c, "; ".join(v[1])[:150])
    # 4b. joint limits on every finished clip (clip_check.py)
    clips, err = clip_check.measure(cid, run=godot)
    if clips is None:
        res("WARN", "joint limits", "not checked: " + err[-200:])
    else:
        for row in clip_check.ready_rows(cid, {c for _, c, _ in slots} | clip_check.played(cid), clips):
            res(*row)
    # 5. hit marks
    own = parse_marks(os.path.join(ROOT, "content", "clip_marks", cid + ".tres"))
    stock = parse_marks(os.path.join(ROOT, "content", "clip_marks", "_stock.tres"))
    attack = sorted({c for _, c, a in slots if a})
    if not attack:
        res("INFO", "hit marks", "the skin has no attack clips")
    elif own is None and stock is None:
        res("WARN", "hit marks", "no hit marks: content/clip_marks/%s.tres and _stock.tres do not exist (yet)" % cid)
    else:
        def has_mark(c):
            bare = c.rpartition("/")[2]
            for d in (own or {}, stock or {}):
                if d.get(c, 0) > 0 or d.get(bare, 0) > 0:
                    return True
            return False
        nomark = [c for c in attack if not has_mark(c)]
        if nomark:
            res("WARN", "hit marks", "no hit marks for: %s (content/clip_marks/%s.tres)" % (", ".join(nomark), cid))
        else:
            res("PASS", "hit marks", "all %d attack clip(s) have marks" % len(attack))
    # 6. the asset list: docs/assets/<id>.md, or a row naming him in another file there
    names = {cid.lower(), cid.replace("_", " ").lower()}
    dn = re.sub(r"\s*\(.*\)\s*$", "", info.get("display_name", "")).strip().lower()
    if dn:
        names.add(dn)
    rows = {}
    adir = os.path.join(ROOT, "docs", "assets")
    for f in sorted(os.listdir(adir)) if os.path.isdir(adir) else []:
        if f.endswith(".md"):
            with open(os.path.join(adir, f), encoding="utf-8") as fh:
                # table rows only: not the title line or the table header
                rows[f] = "\n".join(l for l in fh.read().lower().splitlines() if l.startswith("| ") and not l.startswith("| file or folder |"))
    own = cid + ".md"
    if rows.get(own):
        res("PASS", "asset list", "docs/assets/%s has rows" % own)
    elif any(n and n in text for n in names for text in rows.values()):
        res("PASS", "asset list", "a row in docs/assets/ mentions him")
    else:
        res("WARN", "asset list", "no row mentions '%s'. Add the source, author and license to docs/assets/%s (CLAUDE.md, Assets)" % (cid, own))
    # 7. overview picture
    if "--no-overview" not in argv and slots:
        items = []
        for s, c, _ in slots:
            v = verdict.get(c, ["FAIL" if not exists(c) else "INFO", []])
            items.append({"clip": c, "label": "%s: %s" % (s, c), "verdict": v[0], "t": 0.35})
        spec = os.path.join(outdir, "overview_spec.json")
        prefix = os.path.join(outdir, "slots")
        for f in os.listdir(outdir):
            if f.startswith("slots_") and f.endswith(".png"):
                os.remove(os.path.join(outdir, f))
        json.dump({"model": info["model_path"], "layout": "grid", "cols": 4, "per_image": 12, "cell": [260, 360], "out": prefix,
                   "title": "%s: one frame of each slot clip" % cid, "items": items}, open(spec, "w"))
        r = subprocess.run([os.path.join(ROOT, "tools", "anim", "overview.sh"), spec], capture_output=True, text=True)
        imgs = [l.split(" ", 1)[1] for l in r.stdout.splitlines() if l.startswith("OVERVIEW ")]
        for im in imgs:
            print("OVERVIEW " + im)
        if not imgs:
            res("WARN", "overview picture", "could not be made: " + (r.stdout + r.stderr)[-300:])
    print_moves(cid, move_checks(cid, info, "--no-rehearsal" not in argv))
    fails = sum(1 for r in results if r[0] == "FAIL")
    warns = sum(1 for r in results if r[0] == "WARN")
    print("%s: %s  (%d FAIL, %d WARN)" % (cid, "NOT READY" if fails else ("READY (with warnings)" if warns else "READY"), fails, warns))
    return 1 if fails else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))

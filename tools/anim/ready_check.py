#!/usr/bin/env python3
"""Can this character go into the game? Run it through tools/anim/ready_check.sh.

    tools/anim/ready_check.sh <id> [--no-overview] [--out-dir DIR]

Checks, each printed as PASS / WARN / FAIL: the model scene loads and has an AnimationPlayer; the skin
content/skins/<id>_default.tres exists; every clip the skin names (anim_idle, anim_attack, anim_hit, anim_defeat,
anim_ultimate, every move_anims entry ...) exists in the model's libraries; qa_library.gd passes on those clips; every
attack clip has hit marks (content/clip_marks/<id>.tres or _stock.tres; none yet = WARN); docs/assets.md mentions the
character. Also one overview picture: one frame of each slot clip in a grid, labelled with the slot name.
Exit code 1 when any check FAILs.
"""
import json
import os
import re
import subprocess
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
ORDER = ["anim_idle", "anim_attack", "anim_hit", "anim_defeat", "anim_victory", "anim_ultimate"]
ATTACK_SLOTS = ("anim_attack", "anim_ultimate")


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
    # 6. docs/assets.md
    names = {cid.lower(), cid.replace("_", " ").lower()}
    dn = re.sub(r"\s*\(.*\)\s*$", "", info.get("display_name", "")).strip().lower()
    if dn:
        names.add(dn)
    docs = open(os.path.join(ROOT, "docs", "assets.md")).read().lower() if os.path.exists(os.path.join(ROOT, "docs", "assets.md")) else ""
    hit = [n for n in names if n and n in docs]
    if hit:
        res("PASS", "docs/assets.md", "mentions '%s'" % hit[0])
    else:
        res("WARN", "docs/assets.md", "no row mentions '%s'. Add the source, author and license (CLAUDE.md, Assets)" % cid)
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
    fails = sum(1 for r in results if r[0] == "FAIL")
    warns = sum(1 for r in results if r[0] == "WARN")
    print("%s: %s  (%d FAIL, %d WARN)" % (cid, "NOT READY" if fails else ("READY (with warnings)" if warns else "READY"), fails, warns))
    return 1 if fails else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))

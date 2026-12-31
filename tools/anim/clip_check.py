#!/usr/bin/env python3
"""Do a hero's finished clips keep the joints within their limits, whatever made them?

    tools/anim/clip_check.py <hero> [--clips lib/Name,...] [--report FILE.json]

Plays every clip of the hero's model (one Godot start) and names clip, time and joint of each fault. Limits:
move_limits.json "joints". A clip that comes unchanged from a game's own files only warns. Exit code 1 when any
clip FAILs, 2 when the check could not run.
"""
import glob
import json
import os
import re
import subprocess
import sys

ARM_JOINTS = re.compile("elbow|wrist|shoulder|arm")
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))


def read_json(path):
    try:
        with open(path, encoding="utf-8") as f:
            return json.load(f)
    except (OSError, ValueError):
        return {}


def game_clips(cid, root=ROOT):
    """-> test(clip, joint): is this joint of this clip as the game made it? Not when anything of ours made the clip:
    built or kept (custom/), Mixamo (stock/, Mix_), a shared dance, joined, turned by hand (fixes.json) or run through a
    script of ours after the import. A clip whose arms were moved to fit a body (--fit-body, the clearance list in
    fixes.json) keeps the game's trunk and legs, so only its arm joints count as ours."""
    folder = os.path.join(root, "pipeline", cid)
    imports = read_json(os.path.join(folder, "clips.json")).get("clips", {})
    joined = set(read_json(os.path.join(folder, "joins.json")).get("joins", {}))
    fixes = read_json(os.path.join(folder, "fixes.json"))
    arms_moved = set(fixes.get("clearance", []))
    turned = {r["clip"] for rows in fixes.values() if isinstance(rows, list) for r in rows if isinstance(r, dict) and "clip" in r}

    def unchanged(clip, joint=""):
        lib, _, name = clip.rpartition("/")
        if lib != "imported" or name in joined or name in turned or name.startswith("Mix_"):
            return False
        entry = imports.get(name)
        if entry is None:    # no import on record: only the game's own naming shows where it came from
            if not name.startswith("Ani_"):
                return False
            entry = {}
        said = "%s %s" % (entry.get("source_file", ""), entry.get("redo", ""))
        if "assets/animations/" in said or "--script" in said:
            return False
        moved = name in arms_moved or entry.get("options", {}).get("fit-body")
        return not (moved and ARM_JOINTS.search(joint))
    return unchanged


def played(cid):
    """The clips named by any skin that wears this model (one hero's skins can use several models)."""
    out = set()
    for path in glob.glob(os.path.join(ROOT, "content", "skins", "*.tres")):
        with open(path, encoding="utf-8") as f:
            said = f.read()
        if "/%s_model.tscn\"" % cid in said:
            out |= set(re.findall(r'&"((?:imported|custom|stock)/[^"]+)"', said))
    return out


def measure(cid, clips=None, lib=None, run=None):
    """-> [{"clip", "length", "faults"}], or None and the last lines Godot said. run: ready_check's godot()."""
    args = ["--script", "res://tools/anim/clip_check.gd", "--", "--id=" + cid]
    if clips:
        args.append("--clips=" + ",".join(clips))
    if lib:
        args.append("--lib=" + lib)
    if run:
        return parse(run(args))
    r = subprocess.run([os.path.join(ROOT, "tools", "godot.sh"), "headless"] + args, capture_output=True, text=True,
                       errors="replace", cwd=ROOT)
    return parse((r.stdout + r.stderr).replace("\r", ""))


def parse(out):
    lines = out.splitlines()
    if not any(l.startswith("CC_DONE ") for l in lines) or "SCRIPT ERROR" in out:
        return None, " | ".join(lines[-5:])
    return [json.loads(l[8:]) for l in lines if l.startswith("CC_CLIP ")], ""


def over_by(fault):
    """How bad: the worst value as a share of its limit."""
    return fault["value"] / fault["limit"]


def line(fault):
    seconds = sum(b - a for a, b, _ in fault["ranges"])
    return "%s %.0f deg (limit %d) at %.2fs%s" % (fault["joint"], fault["value"], fault["limit"], fault["time"],
                                                  ", over for %.1fs" % seconds if seconds >= 0.1 else "")


def verdicts(clips, unchanged):
    """-> [(level, clip, faults worst first, is a game's own clip)], worst clip first."""
    out = []
    for c in clips:
        if not c["faults"]:
            continue
        faults = sorted(c["faults"], key=lambda f: (f["level"] != "FAIL", -over_by(f)))
        game = all(unchanged(c["clip"], f["joint"]) for f in faults)
        level = "FAIL" if any(f["level"] == "FAIL" and not unchanged(c["clip"], f["joint"]) for f in faults) else "WARN"
        out.append((level, c["clip"], faults, game))
    return sorted(out, key=lambda v: (v[0] != "FAIL", -over_by(v[2][0])))


def ready_rows(cid, used, clips):
    """-> ready_check's rows (level, name, detail). used: the clips the skin plays. Only those can FAIL."""
    found = verdicts(clips, game_clips(cid))
    rows = [(level, "joints " + clip, "; ".join(line(f) for f in faults[:3]) + (" (the game's own clip)" if game else ""))
            for level, clip, faults, game in found if clip in used]
    rest = sum(1 for v in found if v[1] not in used)
    if rest:
        rows.append(("WARN", "joints, clips not played", "%d clip(s) the skin does not play are over a limit: tools/anim/clip_check.py %s" % (rest, cid)))
    return rows or [("PASS", "joint limits", "%d clip(s) checked" % len(clips))]


def main(argv):
    args, opts = list(argv), {}
    for name in ("--clips", "--report"):
        if name in args:
            i = args.index(name)
            opts[name] = args[i + 1]
            del args[i:i + 2]
    if len(args) != 1:
        print(__doc__)
        return 2
    cid = args[0]
    clips, err = measure(cid, opts.get("--clips", "").split(",") if "--clips" in opts else None)
    if clips is None:
        print("STOP  %s: the clips could not be checked: %s" % (cid, err))
        return 2
    found = verdicts(clips, game_clips(cid))
    for level, clip, faults, game in found:
        print("%-4s  %s%s: %s" % (level, clip, " (the game's own clip)" if game else "", "; ".join(line(f) for f in faults)))
    fails = sum(1 for v in found if v[0] == "FAIL")
    print("%s: %d clips checked, %d FAIL, %d WARN" % (cid, len(clips), fails, len(found) - fails))
    if "--report" in opts:
        with open(opts["--report"], "w") as f:
            json.dump({"hero": cid, "clips": clips, "verdicts": [[l, c, x, g] for l, c, x, g in found]}, f)
    return 1 if fails else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))

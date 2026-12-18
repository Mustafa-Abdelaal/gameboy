#!/usr/bin/env python3
"""Test helper for the one-command import: copy a finished hero's hand choices into a scratch hero, or take them out again.

    python3 -I tools/pipeline/hsr_replay.py <source id> <scratch id>            put the source's hand choices in the scratch manifest
    python3 -I tools/pipeline/hsr_replay.py <source id> <scratch id> --clear    remove them (the "fresh" run: only guesses)

Copied from pipeline/<source>/manifest.json: root_motion, trim, in_place, exclude_bones, borrowed_moments, and the list of clips
the source's imported library holds (as hsr.clips of the scratch manifest); also pipeline/<source>/cloth.json. Each copied key is
marked "hand" in decided_by, so the steps keep it. --clear removes the same keys, cloth.json, the guesses file and the
scratch library, and sets hsr.clips back to every Ani_* clip of the export. Standard library only.
"""
import json
import os
import re
import subprocess
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
KEYS = ("root_motion", "trim", "in_place", "exclude_bones", "borrowed_moments")


def main(argv):
    if len(argv) < 2:
        print(__doc__)
        return 2
    src, dst, clear = argv[0], argv[1], "--clear" in argv
    sm = json.load(open(os.path.join(ROOT, "pipeline", src, "manifest.json")))
    dpath = os.path.join(ROOT, "pipeline", dst, "manifest.json")
    dm = json.load(open(dpath))
    by = dm.setdefault("decided_by", {})
    for k in KEYS:
        dm.pop(k, None)
        by.pop(k, None)
    cloth = os.path.join(ROOT, "pipeline", dst, "cloth.json")
    if clear:
        for p in (cloth, os.path.join(ROOT, "pipeline", dst, "clip_guess.json")):
            if os.path.exists(p):
                os.remove(p)
        anim = os.path.join(ROOT, dm["hsr"]["export_dir"], "anim")
        names = set()
        for f in os.listdir(anim):
            m = re.match(r"^(?!.*_Adv_Ani_).*?_(Ani_.+)\.anim$", f)
            if m and not m.group(1).endswith("_Camera"):
                names.add(m.group(1))
        dm["hsr"]["clips"] = sorted(names)
        by["hsr.clips"] = "auto: every Ani_* clip of the export except _Camera"
        print("cleared; %d clips" % len(names))
    else:
        for k in KEYS:
            if k in sm:
                dm[k] = sm[k]
                by[k] = "hand"
        p = subprocess.run([os.path.join(ROOT, "tools", "godot.sh"), "headless", "--script", "res://tools/pipeline/lib_dump.gd", "--",
                            "--lib=res://assets/characters/%s/%s_imported.res" % (src, src)], capture_output=True, text=True, errors="replace")
        lib = [json.loads(l.split("LIBDUMP_JSON ", 1)[1]) for l in p.stdout.splitlines() if "LIBDUMP_JSON " in l][0]
        dm["hsr"]["clips"] = sorted(c["clip"] for c in lib)
        by["hsr.clips"] = "hand"
        scloth = os.path.join(ROOT, "pipeline", src, "cloth.json")
        if os.path.exists(scloth):
            open(cloth, "w").write(open(scloth).read())
        print("copied %s; %d clips" % (", ".join(k for k in KEYS if k in sm), len(dm["hsr"]["clips"])))
    json.dump(dm, open(dpath, "w"), indent=1)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))

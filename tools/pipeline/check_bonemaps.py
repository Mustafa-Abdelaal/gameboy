#!/usr/bin/env python3
"""Check every saved bone map in pipeline/<id>/bonemaps/ (a bone map says which bone of a skeleton is the hip, the knee ...).

    python3 -I tools/pipeline/check_bonemaps.py

For each map: every bone it names exists in the skeleton, every required standard bone (match_bonemap.REQUIRED) is there,
and no bone is used twice. Also: every bone map a pipeline/<id>/clips.json asks for is a file in the repo, not in reports/
(which git does not save). The skeleton is assets/characters/<id>/<id>.glb, or the pack file named in PACKS for maps made
for another skeleton (that file is in inbox/, which git does not save: the map is then reported as not checked).
"""
import glob
import json
import os
import re
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "anim"))
from match_bonemap import REQUIRED, ROOT, skeleton_from_glb  # noqa: E402

# Maps for a source skeleton that is not the hero's own body.
PACKS = {"MdlMadara_fire_m_bonemap.json": "inbox/madara_packs_open/zerneas_glb/mdlMadara_fire.glb"}


def main():
    bad, unchecked, maps = [], [], sorted(glob.glob(os.path.join(ROOT, "pipeline", "*", "bonemaps", "*.json")))
    for path in maps:
        rel = os.path.relpath(path, ROOT)
        cid, name = rel.split(os.sep)[1], os.path.basename(path)
        with open(path, encoding="utf-8") as f:
            m = json.load(f).get("map", {})
        missing = [h for h in REQUIRED if h not in m]
        if missing:
            bad.append("%s: required bones not mapped: %s" % (rel, ", ".join(missing)))
        if len(set(m.values())) != len(m):
            bad.append("%s: a bone is used twice" % rel)
        model = os.path.join(ROOT, PACKS.get(name, "assets/characters/%s/%s.glb" % (cid, cid)))
        if name in PACKS and not os.path.exists(model):
            unchecked.append("%s: bone names not checked, %s is not here" % (rel, PACKS[name]))
            continue
        have = {b["name"] for b in skeleton_from_glb(model)["bones"]}
        absent = sorted(v for v in m.values() if v not in have)
        if absent:
            bad.append("%s: not in the skeleton: %s" % (rel, ", ".join(absent[:8])))
    asked = set()
    for clips in sorted(glob.glob(os.path.join(ROOT, "pipeline", "*", "clips.json"))):
        with open(clips, encoding="utf-8") as f:
            text = f.read()
        asked.update(re.findall(r'"bonemap": "res://([^"]+)"', text))
        asked.update(re.findall(r"--bonemap (?:res://)?([^ \"\\]+)", text))
    for p in sorted(asked):
        if p.startswith("reports/") or not os.path.isfile(os.path.join(ROOT, p)):
            bad.append("a clips.json asks for a bone map that is not saved: " + p)
    for line in unchecked + bad:
        print(line)
    print("check_bonemaps: %d saved maps, %d map paths in clips.json files, %d problems, %d not checked"
          % (len(maps), len(asked), len(bad), len(unchecked)))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())

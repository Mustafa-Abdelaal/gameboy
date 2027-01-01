#!/usr/bin/env python3
"""Puts the real JoJo game clips into Jotaro's and Star Platinum's own clip libraries, as imported/Storm_<Name>.

    python3 pipeline/jotaro/storm_clips.py          one Godot start, through tools/heavy.sh. Needs GODOT_BIN.

Reads pipeline/jotaro/source/jotaro_part3_storm.glb and pipeline/star_platinum/source/star_platinum_storm.glb (plans.py,
then tools/storm/export.py). Both of Jotaro's looks play the same library.
"""
import json
import os
import subprocess
import sys

os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
os.makedirs("pipeline/jotaro/work", exist_ok=True)
LOOPS = ("idle",)
jobs = []
for hero, source, names in (
        ("jotaro", "pipeline/jotaro/source/jotaro_part3_storm.glb",
         ["idle", "basic", "light", "heavy", "ultimate", "hit", "stagger", "victory"]),
        ("star_platinum", "pipeline/star_platinum/source/star_platinum_storm.glb",
         ["idle", "basic", "light", "heavy", "ultimate"])):
    jobs.append({"character": hero, "file": "res://" + source, "source_label": source,
                 "bonemap": "res://tools/anim/bonemaps/storm.json",
                 "clips": [{"anim": n, "name": "Storm_" + n.capitalize(), "loop": n in LOOPS} for n in names]})
json.dump({"jobs": jobs}, open("pipeline/jotaro/work/clips_spec.json", "w"))
r = subprocess.run(["tools/heavy.sh", "tools/godot.sh", "headless", "--script", "res://tools/anim/import_clips_batch.gd",
                    "--", "--spec=res://pipeline/jotaro/work/clips_spec.json",
                    "--report=res://pipeline/jotaro/work/clips_report.json"], capture_output=True, text=True)
print((r.stdout + r.stderr)[-2500:])
sys.exit(1 if r.returncode or "SCRIPT ERROR" in r.stdout + r.stderr else 0)

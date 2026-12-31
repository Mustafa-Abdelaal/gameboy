"""Finds when each blow of a Storm hero lands and writes content/clip_marks/<id>.tres (one Godot start for all four moves).

    python3 tools/storm/marks.py <id>       tools/storm/into_game.py runs it; run it again after changing "marks" in kit.json

The finder (tools/anim/detect_hits.sh) lists moments where a fast hand or foot suddenly slows down. We keep as many as
the move has hits in kit.json, the strongest ones. A move joined from several combo pieces has one blow in each piece:
"joins": {"light": [0.4, 0.67]} in kit.json (seconds where a next piece begins, export.py prints them as JOIN) gives
the strongest moment inside each piece, so a landing is not taken for a blow. When a picture strip shows that a time is wrong, write the right
seconds in kit.json: "marks": {"heavy": [0.77]}. (The pipeline's own marks step counts the hits of ANOTHER hero, Mydei.)
"""
import json
import os
import re
import subprocess
import sys

os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
QUEUE = [] if os.environ.get("REAL_GODOT") else ["tools/heavy.sh"]   # see tools/storm/in_line.sh
MOVES = ["basic", "light", "heavy", "ultimate"]
hero = sys.argv[1]
kit = json.load(open("pipeline/%s/kit.json" % hero, encoding="utf-8"))
base = "res://assets/characters/%s/%s_" % (hero, hero)
given = kit.get("marks", {})
found = {}
if any(m not in given for m in MOVES):
    r = subprocess.run([*QUEUE, "tools/anim/detect_hits.sh", base + "model.tscn", ",".join("imported/" + m.capitalize() for m in MOVES),
                        "--lib=" + base + "imported.res", "--min-score=0.15"], capture_output=True, text=True)
    for line in r.stdout.splitlines():
        head = re.match(r"detect_hits: imported/(\w+)", line)
        hit = re.match(r"\s+hit at ([\d.]+) s\s+score ([\d.]+)", line)
        if head:
            now = found.setdefault(head.group(1).lower(), [])
        elif hit:
            now.append((float(hit.group(1)), float(hit.group(2))))
    if r.returncode or not found:
        sys.exit("marks: the finder failed (exit %d)\n%s" % (r.returncode, (r.stdout + r.stderr)[-800:]))
rows = []
for m in MOVES:
    want = kit["moves"][m].get("hits", 1)
    best = sorted(found.get(m, []), key=lambda h: (h[1], h[0]), reverse=True)[:want]
    cuts = [0, *kit.get("joins", {}).get(m, []), 999]
    pieces = [max([h for h in found.get(m, []) if a <= h[0] < b], key=lambda h: h[1], default=None) for a, b in zip(cuts, cuts[1:])]
    if len(pieces) == want and all(pieces):
        best = pieces
    times = given.get(m) or sorted(t for t, _ in best)
    print("marks: %-8s %d hits: %s   (%s; all found: %s)" % (m, want, times, "from kit.json" if m in given else "strongest",
          " ".join("%.2f/%.2f" % h for h in found.get(m, []))))
    if len(times) != want:
        print("marks: WARNING %s has %d hits but %d times: look at the clip and write them in kit.json" % (m, want, len(times)))
    rows.append('"imported/%s": PackedFloat32Array(%s)' % (m.capitalize(), ", ".join("%g" % t for t in times)))
open("content/clip_marks/%s.tres" % hero, "w", encoding="utf-8").write("""[gd_resource type="Resource" script_class="ClipMarks" format=3]

[ext_resource type="Script" path="res://game/content_types/clip_marks.gd" id="1"]

[resource]
script = ExtResource("1")
id = &"%s"
character_id = &"%s"
marks = {
%s
}
extra_hit_gap = 0.12
""" % (hero, hero, ",\n".join(rows)))

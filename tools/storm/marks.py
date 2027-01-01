"""Finds when each blow of a Storm hero lands and writes content/clip_marks/<id>.tres (one Godot start for all four moves).

    python3 tools/storm/marks.py <id>       tools/storm/into_game.py runs it; run it again after changing "marks" in kit.json

The finder (tools/anim/detect_hits.sh) lists moments where a fast hand or foot suddenly slows down. We keep as many as
the move has hits in kit.json, the strongest ones. A move joined from several combo pieces has one blow in each piece:
"joins": {"light": [0.4, 0.67]} in kit.json (seconds where a next piece begins, export.py prints them as JOIN) gives
the strongest moment inside each piece, so a landing is not taken for a blow. When a picture strip shows that a time is wrong, write the right
seconds in kit.json: "marks": {"heavy": [0.77]}. A hero's ultimate ignores these times in the battle (every blow would land
at once, 1.7 s in), so its own schedule is written too: content/presentation/timelines/<id>_ultimate.tres. (The pipeline's own marks step counts the hits of ANOTHER hero, Mydei.)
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
ultimate = []
missing = []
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
        missing.append("%s has %d hits but %d blows were found" % (m, want, len(times)))
    ultimate = times   # the last one in MOVES
    rows.append('"imported/%s": PackedFloat32Array(%s)' % (m.capitalize(), ", ".join("%g" % t for t in times)))
if missing:   # nothing is written: a made-up time would show damage while nobody strikes
    sys.exit('marks: STOPPED, %s. Look at the clip and write the seconds in pipeline/%s/kit.json, like "marks": {"heavy": [0.77]}, then run this again'
             % ("; ".join(missing), hero))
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

# The ultimate's schedule: the shared one, but the clip starts anew just before the contact, so that the first blow is seen
# when it lands, and the later blows come at an even gap (the only kind a schedule knows) that lies closest to the real times.
n = len(ultimate)
mid, avg = (n - 1) / 2, sum(ultimate) / n
gap = sum((i - mid) * (t - avg) for i, t in enumerate(ultimate)) / max(sum((i - mid) ** 2 for i in range(n)), 1)
first = avg - gap * mid
t = open("content/presentation/timelines/ultimate_template.tres", encoding="utf-8").read()
fps = int(re.search(r"^fps = (\d+)", t, re.M).group(1))
contact = int(re.search(r"^contact_frame = (\d+)", t, re.M).group(1))
dash = -int(re.search(r"^frame = (-\d+)\nkind = &\"travel\"", t, re.M).group(1))
# An early blow: the clip can start no later than the dash to the enemy, which must be the last step of the opening.
lead = max(round(first * fps), dash)
# A late blow: the opening gets longer at its front. The charge step lasts longer, everything after it keeps its distance to the contact.
extra = max(lead - contact, 0)
if extra:
    t = re.sub(r"^(start_frame|end_frame) = (\d+)$", lambda f: f[0] if f[2] == "0" else "%s = %d" % (f[1], int(f[2]) + extra), t, flags=re.M)
    t = re.sub(r"^frame = -%d$" % contact, "frame = -%d" % (contact + extra), t, flags=re.M)
    t = re.sub(r"^contact_frame = \d+$", "contact_frame = %d" % (contact + extra), t, flags=re.M)
t = t.replace("\n[resource]\n", """
[sub_resource type="Resource" id="cue_clip"]
script = ExtResource("3")
frame = %d
kind = &"clip"
scope = 0
name = &"imported/Ultimate"

[resource]
""" % -lead, 1)
t = t.replace('id = &"ultimate"', 'id = &"%s_ultimate"' % hero, 1)
t = t.replace("hits_in_turn = true", "hits_in_turn = true\nhits_in_rounds = true\nfallback_hit_gap_frames = %d" % max(round(gap * fps), 1), 1)
t = t.replace('SubResource("cue_7"),', 'SubResource("cue_clip"), SubResource("cue_7"),', 1)
path = "content/presentation/timelines/%s_ultimate.tres" % hero
open(path, "w", encoding="utf-8").write(t)
off = max(abs(lead / fps + gap * i - x) for i, x in enumerate(ultimate))
print("marks: ultimate schedule: first blow %.2f s into the clip, then every %.2f s, at most %.2f s away from the real blows" % (lead / fps, gap, off))
if off > 0.2:
    print("marks: WARNING that is far enough to see: look at the ultimate's strip")

skin = "content/skins/%s_default.tres" % hero
s = open(skin, encoding="utf-8").read()
if "tl_ultimate" not in s:
    s = s.replace("\n[resource]\n", '[ext_resource type="Resource" path="res://%s" id="tl_ultimate"]\n\n[resource]\n' % path, 1)
    s = s.rstrip("\n") + '\ntimelines = {\n&"%s_ultimate": ExtResource("tl_ultimate")\n}\n' % hero
    open(skin, "w", encoding="utf-8").write(s)

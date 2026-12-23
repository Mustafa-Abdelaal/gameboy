"""Retime test for the anchored sheet: make the 'gather' beat 42 frames longer (the size of the 309 -> 267
contact change in the repo's history) and count how many lines of the sheet file change, and how many
resolved items move. Run: python3 -I retime_test.py F05_WeltSheet.json"""
import json, sys, copy, os
sys.path.insert(0, os.path.dirname(__file__))
from resolve_sheet import resolve
a = json.load(open(sys.argv[1]))
b = copy.deepcopy(a)
shifted = 0
for beat in b["beats"]:
    if beat[1] > 117:          # every beat after 'gather' starts 42 frames later
        beat[1] += 42
        shifted += 1
_, _, ra, ea = resolve(a)
_, _, rb, eb = resolve(b)
moved = sum(1 for x, y in zip(ra, rb) if x[0] != y[0])
print("numbers edited in the file: %d (beat starts only); items written as anchors: %d, of which moved: %d; errors after: %s"
      % (shifted, len(ra), moved, eb or "none"))

# The same retime in today's files (run from the repo root): the contact moves 42 frames later, so every
# opening cue before the change needs a new frame, and every effect-schedule entry after the change that
# belongs to a schedule started before it needs a new start second.
if os.path.exists("content/presentation/timelines/welt_ultimate.tres"):
    from sync_check import timeline, schedule
    tl = timeline("content/presentation/timelines/welt_ultimate.tres")
    c, change = tl["contact_frame"], 117
    cues = [x for x in tl["cues"] if x["scope"] == 0 and c + x["frame"] <= change]
    fx = 0
    for x in tl["cues"]:
        if x["kind"] == "fx_schedule" and x["scope"] == 0 and c + x["frame"] <= change:
            fx += sum(1 for s, d in schedule(x["name"]) if c + x["frame"] + s * 60 > change)
    print("today's format, same retime: %d opening cues before the change need a new frame (contact moved), "
          "plus %d effect-schedule entries need a new start second, plus contact_frame itself = %d numbers"
          % (len(cues), fx, len(cues) + fx + 1))

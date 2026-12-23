"""Prints a party ultimate as ONE sheet: every cue, effect-schedule entry and sound start on a single clock
(frames at 60 per second from the first frame of the move), grouped by beat. Shows what an author has to
keep in step, and which beat each item sits in. Read-only. Run from the repo root:
python3 -I one_sheet.py welt_ultimate"""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from sync_check import timeline, schedule, audio_entries

tid = sys.argv[1] if len(sys.argv) > 1 else "welt_ultimate"
tl = timeline("content/presentation/timelines/%s.tres" % tid)
fps, contact, gap = tl["fps"], tl["contact_frame"], tl["fallback_hit_gap_frames"]
to60 = lambda frames: round(frames * 60 / fps)
rows = []
for c in tl["cues"]:
    if c["scope"] == 0:
        f = contact + c["frame"]
        rows.append((f, "cue", "%s %s" % (c["kind"], c["name"])))
        if c["kind"] == "fx_schedule":
            for s, d in schedule(c["name"]):
                rows.append((f + round(s * fps), "fx", "%s entry, %.2f s long" % (c["name"], d)))
    else:
        hits = [contact] + ([contact + gap] if tl["rounds"] else [])
        pick = {1: hits, 2: hits[-1:], 3: hits[:1]}[c["scope"]]
        for h in pick:
            rows.append((h + c["frame"], "hit cue", "%s %s (blow at %d)" % (c["kind"], c["name"], to60(h))))
rows.sort()
beats = sorted(tl["beats"], key=lambda b: b[1])
def beat_of(f):
    for name, s, e in beats:
        if s <= f <= e:
            return name, f - s
    return "-", 0
print("frame60  sec    beat(+offset)        track    what")
for f, track, what in rows:
    b, off = beat_of(f)
    print("%6d  %5.2f  %-20s %-8s %s" % (to60(f), f / fps, "%s+%d" % (b, to60(off)), track, what))

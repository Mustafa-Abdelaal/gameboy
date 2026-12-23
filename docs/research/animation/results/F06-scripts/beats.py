"""Turns a flow_split.py table into a beat list. Labels each frame:
  still   character leftover motion (95th percentile) under STILL px/frame at 640x360 scale... given in source px,
  move    above that,
  fast    above FAST px/frame,
and marks flashes (mean brightness up by more than --flash, default 4, in one frame) and camera moves (camera shift over 1.5 px/frame,
zoom over 0.3 %/frame or turn over 0.2 deg/frame). Prints runs of the same label with their first/last frame,
plus the frame of peak character speed in each fast run (the likely strike/contact).
--scale converts video frames to game frames at 60 per second: 60 / (video fps) * (game speed of the video),
e.g. a 30 fps video slowed 4x: 60/30*0.25 = 0.5.
Usage: beats.py flow.tsv [--still 4] [--fast 40] [--scale 0.5] [--start 0]"""
import sys, csv
a = sys.argv[1:]; p = a[0]
opt = lambda k, d: float(a[a.index(k) + 1]) if k in a else d
STILL, FAST, SC, ST, FL = opt("--still", 4), opt("--fast", 40), opt("--scale", 1.0), opt("--start", 0), opt("--flash", 4)
R = list(csv.DictReader(open(p), delimiter="\t"))
lab = []
for r in R:
    v = float(r["char_p95_px"]); lab.append("still" if v < STILL else ("fast" if v >= FAST else "move"))
g = lambda i: (i - ST) * SC
def runs(seq):
    out = []; s = 0
    for i in range(1, len(seq) + 1):
        if i == len(seq) or seq[i] != seq[s]:
            out.append((s, i - 1, seq[s])); s = i
    return out
print("character beats (video frame -> game frame @60):")
for s, e, l in runs(lab):
    extra = ""
    if l == "fast":
        pk = max(range(s, e + 1), key=lambda i: float(R[i]["char_p95_px"])); extra = " peak %d (g%.1f) %.0f px" % (pk, g(pk), float(R[pk]["char_p95_px"]))
    print("  %4d-%4d (g%6.1f-%6.1f, %5.1f game frames) %s%s" % (s, e, g(s), g(e), (e - s + 1) * SC, l, extra))
cam = []
for r in R:
    m = abs(float(r["cam_dx"])) > 1.5 or abs(float(r["cam_dy"])) > 1.5 or abs(float(r["cam_zoom_pct"])) > 0.3 or abs(float(r["cam_turn_deg"])) > 0.2
    cam.append("camera moves" if m else "camera still")
print("camera:")
for s, e, l in runs(cam):
    if e - s >= 2: print("  %4d-%4d (g%6.1f-%6.1f) %s" % (s, e, g(s), g(e), l))
print("flashes:", [int(R[i]["frame"]) for i in range(1, len(R)) if float(R[i]["brightness"]) - float(R[i - 1]["brightness"]) > FL])

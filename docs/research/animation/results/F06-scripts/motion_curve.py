"""Per-frame motion energy of a video: mean absolute grey difference to the previous frame (0-255),
plus the share of pixels that changed by more than 25. Usage: motion_curve.py video.mp4 out.tsv"""
import sys, cv2, numpy as np
cap = cv2.VideoCapture(sys.argv[1]); prev = None; rows = []; i = 0
while True:
    ok, f = cap.read()
    if not ok: break
    g = cv2.cvtColor(f, cv2.COLOR_BGR2GRAY).astype(np.int16)
    if prev is not None:
        d = np.abs(g - prev)
        rows.append((i, float(d.mean()), float((d > 25).mean()), float(g.mean())))
    else:
        rows.append((i, 0.0, 0.0, float(g.mean())))
    prev = g; i += 1
with open(sys.argv[2], "w") as o:
    o.write("frame\tmean_diff\tchanged_share\tbrightness\n")
    for r in rows: o.write("%d\t%.3f\t%.4f\t%.2f\n" % r)
print(sys.argv[1], i, "frames")

"""Splits each frame's motion into camera motion and character motion.
Camera: a similarity transform (move, turn, zoom) fitted with RANSAC to corner points tracked frame to frame
(the character is a minority of the picture, so RANSAC keeps the background). Character: dense optical flow
minus the camera transform; reports the 95th percentile of the leftover speed in pixels per frame, and the
mean brightness (to spot flashes). Usage: flow_split.py video.mp4 out.tsv [mask_bottom_px] [mask_top_px]
mask_*: rows of HUD to ignore at the bottom/top of the frame."""
import sys, cv2, numpy as np, math
vid, out = sys.argv[1], sys.argv[2]
mb = int(sys.argv[3]) if len(sys.argv) > 3 else 0
mt = int(sys.argv[4]) if len(sys.argv) > 4 else 0
cap = cv2.VideoCapture(vid); prev = None; rows = []; i = 0
dis = cv2.DISOpticalFlow_create(cv2.DISOPTICAL_FLOW_PRESET_MEDIUM)
while True:
    ok, f = cap.read()
    if not ok: break
    g = cv2.cvtColor(cv2.resize(f, (640, 360)), cv2.COLOR_BGR2GRAY)
    H, W = g.shape; s = 360 / f.shape[0]
    lo, hi = int(mt * s), H - int(mb * s)
    row = [i, 0, 0, 0, 0, 0, 0, float(g.mean())]
    if prev is not None:
        m = np.zeros_like(g); m[lo:hi] = 255
        p0 = cv2.goodFeaturesToTrack(prev, 400, 0.01, 8, mask=m)
        A = None
        if p0 is not None and len(p0) > 10:
            p1, st, _ = cv2.calcOpticalFlowPyrLK(prev, g, p0, None)
            ok2 = st.ravel() == 1
            if ok2.sum() > 10:
                A, inl = cv2.estimateAffinePartial2D(p0[ok2], p1[ok2], method=cv2.RANSAC, ransacReprojThreshold=1.5)
        flow = dis.calc(prev, g, None)
        if A is None: A = np.array([[1, 0, 0], [0, 1, 0]], float)
        ys, xs = np.mgrid[0:H, 0:W].astype(np.float32)
        cx = A[0, 0] * xs + A[0, 1] * ys + A[0, 2] - xs
        cy = A[1, 0] * xs + A[1, 1] * ys + A[1, 2] - ys
        res = np.hypot(flow[..., 0] - cx, flow[..., 1] - cy)[lo:hi]
        zoom = math.hypot(A[0, 0], A[1, 0]); rot = math.degrees(math.atan2(A[1, 0], A[0, 0]))
        row = [i, A[0, 2] / s, A[1, 2] / s, (zoom - 1) * 100, rot, float(np.percentile(res, 95)) / s,
               float((res > 2.0).mean()), float(g.mean())]
    rows.append(row); prev = g; i += 1
with open(out, "w") as o:
    o.write("frame\tcam_dx\tcam_dy\tcam_zoom_pct\tcam_turn_deg\tchar_p95_px\tchar_moving_share\tbrightness\n")
    for r in rows: o.write("%d\t%.2f\t%.2f\t%.3f\t%.3f\t%.2f\t%.4f\t%.1f\n" % tuple(r))
print(vid, i, "frames")

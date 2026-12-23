"""Finds shot changes in game footage and labels look-alikes instead of calling them cuts.
Per frame: d1 = picture change to the previous frame (mean abs difference of 64x36 colour thumbnails, 0-255).
A candidate is a frame whose d1 is over CUT (default 18) and over 3x the median of the 10 frames around it,
or a frame where corner tracking drops below 25% for one frame while d1 is over CUT/2.
Then each candidate is labelled:
  flash/impact frame: the frame before it looks like a frame 1-4 frames after it again (difference under RETURN),
  cut:                a one-frame spike in change,
  cut or fast camera: no spike, but fewer than 25% of corner points track for one frame only (look at it).
Dissolves: a run of >= 6 frames where each step changes a little (d1 under CUT/2) but frames 10 apart differ more
than 12 and the middle frame is closer than 40% to the average of its two ends (weak test: look).
Usage: cut_finder.py video.mp4 [CUT] [RETURN]  -> prints one line per finding: frame, label, numbers."""
import sys, cv2, numpy as np
vid = sys.argv[1]; CUT = float(sys.argv[2]) if len(sys.argv) > 2 else 18; RET = float(sys.argv[3]) if len(sys.argv) > 3 else 12
cap = cv2.VideoCapture(vid); T = []; G = []
while True:
    ok, f = cap.read()
    if not ok: break
    T.append(cv2.resize(f, (64, 36), interpolation=cv2.INTER_AREA).astype(np.float32))
    G.append(cv2.cvtColor(cv2.resize(f, (480, 270)), cv2.COLOR_BGR2GRAY))
n = len(T); dist = lambda a, b: float(np.abs(T[a] - T[b]).mean())
d1 = [0.0] + [dist(i, i - 1) for i in range(1, n)]
def track_share(i):
    """Share of corner points that track from frame i-1 to i and back to within 1 px (0-1)."""
    p0 = cv2.goodFeaturesToTrack(G[i - 1], 300, 0.01, 6)
    if p0 is None or len(p0) < 12: return 0.0
    p1, st, _ = cv2.calcOpticalFlowPyrLK(G[i - 1], G[i], p0, None, winSize=(31, 31), maxLevel=4)
    pb, st2, _ = cv2.calcOpticalFlowPyrLK(G[i], G[i - 1], p1, None, winSize=(31, 31), maxLevel=4)
    fb = np.linalg.norm((pb - p0).reshape(-1, 2), axis=1)
    return float(((st.ravel() == 1) & (st2.ravel() == 1) & (fb < 1.0)).sum()) / len(p0)
TS = [1.0] + [track_share(i) for i in range(1, n)]
out = []; skip = -1
for i in range(1, n):
    if i <= skip: continue
    ctx = sorted(d1[max(1, i - 5):i] + d1[i + 1:i + 6]) or [0]
    spike = d1[i] >= CUT and d1[i] >= 3 * ctx[len(ctx) // 2]
    lost = TS[i] < 0.25 and d1[i] >= CUT / 2 and TS[i] < 0.6 * TS[i - 1] and (i + 1 >= n or TS[i] < 0.6 * TS[i + 1])
    if not (spike or lost): continue
    back = min([dist(i - 1, j) for j in range(i + 1, min(n, i + 5))] or [999])
    if back < RET:
        out.append((i, "flash/impact frame", d1[i], back)); skip = i + 4; continue
    out.append((i, "cut" if spike else "cut or fast camera: look", d1[i], TS[i]))
i = 6
while i < n - 6:
    if d1[i] < CUT and dist(i - 5, i + 5) > 12 and all(d1[k] < CUT / 2 for k in range(i - 5, i + 6)):
        mid = float(np.abs(T[i] - (T[i - 5] + T[i + 5]) / 2).mean())
        if mid < 0.40 * dist(i - 5, i + 5):
            out.append((i, "dissolve? look", dist(i - 5, i + 5), mid)); i += 10; continue
    i += 1
for r in sorted(out): print("%4d  %-20s %.1f %.2f" % r)

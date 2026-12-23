"""Builds a test video with known camera moves on top of real game footage whose own camera is still
(clip_07 frames 140-178, the hero still moving a little), and writes the true per-frame camera move.
Part 1 (19 frames): push-in, 1% bigger per frame. Part 2 (19 frames): pan 6 px/frame left (picture moves left)
and roll 0.3 deg/frame. Part 3 (20 frames, one still frame): shake, random +-8 px each frame.
Everything is first enlarged 25% so no black border shows. Usage: make_camera_test.py clip_07.mp4 out.mp4 truth.tsv"""
import sys, cv2, numpy as np, math
src, out, tp = sys.argv[1:4]
cap = cv2.VideoCapture(src); F = []; i = 0
while True:
    ok, f = cap.read()
    if not ok: break
    if 140 <= i <= 178: F.append(f)
    i += 1
h, w = F[0].shape[:2]; c = (w / 2, h / 2); rng = np.random.default_rng(7)
def sim(scale, deg, tx, ty):
    M = cv2.getRotationMatrix2D(c, deg, scale); M[0, 2] += tx; M[1, 2] += ty
    return np.vstack([M, [0, 0, 1]])
frames, Ms = [], []
for k in range(19):  frames.append(F[k]);      Ms.append(sim(1.25 * 1.01 ** k, 0, 0, 0))
for k in range(19):  frames.append(F[19 + k]); Ms.append(sim(1.25 * 1.01 ** 18, 0.3 * (k + 1), -6 * (k + 1), 0))
base = Ms[-1]
for k in range(20):
    frames.append(F[38]); Ms.append(sim(1, 0, *rng.uniform(-8, 8, 2)) @ base)
vw = cv2.VideoWriter(out, cv2.VideoWriter_fourcc(*"mp4v"), 30, (w, h))
with open(tp, "w") as o:
    o.write("frame\ttrue_dx\ttrue_dy\ttrue_zoom_pct\ttrue_turn_deg\n")
    for k, (f, M) in enumerate(zip(frames, Ms)):
        vw.write(cv2.warpAffine(f, M[:2], (w, h)))
        R = M @ np.linalg.inv(Ms[k - 1]) if k else np.eye(3)
        zoom = math.hypot(R[0, 0], R[1, 0]); turn = math.degrees(math.atan2(R[1, 0], R[0, 0]))
        o.write("%d\t%.2f\t%.2f\t%.3f\t%.3f\n" % (k, R[0, 2], R[1, 2], (zoom - 1) * 100, turn))
vw.release(); print(len(frames), "frames")

"""Builds a 30 fps test video with known edits from the motion exam clips, and writes the answer key.
Real cuts: hard cuts and one 10-frame cross-dissolve. Traps that are NOT cuts: the game's own hit flash,
a 2-frame all-white impact frame, a 2-frame colour-negative impact frame, a 6-frame whip pan.
Usage: make_cut_test.py clips_dir out.mp4 key.json"""
import sys, json, cv2, numpy as np
d, out, keyp = sys.argv[1:4]
def frames(name, a, b):
    cap = cv2.VideoCapture(f"{d}/{name}"); fr = []; i = 0
    while True:
        ok, f = cap.read()
        if not ok or i > b: break
        if i >= a: fr.append(f)
        i += 1
    return fr
seq, key = [], {"cuts": [], "dissolve": [], "traps": []}
def add(fs): seq.extend(fs)
add(frames("clip_07.mp4", 30, 140)); key["traps"].append({"what": "game hit flash", "frame": 30 + (115 - 30)})
key["traps"][-1]["frame"] = 115 - 30
key["cuts"].append(len(seq)); add(frames("clip_05.mp4", 60, 120))
key["cuts"].append(len(seq)); C = frames("clip_03.mp4", 100, 170)
D = frames("clip_07.mp4", 190, 270)
add(C[:-10]); s = len(seq)
for k in range(10):
    a = (k + 1) / 11.0
    seq.append(cv2.addWeighted(C[-10 + k], 1 - a, D[k], a, 0))
key["dissolve"].append([s, s + 9])
rest = D[10:]
add(rest[:30]); key["traps"].append({"what": "2 white impact frames", "frame": len(seq)})
seq.extend([np.full_like(rest[0], 255)] * 2)
add(rest[30:45]); key["traps"].append({"what": "2 negative impact frames", "frame": len(seq)})
seq.extend([255 - rest[45], 255 - rest[46]]); add(rest[47:])
key["cuts"].append(len(seq)); E = frames("clip_09.mp4", 150, 150)[0]
big = cv2.resize(E, (E.shape[1] * 2, E.shape[0] * 2)); h, w = E.shape[:2]
for k in range(20):   # 7 still frames, 6-frame whip pan across the doubled image, 7 still frames
    t = 0 if k < 7 else (1 if k > 12 else (k - 6) / 6.0)
    x = int(t * (big.shape[1] - w)); y = int(0.25 * h)
    seq.append(big[y:y + h, x:x + w].copy())
key["traps"].append({"what": "6-frame whip pan", "frame": key["cuts"][-1] + 7})
vw = cv2.VideoWriter(out, cv2.VideoWriter_fourcc(*"mp4v"), 30, (seq[0].shape[1], seq[0].shape[0]))
for f in seq: vw.write(f)
vw.release(); key["frames"] = len(seq)
json.dump(key, open(keyp, "w"), indent=1); print(json.dumps(key))

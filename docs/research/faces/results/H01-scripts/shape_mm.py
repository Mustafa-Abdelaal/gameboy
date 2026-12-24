"""How far each of Alice's face shapes moves the skin at weight 1, in millimetres. usage: python3 shape_mm.py <folder with facelab.py> <repo>"""
import sys; sys.path.insert(0, sys.argv[1])
import numpy as np
from facelab import Face
f = Face(sys.argv[2], 'alice'); d = {}
for p in f.prims:
    for s, t in p['tg'].items():
        n = np.linalg.norm(t, axis=1); m = n[n > 1e-5]
        o = d.setdefault(s, [0, []]); o[0] = max(o[0], float(n.max())); o[1] += list(m)
print('anchor', f.anchor)
for s in sorted(d): print(f'{s:22s} most {d[s][0]*1000:5.1f} mm   middle of the points that move {np.median(d[s][1])*1000 if d[s][1] else 0:5.1f} mm')

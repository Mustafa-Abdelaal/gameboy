"""painted-map faces: how much of the face is lit, and how fast the shadow line runs, as the light turns
   light_yaw.py REPO"""
import sys, numpy as np
from face_render import Hero, View, face_lit
repo = sys.argv[1]
heroes = ["welt", "saber", "archer", "gilgamesh", "phainon", "mydei"]
Y = np.arange(0, 181, 1)
S = {}
for n in heroes:
    h = Hero(repo, n)
    v = View(h, None, 0, 0, 1.2, 11, size=(500, 500), only=("Face",))
    m = v.mask("Face"); a = v.at[m]
    x = a[:, 8]
    for soft in (.03,):
        S[n] = np.array([[*(lambda l: (l.mean(), l[x > .012].mean(), l[x < -.012].mean()))(face_lit(h.face_map, a[:, 6], a[:, 7], y, soft))] for y in Y])
    # half-toned band and hard line
    F = {s: np.stack([face_lit(h.face_map, a[:, 6], a[:, 7], y, s) for y in range(0, 100, 5)]) for s in (.005, .03, .1)}
    print(n, "share of face in the half-lit band (0.1-0.9), mean over 0-95:", {s: round(float(((q > .1) & (q < .9)).mean()), 3) for s, q in F.items()})
print("lit share of the face, light at yaw:"); print("yaw  " + " ".join("%9s" % n for n in heroes))
for y in list(range(0, 95, 10)) + [95, 100, 110, 120, 140, 160, 180]:
    print("%4d " % y + " ".join("%9.2f" % S[n][y, 0] for n in heroes))
print("far cheek only (side away from light)")
for y in range(0, 100, 10): print("%4d " % y + " ".join("%4.2f/%4.2f" % tuple(sorted(S[n][y, 1:], reverse=True)) for n in heroes))
print("share of the face that changes per degree of light turn (max over the range)")
for lo, hi in ((0, 20), (20, 45), (45, 70), (70, 90), (90, 120), (120, 180)):
    print("%3d-%3d " % (lo, hi) + " ".join("%9.3f" % np.abs(np.diff(S[n][lo:hi+1, 0])).max() for n in heroes))

"""Two small sums. 1: how far Alice's nose stands ahead of her eyes, and what that does by camera distance (her face mesh has no
skin at the outer eye corner, so the eye part itself is used). 2: the most light Godot's glow can lay over a face.
  alice_depth_and_glow.py REPO"""
import sys, numpy as np
from face_render import Hero
h = Hero(sys.argv[1], "alice")
f = np.concatenate([p["v"] for p in h.parts if p["node"] == "Face"])
y0, y1 = h.lo[1], h.hi[1]
m = f[(np.abs(f[:, 0]) < .004) & (f[:, 1] > y0 + .15*(y1-y0)) & (f[:, 1] < y0 + .6*(y1-y0))]
nose = m[m[:, 2].argmax()]
for node in ("Face_Eye", "Pupil"):
    e = np.concatenate([p["v"] for p in h.parts if p["node"] == node])
    for lo, hi in ((.025, .035), (.040, .050), (.055, .070)):
        q = e[(np.abs(e[:, 0]) > lo) & (np.abs(e[:, 0]) < hi)]
        if len(q): 
            d = nose[2] - np.median(q[:, 2])
            print(node, "%d-%d mm out: nose tip ahead by %.0f mm;" % (1000*lo, 1000*hi, 1000*d), " ".join("%.2f m %.1f%%" % (x, 100*(x/(x-d)-1)) for x in (.5, .68, 1.0, 1.4, 1.6)))
def feedback(v, thr, scale, bloom):
    t = np.clip((v-thr)/scale, 0, 1); return max(t*t*(3-2*t), bloom)
# glow buffer of a large even area settles at colour x feedback x strength per level; the mix is intensity x sum(levels x weight)
for name, inten, strength, bloom, thr, exp in (("plain", .6, .9, .06, 1.0, 1.0), ("alice_ultimate", .5, 1, .08, .9, .7), ("welt_ultimate", .9, 1, .08, .9, .7)):
    for v in (.35, .8, 1.5, 3.0):
        fb = feedback(v*exp, thr, 2.0, bloom)
        print("%-15s skin light %.2f: share fed to glow %.3f, veil at most about %.0f%% of the skin's own light" % (name, v, fb, 100*fb*strength*inten*1.3))  # Godot default levels .8 + .4 + .1

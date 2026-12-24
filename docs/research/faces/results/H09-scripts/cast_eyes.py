"""Alice: how much of each eye and brow sits in the cast shadow of fringe and hat, by light angle"""
import sys, numpy as np
from face_render import Hero, View
h = Hero(sys.argv[1], "alice")
v = View(h, None, 0, 0, .7, 22, size=(500, 500), only=None)
from face_render import FACE_PARTS
W = [i for i, p in enumerate(h.parts)]
import types
posed = h.shapes(None)
V, A, T, P, b = [], [], [], [], 0
for i, p in enumerate(h.parts):
    V.append(posed[i]); A.append(np.concatenate([posed[i], p["n"], p["uv"], p["v"]], 1)); T.append(p["f"] + b); P.append(np.full(len(p["f"]), i)); b += len(posed[i])
V, A, T, P = map(np.concatenate, (V, A, T, P))
cut = h.tex["eyes"][..., 3].copy(); on = np.array([p["node"] == "Face_Eye" for p in h.parts])
eye = v.mask("Pupil", "Face_Eye", "EyeStar"); skin = v.mask("Face")
x = np.where(v.id >= 0, v.at[..., 0], np.nan)
print("shadowed %: her left eye, her right eye, face skin   (light yaw + = her left, pitch + = from above)")
pit = (-15, 0, 15, 30, 45, 60)
print("yaw " + "".join("   pitch %-8d" % p for p in pit))
for yaw in (-90, -60, -45, -30, -15, 0, 15, 30, 45, 60, 90):
    s = "%4d" % yaw
    for p in pit:
        v.cast(V, T, P, (yaw, p), cut, on, A)
        q = 1 - v.shadow
        s += "  %3.0f %3.0f %3.0f   " % (100*q[eye & (x > 0)].mean(), 100*q[eye & (x < 0)].mean(), 100*q[skin].mean())
    print(s)

"""H09 test: smug and half_smile raise the LEFT brow, which her fringe covers. Counts the brow pixels that change against neutral
   as written, and with the left and right brow weights swapped.   swap_brows.py REPO [YAW]"""
import sys, numpy as np
import face_render as fr
H = fr.Hero(sys.argv[1], "alice"); E = fr.expressions(sys.argv[1]); yaw = float(sys.argv[2]) if len(sys.argv) > 2 else -20
def swap(e):
    o = {k: dict(v) for k, v in e.items()}
    o["Brow"] = {(k[:-1] + ("R" if k.endswith("L") else "L")) if k[-2:] in ("_L", "_R") else k: w for k, w in e.get("Brow", {}).items()}
    return o
def pic(e):
    v = fr.View(H, e, yaw, 0, 1.2, 12, size=(700, 700)); return v, fr.picture(v.shade((yaw, 10), key=.5, ambient=(0, 0, 0), face_mode="flat"))
n, pn = pic(E["neutral"])
for name in ("smug", "half_smile"):
    for tag, e in (("as written", E[name]), ("swapped", swap(E[name]))):
        v, p = pic(e); m = v.mask("Brow") | n.mask("Brow")
        print("yaw %.0f %-10s %-10s brow pixels that change %d" % (yaw, name, tag, ((np.abs(p - pn).max(-1) > .10) & m).sum()))

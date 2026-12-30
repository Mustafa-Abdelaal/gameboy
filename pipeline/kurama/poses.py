"""The pose test picture. Needs the mesh written by dump.py into <folder>, then, with Blender's own python:
python3.13 -I pipeline/kurama/poses.py <folder> <out.png>
Top row: resting head, jaw at its safe opening, belly at its safe size (two sides).
Middle row: the waiting pose close up (front, 50 degrees), his left arm at rest, bent at elbow and wrist.
Bottom row: the waiting pose from four sides."""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import geo
import rig
import softrender as sr

d = np.load(os.path.join(sys.argv[1], "mesh.npz"))
sr.T = d["tex"]
v, f = geo.weld(d["v"].astype(float), d["f"])
v, f, uv, _ = geo.whole_hands(v, f, d["uv"], sr.T)
v, uv = geo.repaint(v, f, uv, sr.T)
w = rig.weights(v, f)


def shot(pose, centre, scale, turn=0):
    sr.V = rig.skin(v, w, pose)
    seen = np.linalg.norm(sr.V[f].mean(1) - centre, axis=1) < scale * 0.75  # all of him this sharp takes 8 GB
    return sr.render(sr.prep(f[seen], uv[seen], scale / 700), np.array(centre, float), scale, turn, 0, 700, grid=False)


bent = {"ForeArm_L": (0.1, -0.9, 0.4), "Hand_L": (-0.7, -0.7, -0.2), "Fingers_L": (-0.9, 0.0, -0.5)}
idle = rig.idle(0)
head, waist, whole = (-0.05, -0.2, 2.05), (0, 0, 1.45), (0, 0.2, 1.4)
rows = [
    [shot({}, head, 0.8, 45), shot({"Jaw": rig.jaw_open(rig.JAW_SAFE)}, head, 0.8, 45),
     shot({"Belly": ("scale", rig.BELLY_SAFE)}, waist, 1.3, 60), shot({"Belly": ("scale", rig.BELLY_SAFE)}, waist, 1.3, 90)],
    [shot(idle, (0, -0.2, 1.7), 1.4), shot(idle, (0, -0.2, 1.7), 1.4, 50), shot({}, (0.35, 0, 1.85), 1.8, 30), shot(bent, (0.35, 0, 1.85), 1.8, 30)],
    [shot(idle, whole, 3.2, a) for a in (0, 45, 90, 180)],
]
sr.png(sys.argv[2], np.concatenate([np.concatenate(r, 1) for r in rows], 0))

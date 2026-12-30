"""The pose test picture. Needs the mesh written by dump.py into <folder>, then, with Blender's own python:
python3.13 -I pipeline/kurama/poses.py <folder> <out.png>
Top row: resting head, jaw open, both arms at rest, his left arm bent at elbow and wrist.
Bottom row: arms crossed with side heads hanging (front, 45 degrees), tails folded behind (side), belly swollen."""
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
masks = geo.ball_faces(v, f)
v, uv = geo.repaint(v, f, d["uv"], sr.T)
v, f, uv = geo.close_holes(v, f[masks["body"]], uv[masks["body"]], sr.T)
v, f = geo.used(v, f)
w = rig.weights(v, f)


def shot(pose, centre, scale, turn=0):
    sr.V = rig.skin(v, w, pose)
    return sr.render(sr.prep(f, uv), np.array(centre, float), scale, turn, 0, 700, grid=False)


jaw = {"Jaw": rig.aim("Jaw", (0, 0, -0.9))}
bent = {"ForeArm_L": (0.1, -0.9, 0.4), "Hand_L": (-0.7, -0.7, -0.2), "Fingers_L": (-0.9, 0.0, -0.5)}
idle = dict(rig.ARMS_CROSSED, **rig.HEAD_HANGS)
rows = [
    [shot({}, (-0.05, -0.2, 2.05), 0.8, 45), shot(jaw, (-0.05, -0.2, 2.05), 0.8, 45),
     shot({}, (0.35, 0, 1.85), 1.8, 30), shot(bent, (0.35, 0, 1.85), 1.8, 30)],
    [shot(idle, (0, 0, 1.8), 1.8), shot(idle, (0, 0, 1.8), 1.8, 45),
     shot(dict(idle, **rig.TAILS_FOLDED), (0, 0.3, 1.4), 3.4, 90), shot({"Belly": ("scale", 1.9)}, (0, 0, 1.45), 1.3, 60)],
]
sr.png(sys.argv[2], np.concatenate([np.concatenate(r, 1) for r in rows], 0))

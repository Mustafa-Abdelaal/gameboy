"""H09 test: the drawn-anime cheat of sliding the mouth toward the camera side of the face.
   Slides the mouth area round the head (soft edge) by N mm at several yaws; draws a sheet and counts
   how much of the far half of the mouth is still seen, and where the mouth sits between chin tip and near jaw.
   mouth_shift.py REPO SHEET.png"""
import sys, numpy as np
from PIL import Image
import face_render as fr
repo, out = sys.argv[1:3]
H = fr.Hero(repo, "alice"); E = fr.expressions(repo); base = H.shapes
SH = {"mm": 0.0, "nose": 0.0}
CY, HALF_W, HALF_H, EDGE = 1.5425, .026, .016, .016
def bent(e):
    o = base(e)
    if SH["mm"] == 0: return o
    r = []
    for p, v in zip(H.parts, o):
        if p["node"] != "Face": r.append(v); continue
        rest = p["v"]
        dx = np.maximum(abs(rest[:, 0]) - HALF_W, 0); dy = np.maximum(abs(rest[:, 1] - CY) - HALF_H, 0)
        d = np.sqrt(dx**2 + dy**2) / EDGE
        w = np.clip(1 - d, 0, 1); w = w*w*(3-2*w)
        w[rest[:, 2] < H.centre[2]] = 0
        # turn round a vertical line in the middle of the head so the mouth stays on the cheek
        zc = H.hi[2] - .085; rad = np.hypot(v[:, 0], v[:, 2]-zc)
        a = w * SH["mm"]/1000 / np.maximum(rad, .03)
        x, z = v[:, 0], v[:, 2]-zc
        n = v.copy(); n[:, 0] = x*np.cos(a) + z*np.sin(a); n[:, 2] = z*np.cos(a) - x*np.sin(a) + zc
        r.append(n)
    return r
H.shapes = bent
S = 330; rows = []
for yaw, ex in ((-25, "half_smile"), (-35, "big_grin"), (-45, "angry"), (-60, "surprised")):
    row = []
    for mm in (0, 3, 6, 9, 14):
        SH["mm"] = -mm     # minus = toward her right, the camera side here
        v = fr.View(H, E.get(ex, E["half_smile"]), yaw, 0, 1.2, 9.5, size=(2*S, 2*S))
        q = v.at[..., 8:11]; m = v.mask("Face") & (q[..., 1] > 1.530) & (q[..., 1] < 1.555) & (abs(q[..., 0]) < .028)
        far, near = (m & (q[..., 0] > 0)).sum(), (m & (q[..., 0] < 0)).sum()
        print("yaw %4d %-11s shift %2d mm: far half of the mouth %.0f%% as wide as the near half" % (yaw, ex, mm, 100*far/max(near, 1)))
        im = fr.picture(v.shade((yaw+30, 10), face_mode="flat")); im[v.id < 0] = (.2, .21, .26)
        im = im.reshape(S, 2, S, 2, 3).mean((1, 3)); row.append(im)
    rows.append(np.concatenate(row, 1))
Image.fromarray((np.concatenate(rows)*255).astype(np.uint8)).save(out)

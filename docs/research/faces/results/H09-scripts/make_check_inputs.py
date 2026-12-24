"""Draws SHOT, IDS, BARE and NEUTRAL for check_closeup.py from the scratch renderer, to try the checker out.
  make_check_inputs.py REPO OUTDIR EXPRESSION YAW PITCH DIST FOV LIGHTYAW LIGHTPITCH TOTAL_LIGHT VEIL"""
import sys, os
import numpy as np
from PIL import Image
import face_render as fr
from make_check_ids import ids
repo, out, expr = sys.argv[1:4]
yaw, pitch, dist, fov, ly, lp, total, veil = map(float, sys.argv[4:12])
os.makedirs(out, exist_ok=True)
h = fr.Hero(repo, "alice"); E = fr.expressions(repo)
kw = dict(yaw=yaw, pitch=pitch, dist=dist, fov=fov, size=(960, 540))
def shot(e, light):
    v = fr.View(h, E[e], light=light, **kw)
    lin = v.shade(light, key=total, ambient=(0, 0, 0), face_mode="flat") + veil * .83 * total
    return v, fr.picture(lin)
v, p = shot(expr, (ly, lp)); fr.save(out + "/shot.png", p, mask=v.id >= 0)
Image.fromarray(ids(v)).save(out + "/ids.png")
Image.fromarray(ids(fr.View(h, E[expr], only=fr.FACE_PARTS, **kw))).save(out + "/bare.png")
v, p = shot("neutral", (ly, lp)); fr.save(out + "/neutral.png", p, mask=v.id >= 0)

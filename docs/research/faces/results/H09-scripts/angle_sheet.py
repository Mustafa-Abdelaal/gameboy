"""Contact sheet: Alice "angry" at nine camera angles.  angle_sheet.py REPO SHEET.jpg"""
import sys, numpy as np
from PIL import Image, ImageDraw
import face_render as fr
H = fr.Hero(sys.argv[1], "alice"); E = fr.expressions(sys.argv[1]); S = 420; T = 260
A = [(-60, 0), (-45, 0), (-30, 0), (0, 0), (30, 0), (45, 0), (0, -20), (0, 10), (0, 20), (0, 30), (-30, 20), (30, 20)]
im = Image.new("RGB", (6*T, 2*T))
for i, (y, p) in enumerate(A):
    v = fr.View(H, E["angry"], y, p, 1.2, 12, size=(S, S))
    c = fr.picture(v.shade((y, 10), key=.5, ambient=(0, 0, 0), face_mode="flat")); c[v.id < 0] = (.2, .21, .26)
    t = Image.fromarray((c*255).astype(np.uint8)).resize((T, T), Image.LANCZOS)
    ImageDraw.Draw(t).text((6, T-16), "yaw %d pitch %d" % (y, p), fill=(255, 255, 255))
    im.paste(t, (i % 6*T, i//6*T))
im.save(sys.argv[2], quality=85)

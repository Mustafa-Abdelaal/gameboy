"""H09 test: painted-map shadow against surface-shape shadow on the same face (Welt, Saber).
 1) ragged edge: length of the light/dark border on the face, next to the smooth painted one, and number of separate shadow islands
 2) shimmer: how many face pixels flip light<->dark when the light turns 2 degrees (one frame of a slow orbit)
 shadow_compare.py REPO SHEET.png"""
import sys, numpy as np
from PIL import Image
import face_render as fr
from scipy import ndimage
repo, out = sys.argv[1:3]; S = 420; sheet = []
for hero in ("welt", "saber"):
    H = fr.Hero(repo, hero)
    v = fr.View(H, None, -20, 0, 1.2, 10.5, size=(S, S), only=("Face",)); face = v.mask("Face"); v2 = fr.View(H, None, -20, 0, 1.2, 10.5, size=(S, S))
    for mode in ("map", "normal"):
        row = []
        for ly in (30, 50, 60, 70, 80, 95, 120):
            L = {}
            for d in (0, 2):
                v.shade((ly+d, 15), face_mode=mode); L[d] = np.nan_to_num(v.lit, nan=1.0)
            dark = face & (L[0] < .5); inner = ndimage.binary_erosion(face, iterations=4)
            edge = (np.hypot(*np.gradient((L[0] > .5).astype(float))) > 0) & inner
            lab, n = ndimage.label(dark & inner); big = sum(1 for s in np.bincount(lab.ravel())[1:] if s > 12)
            flip = ((L[0] > .5) != (L[2] > .5)) & face
            print("%-6s %-6s light yaw %3d: dark %.0f%% of face, border %4d px, separate dark patches %2d, flips in 2 deg %.1f%%" % (hero, mode, ly, 100*dark.sum()/face.sum(), edge.sum(), big, 100*flip.sum()/face.sum()))
            im = fr.picture(v2.shade((ly, 15), face_mode=mode)); im[v2.id < 0] = (.2, .21, .26); row.append(im)
        sheet.append(np.concatenate(row, 1))
im = Image.fromarray((np.concatenate(sheet)*255).astype(np.uint8)); im.resize((im.width//2, im.height//2)).save(out)

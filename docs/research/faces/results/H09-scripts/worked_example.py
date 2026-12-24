"""H09 worked example: Alice's first ultimate close-up, 80 frames at 60 per second, keyed with her own shapes.
   Top row = the keys as the game draws her today, bottom row = brows, lashes and pupils laid over the fringe at 0.6.
   worked_example.py REPO SHEET.jpg OUTDIR   (OUTDIR gets shot/ids/bare/neutral pictures for check_closeup.py)"""
import sys, os
import numpy as np
from PIL import Image, ImageDraw
import face_render as fr
import make_check_ids as mk
repo, sheet, out = sys.argv[1:4]
CAM = dict(yaw=-20, pitch=0, dist=1.07, fov=14)          # the camera the shot already has
LIGHT = (-25, 10)                                        # face light: camera side, 10 degrees up
# part, shape: (frame, weight) ...
KEYS = {("Face", "Mouth_Doya01"): [(0, .3), (15, .3), (39, 0)],
        ("Face", "Mouth_Doya02"): [(0, 0), (15, 0), (39, .8), (72, .85)],
        ("Face_Eye", "Eye_Jito"): [(0, 0), (12, 0), (30, .55)],
        ("Brow", "Brow_Up_L"): [(0, 0), (12, 0), (30, .8)],
        ("Brow", "Brow_Down_R"): [(0, 0), (12, 0), (30, .5)]}
def at(keys, f):
    for (a, x), (b, y) in zip(keys, keys[1:]):
        if a <= f <= b:
            t = (f - a) / (b - a); return x + (y - x) * t * t * (3 - 2 * t)
    return keys[-1][1]
def pose(f):
    e = {}
    for (p, s), k in KEYS.items(): e.setdefault(p, {})[s] = at(k, f)
    return e
H = fr.Hero(repo, "alice")
def frame(e, share, size):
    a = fr.View(H, e, size=size, **CAM); b = fr.View(H, e, size=size, only=fr.FACE_PARTS, **CAM)
    pa, pb = (fr.picture(v.shade(LIGHT, key=.5, ambient=(0, 0, 0), face_mode="flat")) for v in (a, b))
    pa[a.id < 0] = (.2, .21, .26)
    lum = pb @ [.2126, .7152, .0722]
    lash = b.mask("Face_Eye") & (b.at[..., 9] < 1.62) & (lum < .85 * np.median(lum[b.mask("Face")]))
    part = b.mask("Brow", "Pupil", "EyeStar") | lash
    over = part & a.mask("Bang")
    pa[over] = pa[over] * (1 - share) + pb[over] * share
    return a, b, pa, over
F = (0, 21, 30, 39, 72)
rows = []
for share in (0, .6):
    row = []
    for f in F:
        c = frame(pose(f), share, (440, 440))[2]
        im = Image.fromarray((c * 255).astype(np.uint8)); ImageDraw.Draw(im).text((8, 6), f"frame {f}", fill="white"); row.append(np.asarray(im))
    rows.append(np.concatenate(row, 1))
Image.fromarray(np.concatenate(rows)).save(sheet, quality=86)
for f in F:
    for share in (0, .6):
        d = f"{out}/f{f}_{int(share*10)}"; os.makedirs(d, exist_ok=True)
        a, b, p, over = frame(pose(f), share, (960, 540)); n = frame(pose(0), share, (960, 540))[2]
        ids, bare = mk.ids(a), mk.ids(b)
        if share: ids[over] = bare[over]
        for name, im in (("shot", (p*255).astype(np.uint8)), ("neutral", (n*255).astype(np.uint8)), ("ids", ids), ("bare", bare)):
            Image.fromarray(im).save(f"{d}/{name}.png")

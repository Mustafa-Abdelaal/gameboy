"""H09 test (her Face_Eye part also holds the forehead skin, so only its dark lash pixels are drawn through): what drawing the brows and eyes through the fringe buys. Same frame twice: as today, and with the brow, lashes and
   pupil laid over the hair at SHARE (0 to 1) where only the fringe hides them (not the hat).
   Counts pixels an expression changes in the brow and eye area, and draws a sheet.   brows_through_hair.py REPO SHEET.png [YAW,PITCH ...]"""
import sys, numpy as np
from PIL import Image
import face_render as fr
repo, out = sys.argv[1:3]
VIEWS = [tuple(map(int, a.split(','))) for a in sys.argv[3:]] or [(0, 0), (-25, 0), (25, 0), (0, 15)]
H = fr.Hero(repo, "alice"); E = fr.expressions(repo); S = 480
def frame(e, yaw, pitch, share):
    kw = dict(yaw=yaw, pitch=pitch, dist=1.2, fov=12, size=(S, S))
    a = fr.View(H, E[e], **kw); b = fr.View(H, E[e], only=fr.FACE_PARTS, **kw)
    pa, pb = (fr.picture(v.shade((yaw, 10), key=.5, ambient=(0, 0, 0), face_mode="flat")) for v in (a, b))
    pa[a.id < 0] = (.2, .21, .26)
    q = b.at[..., 8:11]
    lum = pb @ [.2126, .7152, .0722]
    lash = b.mask("Face_Eye") & (q[..., 1] < 1.62) & (lum < .85 * np.median(lum[b.mask("Face")]))
    part = b.mask("Brow", "Pupil", "EyeStar") | lash
    over = part & a.mask("Bang")
    pa[over] = pa[over] * (1 - share) + pb[over] * share
    return pa, b.mask(*fr.FACE_PARTS) & (q[..., 1] > 1.565)
sheet = []
for yaw, pitch in VIEWS:
    row = []
    for share in (0, .4, .6, .8):
        n, m0 = frame("neutral", yaw, pitch, share); t = []
        for e in ("angry", "surprised", "smug", "half_smile"):
            p, m = frame(e, yaw, pitch, share)
            t.append(int(((np.abs(p - n).max(-1) > .10) & (m | m0)).sum()))
            if e == "angry": row.append(p)
        print("yaw %3d pitch %2d share %.1f: eye and brow pixels that change: angry %5d surprised %5d smug %5d half_smile %5d  total %d" % (yaw, pitch, share, *t, sum(t)))
    sheet.append(np.concatenate(row, 1))
im = Image.fromarray((np.concatenate(sheet) * 255).astype(np.uint8)); im.resize((im.width//2, im.height//2), Image.LANCZOS).save(out)

"""H09 test 1: what each camera angle does to the parts of a face that carry an expression.

For every yaw and pitch it draws the head twice per expression (neutral and posed) at one size and counts,
for the eyes, brows and mouth: how much is still drawn next to the straight-on view ("size"), how much of what the
angle could show is covered by hair or hat ("hidden"), and how many pixels change between neutral and the
expression ("signal", straight on = 1.00). The camera stands at 1.6 m with a 12 degree lens unless told otherwise.

  angle_sweep.py REPO OUT.json [--dist 1.6 --fov 12]
"""
import argparse, json
import numpy as np
import face_render as fr

ap = argparse.ArgumentParser()
ap.add_argument("repo"); ap.add_argument("out")
ap.add_argument("--dist", type=float, default=1.6); ap.add_argument("--fov", type=float, default=12.0)
ap.add_argument("--part", type=int, default=0); ap.add_argument("--parts", type=int, default=1)
A = ap.parse_args()
SIZE = (600, 600)
EXPR = ["half_smile", "big_grin", "smug", "surprised", "angry", "hurt", "eyes_shut_happy", "delighted"]
H = fr.Hero(A.repo, "alice")
E = fr.expressions(A.repo)


def regions(v):
    """masks by where the point sits on the resting face (metres), so a moved shape keeps its region"""
    q = v.at[..., 8:11]
    face = v.mask(*fr.FACE_PARTS)
    x, y = q[..., 0], q[..., 1]
    eye = face & (y > 1.578) & (y < 1.612) & (abs(x) > 0.012) & (abs(x) < 0.068) & ~v.mask("Brow", "Face")
    brow = v.mask("Brow")
    mouth = v.mask("Face") & (y > 1.530) & (y < 1.555) & (abs(x) < 0.028)
    return {"eye_L": eye & (x > 0), "eye_R": eye & (x < 0), "brow_L": brow & (x > 0), "brow_R": brow & (x < 0),
            "mouth_L": mouth & (x > 0), "mouth_R": mouth & (x < 0), "face": face}


def one(a):
    yaw, pitch = a
    kw = dict(yaw=yaw, pitch=pitch, dist=A.dist, fov=A.fov, size=SIZE)
    n = fr.View(H, E["neutral"], **kw); bare = fr.View(H, E["neutral"], only=fr.FACE_PARTS, **kw)
    rn, rb = regions(n), regions(bare)
    out = {"yaw": yaw, "pitch": pitch, "shown": {k: int(m.sum()) for k, m in rn.items()}, "bare": {k: int(m.sum()) for k, m in rb.items()}}
    shade = lambda v: fr.picture(v.shade((0, 20), face_mode="flat"))
    pn = shade(n)
    sig = {}
    box = rb["face"]
    for e in EXPR:
        p = fr.View(H, E[e], **kw)
        d = np.abs(shade(p) - pn).max(-1) > 0.10
        f = p.mask(*fr.FACE_PARTS) | n.mask(*fr.FACE_PARTS)
        d &= f
        q = np.where(p.mask(*fr.FACE_PARTS)[..., None], p.at[..., 8:11], n.at[..., 8:11])
        sig[e] = {"mouth": int((d & (q[..., 1] < 1.565)).sum()), "eyes": int((d & (q[..., 1] >= 1.565) & ~(p.mask("Brow") | n.mask("Brow"))).sum()),
                  "brows": int((d & (p.mask("Brow") | n.mask("Brow"))).sum())}
    out["signal"] = sig
    return out


if __name__ == "__main__":
    jobs = [(y, 0) for y in range(-90, 91, 10)] + [(y, 0) for y in (-65, -55, -45, -35, -25, 25, 35, 45, 55, 65)] + [(y, p) for p in range(-40, 41, 10) if p for y in (-30, 0, 30)]
    json.dump([one(j) for j in jobs[A.part::A.parts]], open(A.out, "w"))

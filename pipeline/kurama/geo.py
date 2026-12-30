"""Kurama's mesh work in plain numpy: welding, cutting the two balls off and closing the palms.
Positions are metres: x = his left, y = behind him, z = up (see common.py)."""
import numpy as np

# The two balls: middle, the way the disc faces, radius with the flames, half thickness.
BALLS = {
    "black": {"at": (0.99, 0.10, 2.36), "face": (-0.05, -1.0, -0.1), "radius": 0.56, "half": 0.24},
    "gold": {"at": (-0.82, 0.12, 2.45), "face": (0.07, -0.9, -0.43), "radius": 0.57, "half": 0.27},
}
# The six hands that hold the balls, which the cut must leave: the middle of a 0.6 m front picture of each hand, then in
# that picture's pixels (718 to the metre, middle at 215.5) the wrist and every claw tip; then the arm (elbow, wrist).
HANDS = [
    ((0.66, 0.20, 2.46), (150, 305), [(165, 112), (192, 118), (232, 150), (275, 195), (150, 190)], (0.37, 0.22, 2.17)),
    ((0.81, 0.13, 2.14), (215, 290), [(176, 105), (211, 135), (289, 125), (262, 190), (140, 220)], (0.56, 0.28, 1.86)),
    ((0.97, 0.08, 1.99), (171, 290), [(78, 75), (166, 40), (221, 165), (250, 155), (276, 178)], (0.63, 0.15, 1.51)),
    ((-0.44, 0.21, 2.50), (207, 262), [(167, 140), (217, 122), (267, 125), (180, 185), (255, 190)], (-0.36, 0.17, 2.17)),
    ((-0.90, -0.42, 2.07), (265, 260), [(47, 110), (87, 100), (130, 125), (172, 145), (262, 148)], (-0.63, -0.19, 1.69)),
    ((-1.10, 0.24, 2.12), (253, 255), [(160, 75), (193, 70), (233, 95), (200, 125), (265, 130)], (-0.72, 0.35, 1.55)),
]


def depths(v, f, x, z):
    """Where a line from front to back at (x, z) goes through the surface."""
    a, b, c = v[f[:, 0]], v[f[:, 1]], v[f[:, 2]]
    e1, e2, p = (b - a)[:, [0, 2]], (c - a)[:, [0, 2]], np.array([x, z]) - a[:, [0, 2]]
    det = e1[:, 0] * e2[:, 1] - e1[:, 1] * e2[:, 0]
    ok = np.abs(det) > 1e-12
    det = np.where(ok, det, 1)
    s = (p[:, 0] * e2[:, 1] - p[:, 1] * e2[:, 0]) / det
    t = (e1[:, 0] * p[:, 1] - e1[:, 1] * p[:, 0]) / det
    m = ok & (s >= 0) & (t >= 0) & (s + t <= 1)
    return a[m, 1] + s[m] * (b[m, 1] - a[m, 1]) + t[m] * (c[m, 1] - a[m, 1])


def hands(v, f):
    """For each hand: elbow, wrist, the middle of the palm, and the claw tips (their depth read off the surface)."""
    out = []
    for at, wrist, tips, elbow in HANDS:
        def spot(p):
            return np.array([at[0] + (p[0] - 215.5) / 718, at[1], at[2] - (p[1] - 215.5) / 718])
        claws = []
        for p in tips:
            c = spot(p)
            y = depths(v, f, c[0], c[2])
            y = y[np.abs(y - at[1]) < 0.16]
            if len(y):
                c[1] = y.min() + 0.02 if at[1] < 0.18 else float(y[np.argmin(np.abs(y - at[1]))])
            claws.append(c)
        w = spot(wrist)
        palm = w + (np.mean(claws, axis=0) - w) * 0.5
        out.append({"elbow": np.array(elbow), "wrist": w, "palm": palm, "claws": claws})
    return out


def hand_faces(v, f):
    """A mask over the faces: the six holding hands and their forearms."""
    mid = v[f].mean(1)
    keep = np.zeros(len(f), bool)
    for h in hands(v, f):
        keep |= segment_distance(mid, h["elbow"], h["wrist"]) < 0.115
        keep |= segment_distance(mid, h["wrist"], h["palm"]) < 0.095
        keep |= np.linalg.norm(mid - h["palm"], axis=1) < 0.095
        for c in h["claws"]:
            knuckle = h["palm"] + (c - h["palm"]) * 0.35
            keep |= segment_distance(mid, h["palm"], knuckle) < 0.07
            keep |= segment_distance(mid, knuckle, c) < 0.048
    return keep


def segment_distance(p, a, b):
    a, b = np.asarray(a, float), np.asarray(b, float)
    ab = b - a
    t = np.clip((p - a) @ ab / (ab @ ab), 0, 1)
    return np.linalg.norm(p - a - t[:, None] * ab, axis=1)


def weld(v, f):
    """Joins points that sit in the same place (the file splits them along picture seams)."""
    _, first, back = np.unique(np.round(v, 5), axis=0, return_index=True, return_inverse=True)
    return v[first], back.ravel()[f]


def edges_of(f):
    return np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]])


def pieces(n, f):
    """A label per point: points joined by faces share one."""
    label = np.arange(n)
    e = edges_of(f)
    while True:
        new = label.copy()
        np.minimum.at(new, e[:, 0], label[e[:, 1]])
        np.minimum.at(new, e[:, 1], label[e[:, 0]])
        new = new[new]
        if np.array_equal(new, label):
            return label
        label = new


def ball_faces(v, f):
    """For each ball a mask over the faces. Everything else is Kurama."""
    mid = v[f].mean(1)
    keep = hand_faces(v, f)
    out = {}
    for name, ball in BALLS.items():
        n = np.array(ball["face"], float)
        n /= np.linalg.norm(n)
        d = mid - ball["at"]
        t = d @ n
        radial = np.linalg.norm(d - t[:, None] * n, axis=1)
        out[name] = (radial < ball["radius"]) & (np.abs(t) < ball["half"]) & ~keep & (np.abs(mid[:, 0]) > 0.3) & (mid[:, 2] > 1.9)
    # crumbs the cut left loose on his side go with the ball they are nearest to
    rest = ~(out["black"] | out["gold"])
    label = pieces(len(v), f[rest])
    lab = label[f[:, 0]]
    main = np.bincount(lab[rest]).argmax()
    loose = rest & (lab != main)
    for name, ball in BALLS.items():
        near = np.linalg.norm(mid - ball["at"], axis=1) < 0.8
        out[name] |= loose & near
    # a ball is its one big piece; loose fingers and flecks that came with it are thrown away
    drop = np.zeros(len(f), bool)
    for name in BALLS:
        big = largest(len(v), f, out[name])
        drop |= out[name] & ~big
        out[name] = big
    body = ~(out["black"] | out["gold"]) & ~drop
    out["body"] = body & ~crumbs(len(v), f, body)
    return out


def largest(n, f, mask):
    lab = pieces(n, f[mask])[f[:, 0]]
    return mask & (lab == np.bincount(lab[mask]).argmax())


def crumbs(n, f, mask, least=60):
    """Faces of pieces too small to be anything."""
    lab = pieces(n, f[mask])[f[:, 0]]
    return mask & (np.bincount(lab[mask], minlength=n)[lab] < least)


def holes(f):
    """Closed rings of edges that only one face uses (point numbers in order, turned so a new face fits)."""
    e = edges_of(f)
    have = set(map(tuple, e.tolist()))
    after = {}
    for a, b in e.tolist():
        if (b, a) not in have:
            after.setdefault(b, []).append(a)
    loops = []
    while after:
        start = next(iter(after))
        walk, at = [start], start
        while at in after:
            nxt = after[at].pop()
            if not after[at]:
                del after[at]
            if nxt in walk:
                i = walk.index(nxt)
                loops.append(walk[i:])
                walk = walk[:i]
            walk.append(nxt)
            at = nxt
    return [l for l in loops if len(l) >= 3]


def close_holes(v, f, uv, tex=None):
    """A fan over every hole, painted with the colour found on its rim. Returns v, f, uv with the new faces at the end."""
    corner = {}
    for tri, t in zip(f.tolist(), uv):
        for p, q in zip(tri, t):
            corner[p] = q
    newv, newf, newuv = [v], [f], [uv]
    n = len(v)
    for loop in holes(f):
        centre = v[loop].mean(0)
        spot = corner[loop[0]]
        if tex is not None:  # the rim point with the most middling colour, so a black claw doesn't paint the whole cap
            rim = np.array([corner[p] for p in loop])
            at = (np.mod(rim, 1) * (np.array(tex.shape[1::-1]) - 1)).astype(int)
            colours = tex[at[:, 1], at[:, 0]].astype(float)
            spot = rim[np.linalg.norm(colours - np.median(colours, axis=0), axis=1).argmin()]
        newv.append(centre[None])
        for a, b in zip(loop, loop[1:] + loop[:1]):
            newf.append(np.array([[a, b, n]]))
            newuv.append(np.repeat(spot[None], 3, 0)[None])
        n += 1
    return np.concatenate(newv), np.concatenate(newf), np.concatenate(newuv)


def used(v, f):
    """Only the points the faces use."""
    ids, back = np.unique(f, return_inverse=True)
    return v[ids], back.reshape(f.shape)


# Paint mistakes of the source: (x from, to, z from, to, only faces in front of this y, flatten the shape too)
PATCHES = [
    (-0.06, 0.09, 1.43, 1.70, -0.05, True),  # a spare little fox face in the middle of his chest
    (0.735, 0.825, 1.65, 1.72, 0.12, False),  # a stray mark on his left forearm
    (1.035, 1.095, 2.17, 2.27, 0.10, False),  # a stray orange mark on the black ball
]


def repaint(v, f, uv, tex):
    """Each patch takes the middling colour of the skin round it. Returns new v and uv."""
    v, uv = v.copy(), uv.copy()
    mid = v[f].mean(1)
    normal = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    size = np.array(tex.shape[1::-1]) - 1
    for x0, x1, z0, z1, front, flatten in PATCHES:
        def box(grow):
            return ((mid[:, 0] > x0 - grow) & (mid[:, 0] < x1 + grow) & (mid[:, 2] > z0 - grow) & (mid[:, 2] < z1 + grow)
                    & (mid[:, 1] < front) & (flatten | (normal[:, 1] < 0)))
        inside = box(0.0)
        ring = uv[box(0.04) & ~inside].mean(1)
        if not inside.any() or not len(ring):
            continue
        at = (np.mod(ring, 1) * size).astype(int)
        colours = tex[at[:, 1], at[:, 0]].astype(float)
        light = colours @ [0.3, 0.6, 0.1]  # a light one of them: the middle colour takes in the black stripes and looks muddy
        uv[inside] = ring[np.abs(light - np.percentile(light, 75)).argmin()]
        if flatten:
            move = np.unique(f[inside])
            move = move[~np.isin(move, f[~inside])]
            e = edges_of(f[inside])
            for _ in range(300):
                total, count = np.zeros_like(v), np.zeros(len(v))
                for a, b in ((e[:, 0], e[:, 1]), (e[:, 1], e[:, 0])):
                    np.add.at(total, a, v[b])
                    np.add.at(count, a, 1)
                v[move] = total[move] / count[move][:, None]
    return v, uv

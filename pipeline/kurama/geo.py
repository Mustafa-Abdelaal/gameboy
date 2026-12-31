"""Kurama's mesh work in plain numpy: welding, cutting the two balls off, giving every arm a whole hand, paint fixes.
The source is one closed skin: cutting five wrists sets both balls loose, and a copied hand closes each cut, so no hole is left.
Positions are metres: x = his left, y = behind him, z = up (see common.py)."""
import numpy as np

# The middle of the two balls in the source model.
BALLS = {"black": (0.99, 0.10, 2.36), "gold": (-0.82, 0.12, 2.45)}
# The six raised hands: the middle of a 0.6 m front picture of each hand, then in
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


def used(v, f):
    """Only the points the faces use."""
    ids, back = np.unique(f, return_inverse=True)
    return v[ids], back.reshape(f.shape)


# Every raised hand is a copy of his one whole hand: number 4 in HANDS, his right front one (mirrored for the left arms).
# Per hand: where its own arm is cut (metres past the wrist, minus = nearer the elbow), the ball its palm turns to, and how many
# degrees it is rolled about the arm away from that.
DONOR, DONOR_CUT, DONOR_PALM = 4, -0.05, (0.845, 0, 0.534)
# The finger too many on that hand, in its own axes (palm side, across, along the arm): where it is cut, which way it points, its tip.
EXTRA_AT, EXTRA_WAY, EXTRA_TIP = (0.0, -0.01, 0.135), (0.15, 0, 1), (0.021, 0.036, 0.237)
GRAFTS = {0: (-0.075, "black", 0), 1: (-0.105, "black", 90), 2: (-0.075, "black", -30), 3: (-0.085, "gold", 0), 5: (-0.05, "gold", 0)}


def side_frame(axis, towards):
    """Rows: the side the palm looks to, the third way, along the arm."""
    z = axis / np.linalg.norm(axis)
    x = towards - (towards @ z) * z
    x /= np.linalg.norm(x)
    return np.stack([x, np.cross(z, x), z])


def clip(v, f, uv, origin, normal, near):
    """Splits the faces the plane goes through, close to origin. Returns v, f, uv, and which faces are past the plane there."""
    h = (v - origin) @ normal
    mid = v[f].mean(1) - origin
    flat = np.linalg.norm(mid - (mid @ normal)[:, None] * normal, axis=1) < near
    cross = flat & (h[f].min(1) < 0) & (h[f].max(1) > 0)
    points, newf, newuv, made = [], [], [], {}
    for tri, t in zip(f[cross].tolist(), uv[cross]):
        below, above = [], []
        for i in range(3):
            a, b, ta, tb = tri[i], tri[(i + 1) % 3], t[i], t[(i + 1) % 3]
            (above if h[a] > 0 else below).append((a, ta))
            if (h[a] > 0) != (h[b] > 0):
                s, key = h[a] / (h[a] - h[b]), (min(a, b), max(a, b))
                if key not in made:
                    made[key] = len(v) + len(points)
                    points.append(v[a] + s * (v[b] - v[a]))
                for part in (above, below):
                    part.append((made[key], ta + s * (tb - ta)))
        for part in (below, above):
            for i in range(1, len(part) - 1):
                newf.append([part[0][0], part[i][0], part[i + 1][0]])
                newuv.append([part[0][1], part[i][1], part[i + 1][1]])
    v = np.concatenate([v, points])
    f, uv = np.concatenate([f[~cross], newf]), np.concatenate([uv[~cross], newuv])
    mid = v[f].mean(1) - origin
    up = mid @ normal
    flat = np.linalg.norm(mid - up[:, None] * normal, axis=1) < near
    return v, f, uv, flat & (up > 0) & (up < 0.12)


def rim(v, f, origin, normal):
    """The longest ring of open edges lying in the plane."""
    flat = np.abs((v - origin) @ normal) < 1e-6
    rings = [l for l in holes(f) if flat[l].mean() > 0.6]
    return max(rings, key=lambda l: np.linalg.norm(v[l] - np.roll(v[l], 1, 0), axis=1).sum())


def bridge(v, a, b):
    """Triangles between two rings that run opposite ways round (as holes() gives them)."""
    b = b[::-1]
    k = np.linalg.norm(v[b] - v[a[0]], axis=1).argmin()
    b = b[k:] + b[:k]
    i = j = 0
    out = []
    while i < len(a) or j < len(b):
        p, q = a[i % len(a)], b[j % len(b)]
        p2, q2 = a[(i + 1) % len(a)], b[(j + 1) % len(b)]
        if j == len(b) or (i < len(a) and np.linalg.norm(v[p2] - v[q]) < np.linalg.norm(v[q2] - v[p])):
            out.append([p, p2, q])
            i += 1
        else:
            out.append([p, q2, q])
            j += 1
    return np.array(out)


def main_piece(n, f):
    lab = pieces(n, f)[f[:, 0]]
    return lab == np.bincount(lab).argmax()


def relax(v, f, move, rounds):
    """Pulls the points in `move` to the middle of their neighbours, again and again: rounds a corner off."""
    v, e = v.copy(), edges_of(f)
    move = np.intersect1d(np.arange(len(v))[move], f)
    for _ in range(rounds):
        total, count = np.zeros_like(v), np.zeros(len(v))
        for a, b in ((e[:, 0], e[:, 1]), (e[:, 1], e[:, 0])):
            np.add.at(total, a, v[b])
            np.add.at(count, a, 1)
        v[move] = total[move] / count[move][:, None]
    return v


def cap(v, f, uv, ring, raise_by):
    """Closes a ring with a low roof, in the paint of the faces round it."""
    middle = v[ring].mean(0) + raise_by
    n = len(v)
    paint = uv[np.isin(f, ring).any(1)].mean(1)
    pick = paint[np.linalg.norm(paint - np.median(paint, 0), axis=1).argmin()]
    new = [[a, b, n] for a, b in zip(ring, ring[1:] + ring[:1])]
    return np.concatenate([v, middle[None]]), np.concatenate([f, new]), np.concatenate([uv, np.tile(pick, (len(new), 3, 1))])


def five_digits(v, f, uv, at, df):
    """The source hand has a thumb and five fingers: takes the short one beyond the little finger off."""
    o, normal = at + np.array(EXTRA_AT) @ df, np.array(EXTRA_WAY) @ df
    normal /= np.linalg.norm(normal)
    v, f, uv, _ = clip(v, f, uv, o, normal, 0.06)
    mid = v[f].mean(1) - o
    above = np.nonzero((mid @ normal > 0) & (np.linalg.norm(mid, axis=1) < 0.2))[0]
    lab = pieces(len(v), f[above])
    tip = np.linalg.norm(v - (at + np.array(EXTRA_TIP) @ df), axis=1).argmin()
    gone = above[lab[f[above][:, 0]] == lab[tip]]
    keep = np.ones(len(f), bool)
    keep[gone] = False
    f, uv = f[keep], uv[keep]
    v, f, uv = cap(v, f, uv, rim(v, f, o, normal), normal * 0.01)
    q = (v - at) @ df.T - EXTRA_AT
    near = (np.linalg.norm(q, axis=1) < 0.065) & (q[:, 0] > -0.04) & (q[:, 2] < 0.01)
    return relax(v, f, near, 60), f, uv


def whole_hands(v, f, uv, tex):
    """Cuts five hands off below their black band, with the balls they hold, and puts a copy of the whole one on each arm.
    Returns v, f, uv and per hand the matrix that takes a point of the donor hand to its copy."""
    hs = hands(v, f)
    d = hs[DONOR]
    df = side_frame(d["wrist"] - d["elbow"], np.array(DONOR_PALM))
    at = d["wrist"] + df[2] * DONOR_CUT
    v, f, uv = five_digits(v, f, uv, at, df)
    dv, dfaces, duv, _ = clip(v, f, uv, at, df[2], 0.13)
    mid = dv[dfaces].mean(1)
    past = ((mid - at) @ df[2] > 0) & (np.linalg.norm(mid - d["palm"], axis=1) < 0.3)
    dfaces, duv = dfaces[past], duv[past]
    big = main_piece(len(dv), dfaces)
    dv, dfaces = used(dv, dfaces[big])
    duv = duv[big]
    dring = rim(dv, dfaces, at, df[2])
    dmid = dv[dring].mean(0)
    dsize = np.linalg.norm(dv[dring] - dmid, axis=1).mean()

    stumps = {}
    for i, (cut, ball, roll) in GRAFTS.items():
        h = hs[i]
        frame = side_frame(h["wrist"] - h["elbow"], np.array(BALLS[ball]) - h["wrist"])
        c, s = np.cos(np.radians(roll)), np.sin(np.radians(roll))
        frame = np.array([[c, s, 0], [-s, c, 0], [0, 0, 1]]) @ frame
        o = h["wrist"] + frame[2] * cut
        v, f, uv, past = clip(v, f, uv, o, frame[2], 0.12)
        f, uv = f[~past], uv[~past]
        stumps[i] = (o, frame)
    big = main_piece(len(v), f)
    f, uv = f[big], uv[big]

    at = (np.mod(uv, 1) * (np.array(tex.shape[1::-1]) - 1)).astype(int)
    black = uv[tex[at[..., 1], at[..., 0]].astype(int).sum(2).max(1).argmin()]
    matrix = {DONOR: np.eye(4)}
    for i, (o, frame) in stumps.items():
        ring = rim(v, f, o, frame[2])
        mid = v[ring].mean(0)
        size = np.clip(np.linalg.norm(v[ring] - mid, axis=1).mean() / dsize, 0.95, 1.15)
        left = i < 3
        r = size * frame.T @ np.diag([1.0, -1.0 if left else 1.0, 1.0]) @ df
        m = np.eye(4)
        m[:3, :3], m[:3, 3] = r, mid + frame[2] * 0.004 - r @ dmid
        matrix[i] = m
        way = -1 if left else 1  # a mirrored face has to be turned round
        n = len(v)
        v = np.concatenate([v, dv @ r.T + m[:3, 3]])
        seam = bridge(v, ring, [p + n for p in dring[::way]])
        f = np.concatenate([f, dfaces[:, ::way] + n, seam])
        uv = np.concatenate([uv, duv[:, ::way], np.repeat(black[None], len(seam), 0)])
    for ring in holes(f):  # two slits of a few centimetres where a cut met a fold
        v, f, uv = cap(v, f, uv, ring, 0)
    return (*used(v, f), uv, matrix)


# Paint mistakes of the source: (x from, to, z from, to, only faces in front of this y, flatten the shape too)
PATCHES = [
    (-0.06, 0.09, 1.43, 1.70, -0.05, True),  # a spare little fox face in the middle of his chest
    (0.735, 0.825, 1.65, 1.72, 0.12, False),  # a stray mark on his left forearm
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
            v = relax(v, f[inside], move, 300)
    return v, uv

"""Gives Madara a face that moves. His model has a real mouth (teeth, tongue, a dark inside) and real eyelids, but nothing that
moves them; this script makes the face shapes (a face shape is a saved second position of the face, mixed in from 0 to 1).
Run it with pipeline/madara/make_face.sh. It reads pipeline/madara/work/madara_before_face.glb (the model without
shapes) and writes assets/characters/madara/madara.glb. The skeleton, the weights and the pictures stay the same;
new at rest are a drawn mouth line (`mouth_line`) and plain skin over his nose (`plain_skin`).
Which shapes make which expression: pipeline/madara/face_shapes.json.

How: a few points are told where to go (the rim of the eyelid, the brow, the lips, the chin), some are told to stay (hairline,
nose, neck), and every point in between follows its neighbours over the skin (`spread`). So the skin stretches and never tears.
Every length is in millimetres. +x is HIS left (the eye his fringe leaves free), +y is up, +z is out of the face."""
import json, os, struct, sys
import numpy as np
from scipy.interpolate import LinearNDInterpolator, NearestNDInterpolator
from scipy.sparse import coo_matrix, diags
from scipy.sparse.csgraph import connected_components, dijkstra
from scipy.sparse.linalg import factorized

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../tools/pipeline/mouth"))
from glb import G  # noqa: E402
from shapes_core import normals, smooth  # noqa: E402

LINE_THICK = 2.0                     # the drawn line of his shut mouth, in the middle; it gets thinner to the corners
SKIN, HAIR, BLACK, GUMS = (231, 186, 165), (63, 76, 93), (0, 0, 0), (132, 60, 77)
MOUTH_X = 21.6                       # half the width of his mouth
SLIT_Y = 1573.9                      # height of the line between his lips
JAW_HINGE = (1606.0, 12.0)           # y and z of the joint of the jaw, in front of the ear


class Model:
    """Surface 1 of his one mesh (all but the eyes), with every point stored once, plus the eyes."""

    def __init__(self, path):
        self.g = G(path)
        self.prims = [{k: self.g.acc(v) for k, v in p["attributes"].items()} | {"F": self.g.acc(p["indices"]).reshape(-1, 3).astype(int)}
                      for p in self.g.j["meshes"][0]["primitives"]]
        b = self.prims[1]
        # the file repeats a point for every triangle that uses it (157,755 points for 36,408 real ones), and a shape stores
        # a move per point: keep each one once. Nothing about the picture changes.
        rows = np.concatenate([b[k].reshape(len(b[k]), -1).view("u4") if b[k].dtype.itemsize == 4 else b[k].astype("u4")
                               for k in ("POSITION", "NORMAL", "TEXCOORD_0", "JOINTS_0", "WEIGHTS_0")], 1)
        _, first, back = np.unique(rows, axis=0, return_index=True, return_inverse=True)
        order = np.argsort(first); rank = np.empty_like(order); rank[order] = np.arange(len(order))
        f = rank[back.ravel()][b["F"]]
        self.b = {k: v[first[order]] for k, v in b.items() if k != "F"}
        self.f = f
        self.weld()

    def weld(self):
        """X: the places (mm), at: place of every point, T: triangles over places."""
        p = self.b["POSITION"].astype(float) * 1000
        _, self.at = np.unique(np.round(p / 0.002).astype(np.int64), axis=0, return_inverse=True)
        self.at = self.at.ravel(); n = self.at.max() + 1
        self.X = np.zeros((n, 3)); self.X[self.at] = p
        self.T = self.at[self.f]
        a, c = np.concatenate([self.T[:, [0, 1]], self.T[:, [1, 2]], self.T[:, [2, 0]]]).T
        self.len = np.maximum(np.linalg.norm(self.X[a] - self.X[c], axis=1), 0.05)
        self.A = coo_matrix((1 / self.len, (a, c)), (n, n)).tocsr(); self.A = self.A.maximum(self.A.T)
        self.D = coo_matrix((self.len, (a, c)), (n, n)).tocsr(); self.D = self.D.maximum(self.D.T)
        self.part = connected_components(self.A)[1]
        im = json.loads(json.dumps(self.g.j["images"][1])); v = self.g.j["bufferViews"][im["bufferView"]]
        from io import BytesIO
        from PIL import Image
        o = v.get("byteOffset", 0)
        px = np.array(Image.open(BytesIO(self.g.b[o:o + v["byteLength"]])).convert("RGB")); h, w = px.shape[:2]
        mid = self.b["TEXCOORD_0"][self.f].mean(1) % 1
        self.colour = px[(mid[:, 1] * h).astype(int), (mid[:, 0] * w).astype(int)]

    def faces(self, rgb):
        return (self.colour == rgb).all(1)

    def places(self, faces):
        out = np.zeros(len(self.X), bool); out[self.T[faces]] = True
        return out


def spread(m, inside, fixed, value):
    """Every place of `inside` that is not `fixed` gets the weighted mean of its neighbours (a soap film between the fixed ones)."""
    out = np.zeros((len(m.X), value.shape[1])); out[fixed] = value[fixed]
    free = np.flatnonzero(inside & ~fixed); have = np.flatnonzero(fixed)
    a = m.A[free][:, free]; b = m.A[free][:, have]
    total = np.asarray(m.A[free].sum(1)).ravel()
    solve = factorized((diags(total) - a).tocsc())
    rhs = b @ value[have]
    for k in range(value.shape[1]):
        out[free, k] = solve(rhs[:, k])
    return out


class Face:
    def __init__(self, m):
        self.m = m; X = m.X
        skin_faces = m.faces(SKIN)
        self.main = np.bincount(m.part[m.T[skin_faces][:, 0]]).argmax()
        self.skin = m.part == self.main
        hair = m.places(m.faces(HAIR) | m.faces((71, 63, 79)) & (X[m.T].mean(1)[:, 1] > 1680)) & self.skin
        self.hair = hair; self.black = m.places(m.faces(BLACK)) & self.skin
        x, y, z = X.T
        # nothing outside the front of the face ever moves
        self.still = self.skin & (hair | (z < 5) | (abs(x) > 84) | (y > 1715) | (y < 1520))
        e = np.concatenate([m.T[:, [0, 1]], m.T[:, [1, 2]], m.T[:, [2, 0]]]); e = np.sort(e[self.skin[e[:, 0]]], 1)
        q, k = np.unique(e, axis=0, return_counts=True); self.rim_edges = q[k == 1]
        self.eye = m.g.acc(m.g.j["meshes"][0]["primitives"][0]["attributes"]["POSITION"]).astype(float) * 1000
        self.lines(); self.mouth_parts()

    def lines(self):
        """The rims of the two eye holes and the drawn lines around them (each is a strip of black triangles)."""
        m, X = self.m, self.m.X
        self.rim, self.lash, self.crease, self.under, self.brow = {}, {}, {}, {}, {}
        n = len(X); r = self.rim_edges
        loops = connected_components(coo_matrix((np.ones(len(r)), (r[:, 0], r[:, 1])), (n, n)))[1]
        t = m.T[m.faces(BLACK) & self.skin[m.T[:, 0]]]
        strips = connected_components(coo_matrix((np.ones(3 * len(t)), (t.ravel(), np.roll(t, 1, 1).ravel())), (n, n)))[1]
        violet = m.places(m.faces((71, 63, 79))) & self.skin
        for side in (1, -1):
            mine = np.zeros(n, bool); mine[np.unique(r)] = True
            mine &= (X[:, 0] * side > 15) & (X[:, 1] > 1635) & (X[:, 1] < 1660) & (X[:, 2] > 60)
            self.rim[side] = np.flatnonzero(loops == np.bincount(loops[mine]).argmax())
            def strip(px, py, side=side):
                use = np.unique(t); k = use[((X[use] * [side, 1, 0] - [px, py, 0]) ** 2).sum(1).argmin()]
                return np.flatnonzero(strips == strips[k])
            near = strip(45.2, 1656.0)                                    # on his right the crack in the cheek hangs on the eyeliner
            self.lash[side] = near[np.sqrt(((X[near][:, None] - X[self.rim[side]][None]) ** 2).sum(2)).min(1) < 4.0]
            self.crease[side] = strip(46.0, 1661.4)
            u = strip(37.0, 1634.3); u = u[(X[u][:, 1] > 1632) & (X[u][:, 1] < 1646) & (np.abs(X[u][:, 0]) > 20) & (np.abs(X[u][:, 0]) < 61)]
            self.under[side] = np.setdiff1d(u, self.lash[side])
            b = np.zeros(n, bool); b[strip(40.0, 1668.5)] = True
            b |= violet & (X[:, 0] * side > 8) & (X[:, 1] > 1650) & (X[:, 1] < 1675)
            self.brow[side] = np.flatnonzero(b)

    def rim_heights(self, side):
        """Height of the upper and the lower rim of the eye hole over |x|."""
        p = self.m.X[self.rim[side]] * [side, 1, 1]
        a, b = p[:, 0].argmin(), (p[:, 0] + p[:, 1] * 0.5).argmax()      # inner corner, outer corner
        cut = lambda x: np.interp(x, [p[a, 0], p[b, 0]], [p[a, 1], p[b, 1] - 1.2])
        up = p[(p[:, 1] >= cut(p[:, 0]))]; low = p[(p[:, 1] < cut(p[:, 0]))]
        up = up[up[:, 0].argsort()]; low = np.vstack([p[a], low[low[:, 0].argsort()]])
        return up, low

    def lids(self, upper, lower, corner=0.0, wide=False):
        """upper / lower: how far the upper lid comes down and the lower one up, as shares of the opening (they meet at a sum of 1).
        corner: how far the outer corner sinks, mm. Gives the moves of the skin and of the eyeballs."""
        m, X = self.m, self.m.X
        value = np.zeros((len(X), 3)); fixed = self.still.copy(); inside = self.skin
        eyes = np.zeros_like(self.eye)
        fixed |= self.skin & ((X[:, 1] < 1622) | (abs(X[:, 0]) < 9))
        for side in (1, -1):
            up, low = self.rim_heights(side)
            hi = lambda x: np.interp(x, up[:, 0], up[:, 1])
            lo = lambda x: np.interp(x, low[:, 0], low[:, 1])
            # the line where the lids meet: a shallow bow from the inner corner to a sunken outer corner
            base = lambda x: np.minimum(lo(x), np.interp(x, [21.6, 30, 40, 50, 60], [1644.0, 1642.3, 1642.2, 1643.6, 1646.6]))
            sunk = lambda x: corner * smooth((x - 40) / 17)
            meet = lambda x, share: base(x) + share * np.maximum(hi(x) - base(x), 0)
            lash = np.union1d(self.lash[side], self.rim[side]); p = X[lash] * [side, 1, 1]
            # which strip a point of the eyeliner belongs to: nearer to the upper or to the lower rim
            du = ((p[:, None, :2] - up[None, :, :2]) ** 2).sum(2).min(1); dl = ((p[:, None, :2] - low[None, :, :2]) ** 2).sum(2).min(1)
            isup = smooth(0.5 + (np.sqrt(dl) - np.sqrt(du)) / 1.5)
            x = np.clip(p[:, 0], up[0, 0], up[-1, 0])
            if wide:
                y_up, y_low = upper * np.sin(np.pi * np.clip((x - 21) / 38, 0, 1)) ** 0.7, -lower * np.sin(np.pi * np.clip((x - 21) / 38, 0, 1)) ** 0.7
            else:
                room = np.maximum(hi(x) - base(x), 0)
                y_up = -upper * room - sunk(x) * upper
                y_low = lower * room - (lo(x) - base(x)) * min(1.0, upper + lower) * (upper + lower) - sunk(x) * upper
            dy = isup * y_up + (1 - isup) * y_low
            value[lash, 1] = dy; fixed[lash] = True
            c = self.crease[side]; k = np.abs(X[c, 0])
            value[c, 1] = 0.42 * np.interp(k, np.sort(x), (isup * y_up)[np.argsort(x)] * 0 + np.interp(np.sort(x), x[np.argsort(x)], y_up[np.argsort(x)])); fixed[c] = True
            u = self.under[side]
            value[u, 1] = 0.35 * lower * (np.maximum(hi(np.abs(X[u, 0])) - base(np.abs(X[u, 0])), 0) if not wide else -1.0); fixed[u] = True
            fixed[self.brow[side]] = True
        value[:, 2] = 0
        d = spread(m, inside, fixed & self.skin, value)
        # over the eyeball: stay in front of it, and let the eyeball itself sink a little when the eye shuts
        for side in (1, -1):
            e = self.eye[self.eye[:, 0] * side > 0]
            near = np.flatnonzero(self.skin & (X[:, 0] * side > 17) & (X[:, 0] * side < 62) & (X[:, 1] > 1636) & (X[:, 1] < 1668) & (np.abs(d[:, 1]) > 0.05))
            q = X[near] + d[near]
            flat = LinearNDInterpolator(e[:, :2], e[:, 2])(q[:, :2]); far = NearestNDInterpolator(e[:, :2], e[:, 2])(q[:, :2])
            z = np.where(np.isnan(flat), far, flat)
            front = X[near, 2] - z                                       # how far out of the eyeball it is after the move
            was = LinearNDInterpolator(e[:, :2], e[:, 2])(X[near, :2]); was = np.where(np.isnan(was), far, was)
            keep = np.maximum(X[near, 2] - was, 0.7)                     # it keeps the distance it had
            share = smooth(np.abs(d[near, 1]) / 1.5)
            d[near, 2] += np.maximum(keep - front, -1.5) * share
            if not wide:
                eyes[self.eye[:, 0] * side > 0, 2] = -2.2 * min(1.0, upper + lower)
        return d, eyes

    def brows(self, inner, middle, outer, pinch):
        """Heights (mm) the inner end, the middle and the outer end of the brows move, and how far the inner ends come together."""
        m, X = self.m, self.m.X
        value = np.zeros((len(X), 3)); fixed = self.still.copy()
        for side in (1, -1):
            fixed[self.lash[side]] = fixed[self.rim[side]] = True
            b = self.brow[side]; x = np.abs(X[b, 0])
            value[b, 1] = np.interp(x, [11, 34, 64], [inner, middle, outer])
            value[b, 0] = -side * pinch * (1 - smooth((x - 11) / 30)); fixed[b] = True
            c = self.crease[side]; k = np.abs(X[c, 0])
            value[c, 1] = 0.35 * np.interp(k, [11, 34, 64], [inner, middle, outer]); fixed[c] = True
        fixed |= self.skin & ((X[:, 1] < 1640) | (X[:, 1] > 1700))
        d = spread(m, self.skin, fixed & self.skin, value)
        # follow the curve of the forehead instead of cutting through it
        front = self.skin & ~self.hair & (X[:, 2] > 40) & (X[:, 1] > 1640) & (X[:, 1] < 1712)
        surf = LinearNDInterpolator(X[front][:, :2], X[front][:, 2]); mv = np.flatnonzero(front & (np.linalg.norm(d, axis=1) > 0.05))
        z = surf((X[mv] + d[mv])[:, :2]) - surf(X[mv][:, :2]); d[mv, 2] += np.clip(np.nan_to_num(z), -4, 4)
        return d

    def mouth_parts(self):
        """Upper and lower lip, also inside the mouth, where they lie on top of each other: told apart by the way over the skin."""
        m, X = self.m, self.m.X; x, y, z = X.T
        # the ears of the model reach the same height; keep to the front
        up = np.flatnonzero(self.skin & (y > 1583) & (y < 1592) & (z > 85) & (abs(x) < 26) & (z > 95 - 0.02 * x * x))
        low = np.flatnonzero(self.skin & (y < 1564) & (y > 1552) & (z > 84 - 0.02 * x * x) & (abs(x) < 26))
        a = dijkstra(m.D, indices=up, min_only=True); b = dijkstra(m.D, indices=low, min_only=True)
        a, b = np.minimum(a, 999), np.minimum(b, 999)
        self.isup = smooth(0.5 + (b - a) / 6.0)                           # 1 upper lip, 0 lower lip
        self.bag = m.places(m.faces(GUMS)) & self.skin & (y > 1540) & (y < 1610) & (z > 0) & (abs(x) < 45)
        others = [k for k in range(m.part.max() + 1) if k != self.main and X[m.part == k][:, 1].min() > 1550 and X[m.part == k][:, 1].max() < 1605]
        others.sort(key=lambda k: -X[m.part == k][:, 1].mean())
        tongue = [k for k in others if not (m.colour[m.part[m.T[:, 0]] == k] == (252, 252, 252)).all(1).any()][0]
        rows = [k for k in others if k != tongue]
        self.teeth_up, self.teeth_low, self.tongue = m.part == rows[0], m.part == rows[-1], m.part == tongue
        self.lips = self.skin & ~self.bag & (abs(x) < MOUTH_X + 1.0) & (abs(y - SLIT_Y) < 9.5) & (z > 70)

    def jaw(self, p, degrees):
        """Where the jaw's joint takes a place when it opens this far."""
        a = np.radians(degrees); y, z = p[:, 1] - JAW_HINGE[0], p[:, 2] - JAW_HINGE[1]
        return np.stack([np.zeros(len(p)), y * np.cos(a) - z * np.sin(a) - y, y * np.sin(a) + z * np.cos(a) - z], 1)

    def mouth(self, open=0.0, up=0.0, down=0.0, corner=(0, 0), corner_r=None, chin=0.85, teeth_up=0.0, teeth_low=0.0, tongue=0.0, back=0.0, round=0.0, press=0.0, pout=0.0, squeeze=0.0, hide=0.0, full=0.55, bend=2.2):
        """open: degrees the jaw turns. up / down: mm the lips part on top of that. corner: (out, up) mm of the corners, corner_r: the
        same for his right one. teeth_up / teeth_low: mm the rows rise. back: mm they sink. round: share the mouth gets narrower.
        press: share of the slit that closes. squeeze: share the teeth
        get narrower, so none shows at the corners of a shut mouth. full: how boxy the opening is (small = boxy).
        bend: how late along the lip the corner's pull starts (small = one long curve from the middle).
        hide: share the lower teeth shrink into a small lump behind the lip; standing tall they show as one loose fang from above."""
        m, X = self.m, self.m.X; x, y, z = X.T
        value = np.zeros((len(X), 3)); fixed = self.still.copy()
        fixed |= self.skin & ~self.bag & ((y > 1597) | (z < 35))
        t = np.clip(np.abs(x) / MOUTH_X, 0, 1); bow = (1 - t * t) ** full
        side = np.where(x >= 0, 1, -1); right = corner if corner_r is None else corner_r
        out = np.where(x >= 0, corner[0], right[0]); lift = np.where(x >= 0, corner[1], right[1])
        def lips(k, w_up):
            """moves of lip places k; w_up: 1 where they belong to the upper lip"""
            v = np.zeros((len(k), 3)); b = bow[k][:, None]
            v += ((1 - w_up)[:, None] * b + 0.33 * (1 - b)) * self.jaw(X[k], open)      # the corners sink a third of the way
            v[:, 1] += bow[k] * (w_up * up - (1 - w_up) * down)
            e = t[k] ** bend                                              # corners pull along the outer part of the lips
            v[:, 0] += side[k] * out[k] * t[k] - round * x[k]
            v[:, 1] += lift[k] * e
            v[:, 2] += pout * bow[k] - 0.35 * np.maximum(out[k], 0) * e
            if press:
                gap = np.interp(np.abs(x[k]), self.slit[0], self.slit[1]); low_y = np.interp(np.abs(x[k]), self.slit[0], self.slit[2])
                near = smooth(1 - np.abs(y[k] - SLIT_Y) / 8.0)
                v[:, 1] += press * gap * near * np.where(w_up > 0.5, -0.45, 0.55)
            return v
        lip = np.flatnonzero(self.lips); value[lip] = lips(lip, self.isup[lip]); fixed[lip] = True
        c = np.flatnonzero(self.skin & (y < 1553) & (y > 1524) & (abs(x) < 22) & (z > 62)); value[c] = chin * self.jaw(X[c], open); fixed[c] = True
        b = np.flatnonzero(self.bag & (z < 74)); top = smooth((y[b] - 1572) / 8.0)
        value[b] = (1 - top)[:, None] * self.jaw(X[b], open) * 0.95; fixed[b] = True
        d = spread(m, self.skin, fixed & self.skin, value)
        for row, rise, turn in ((self.teeth_up, teeth_up, 0.0), (self.teeth_low, teeth_low, 0.95), (self.tongue, -tongue, 0.95)):
            d[row] = turn * self.jaw(X[row], open) + [0, rise, -back]
            if row is self.tongue: d[row, 2] -= 1.2 * tongue
            d[row, 0] -= (round * 0.9 + squeeze) * x[row]
        low = self.teeth_low; d[low] += hide * 0.88 * ([0, SLIT_Y - 19, X[low][:, 2].mean()] - X[low])
        return d

    def measure_slit(self):
        """How far the lips stand apart at rest, over |x|."""
        X = self.m.X; k = np.flatnonzero(self.lips & (X[:, 2] > 80)); xs = np.arange(0, MOUTH_X, 1.8); gaps, lows = [], []
        for a in xs:
            n = k[np.abs(np.abs(X[k, 0]) - a) < 2.2]; u, l = X[n][self.isup[n] > 0.6], X[n][self.isup[n] < 0.4]
            if len(u) and len(l):
                gaps.append(max(0.0, u[:, 1].min() - l[:, 1].max())); lows.append(l[:, 1].max())
            else:
                gaps.append(0.0); lows.append(SLIT_Y)
        self.slit = (np.append(xs, MOUTH_X), np.array(gaps + [0.0]), np.array(lows + [SLIT_Y]))
        return self.slit


def plain_skin(m):
    """68 triangles over the bridge of his nose point at the METAL cell of the colour sheet (same colour, other shine): a grey patch
    with a hard edge and a gleam in it. They get the cell of the rest of his skin."""
    from PIL import Image
    light = np.array(Image.open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/characters/madara/toon/T_CHR_Madara_BC_light.png")).convert("RGBA"))
    uv = m.b["TEXCOORD_0"]; h, w = light.shape[:2]; mid = uv[m.f].mean(1) % 1
    metal = light[(mid[:, 1] * h).astype(int), (mid[:, 0] * w).astype(int)][:, 0] == 0; skin = m.faces(SKIN)
    points = np.unique(m.f[skin & metal]); good = mid[skin & ~metal]
    uv[points] = good[((good - np.median(good, 0)) ** 2).sum(1).argmin()]
    print("plain skin: %d triangles" % (skin & metal).sum())


def mouth_line(face, shapes):
    """The line of his shut mouth as a strip of black skin on the edge of the upper lip. Without it a shut mouth is only a fold, and the
    ink outline draws a fold as a few loose specks. It follows the upper lip in every shape; the smirk also gets a small hook at its end."""
    m = face.m; X = m.X; k = np.flatnonzero(face.lips & (X[:, 2] > 80) & (face.isup > 0.6)); edge = []
    for a in np.arange(-MOUTH_X, MOUTH_X + 0.1, MOUTH_X / 6):
        near = k[np.abs(X[k, 0] - a) < 1.9]
        if len(near): edge.append(near[X[near, 1].argmin()])
    edge = np.array(sorted(set(edge), key=lambda i: X[i, 0])); ex = X[edge, 0]
    wide = MOUTH_X + 1.4; x = np.linspace(-wide, wide, 27); t = np.abs(x) / wide          # just past the corners: the red inside shows there
    y = np.interp(x, ex, X[edge, 1]); y = np.polyval(np.polyfit(x, y, 4), x) - 0.4 - 0.4 * t ** 4
    half = LINE_THICK / 2 * (1 - 0.6 * t ** 3)
    follow = lambda d: np.stack([np.interp(x, ex, d[edge, a]) for a in range(3)], 1)
    # in front of the skin as it stands with the lips shut
    shut = shapes["Lips_Shut"][0]; Y = X + shut; tri = Y[m.T[face.skin[m.T[:, 0]]]]
    tri = tri[(tri[:, :, 2].min(1) > 60) & (np.abs(tri[:, :, 1] - SLIT_Y).min(1) < 12)]
    def front(px, py):
        a, b, c = tri[:, 0], tri[:, 1], tri[:, 2]
        n = (b[:, 0] - a[:, 0]) * (c[:, 1] - a[:, 1]) - (c[:, 0] - a[:, 0]) * (b[:, 1] - a[:, 1]); n = np.where(np.abs(n) < 1e-9, 1e-9, n)
        u = ((px - a[:, 0]) * (c[:, 1] - a[:, 1]) - (c[:, 0] - a[:, 0]) * (py - a[:, 1])) / n
        v = ((b[:, 0] - a[:, 0]) * (py - a[:, 1]) - (px - a[:, 0]) * (b[:, 1] - a[:, 1])) / n
        hit = (u >= 0) & (v >= 0) & (u + v <= 1)
        return (a[hit, 2] + u[hit] * (b - a)[hit, 2] + v[hit] * (c - a)[hit, 2]).max() if hit.any() else 0.0        # 0: exactly between the lips
    move = follow(shut); rows = [np.stack([x, y + up * half, np.zeros(len(x))], 1) for up in (1, -1)]
    z = np.max([[front(p[0] + q[0], p[1] + q[1] + e) for p, q in zip(r, move)] for r in rows for e in (-0.8, 0, 0.8)], 0)
    z = np.convolve(np.pad(z, 1, "edge"), [0.25, 0.5, 0.25], "valid"); z = np.maximum(z, 0) + 0.5 - move[:, 2]
    for r in rows: r[:, 2] = z
    new = np.vstack(rows); n = len(x); old, points = len(X), len(m.b["POSITION"])
    a = np.arange(n - 1); f = np.vstack([np.stack([a, a + n, a + n + 1], 1), np.stack([a, a + n + 1, a + 1], 1)])
    seen = [np.flatnonzero(m.at == edge[np.abs(ex - q).argmin()])[0] for q in x] * 2      # the point whose bones it follows
    black = m.b["TEXCOORD_0"][m.f[m.faces(BLACK) & face.skin[m.T[:, 0]]][0, 0]]
    add = {"POSITION": new / 1000, "NORMAL": m.b["NORMAL"][seen] * 0 + [0, 0, 1], "TEXCOORD_0": np.tile(black, (2 * n, 1))}
    for key, v in m.b.items():
        m.b[key] = np.concatenate([v, (add[key] if key in add else v[seen]).astype(v.dtype)])
    m.f = np.vstack([m.f, f + points]); m.at = np.concatenate([m.at, old + np.arange(2 * n)]); m.X = np.vstack([X, new])
    out = {}
    for name, (d, e) in shapes.items():
        g = follow(d)
        if name == "Mouth_Smirk":
            hook = smooth((x / wide - 0.72) / 0.28); g[:, 0] += 1.6 * hook; g[:, 1] += 0.5 * hook
        out[name] = (np.vstack([d, g, g]), e)
    return out


def one_eye(face, side, shapes):
    """The moves of one eye only (side: 1 his left, -1 his right), for an eye that shuts while the other stays open."""
    d, eyes = shapes
    return d * (face.m.X[:, :1] * side > 0), eyes * (face.eye[:, :1] * side > 0)


def build(face):
    """name -> (moves of the places in mm, moves of the eyeballs in mm)"""
    z = np.zeros_like(face.eye); face.measure_slit()
    lids, brows, mouth = face.lids, lambda *a: (face.brows(*a), z), lambda **k: (face.mouth(**k), z)
    return {
        "Lid_Shut": lids(0.92, 0.08, 3.0),
        "Lid_Shut_Right": one_eye(face, -1, lids(0.92, 0.08, 3.0)),
        "Lid_Wince": lids(0.62, 0.38, 2.0),
        "Lid_Narrow": lids(0.26, 0.16, 0.6),
        "Lid_Wide": lids(2.0, 0.9, wide=True),
        "Brow_Angry": brows(-5.0, -2.8, 1.6, 2.2),
        "Brow_Up": brows(4.6, 5.0, 3.4, 0.0),
        "Brow_Pain": brows(-2.2, -3.4, -3.4, 3.0),
        # with the lips shut the teeth and the tongue go down and back, out of sight; the shapes that show them bring them back
        "Lips_Shut": mouth(press=1.0, teeth_up=4.0, tongue=6.5, back=4.0, squeeze=0.14, hide=1.0),
        "Mouth_A01": mouth(open=9.0, up=0.8, corner=(-1.2, 0.0), teeth_up=-4.4, tongue=2.0),
        "Mouth_O": mouth(open=7.5, up=1.4, round=0.34, pout=1.2, teeth_up=-2.0, tongue=2.0),
        "Mouth_Shout": mouth(open=13.0, up=2.6, corner=(0.6, -0.8), teeth_up=-5.0, tongue=2.5, full=0.42),
        "Mouth_Grit": mouth(open=1.0, up=2.6, down=2.2, corner=(2.6, -1.0), teeth_up=-8.0, tongue=3.0, back=-4.0, squeeze=-0.14, full=0.3),
        "Mouth_Smirk": mouth(corner=(2.0, 6.4), corner_r=(0.0, -0.8), bend=2.0),   # one side only (owner's spec: asymmetrical)
        "Mouth_Frown": mouth(corner=(0.4, -2.6), up=0.3),
    }


def write(model, shapes, ink, out):
    g, j = model.g, model.g.j; b = bytearray(g.b[:j["buffers"][0]["byteLength"]]); b += b"\0" * (-len(b) % 4)

    def view(a):
        o = len(b); b.extend(a.tobytes()); b.extend(b"\0" * (-len(b) % 4))
        j["bufferViews"].append({"buffer": 0, "byteOffset": o, "byteLength": a.nbytes}); return len(j["bufferViews"]) - 1

    def acc(a, comp, kind, bounds=False, normalized=False):
        e = {"bufferView": view(a), "componentType": comp, "count": len(a), "type": kind}
        if bounds: e["min"], e["max"] = a.min(0).tolist(), a.max(0).tolist()
        if normalized: e["normalized"] = True
        j["accessors"].append(e); return len(j["accessors"]) - 1

    def move(d, bounds):
        d = d.astype("<f4"); i = np.flatnonzero(np.abs(d).max(1) > 1e-7).astype("<u4"); e = {"componentType": 5126, "count": len(d), "type": "VEC3"}
        if bounds: e["min"], e["max"] = np.minimum(d.min(0), 0).tolist(), np.maximum(d.max(0), 0).tolist()
        if len(i): e["sparse"] = {"count": len(i), "indices": {"bufferView": view(i), "componentType": 5125}, "values": {"bufferView": view(d[i])}}
        j["accessors"].append(e); return len(j["accessors"]) - 1

    mesh = j["meshes"][0]; eyes, body = mesh["primitives"]
    body["indices"] = acc(model.f.astype("<u4").reshape(-1, 1), 5125, "SCALAR")
    a = model.b
    body["attributes"] = {"POSITION": acc(a["POSITION"].astype("<f4"), 5126, "VEC3", True), "NORMAL": acc(a["NORMAL"].astype("<f4"), 5126, "VEC3"),
                          "TEXCOORD_0": acc(a["TEXCOORD_0"].astype("<f4"), 5126, "VEC2"), "JOINTS_0": acc(a["JOINTS_0"].astype("<u2"), 5123, "VEC4"),
                          "WEIGHTS_0": acc(a["WEIGHTS_0"].astype("<f4"), 5126, "VEC4")}
    colour = np.full((len(ink), 4), 255, "u1"); colour[:, 3] = np.round(ink * 255); body["attributes"]["COLOR_0"] = acc(colour, 5121, "VEC4", normalized=True)
    P = a["POSITION"].astype(float); N = a["NORMAL"].astype(float); base = normals(P, model.f, model.at)
    eyes["targets"], body["targets"], names = [], [], []
    for name, (d, e) in shapes.items():
        d = d[model.at] / 1000
        turned = normals(P + d, model.f, model.at); n = N + (turned - base); n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
        n = np.where((np.linalg.norm(turned - base, axis=1) > 1e-4)[:, None], n - N, 0) * SHADE.get(name.split("_")[0], 1.0)
        eyes["targets"].append({"POSITION": move(e / 1000, True), "NORMAL": move(np.zeros_like(e), False)})
        body["targets"].append({"POSITION": move(d, True), "NORMAL": move(n, False)}); names.append(name)
        print("%-12s biggest move %.1f mm, %d places" % (name, np.linalg.norm(d, axis=1).max() * 1000, (np.linalg.norm(d, axis=1) > 1e-5).sum()))
    mesh.setdefault("extras", {})["targetNames"] = names; mesh["weights"] = [0.0] * len(names)
    # leave out the old copies of what was rewritten
    used = {v for p in mesh["primitives"] for v in [*p["attributes"].values(), p["indices"], *[x for t in p["targets"] for x in t.values()]]} | {s["inverseBindMatrices"] for s in j["skins"]}
    keep = sorted(used); accs = [j["accessors"][k] for k in keep]; new_id = {k: i for i, k in enumerate(keep)}
    holders = accs + [x for q in accs if "sparse" in q for x in (q["sparse"]["indices"], q["sparse"]["values"])] + j["images"]
    data, views, moved = bytearray(), [], {}
    for h in holders:
        if "bufferView" not in h: continue
        k = h["bufferView"]
        if k not in moved:
            v = dict(j["bufferViews"][k]); o = v.get("byteOffset", 0); v["byteOffset"] = len(data); data += b[o:o + v["byteLength"]]; data += b"\0" * (-len(data) % 4)
            moved[k] = len(views); views.append(v)
        h["bufferView"] = moved[k]
    for p in mesh["primitives"]:
        p["attributes"] = {k: new_id[v] for k, v in p["attributes"].items()}; p["indices"] = new_id[p["indices"]]
        p["targets"] = [{k: new_id[v] for k, v in t.items()} for t in p["targets"]]
    for s in j["skins"]: s["inverseBindMatrices"] = new_id[s["inverseBindMatrices"]]
    j["accessors"], j["bufferViews"], j["buffers"][0]["byteLength"] = accs, views, len(data)
    t = json.dumps(j, separators=(",", ":"), ensure_ascii=False).encode(); t += b" " * (-len(t) % 4)
    with open(out, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(t) + len(data)) + struct.pack("<II", len(t), 0x4E4F534A) + t + struct.pack("<II", len(data), 0x004E4942) + data)


# how much of the turn of the skin the light sees; the lids stay evenly lit, or a shut eye gets a dark patch
SHADE = {"Lid": 0.0, "Brow": 0.3, "Lips": 0.5, "Mouth": 0.6}

if __name__ == "__main__":
    src, dst = sys.argv[1:3]
    model = Model(src); assert not model.g.j.get("animations"), "the model file has clips of its own now; this script would drop them"
    face = Face(model); shapes = build(face); plain_skin(model)
    inside = face.bag | face.teeth_up | face.teeth_low | face.tongue
    print("slit", np.round(face.slit[1], 2)); print("points", len(model.b["POSITION"]), "lash", [len(face.lash[s]) for s in (1, -1)], "brow", [len(face.brow[s]) for s in (1, -1)], "lips", face.lips.sum(), "bag", face.bag.sum())
    shapes = mouth_line(face, shapes); inside = np.append(inside, np.ones(len(model.X) - len(inside), bool))   # no ink outline round the line
    write(model, shapes, np.where(inside[model.at], 0.0, 1.0), dst)

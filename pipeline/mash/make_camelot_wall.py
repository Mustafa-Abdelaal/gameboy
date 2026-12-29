#!/usr/bin/env python3
"""Builds the model of Lord Camelot (Mash's white wall and gate) from numbers. Plain Python 3, no extra modules:
    python3 pipeline/mash/make_camelot_wall.py
Writes into assets/effects/mash/camelot/: one .glb per part, stone.tres, circle.tres, camelot_bay.tscn and camelot_wall.tscn.
Everything is in metres, y up, the wall faces +Z. All the paint (crosses, banners, sunbursts, diamonds) is real flat geometry with
vertex colours, so it stays sharp however close the camera comes. Notes: pipeline/mash/camelot-wall-notes.md."""
import json, math, os, struct

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/effects/mash/camelot")
RES = "res://assets/effects/mash/camelot/"

# ---- colours (sRGB, as painted) ----
WHITE = (0.90, 0.94, 0.965)
TRIM = (0.95, 0.975, 0.99)
WALL = (0.66, 0.735, 0.80)
JOINT = (0.55, 0.62, 0.71)
UNDER = (0.44, 0.49, 0.58)  # behind the brackets
BLUE = (0.16, 0.21, 0.52)
DEEP = (0.10, 0.13, 0.36)
CHALK = (0.78, 0.82, 0.93)  # the thin crosses between the teeth
GOLD = (0.88, 0.74, 0.38)
ORANGE = (0.95, 0.53, 0.25)
GREEN = (0.55, 0.78, 0.42)

# ---- sizes ----
BAY = 3.2        # pillar middle to pillar middle
H = 5.75         # bottom of the brackets; the plain wall is below it
PILLAR = 0.64    # pillar width (a fifth of a bay)
PITCH = (BAY - PILLAR) / 9  # one tooth
FACE, BACK = 0.0, -0.6      # front and back of the plain wall
GATE_HALF = 2.2  # half the gate's opening
TOWER = 1.15
CORRIDOR_HALF, CORRIDOR_BAYS = 2.5, 4


class Mesh:
    def __init__(self):
        self.p, self.n, self.c = [], [], []

    def tri(self, a, b, c, colour, alpha=1.0):
        u = [b[i] - a[i] for i in range(3)]
        v = [c[i] - a[i] for i in range(3)]
        n = (u[1] * v[2] - u[2] * v[1], u[2] * v[0] - u[0] * v[2], u[0] * v[1] - u[1] * v[0])
        long = math.sqrt(sum(x * x for x in n))
        if long < 1e-12:
            return
        n = tuple(x / long for x in n)
        for q in (a, b, c):
            self.p.append(q)
            self.n.append(n)
            self.c.append((*colour, alpha))

    def quad(self, a, b, c, d, colour, alpha=1.0):
        self.tri(a, b, c, colour, alpha)
        self.tri(a, c, d, colour, alpha)


def area(pts):
    return sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(pts, pts[1:] + pts[:1])) / 2


def triangles(pts):
    """Cuts a many-sided shape (counter-clockwise, may have notches) into triangles (ear clipping)."""
    idx, out = list(range(len(pts))), []
    cross = lambda o, a, b: (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])
    while len(idx) > 3:
        for k in range(len(idx)):
            i, j, l = idx[k - 1], idx[k], idx[(k + 1) % len(idx)]
            a, b, c = pts[i], pts[j], pts[l]
            if cross(a, b, c) <= 1e-12:
                continue
            if any(cross(a, b, pts[m]) >= -1e-12 and cross(b, c, pts[m]) >= -1e-12 and cross(c, a, pts[m]) >= -1e-12
                   for m in idx if m not in (i, j, l)):
                continue
            out.append((i, j, l))
            idx.pop(k)
            break
        else:
            raise ValueError("cannot cut shape %s" % pts)
    out.append(tuple(idx))
    return out


def inset(pts, d):
    """The same outline moved d inwards."""
    out = []
    for i, p in enumerate(pts):
        a, b = pts[i - 1], pts[(i + 1) % len(pts)]
        def normal(u, v):
            x, y = v[0] - u[0], v[1] - u[1]
            long = math.hypot(x, y)
            return (-y / long, x / long)
        n1, n2 = normal(a, p), normal(p, b)
        k = d / max(1 + n1[0] * n2[0] + n1[1] * n2[1], 0.35)
        out.append((p[0] + (n1[0] + n2[0]) * k, p[1] + (n1[1] + n2[1]) * k))
    return out


def solid(mesh, pts, z0, z1, colour, bevel=0.0, place=lambda x, y, z: (x, y, z), back=True, alpha=1.0):
    """A block with the outline `pts` (x, y), from z0 (rear) to z1 (front), its front edge cut off by `bevel`."""
    if area(pts) < 0:
        pts = pts[::-1]
    flip = _mirrors(place)
    def tri(a, b, c):
        a, b, c = place(*a), place(*b), place(*c)
        mesh.tri(a, c, b, colour, alpha) if flip else mesh.tri(a, b, c, colour, alpha)
    front = inset(pts, bevel) if bevel else pts
    zs = z1 - bevel
    for i, j, k in triangles(pts):
        tri((*front[i], z1), (*front[j], z1), (*front[k], z1))
        if back:
            tri((*pts[i], z0), (*pts[k], z0), (*pts[j], z0))
    for i in range(len(pts)):
        j = (i + 1) % len(pts)
        tri((*pts[i], z0), (*pts[j], z0), (*pts[j], zs))
        tri((*pts[i], z0), (*pts[j], zs), (*pts[i], zs))
        if bevel:
            tri((*pts[i], zs), (*pts[j], zs), (*front[j], z1))
            tri((*pts[i], zs), (*front[j], z1), (*front[i], z1))


def _mirrors(place):
    o = place(0, 0, 0)
    a, b, c = ([v - w for v, w in zip(place(*e), o)] for e in ((1, 0, 0), (0, 1, 0), (0, 0, 1)))
    det = a[0] * (b[1] * c[2] - b[2] * c[1]) - b[0] * (a[1] * c[2] - a[2] * c[1]) + c[0] * (a[1] * b[2] - a[2] * b[1])
    return det < 0


def paint(mesh, pts, z, colour, place=lambda x, y, z: (x, y, z), lift=0.008):
    """A flat painted shape just in front of the surface at depth z."""
    if area(pts) < 0:
        pts = pts[::-1]
    flip = _mirrors(place)
    for i, j, k in triangles(pts):
        a, b, c = (place(*pts[n], z + lift) for n in (i, j, k))
        mesh.tri(a, c, b, colour) if flip else mesh.tri(a, b, c, colour)


def rect(x0, y0, x1, y1):
    return [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]


def line(mesh, a, b, wide, z, colour, **kw):
    dx, dy = b[0] - a[0], b[1] - a[1]
    long = math.hypot(dx, dy)
    nx, ny = -dy / long * wide / 2, dx / long * wide / 2
    paint(mesh, [(a[0] - nx, a[1] - ny), (b[0] - nx, b[1] - ny), (b[0] + nx, b[1] + ny), (a[0] + nx, a[1] + ny)], z, colour, **kw)


def outline(mesh, pts, wide, z, colour, **kw):
    for a, b in zip(pts, pts[1:] + pts[:1]):
        line(mesh, a, b, wide, z, colour, **kw)


def mirrored(half):
    """A shape that is the same left and right of x = 0, from its right half (bottom to top)."""
    out = list(half)
    out += [(-x, y) for x, y in reversed(half) if x > 1e-9]
    return out


def sunburst(mesh, x, y, size, z, accent, **kw):
    """The plant-like sunburst: a fan of leaves, a tall thin gold stem like a sword, two small arms."""
    for angle, long in ((-105, .55), (-78, .75), (-52, .95), (-27, .8), (27, .8), (52, .95), (78, .75), (105, .55), (0, .9)):
        a = math.radians(angle)
        dx, dy, r = math.sin(a), math.cos(a), long * size
        mid = (x + dx * r * 0.5, y + dy * r * 0.5)
        side = (dy * size * 0.09, -dx * size * 0.09)
        paint(mesh, [(x, y), (mid[0] + side[0], mid[1] + side[1]), (x + dx * r, y + dy * r), (mid[0] - side[0], mid[1] - side[1])],
              z, accent if abs(angle) % 2 == 0 else GOLD, lift=0.012, **kw)
    paint(mesh, [(x - size * .05, y), (x + size * .05, y), (x + size * .012, y + size * 2.3), (x - size * .012, y + size * 2.3)], z, GOLD,
          lift=0.014, **kw)
    for side in (-1, 1):
        line(mesh, (x, y + size * 1.15), (x + side * size * .42, y + size * 1.4), size * .06, z, GOLD, lift=0.016, **kw)
        line(mesh, (x, y - size * .05), (x + side * size * .7, y - size * .28), size * .07, z, GOLD, lift=0.016, **kw)
    paint(mesh, [(x, y - size * .55), (x + size * .14, y - size * .1), (x, y + size * .12), (x - size * .14, y - size * .1)], z, GOLD,
          lift=0.018, **kw)


def cross(mesh, x, y, tall, z, **kw):
    """A blue cross with a thin gold line in it; y is where the arms cross."""
    w, arm = tall * 0.17, tall * 0.33
    shape = [(x - w / 2, y - tall * .66), (x + w / 2, y - tall * .66), (x + w / 2, y - w / 2), (x + arm, y - w / 2), (x + arm, y + w / 2),
             (x + w / 2, y + w / 2), (x + w / 2, y + tall * .34), (x - w / 2, y + tall * .34), (x - w / 2, y + w / 2),
             (x - arm, y + w / 2), (x - arm, y - w / 2), (x - w / 2, y - w / 2)]
    solid(mesh, shape, z - 0.02, z + 0.025, BLUE, back=False, **kw)
    line(mesh, (x, y - tall * .58), (x, y + tall * .26), w * .2, z + 0.025, GOLD, **kw)
    line(mesh, (x - arm * .8, y), (x + arm * .8, y), w * .2, z + 0.025, GOLD, lift=0.01, **kw)


# ---- the run of wall between two pillars ----------------------------------------------------------------------------------
def span(start, end):
    """Wall of one bay, x from 0 to BAY; teeth and brackets fill start..end (the rest is hidden by a pillar or tower)."""
    m = Mesh()
    lo, hi = (0.0 if start == 0 else start - 0.06), (BAY if end == BAY else end + 0.06)
    solid(m, rect(0, 0, BAY, H), BACK, FACE, WALL)
    for k in range(1, 8):  # stone courses
        y = k * 0.72
        line(m, (lo, y), (hi, y), 0.018, FACE, JOINT, lift=0.004)
        for i in range(6):
            x = i * 0.64 + (0.32 if k % 2 else 0.0)
            if lo < x < hi:
                line(m, (x, y - 0.72), (x, y), 0.014, FACE, JOINT, lift=0.005)
    paint(m, rect(lo, H, hi, H + 0.5), FACE, UNDER, lift=0.004)
    solid(m, rect(0, H + 0.45, BAY, H + 1.1), -0.36, 0.25, BLUE)     # the blue panel the teeth stand before
    solid(m, rect(0, H + 0.45, BAY, H + 0.52), -0.4, 0.37, WHITE, 0.012)  # ledge on the brackets
    solid(m, rect(0, H + 1.08, BAY, H + 1.12), -0.4, 0.28, WHITE, 0.008)
    count = round((end - start) / PITCH)
    p = (end - start) / count
    for i in range(count):
        c = start + (i + 0.5) * p
        y = lambda v: H + v
        # one tooth: pointed top, a narrow waist where the blue shows, a six-sided frame round the diamond
        half = [(0.20, 0.47), (0.5, 0.60), (0.5, 0.72), (0.22, 0.83), (0.22, 0.99), (0.36, 1.07), (0.36, 1.20)]
        shape = mirrored([(x * p, y(v)) for x, v in half] + [(0.0, y(1.33))])
        solid(m, [(c + x, v) for x, v in shape], 0.1, 0.41, TRIM, 0.022)
        line(m, (c, y(0.87)), (c, y(1.19)), 0.014, 0.41, JOINT, lift=0.004)
        diamond = [(c, y(0.50)), (c + 0.36 * p, y(0.66)), (c, y(0.82)), (c - 0.36 * p, y(0.66))]
        solid(m, diamond, 0.4, 0.44, BLUE, 0.012, back=False)
        for dx, top in ((-0.032, 0.69), (0.0, 0.725), (0.032, 0.69)):  # the gold mark
            line(m, (c + dx * 0.3, y(0.61)), (c + dx, y(top)), 0.011, 0.44, GOLD, lift=0.012)
        line(m, (c - 0.028, y(0.615)), (c + 0.028, y(0.615)), 0.01, 0.44, GOLD, lift=0.014)
        solid(m, [(c - 0.4 * p, y(1.16)), (c + 0.4 * p, y(1.16)), (c, y(1.30))], -0.46, -0.34, TRIM, 0.012)  # teeth seen from behind
        solid(m, rect(c - 0.4 * p, y(0.95), c + 0.4 * p, y(1.16)), -0.46, -0.34, TRIM, 0.012)
    for i in range(count + 1):  # under each gap: the cross panel, and the curved bracket below it
        g = start + i * p
        half_w = 0.36 * p
        panel = [(g, H + 0.70), (g + half_w, H + 0.82), (g + half_w, H + 1.08), (g - half_w, H + 1.08), (g - half_w, H + 0.82)]
        if lo <= g - half_w and g + half_w <= hi:
            paint(m, panel, 0.25, DEEP, lift=0.012)
            line(m, (g, H + 0.76), (g, H + 1.07), 0.03, 0.25, CHALK, lift=0.018)
            line(m, (g - 0.62 * half_w, H + 0.96), (g + 0.62 * half_w, H + 0.96), 0.028, 0.25, CHALK, lift=0.02)
        profile = [(0.0, H - 0.34), (0.05, H - 0.30), (0.075, H - 0.08), (0.11, H + 0.10), (0.19, H + 0.26), (0.30, H + 0.35), (0.40, H + 0.39),
                   (0.40, H + 0.50), (0.0, H + 0.50)]  # (depth, height)
        x0, x1 = max(g - 0.058, 0.0), min(g + 0.058, BAY)
        solid(m, profile, x0, x1, WHITE, place=lambda d, v, w: (w, v, d))
    return m


# ---- the pillar ------------------------------------------------------------------------------------------------------------
def pillar(accent, long_banner=False):
    m = Mesh()
    w = PILLAR / 2
    top = mirrored([(w, 0.0), (w, H + 1.62), (w * 0.72, H + 1.76), (0.0, H + 1.30)])
    solid(m, top, -0.66, 0.46, WHITE, 0.035)
    solid(m, rect(-w - 0.09, 0, w + 0.09, 0.3), -0.7, 0.57, WHITE, 0.04)
    for x in (-w - 0.02, w - 0.05):  # raised edges
        solid(m, rect(x, 0.3, x + 0.07, H - 1.25), 0.4, 0.5, TRIM, 0.015)
    y = 0.75
    while y < H - 1.3:
        line(m, (-w + 0.04, y), (w - 0.04, y), 0.022, 0.46, JOINT, lift=0.004)
        y += 0.75
    cross(m, 0.0, H + 1.18, 0.40, 0.47)
    tab = [(-0.11, H + 0.93), (0.11, H + 0.93), (0.11, H + 0.99), (0.0, H + 1.08), (-0.11, H + 0.99)]
    solid(m, tab, 0.44, 0.49, BLUE, back=False)
    frame = mirrored([(0.11, H - 0.14), (0.28, H + 0.04), (0.28, H + 0.79), (0.0, H + 0.96)])
    solid(m, frame, 0.44, 0.55, TRIM, 0.03, back=False)
    banner = mirrored([(0.0, H - 0.02), (0.18, H + 0.16), (0.18, H + 0.74), (0.0, H + 0.87)])
    paint(m, banner, 0.55, BLUE)
    outline(m, inset(banner, 0.022), 0.012, 0.55, GOLD, lift=0.012)
    sunburst(m, 0.0, H + 0.28, 0.23, 0.55, accent)
    wedge = mirrored([(0.0, H - 0.55), (0.14, H - 0.36), (0.14, H - 0.12), (0.0, H - 0.12)])
    solid(m, wedge, 0.44, 0.53, TRIM, 0.025, back=False)
    bottom = H - 3.6 if long_banner else H - 1.22
    strip = mirrored([(0.0, bottom), (0.12, bottom + 0.18), (0.12, H - 0.5), (0.0, H - 0.36)])
    solid(m, strip, 0.44, 0.545, BLUE, back=False)
    outline(m, inset(strip, 0.022), 0.012, 0.545, GOLD)
    if long_banner:
        sunburst(m, 0.0, H - 2.4, 0.13, 0.545, GOLD)
    for side in (-1, 1):  # the sides seen from along the wall
        turn = lambda x, y, z, s=side: (s * z, y, -x * s)
        cross(m, 0.0, H + 1.18, 0.34, w + 0.01, place=turn)
        paint(m, rect(-0.1, H - 1.0, 0.1, H - 0.1), w, BLUE, place=turn)
    return m


# ---- a gate tower ----------------------------------------------------------------------------------------------------------
def tower():
    m = Mesh()
    w = TOWER / 2
    shaft = mirrored([(w + 0.32, 0.0), (w + 0.1, 0.9), (w + 0.04, 2.0), (w, H - 1.0), (w, H + 2.55), (w * 0.62, H + 2.75), (0.0, H + 2.15)])
    solid(m, shaft, -0.9, 0.62, WHITE, 0.06)
    solid(m, rect(-w - 0.42, 0, w + 0.42, 0.45), -0.96, 0.82, WHITE, 0.07)
    solid(m, rect(-w - 0.32, 0.45, w + 0.32, 0.62), -0.93, 0.72, TRIM, 0.04)
    cross(m, 0.0, H + 1.98, 0.62, 0.635)
    for y, wide in ((H + 1.45, w + 0.05), (H + 1.22, w)):  # chevrons
        v = [(-wide, y + 0.16), (0.0, y - 0.08), (wide, y + 0.16), (wide, y + 0.3), (0.0, y + 0.06), (-wide, y + 0.3)]
        solid(m, v, 0.5, 0.72, TRIM, 0.025)
    frame = mirrored([(0.18, H + 0.05), (0.42, H + 0.3), (0.42, H + 1.0), (0.2, H + 1.17)])
    solid(m, frame, 0.55, 0.72, TRIM, 0.04, back=False)
    panel = mirrored([(0.0, H + 0.18), (0.27, H + 0.4), (0.27, H + 0.95), (0.0, H + 1.07)])
    paint(m, panel, 0.72, BLUE)
    outline(m, inset(panel, 0.035), 0.018, 0.72, GOLD, lift=0.012)
    sunburst(m, 0.0, H + 0.48, 0.24, 0.72, GOLD)
    pilaster = mirrored([(0.0, 1.0), (0.17, 1.45), (0.17, H - 1.0), (0.34, H - 0.6), (0.34, H + 0.02), (0.0, H + 0.02)])
    solid(m, pilaster, 0.55, 0.7, TRIM, 0.04, back=False)
    inner = mirrored([(0.0, 1.25), (0.07, 1.55), (0.07, H - 1.05), (0.2, H - 0.65), (0.2, H - 0.12), (0.0, H - 0.12)])
    paint(m, inner, 0.7, WALL)
    for side in (-1, 1):  # banners on both sides (one looks into the gate)
        turn = lambda x, y, z, s=side: (s * z, y, -x * s - 0.1)
        long = mirrored([(0.0, H - 2.5), (0.27, H - 2.1), (0.27, H + 0.75), (0.0, H + 1.05)])
        solid(m, long, w - 0.03, w + 0.04, BLUE, back=False, place=turn)
        outline(m, inset(long, 0.04), 0.022, w + 0.04, GOLD, place=turn)
        sunburst(m, 0.0, H - 0.9, 0.3, w + 0.04, GOLD, place=turn)
        cross(m, 0.0, H + 1.98, 0.5, w + 0.03, place=turn)
    y = 1.4
    while y < H - 0.8:
        line(m, (-w + 0.04, y), (-0.19, y), 0.02, 0.62, JOINT, lift=0.004)
        line(m, (0.19, y), (w - 0.04, y), 0.02, 0.62, JOINT, lift=0.004)
        y += 0.75
    return m


# ---- what stands at the far end of the look down the gate -------------------------------------------------------------------
def far_end():
    m = Mesh()
    solid(m, rect(-CORRIDOR_HALF - 0.6, 0, CORRIDOR_HALF + 0.6, H - 0.4), -0.8, -0.3, WALL)
    for x, high in ((-0.82, H + 3.4), (-0.33, H + 2.7), (0.33, H + 2.7), (0.82, H + 3.4)):
        blade = mirrored([(0.27, 0.0), (0.2, high - 0.45), (0.2, high - 0.1), (0.0, high)])
        solid(m, [(x + a, b) for a, b in blade], -0.35, 0.12 + abs(x) * 0.1, TRIM, 0.05)
    solid(m, rect(-0.2, 0, 0.2, H + 1.5), -0.3, 0.25, WHITE, 0.04)
    cross(m, 0.0, H + 1.4, 1.1, 0.3)
    ring = [(0.55 * math.cos(k / 8 * math.tau), 4.35 + 0.55 * math.sin(k / 8 * math.tau)) for k in range(8)]
    solid(m, ring, 0.1, 0.34, TRIM, 0.05)
    paint(m, inset(ring, 0.1), 0.34, BLUE)
    for k in range(8):
        a = k / 8 * math.tau + math.pi / 8
        line(m, (0, 4.35), (0.42 * math.cos(a), 4.35 + 0.42 * math.sin(a)), 0.05, 0.34, TRIM, lift=0.014)
    door = mirrored([(0.42, 0.0), (0.42, 2.2), (0.25, 2.65), (0.0, 2.85)])
    outline(m, door, 0.07, 0.25, GOLD, lift=0.012)
    for side in (-1, 1):
        x = side * 1.75
        arch = mirrored([(0.55, 0.3), (0.55, 3.2), (0.3, 3.7), (0.0, 3.9)])
        arch = [(x + a, b) for a, b in arch]
        solid(m, arch, -0.35, -0.22, BLUE, back=False)
        outline(m, inset(arch, 0.07), 0.04, -0.22, GOLD)
        sunburst(m, x, 1.5, 0.45, -0.22, GOLD)
    return m


# ---- the round blue circle in the gate ----------------------------------------------------------------------------------------
def circle():
    """Flat, drawn in light; its middle is the origin. Colour strength and alpha say how strong each stroke glows."""
    m = Mesh()
    cyan, pale, blue = (0.04, 0.62, 1.0), (0.42, 0.86, 1.0), (0.02, 0.22, 0.95)
    polar = lambda r, a, z=0.0: (r * math.cos(a), r * math.sin(a), z)
    def band(r0, r1, colour, alpha, z, a0=0.0, a1=math.tau, steps=96):
        for k in range(steps):
            a, b = a0 + (a1 - a0) * k / steps, a0 + (a1 - a0) * (k + 1) / steps
            m.quad(polar(r0, a, z), polar(r1, a, z), polar(r1, b, z), polar(r0, b, z), colour, alpha)
    def stroke(p, q, wide, colour, alpha, z):
        dx, dy = q[0] - p[0], q[1] - p[1]
        long = math.hypot(dx, dy)
        nx, ny = -dy / long * wide / 2, dx / long * wide / 2
        m.quad((p[0] - nx, p[1] - ny, z), (q[0] - nx, q[1] - ny, z), (q[0] + nx, q[1] + ny, z), (p[0] + nx, p[1] + ny, z), colour, alpha)
    band(0.0, 2.0, blue, 0.3, -0.02)
    for r, wide, alpha in ((2.0, 0.07, 0.9), (1.84, 0.025, 0.7), (1.42, 0.035, 0.7), (1.33, 0.012, 0.6), (0.62, 0.09, 0.95), (0.34, 0.05, 0.95)):
        band(r - wide / 2, r + wide / 2, cyan, alpha, 0.0)
    band(0.0, 0.3, pale, 0.55, 0.005)
    stroke((0, -0.24), (0, 0.24), 0.07, pale, 1.0, 0.012)
    stroke((-0.24, 0), (0.24, 0), 0.07, pale, 1.0, 0.012)
    for k in range(16):
        a = k / 16 * math.tau
        stroke(polar(0.48, a), polar(0.48, a + 0.001 + 0.14), 0.05, pale, 0.9, 0.01)
    for k in range(8):
        a = math.pi / 2 + k / 8 * math.tau
        u, s = (math.cos(a), math.sin(a)), (-math.sin(a), math.cos(a))
        at = lambda r, side: (u[0] * r + s[0] * side, u[1] * r + s[1] * side)
        upper = k in (0, 1, 7)
        far = 2.55 if upper else 2.27
        # the spoke, widening outwards, and the block on the rim with its notches
        m.quad((*at(0.62, -0.07), 0.002), (*at(2.0, -0.15), 0.002), (*at(2.0, 0.15), 0.002), (*at(0.62, 0.07), 0.002), cyan, 0.3)
        for side in (-1, 1):
            stroke(at(0.62, 0.07 * side), at(2.0, 0.15 * side), 0.022, cyan, 0.9, 0.006)
            stroke(at(1.9, 0.24 * side), at(far, 0.24 * side), 0.03, pale, 0.95, 0.008)
            stroke(at(2.0, 0.08 * side), at(far - 0.08, 0.08 * side), 0.014, cyan, 0.8, 0.008)
        m.quad((*at(1.9, -0.24), 0.003), (*at(far - 0.12, -0.24), 0.003), (*at(far - 0.12, 0.24), 0.003), (*at(1.9, 0.24), 0.003), cyan, 0.34)
        stroke(at(far - 0.12, -0.24), at(far - 0.12, 0.24), 0.03, pale, 0.95, 0.009)
        for side in (-0.19, 0.0, 0.19):
            m.quad((*at(far - 0.12, side - 0.055), 0.004), (*at(far, side - 0.055), 0.004), (*at(far, side + 0.055), 0.004),
                   (*at(far - 0.12, side + 0.055), 0.004), pale, 0.85)
        knob = at(1.63, 0.0)
        for j in range(20):
            b, c = j / 20 * math.tau, (j + 1) / 20 * math.tau
            m.tri((*knob, 0.01), (knob[0] + 0.11 * math.cos(b), knob[1] + 0.11 * math.sin(b), 0.01),
                  (knob[0] + 0.11 * math.cos(c), knob[1] + 0.11 * math.sin(c), 0.01), blue, 0.95)
        for j in (1, 2, 3):
            stroke(polar(0.66, a), polar(1.38, a + j * math.tau / 8), 0.022, cyan, 0.85, -0.004)
    return m


# ---- writing ------------------------------------------------------------------------------------------------------------------
def write_glb(name, m):
    blobs = [b"".join(struct.pack("<%df" % size, *v) for v in data) for data, size in ((m.p, 3), (m.n, 3), (m.c, 4))]
    views, offset = [], 0
    for blob in blobs:
        views.append({"buffer": 0, "byteOffset": offset, "byteLength": len(blob), "target": 34962})
        offset += len(blob)
    accessors = [{"bufferView": i, "componentType": 5126, "count": len(m.p), "type": t} for i, t in enumerate(("VEC3", "VEC3", "VEC4"))]
    accessors[0]["min"] = [min(v[i] for v in m.p) for i in range(3)]
    accessors[0]["max"] = [max(v[i] for v in m.p) for i in range(3)]
    doc = {"asset": {"version": "2.0", "generator": "make_camelot_wall.py"}, "scene": 0, "scenes": [{"nodes": [0]}],
           "nodes": [{"name": "Mesh", "mesh": 0}],
           "meshes": [{"name": name, "primitives": [{"attributes": {"POSITION": 0, "NORMAL": 1, "COLOR_0": 2}}]}],
           "buffers": [{"byteLength": offset}], "bufferViews": views, "accessors": accessors}
    text = json.dumps(doc).encode()
    text += b" " * (-len(text) % 4)
    with open(os.path.join(OUT, "camelot_%s.glb" % name), "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(text) + offset))
        f.write(struct.pack("<II", len(text), 0x4E4F534A) + text)
        f.write(struct.pack("<II", offset, 0x004E4942) + b"".join(blobs))
    return len(m.p) // 3


class Scene:
    """Writes a .tscn whose parts are the .glb files above, each wearing its material."""
    def __init__(self, root):
        self.root, self.ext, self.nodes, self.editable = root, {}, ['[node name="%s" type="Node3D"]\n' % root], []

    def res(self, path, kind):
        if path not in self.ext:
            self.ext[path] = (str(len(self.ext) + 1), kind)
        return self.ext[path][0]

    def group(self, name, parent=".", at=(0, 0, 0), turn=0, visible=True):
        self.nodes.append('[node name="%s" type="Node3D" parent="%s"]\n%s%s' % (name, parent, transform(at, turn), "" if visible else "visible = false\n"))

    def part(self, name, glb, parent, at=(0, 0, 0), turn=0, material="stone", shadow=True):
        ident = self.res(RES + "camelot_%s.glb" % glb, "PackedScene")
        mat = self.res(RES + material + ".tres", "Material")
        self.nodes.append('[node name="%s" parent="%s" instance=ExtResource("%s")]\n%s' % (name, parent, ident, transform(at, turn)))
        full = name if parent == "." else parent + "/" + name
        self.nodes.append('[node name="Mesh" parent="%s" index="0"]\nmaterial_override = ExtResource("%s")\n%s'
                          % (full, mat, "" if shadow else "cast_shadow = 0\n"))
        self.editable.append('[editable path="%s"]\n' % full)

    def save(self, file):
        head = '[gd_scene load_steps=%d format=3]\n\n' % (len(self.ext) + 1)
        ext = "".join('[ext_resource type="%s" path="%s" id="%s"]\n' % (kind, path, ident) for path, (ident, kind) in self.ext.items())
        with open(os.path.join(OUT, file), "w") as f:
            f.write(head + ext + "\n" + "\n".join(self.nodes) + "\n" + "".join(self.editable))


def transform(at, turn):
    if at == (0, 0, 0) and turn == 0:
        return ""
    c, s = round(math.cos(math.radians(turn)), 6), round(math.sin(math.radians(turn)), 6)
    return "transform = Transform3D(%g, 0, %g, 0, 1, 0, %g, 0, %g, %g, %g, %g)\n" % (c, s, -s, c, *at)


def bay(scene, name, parent, x, span_name, pillar_x, pillar_name, z=0.0, turn=0):
    """One wall bay: `Span` (wall, teeth, brackets) and `Pillar`. Its origin is on the floor at the bay's left end."""
    scene.group(name, parent, (x, 0, z), turn)
    full = name if parent == "." else parent + "/" + name
    scene.part("Span", span_name, full)
    scene.part("Pillar", pillar_name, full, (pillar_x, 0, 0))


def scenes():
    lone = Scene("CamelotBay")
    lone.part("Span", "span", ".")
    lone.part("Pillar", "pillar_orange", ".")
    lone.save("camelot_bay.tscn")
    s = Scene("CamelotWall")
    edge = GATE_HALF + TOWER
    s.group("WallLeft")
    bay(s, "Bay1", "WallLeft", -edge - BAY, "span_left", 0.0, "pillar_orange")
    s.group("Gate")
    s.part("TowerLeft", "tower", "Gate", (-GATE_HALF - TOWER / 2, 0, 0))
    s.part("TowerRight", "tower", "Gate", (GATE_HALF + TOWER / 2, 0, 0))
    s.group("WallRight")
    bay(s, "Bay1", "WallRight", edge, "span_right", BAY, "pillar_green")
    s.part("MagicCircle", "circle", ".", (0, 3.5, -0.25), material="circle", shadow=False)
    s.group("Corridor")
    s.group("Left", "Corridor")
    s.group("Right", "Corridor")
    for i in range(CORRIDOR_BAYS):
        z = -0.9 - BAY * i
        # each pillar stands at the far end of its bay
        bay(s, "Bay%d" % (i + 1), "Corridor/Left", -CORRIDOR_HALF - 0.04, "span", BAY, "pillar_long", z, 90)
        bay(s, "Bay%d" % (i + 1), "Corridor/Right", CORRIDOR_HALF + 0.04, "span", 0.0, "pillar_long", z - BAY, -90)
    s.part("FarEnd", "far_end", "Corridor", (0, 0, -0.9 - BAY * CORRIDOR_BAYS - 0.3))
    s.save("camelot_wall.tscn")


STONE = """[gd_resource type="ShaderMaterial" load_steps=3 format=3]

[ext_resource type="Shader" path="res://game/battle/stage_stone.gdshader" id="1"]
[ext_resource type="Texture2D" path="%s" id="2"]

[resource]
shader = ExtResource("1")
shader_parameter/stone_map = ExtResource("2")
shader_parameter/stone_metres = 3.0
shader_parameter/stone_strength = 0.3
shader_parameter/tint = Color(0.95, 0.96, 0.98, 1)
shader_parameter/shade_color = Color(0.46, 0.5, 0.72, 1)
"""
CIRCLE = """[gd_resource type="StandardMaterial3D" format=3]

[resource]
transparency = 1
blend_mode = 1
cull_mode = 2
shading_mode = 0
vertex_color_use_as_albedo = true
albedo_color = Color(1.35, 1.35, 1.35, 1)
"""


def main():
    os.makedirs(OUT, exist_ok=True)
    parts = {"span": span(PILLAR / 2, BAY - PILLAR / 2), "span_left": span(PILLAR / 2, BAY), "span_right": span(0.0, BAY - PILLAR / 2),
             "pillar_orange": pillar(ORANGE), "pillar_green": pillar(GREEN), "pillar_long": pillar(GOLD, True), "tower": tower(),
             "far_end": far_end(), "circle": circle()}
    counts = {name: write_glb(name, mesh) for name, mesh in parts.items()}
    stone_map = next(l.split('path="')[1].split('"')[0] for l in open(os.path.join(OUT, "../../../../content/stages/dirt_duel.tres"))
                     if 'id="t_stone_detail"' in l)
    with open(os.path.join(OUT, "stone.tres"), "w") as f:
        f.write(STONE % stone_map)
    with open(os.path.join(OUT, "circle.tres"), "w") as f:
        f.write(CIRCLE)
    scenes()
    main_wall = (counts["span_left"] + counts["span_right"] + counts["pillar_orange"] + counts["pillar_green"] + 2 * counts["tower"]
                 + counts["circle"])
    corridor = 2 * CORRIDOR_BAYS * (counts["span"] + counts["pillar_long"]) + counts["far_end"]
    print(counts)
    print("triangles: gate and wall %d, corridor %d, whole scene %d" % (main_wall, corridor, main_wall + corridor))


main()

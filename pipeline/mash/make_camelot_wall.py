#!/usr/bin/env python3
"""Builds the model of Lord Camelot (Mash's white wall and gate) from numbers. Plain Python 3, no extra modules:
    python3 pipeline/mash/make_camelot_wall.py
Writes into assets/effects/mash/camelot/: one .glb per part, camelot_bay.tscn and camelot_wall.tscn. The materials (stone.tres,
circle.tres, blaze.tres, far_glow.tres and their two shaders) are edited by hand. The soft shading is worked out here and baked into the vertex colours' alpha.
Everything is in metres, y up, the wall faces +Z. All the paint (crosses, banners, sunbursts, diamonds) is real flat geometry with
vertex colours, so it stays sharp however close the camera comes. Notes: pipeline/mash/camelot-wall-notes.md."""
import json, math, os, struct

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/effects/mash/camelot")
RES = "res://assets/effects/mash/camelot/"

# ---- colours (sRGB, as painted) ----
WHITE = (0.95, 0.962, 0.975)
TRIM = (0.975, 0.985, 0.995)
WALL = (0.83, 0.85, 0.88)
BLUE = (0.165, 0.125, 0.40)  # cloth and panels: dark violet-blue; the shader draws a faint cloudy pattern into it
PALE = (0.86, 0.84, 0.80)  # the thin light lines on it
GOLD = (0.86, 0.75, 0.43)
ORANGE = (0.96, 0.52, 0.27)
GREEN = (0.56, 0.76, 0.42)
FLOOR = (0.10, 0.10, 0.15)

# ---- sizes ----
BAY = 3.2        # pillar middle to pillar middle
H = 5.75         # bottom of the brackets; the plain wall is below it
PILLAR = 0.64    # pillar width (a fifth of a bay)
PITCH = (BAY - PILLAR) / 9  # one tooth
FACE, BACK = 0.0, -0.6      # front and back of the plain wall
GATE_HALF = 2.2  # half the gate's opening
TOWER = 1.15
CORRIDOR_HALF, CORRIDOR_BAYS = 2.5, 4
SUNK = 0.4       # the corridor's pillars sit this much deeper in their wall, to keep the look to the far end open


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
    """The plant-like sunburst: a spiky fern, a tall thin gold stem like a sword, a short root."""
    for angle, long in ((-112, .8), (-92, .95), (-72, .8), (-56, 1.0), (-38, .7), (-20, .85), (20, .85), (38, .7), (56, 1.0), (72, .8), (92, .95), (112, .8)):
        a = math.radians(angle)
        dx, dy, r = math.sin(a), math.cos(a), long * size
        side = (dy * size * 0.075, -dx * size * 0.075)
        mid = (x + dx * r * 0.45, y + dy * r * 0.45)
        paint(mesh, [(x, y), (mid[0] + side[0], mid[1] + side[1]), (x + dx * r, y + dy * r), (mid[0] - side[0], mid[1] - side[1])],
              z, accent if abs(angle) not in (56, 112) else GOLD, lift=0.012, **kw)
    paint(mesh, [(x - size * .07, y), (x, y - size * .95), (x + size * .07, y), (x + size * .012, y + size * 3.4), (x - size * .012, y + size * 3.4)], z, GOLD,
          lift=0.014, **kw)


def loops(mesh, seq, colour, place=lambda x, y, z: (x, y, z)):
    """Joins outlines with the same number of points into one skin; `seq` is [(outline, z), ...] from the rear outside inwards."""
    flip = _mirrors(place)
    for (low, z0), (high, z1) in zip(seq, seq[1:]):
        for i in range(len(low)):
            j = (i + 1) % len(low)
            a, b, c, d = place(*low[i], z0), place(*low[j], z0), place(*high[j], z1), place(*high[i], z1)
            mesh.quad(a, d, c, b, colour) if flip else mesh.quad(a, b, c, d, colour)


def ring(mesh, pts, wide, z0, z1, bevel, colour, floor=None, **kw):
    """A raised frame `wide` metres wide along the outline, with cut edges inside and outside; `floor` is how deep its inside goes."""
    if area(pts) < 0:
        pts = pts[::-1]
    loops(mesh, [(pts, z0), (pts, z1 - bevel), (inset(pts, bevel), z1), (inset(pts, wide - bevel), z1), (inset(pts, wide), z1 - bevel),
                 (inset(pts, wide), z0 if floor is None else floor)], colour, **kw)


def arc(mesh, x, y, r, a0, a1, wide, z, colour, steps=5, **kw):
    at = lambda k: (x + r * math.cos(math.radians(a0 + (a1 - a0) * k / steps)), y + r * math.sin(math.radians(a0 + (a1 - a0) * k / steps)))
    for k in range(steps):
        line(mesh, at(k), at(k + 1), wide, z, colour, **kw)


def curls(mesh, half_w, top, bottom, z, **kw):
    """The thin gold curls in a banner's corners. `top` and `bottom` are the heights of its corners."""
    for side in (-1, 1):
        x = side * (half_w - 0.012)
        for r in (0.045, 0.068):
            arc(mesh, x, top - 0.005, r, 180 if side > 0 else 0, 262 if side > 0 else -82, 0.007, z, GOLD, lift=0.012, **kw)
        line(mesh, (x, bottom + 0.07), (side * half_w * 0.45, bottom + 0.015), 0.007, z, GOLD, lift=0.012, **kw)


def tree(mesh, x, low, high, wide, z, **kw):
    """A gold stem with pairs of thorny leaves, as on the long banners and the windows at the far end."""
    line(mesh, (x, low), (x, high), wide * 0.09, z, GOLD, lift=0.012, **kw)
    count = 5
    for k in range(count):
        y = low + (high - low) * (0.08 + 0.16 * k)
        r = wide * (1.0 - 0.13 * k)
        for side in (-1, 1):
            for dx, dy in ((1.0, 0.55), (0.6, 0.95), (0.75, -0.25)):
                tip = (x + side * r * dx, y + r * dy)
                n = wide * 0.09
                paint(mesh, [(x, y - n), (x + side * r * dx * 0.5, y + r * dy * 0.5 - n), tip, (x + side * r * dx * 0.45, y + r * dy * 0.5 + n)],
                      z, GOLD, lift=0.014, **kw)


def bars(mesh, x0, x1, y0, y1, z, xs, ys, colour):
    """A flat face cut into a net, so the baked shading can change softly across it."""
    for a, b in zip(xs, xs[1:]):
        for c, d in zip(ys, ys[1:]):
            mesh.quad((a, c, z), (b, c, z), (b, d, z), (a, d, z), colour)


# ---- the run of wall between two pillars ----------------------------------------------------------------------------------
# heights of the top trim above H, measured on wall_front_flat.jpg
TIP, SHOULDER, ARMS, HIP, FOOT = 1.33, 1.24, (1.05, 1.12), 0.92, 0.83
PEAK, VALLEY, HEX_LOW, HEX_POINT, CLAW = 0.82, 0.73, 0.56, 0.47, -0.04
ELBOW = 0.43  # where a claw starts to curve back
PANEL_Z, HEX_Z, TOOTH_Z = 0.36, 0.50, 0.47


def span(start, end):
    """Wall of one bay, x from 0 to BAY; teeth and brackets fill start..end (the rest is hidden by a pillar or tower)."""
    m = Mesh()
    count = round((end - start) / PITCH)
    p = (end - start) / count
    near = [0.0, 0.05, 0.12, 0.22, 0.36, 0.56, 0.85]
    xs = [start + v for v in near] + [(start + end) / 2] + [end - v for v in reversed(near)]
    bars(m, start, end, 0, H, FACE, xs, [0.3, 0.42, 0.7, 1.4, 2.4, 3.4, 4.2, 4.75, 5.15, 5.4, H - 0.16], WALL)
    fine = [start + i * p / 4 for i in range(count * 4 + 1)]
    bars(m, start, end, H, H, FACE, fine, [H - 0.16, H - 0.04, H + 0.06, H + 0.16, H + 0.26, H + 0.37, H + 0.52], WALL)
    m.quad((BAY, 0, BACK), (0, 0, BACK), (0, H + 0.5, BACK), (BAY, H + 0.5, BACK), WALL)
    solid(m, rect(0, 0, BAY, 0.26), FACE - 0.02, 0.17, WHITE, 0.03, back=False)          # plinth, two steps
    solid(m, rect(0, 0.26, BAY, 0.36), FACE - 0.02, 0.09, WHITE, 0.03, back=False)
    solid(m, rect(0, H + 0.50, BAY, H + 0.80), BACK, PANEL_Z, WALL)
    solid(m, rect(0, H + 0.80, BAY, H + 1.17), -0.36, PANEL_Z, BLUE)     # the violet panel the teeth stand before
    solid(m, rect(0, H + 1.17, BAY, H + 1.205), -0.4, PANEL_Z + 0.04, TRIM, 0.012)
    y = lambda v: H + v
    for i in range(count):
        c = start + (i + 0.5) * p
        # one tooth: a tall six-sided plate, notched where the arms of the crosses beside it pass, with a raised rim
        half = [(0.0, y(FOOT)), (0.37 * p, y(HIP)), (0.37 * p, y(ARMS[0])), (0.25 * p, y(ARMS[0])), (0.25 * p, y(ARMS[1])),
                (0.37 * p, y(ARMS[1])), (0.37 * p, y(SHOULDER)), (0.0, y(TIP))]
        shape = [(c + x, v) for x, v in mirrored(half)]
        solid(m, shape, 0.12, TOOTH_Z, TRIM, 0.014, back=False)
        rim = [(c + x, v) for x, v in mirrored([(0.0, y(FOOT + 0.035)), (0.2 * p, y(HIP + 0.01)), (0.2 * p, y(SHOULDER - 0.03)), (0.0, y(TIP - 0.06))])]
        solid(m, rim, TOOTH_Z - 0.01, TOOTH_Z + 0.028, TRIM, 0.016, back=False)
        # the six-sided frame round the diamond: a high outer band, a lower step inside it, then the stone plate with the diamond
        hexagon = [(c + x, v) for x, v in mirrored([(0.0, y(HEX_POINT)), (0.5 * p, y(HEX_LOW)), (0.5 * p, y(VALLEY)), (0.0, y(PEAK))])]
        ring(m, hexagon, 0.036, 0.0, HEX_Z + 0.045, 0.011, TRIM, floor=HEX_Z - 0.03)
        step = inset(hexagon, 0.034)
        loops(m, [(step, HEX_Z + 0.006), (inset(step, 0.012), HEX_Z + 0.006), (inset(step, 0.017), HEX_Z - 0.03)], WHITE)  # the lower step
        under = inset(hexagon, 0.05)
        paint(m, under, HEX_Z - 0.03, WHITE, lift=0.0)
        middle = y((PEAK + HEX_POINT) / 2)
        diamond = [(c, middle - 0.098), (c + 0.088, middle), (c, middle + 0.098), (c - 0.088, middle)]
        paint(m, diamond, HEX_Z - 0.03, BLUE)
        for dx, top in ((-0.034, 0.02), (0.0, 0.055), (0.034, 0.02)):  # the gold mark
            paint(m, [(c, middle - 0.055), (c + dx + 0.007, middle - 0.005), (c + dx, middle + top), (c + dx * 0.8 - 0.007, middle - 0.005)],
                  HEX_Z - 0.03, GOLD, lift=0.012)
        solid(m, [(c - 0.4 * p, y(1.10)), (c + 0.4 * p, y(1.10)), (c + 0.4 * p, y(1.2)), (c, y(1.30)), (c - 0.4 * p, y(1.2))], -0.46, 0.12, TRIM)
    for i in range(count + 1):  # at each gap: the gold cross on the violet, and the claw below it
        g = start + i * p
        if 0 < i < count:
            line(m, (g, y(0.93)), (g, y(1.16)), 0.008, PANEL_Z, GOLD)
            line(m, (g - 0.2 * p, y(1.085)), (g + 0.2 * p, y(1.085)), 0.008, PANEL_Z, GOLD, lift=0.01)
            outline(m, [(g, y(0.85)), (g + 0.014, y(0.89)), (g, y(0.93)), (g - 0.014, y(0.89))], 0.006, PANEL_Z, GOLD)
        claw(m, g, i == 0, i == count)
    return m


def claw(m, g, first, last):
    """A curved bracket like a claw: thick and square under the diamonds, sweeping back into the wall and ending in a point."""
    steps = [(HEX_Z + 0.03, HEX_LOW + 0.09, 0.044), (HEX_Z + 0.03, ELBOW, 0.044)]
    for k in range(1, 7):
        t = 1 - k / 6
        steps.append((0.012 + (HEX_Z + 0.018) * t ** 1.9, CLAW + (ELBOW - CLAW) * t, 0.005 + 0.039 * t ** 0.55))
    cut = 0.35  # how much of the half width is cut off along the front edges
    for (d0, v0, w0), (d1, v1, w1) in zip(steps, steps[1:]):
        a, b = H + v0, H + v1  # a is the upper one
        r0, r1 = min(w0 * cut, d0), min(w1 * cut, d1)
        m.quad((g - w1 + r1, b, d1), (g + w1 - r1, b, d1), (g + w0 - r0, a, d0), (g - w0 + r0, a, d0), TRIM)
        for s in (-1, 1):
            if (s < 0 and first) or (s > 0 and last):
                continue
            edge = [(g + s * (w1 - r1), b, d1), (g + s * w1, b, d1 - r1), (g + s * w0, a, d0 - r0), (g + s * (w0 - r0), a, d0)]
            side = [(g + s * w1, b, d1 - r1), (g + s * w1, b, 0.0), (g + s * w0, a, 0.0), (g + s * w0, a, d0 - r0)]
            for q in (edge, side):
                m.quad(*(q if s > 0 else q[::-1]), WHITE)


# ---- the pillar ------------------------------------------------------------------------------------------------------------
def sword(mesh, x, y, tall, z0, z1, **kw):
    """The violet cross with its spread foot like an arrowhead, thin gold lines and a tiny diamond; y is where the arms cross."""
    w, arm = tall * 0.12, tall * 0.31
    half = [(0.0, y - tall * .60), (w * 1.55, y - tall * .47), (w * .72, y - tall * .33), (w * .72, y - w * .62), (arm, y - w * .62),
            (arm, y + w * .62), (w * .72, y + w * .62), (w * .72, y + tall * .40)]
    solid(mesh, [(x + a, b) for a, b in mirrored(half)], z0, z1, BLUE, back=False, **kw)
    line(mesh, (x, y - tall * .30), (x, y + tall * .30), tall * .024, z1, PALE, **kw)
    line(mesh, (x - arm * .8, y), (x + arm * .8, y), tall * .024, z1, PALE, lift=0.01, **kw)
    outline(mesh, [(x, y - tall * .47), (x + tall * .035, y - tall * .385), (x, y - tall * .30), (x - tall * .035, y - tall * .385)], tall * .016, z1,
            GOLD, **kw)


def pillar(accent, long_banner=False):
    m = Mesh()
    w = PILLAR / 2
    rail, floor = 0.66, 0.56  # front of the pillar, and of the channel cut into it
    low = 1.35 if long_banner else 4.58   # the point of the lower strip
    for z0, z1 in ((-0.66, 0.0), (0.0, 0.2), (0.2, floor)):
        solid(m, rect(-w, 0.3, w, H + 1.05), z0, z1, WHITE, back=z0 < 0)
    bars(m, 0, 0, 0, 0, floor + 0.003, [-0.135, -0.118, 0.118, 0.135], [low - 0.02] + [low + 0.13 + (5.9 - low - 0.13) * k / 4 for k in range(5)], WHITE)
    channel = [(w, low - 0.12), (w, H + 0.4), (0.135, H + 0.4), (0.135, low + 0.13), (0.0, low - 0.03)]
    solid(m, mirrored(channel) + [], floor - 0.02, rail, WHITE, 0.022, back=False)
    solid(m, rect(-w, 0.3, w, low - 0.12), floor - 0.02, rail, WHITE, 0.022, back=False)
    solid(m, rect(-w - 0.10, 0, w + 0.10, 0.26), -0.7, rail + 0.16, WHITE, 0.04, back=False)
    solid(m, rect(-w - 0.05, 0.26, w + 0.05, 0.42), -0.68, rail + 0.09, TRIM, 0.04, back=False)
    # the lower strip hangs in the channel, out from under a stone tongue
    solid(m, mirrored([(0.0, low), (0.112, low + 0.13), (0.112, 5.5), (0.0, 5.5)]), floor - 0.01, floor + 0.05, BLUE, back=False)
    outline(m, inset(mirrored([(0.0, low), (0.112, low + 0.13), (0.112, 5.24), (0.0, 5.16)]), 0.012), 0.006, floor + 0.05, PALE)
    solid(m, mirrored([(0.0, 5.18), (0.118, 5.26), (0.118, 5.86), (0.0, 5.86)]), floor - 0.01, rail + 0.05, TRIM, 0.022, back=False)
    if long_banner:
        tree(m, 0.0, 2.2, 4.6, 0.085, floor + 0.05)
    # the banner: three steps of stone, then the cloth
    solid(m, mirrored([(0.0, 5.66), (0.255, 5.83), (0.255, 6.72), (0.0, 6.72)]), rail - 0.02, rail + 0.06, WHITE, 0.03, back=False)
    solid(m, mirrored([(0.0, 5.73), (0.205, 5.87), (0.205, 6.72), (0.0, 6.72)]), rail + 0.05, rail + 0.12, TRIM, 0.028, back=False)
    cloth = mirrored([(0.0, 5.865), (0.13, 5.955), (0.13, 6.70), (0.0, 6.60)])
    ring(m, mirrored([(0.0, 5.80), (0.168, 5.92), (0.168, 6.74), (0.0, 6.62)]), 0.034, rail + 0.11, rail + 0.165, 0.011, TRIM)
    paint(m, cloth, rail + 0.12, BLUE)
    sunburst(m, 0.0, 6.06, 0.125, rail + 0.12, accent)
    curls(m, 0.13, 6.70, 5.955, rail + 0.12)
    # the hood over the banner, then the head with its two prongs
    solid(m, [(-0.21, 6.83), (-0.21, 6.72), (0.0, 6.57), (0.21, 6.72), (0.21, 6.83), (0.0, 6.88)], rail, rail + 0.20, TRIM, 0.022, back=False)
    head = mirrored([(0.0, 6.80), (w + 0.03, 6.66), (w + 0.03, 7.72), (0.062, 7.47), (0.062, 7.28)])
    solid(m, head, -0.66, rail + 0.11, TRIM, 0.028)
    solid(m, rect(-0.08, 6.8, 0.08, 7.3), -0.5, rail + 0.05, BLUE)
    sword(m, 0.0, 7.14, 0.50, rail + 0.10, rail + 0.13)
    for side in (-1, 1):
        shoulder = [(side * w, 6.45), (side * (w + 0.075), 6.55), (side * (w + 0.075), 7.18), (side * w, 7.32)]
        solid(m, shoulder, -0.5, rail - 0.12, WHITE, 0.022)
        turn = lambda x, y, z, s=side: (s * z, y, -x * s)  # the sides seen from along the wall
        sword(m, 0.3 * side, 7.12, 0.42, w + 0.02, w + 0.045, place=turn)
    return m


# ---- a gate tower ----------------------------------------------------------------------------------------------------------
def tower():
    m = Mesh()
    w = TOWER / 2
    rail, floor = 0.80, 0.70
    for z0, z1 in ((-0.9, 0.0), (0.0, 0.3), (0.3, floor)):
        solid(m, rect(-w, 0.5, w, 7.7), z0, z1, WHITE, back=z0 < 0)
    bars(m, 0, 0, 0, 0, floor + 0.003, [-0.3, -0.2, -0.15, 0.15, 0.2, 0.3], [1.35, 1.7, 1.95, 2.8, 3.8, 4.6, 5.0, 5.9], WHITE)
    # the shaft's front with a long empty channel in it, opening like an arrowhead at its foot
    solid(m, mirrored([(w, 1.0), (w, 6.6), (0.2, 6.6), (0.2, 1.95), (0.3, 1.7), (0.3, 1.35), (0.0, 1.35)][:-1] + [(0.0, 1.35)]), floor - 0.02, rail,
          WHITE, 0.03, back=False)
    solid(m, mirrored([(0.0, 1.42), (0.265, 1.42), (0.265, 1.69), (0.165, 1.95), (0.165, 4.95), (0.0, 4.95)]), floor - 0.01, floor + 0.035, TRIM, 0.02, back=False)
    # the foot spreads in steps
    foot = mirrored([(w + 0.30, 0.42), (w + 0.12, 0.82), (w + 0.03, 1.0)])
    solid(m, foot, -0.92, rail + 0.04, WHITE, 0.03, back=False)
    solid(m, rect(-w - 0.42, 0, w + 0.42, 0.26), -0.98, rail + 0.30, WHITE, 0.05, back=False)
    solid(m, rect(-w - 0.36, 0.26, w + 0.36, 0.44), -0.95, rail + 0.20, TRIM, 0.05, back=False)
    solid(m, mirrored([(0.0, 5.0), (0.185, 5.14), (0.185, 5.95), (0.0, 5.95)]), floor - 0.01, rail + 0.06, TRIM, 0.03, back=False)  # tongue
    # the big banner in its stepped frame
    solid(m, mirrored([(0.0, 5.56), (0.47, 5.86), (0.47, 7.05), (0.0, 7.05)]), rail - 0.02, rail + 0.08, WHITE, 0.04, back=False)
    solid(m, mirrored([(0.0, 5.67), (0.38, 5.92), (0.38, 7.05), (0.0, 7.05)]), rail + 0.07, rail + 0.16, TRIM, 0.04, back=False)
    ring(m, mirrored([(0.0, 5.78), (0.30, 5.98), (0.30, 7.06), (0.0, 6.88)]), 0.055, rail + 0.15, rail + 0.225, 0.018, TRIM)
    paint(m, mirrored([(0.0, 5.86), (0.235, 6.02), (0.235, 7.0), (0.0, 6.83)]), rail + 0.16, BLUE)
    sunburst(m, 0.0, 6.2, 0.2, rail + 0.16, GOLD)
    curls(m, 0.23, 6.98, 6.03, rail + 0.16)
    # two chevrons with a small violet panel between them
    for y, wide, out in ((7.02, 0.50, 0.27), (7.42, 0.56, 0.24)):
        solid(m, [(-wide, y + 0.16), (-wide, y), (0.0, y - 0.22), (wide, y), (wide, y + 0.16), (0.0, y - 0.06)], rail - 0.02, rail + out, TRIM, 0.03,
              back=False)
    paint(m, [(-0.40, 7.34), (-0.40, 7.12), (0.0, 6.94), (0.40, 7.12), (0.40, 7.34), (0.0, 7.18)], rail + 0.02, BLUE)
    solid(m, rect(-0.44, 6.9, 0.44, 7.6), rail - 0.02, rail + 0.02, WHITE, back=False)
    head = mirrored([(0.0, 7.36), (w - 0.05, 7.58), (w - 0.05, 8.5), (0.10, 8.16), (0.10, 7.98)])
    solid(m, head, -0.9, rail + 0.17, TRIM, 0.045)
    solid(m, rect(-0.13, 7.4, 0.13, 8.0), -0.7, rail + 0.1, BLUE)
    sword(m, 0.0, 7.88, 0.62, rail + 0.16, rail + 0.20)
    for side in (-1, 1):
        shoulder = [(side * (w - 0.10), 7.35), (side * (w + 0.09), 7.5), (side * (w + 0.09), 8.02), (side * (w - 0.10), 8.12)]
        solid(m, shoulder, -0.72, rail + 0.06, WHITE, 0.035)
        turn = lambda x, y, z, s=side: (s * z, y, -x * s - 0.1)  # banners on both sides (one looks into the gate)
        long = mirrored([(0.0, H - 2.4), (0.25, H - 2.05), (0.25, H + 0.75), (0.0, H + 1.05)])
        ring(m, inset(long, -0.05), 0.05, w - 0.03, w + 0.06, 0.015, TRIM, place=turn)
        paint(m, long, w, BLUE, place=turn, lift=0.02)
        outline(m, inset(long, 0.03), 0.012, w, PALE, place=turn, lift=0.026)
        tree(m, 0.0, H - 1.9, H + 0.6, 0.19, w + 0.014, place=turn)
        sword(m, 0.0, 7.86, 0.5, w + 0.0, w + 0.03, place=turn)
    return m


# ---- what stands at the far end of the look down the gate -------------------------------------------------------------------
def far_end():
    m = Mesh()
    solid(m, rect(-CORRIDOR_HALF - 0.6, 0, CORRIDOR_HALF + 0.6, 4.5), -0.8, -0.3, WALL)
    solid(m, rect(-CORRIDOR_HALF - 0.6, 4.36, CORRIDOR_HALF + 0.6, 4.56), -0.8, -0.08, TRIM, 0.05)
    solid(m, rect(-CORRIDOR_HALF - 0.6, 4.2, CORRIDOR_HALF + 0.6, 4.37), -0.4, -0.18, WHITE, 0.04, back=False)
    solid(m, rect(-CORRIDOR_HALF - 0.6, 0, CORRIDOR_HALF + 0.6, 0.35), -0.4, 0.0, WHITE, 0.05, back=False)
    for side in (-1, 1):
        s = lambda pts, k=side: [(k * x, y) for x, y in pts]
        for i in range(5):
            x = 1.24 + i * 0.3
            solid(m, s([(x - 0.12, 4.5), (x + 0.12, 4.5), (x + 0.12, 4.78), (x, 4.92), (x - 0.12, 4.78)]), -0.5, -0.12, TRIM, 0.02)
        # the arched window: a stone frame in two steps, violet glass, a gold tree
        c = 1.64
        arch = lambda grow: [(side * c + x, y) for x, y in mirrored([(0.37 + grow, 0.45 - grow), (0.37 + grow, 2.5), (0.33 + grow, 2.85 + grow * .5),
                             (0.2 + grow * .6, 3.1 + grow * .8), (0.0, 3.2 + grow)])]
        ring(m, arch(0.14), 0.08, -0.32, -0.08, 0.025, WHITE)
        ring(m, arch(0.07), 0.06, -0.32, -0.15, 0.018, GOLD)
        paint(m, arch(0.01), -0.28, BLUE)
        tree(m, side * c, 0.7, 2.85, 0.3, -0.28)
        # tall split blades, highest on the outside, each in three steps
        solid(m, s([(0.52, 0.0), (1.12, 0.0), (1.12, 7.6), (0.52, 6.75)]), -0.6, 0.22, TRIM, 0.05)
        solid(m, s([(0.60, 0.0), (1.02, 0.0), (1.02, 5.6), (0.60, 5.05)]), 0.2, 0.34, WHITE, 0.05, back=False)
        solid(m, s([(0.68, 0.0), (0.93, 0.0), (0.93, 4.2), (0.68, 3.85)]), 0.32, 0.44, TRIM, 0.04, back=False)
        solid(m, s([(0.50, 0.0), (1.22, 0.0), (1.22, 0.55), (0.50, 0.55)]), 0.1, 0.62, WHITE, 0.05, back=False)
        solid(m, s([(0.2, 0.0), (0.54, 0.0), (0.54, 7.0), (0.2, 6.3)]), -0.6, 0.08, WHITE, 0.045)
        for x in (0.33, 0.43):
            solid(m, s([(x - 0.03, 2.2), (x + 0.03, 2.2), (x + 0.03, 3.6), (x - 0.03, 3.55)]), 0.2, 0.36, TRIM, 0.015, back=False)
    solid(m, mirrored([(0.27, 0.0), (0.27, 5.75), (0.0, 6.15)]), -0.5, 0.2, TRIM, 0.04)
    sword(m, 0.0, 5.55, 0.95, 0.2, 0.25)
    hexagon = [(0.56 * math.sin(k / 6 * math.tau), 4.35 - 0.62 * math.cos(k / 6 * math.tau)) for k in range(6)]
    solid(m, hexagon, 0.0, 0.34, WHITE, 0.05, back=False)
    ring(m, inset(hexagon, 0.06), 0.07, 0.3, 0.44, 0.025, TRIM)
    paint(m, inset(hexagon, 0.12), 0.345, BLUE)
    for k in range(12):
        a = k / 12 * math.tau
        far = 0.36 if k % 3 == 0 else 0.29
        line(m, (0.05 * math.sin(a), 4.35 + 0.05 * math.cos(a)), (far * math.sin(a), 4.35 + far * math.cos(a)), 0.03, 0.345, PALE, lift=0.014)
    for grow, out in ((0.24, 0.36), (0.12, 0.44)):  # pointed hoods, one in the other, over the door
        ring(m, mirrored([(0.27 + grow, 0.0), (0.27 + grow, 2.3 + grow), (0.14 + grow * .6, 2.75 + grow * 1.6), (0.0, 2.95 + grow * 2)]), 0.09, 0.1, out, 0.025, TRIM)
    solid(m, rect(-0.3, 0.0, 0.3, 2.9), 0.1, 0.22, WHITE, back=False)
    door = mirrored([(0.22, 0.05), (0.22, 1.5), (0.14, 1.78), (0.0, 1.9)])
    paint(m, door, 0.22, (0.97, 0.90, 1.0))
    outline(m, door, 0.04, 0.22, GOLD, lift=0.014)
    return m


def floor_slab():
    m = Mesh()
    solid(m, rect(-CORRIDOR_HALF - 0.1, 0.0, CORRIDOR_HALF + 0.1, BAY * CORRIDOR_BAYS + 0.4), -0.3, 0.004, FLOOR, back=False,
          place=lambda x, y, z: (x, z, -y))
    for side in (-1, 1):  # a kerb along both walls, as deep as the pillars' feet: one straight line where wall meets floor
        a, b = side * (CORRIDOR_HALF + 0.05), side * (CORRIDOR_HALF - 0.42)
        for k in range(CORRIDOR_BAYS * 2):
            solid(m, rect(min(a, b), k * BAY / 2, max(a, b), (k + 1) * BAY / 2), -0.1, 0.29, WHITE, back=False, place=lambda x, y, z: (x, z, -y))
    return m


# ---- light: the round circle in the gate, the blaze at its foot, the glow at the far end ---------------------------------------
def glow_quad(m, pts, colours):
    """A piece of light whose corners have their own colour and strength (red, green, blue, strength)."""
    for order in ((0, 1, 2), (0, 2, 3)):
        for k in order:
            m.p.append(pts[k])
            m.n.append((0.0, 0.0, 1.0))
            m.c.append(colours[k])


def burst(m, x, y, rx, ry, stops, z=0.0, steps=36, place=lambda x, y, z: (x, y, z)):
    """A soft round light. stops: (how far out 0..1, colour, strength)."""
    for (r0, c0, a0), (r1, c1, a1) in zip(stops, stops[1:]):
        for k in range(steps):
            a, b = k / steps * math.tau, (k + 1) / steps * math.tau
            at = lambda r, t: place(x + rx * r * math.cos(t), y + ry * r * math.sin(t), z)
            glow_quad(m, [at(r0, a), at(r1, a), at(r1, b), at(r0, b)], [(*c0, a0), (*c1, a1), (*c1, a1), (*c0, a0)])


def soft(colours, power=2.0, strength=1.0, count=9):
    """Stops for burst(): fades from the first colour through the others, strongest in the middle, nothing at the edge."""
    out = []
    for i in range(count + 1):
        t = i / count
        u = t * (len(colours) - 1)
        k = min(int(u), len(colours) - 2)
        out.append((t, tuple(a + (b - a) * (u - k) for a, b in zip(colours[k], colours[k + 1])), strength * (1 - t * t) ** power))
    return out


CYAN, ICE, DEEP_LIGHT = (0.0, 0.52, 1.0), (0.0, 0.74, 1.0), (0.0, 0.13, 0.50)
SPOKE = (0.0, 0.42, 0.95)
RIM, FAR = 2.7, 1.165  # radius in metres; how far the spokes reach, in radii


def circle():
    """Flat, drawn in light; its middle is the origin. The fourth colour number says how strong each stroke glows."""
    m = Mesh()
    polar = lambda r, a: (RIM * r * math.cos(a), RIM * r * math.sin(a))
    def band(r0, r1, colour, a0, a1=None, steps=80):
        a1 = a0 if a1 is None else a1
        for k in range(steps):
            a, b = k / steps * math.tau, (k + 1) / steps * math.tau
            glow_quad(m, [(*polar(r, t), 0.0) for r, t in ((r0, a), (r1, a), (r1, b), (r0, b))],
                      [(*colour, a0), (*colour, a1), (*colour, a1), (*colour, a0)])
    def stroke(p, q, wide, colour, alpha):
        dx, dy = q[0] - p[0], q[1] - p[1]
        long = math.hypot(dx, dy)
        nx, ny = -dy / long * wide / 2, dx / long * wide / 2
        m.quad((p[0] - nx, p[1] - ny, 0), (q[0] - nx, q[1] - ny, 0), (q[0] + nx, q[1] + ny, 0), (p[0] + nx, p[1] + ny, 0), colour, alpha)
    band(0.0, 0.70, DEEP_LIGHT, 0.82, 0.74)          # the disc
    band(0.70, 1.0, DEEP_LIGHT, 0.74, 0.86)
    band(1.0, 1.07, CYAN, 0.75, 0.34)                # halo outside the rim
    band(1.07, 1.3, CYAN, 0.34, 0.0)
    band(0.83, 0.90, CYAN, 0.34)
    for r, wide, alpha in ((1.0, 0.016, 1.0), (0.965, 0.005, 0.8), (0.945, 0.005, 0.8), (0.90, 0.009, 0.95), (0.83, 0.009, 0.95), (0.80, 0.004, 0.7),
                           (0.70, 0.007, 0.9), (0.685, 0.003, 0.7), (0.44, 0.006, 0.9)):
        band(r - wide / 2, r + wide / 2, CYAN, alpha)
    for k in range(72):  # the fine lattice in the rim
        a, b, c = (k / 72 * math.tau, (k + 0.5) / 72 * math.tau, (k + 1) / 72 * math.tau)
        stroke(polar(0.83, a), polar(0.90, b), 0.010, CYAN, 0.8)
        stroke(polar(0.90, b), polar(0.83, c), 0.010, CYAN, 0.8)
        stroke(polar(0.965, a), polar(0.945, a), 0.012, CYAN, 0.8)
    for k in range(8):
        a, eighth = math.pi / 2 + k / 8 * math.tau, math.tau / 8
        for s in (-1, 1):  # crossing struts between two spokes
            stroke(polar(0.36, a + s * 0.2), polar(0.80, a + s * (eighth - 0.17)), 0.016, CYAN, 0.9)
            stroke(polar(0.70, a + s * 0.17), polar(0.44, a + s * (eighth - 0.27)), 0.012, CYAN, 0.8)
            stroke(polar(0.80, a + s * 0.16), polar(0.70, a + s * eighth / 2), 0.012, CYAN, 0.8)
        stroke(polar(0.565, a + 0.2), polar(0.565, a + eighth - 0.2), 0.012, CYAN, 0.85)
        stroke(polar(0.50, a + 0.24), polar(0.50, a + eighth - 0.24), 0.009, CYAN, 0.75)
    for k in range(8):
        a = math.pi / 2 + k / 8 * math.tau
        u, v = (math.cos(a) * RIM, math.sin(a) * RIM), (-math.sin(a) * RIM, math.cos(a) * RIM)
        at = lambda r, side: (u[0] * r + v[0] * side, u[1] * r + v[1] * side)
        flat = lambda r, side: (*at(r, side), 0.0)
        far = 1.2 if k in (0, 1, 7) else FAR
        glow_quad(m, [flat(0.32, -0.055), flat(0.72, -0.125), flat(0.72, 0.125), flat(0.32, 0.055)],
                  [(*CYAN, 0.75), (*SPOKE, 0.5), (*SPOKE, 0.5), (*CYAN, 0.75)])
        glow_quad(m, [flat(0.72, -0.125), flat(far - 0.02, -0.125), flat(far - 0.02, 0.125), flat(0.72, 0.125)],
                  [(*SPOKE, 0.5), (*SPOKE, 0.3), (*SPOKE, 0.3), (*SPOKE, 0.5)])
        for s in (-1, 1):
            stroke(at(0.32, 0.055 * s), at(0.72, 0.125 * s), 0.022, ICE, 0.9)
            stroke(at(0.72, 0.125 * s), at(far, 0.13 * s), 0.024, ICE, 0.9)
            stroke(at(0.76, 0.07 * s), at(far - 0.05, 0.075 * s), 0.011, CYAN, 0.85)
            stroke(at(0.80, 0.022 * s), at(far - 0.09, 0.022 * s), 0.014, ICE, 0.85)
            stroke(at(far, 0.13 * s), at(far, 0.07 * s), 0.024, ICE, 0.9)         # the notched top
            stroke(at(far, 0.07 * s), at(far - 0.03, 0.07 * s), 0.018, ICE, 0.9)
        stroke(at(far - 0.03, -0.07), at(far - 0.03, 0.07), 0.018, ICE, 0.9)
        x, y = at(0.60, 0.0)
        burst(m, x, y, 0.15, 0.15, [(0.0, (0.0, 0.10, 0.45), 0.9), (0.72, (0.0, 0.16, 0.6), 0.9), (0.78, ICE, 0.9), (1.0, ICE, 0.9)], steps=24)
    burst(m, 0, 0, 0.52 * RIM, 0.52 * RIM, soft([ICE, CYAN, CYAN], 2.2, 0.62))       # the hub
    band(0.285, 0.33, ICE, 0.95)
    for r, wide in ((0.25, 0.008), (0.19, 0.014), (0.12, 0.006)):
        band(r - wide / 2, r + wide / 2, (0.9, 1.0, 1.0), 0.95)
    for k in range(16):
        x, y = polar(0.22, (k + 0.5) / 16 * math.tau)
        burst(m, x, y, 0.026, 0.026, [(0.0, (0.9, 1.0, 1.0), 0.95), (1.0, (0.9, 1.0, 1.0), 0.95)], steps=10)
    for dx, dy in ((1, 0), (0, 1)):
        stroke((-0.27 * dx, -0.27 * dy), (0.27 * dx, 0.27 * dy), 0.085, (1.0, 1.0, 1.0), 0.95)
    return m


def blaze():
    """The white blaze at the circle's foot: standing light, and a pool of it on the floor in front."""
    m = Mesh()
    white = (1.0, 1.0, 1.0)
    burst(m, 0, 0.2, 3.9, 5.0, soft([white, ICE, CYAN, DEEP_LIGHT], 2.0, 0.85), steps=28)
    burst(m, 0, 0.0, 2.9, 3.9, soft([white, white, white, ICE], 1.1, 1.0), steps=28)
    burst(m, 0, 0.2, 3.6, 2.6, soft([white, ICE, CYAN, DEEP_LIGHT], 2.2, 0.75), z=0.03, steps=28, place=lambda x, y, z: (x, z, y))
    return m


def far_glow():
    m = Mesh()
    white, pink, blue = (1.0, 0.97, 1.0), (0.85, 0.42, 1.0), (0.18, 0.30, 1.0)
    burst(m, 0, 1.0, 2.0, 2.7, soft([pink, pink, blue], 2.0, 0.8), steps=24)
    burst(m, 0, 0.9, 0.42, 1.25, soft([white, white, pink], 1.6, 1.0), steps=24, z=0.02)
    burst(m, 0, 0.6, 1.5, 1.7, soft([white, pink, blue], 2.2, 0.55), steps=24, z=0.03, place=lambda x, y, z: (x, z, y))
    for k in range(46):  # small four-pointed stars over the towers; the numbers only scatter them
        x, y = math.sin(k * 2.4) * (0.5 + 1.9 * ((k * 37) % 46) / 46), 4.4 + 4.0 * ((k * 17) % 46) / 46
        r = 0.10 + 0.20 * ((k * 29) % 11) / 11
        for dx, dy in ((1, 0), (0, 1), (-1, 0), (0, -1)):
            m.tri((x - dy * r * .09, y + dx * r * .09, 0.0), (x + dy * r * .09, y - dx * r * .09, 0.0), (x + dx * r, y + dy * r, 0.0), (0.35, 0.72, 1.0), 0.95)
    return m


# ---- the soft shading, baked ------------------------------------------------------------------------------------------------------
class Field:
    """How far the stone stands out at every spot of a front view: a table of depths. `items` is [(mesh, moved x, moved z)]."""
    CELL = 0.0125

    def __init__(self, items, x0, x1, wrap=False):
        self.x0, self.wrap, self.nx, self.ny = x0, wrap, int(round((x1 - x0) / self.CELL)), int(9.0 / self.CELL)
        self.rows = [[-9.0] * self.nx for _ in range(self.ny)]
        c = self.CELL
        for mesh, dx, dz in items:
            for k in range(0, len(mesh.p), 3):
                if mesh.n[k][2] < 0.05:
                    continue
                (ax, ay, az), (bx, by, bz), (qx, qy, qz) = [((p[0] + dx - x0) / c, p[1] / c, p[2] + dz) for p in mesh.p[k:k + 3]]
                den = (by - qy) * (ax - qx) + (qx - bx) * (ay - qy)
                if abs(den) < 1e-9:
                    continue
                for j in range(max(0, int(min(ay, by, qy))), min(self.ny, int(max(ay, by, qy)) + 1)):
                    row, py = self.rows[j], j + 0.5
                    for i in range(int(min(ax, bx, qx)), int(max(ax, bx, qx)) + 1):
                        u = ((by - qy) * (i + 0.5 - qx) + (qx - bx) * (py - qy)) / den
                        v = ((qy - ay) * (i + 0.5 - qx) + (ax - qx) * (py - qy)) / den
                        if u < 0 or v < 0 or u + v > 1:
                            continue
                        i2 = i % self.nx if wrap else i
                        z = u * az + v * bz + (1 - u - v) * qz
                        if 0 <= i2 < self.nx and z > row[i2]:
                            row[i2] = z

    def inside(self, x, y, z):
        if y < 0:
            return True
        i, j = int(math.floor((x - self.x0) / self.CELL)), int(y / self.CELL)
        if self.wrap:
            i %= self.nx
        return 0 <= i < self.nx and j < self.ny and z < self.rows[j][i]


REACH = ((0.03, 1.0), (0.07, 1.0), (0.13, 0.92), (0.22, 0.82), (0.36, 0.66), (0.56, 0.46), (0.85, 0.26))  # (metres, how much a hit there darkens)


def bake(mesh, field, dx=0.0, dz=0.0):
    """Writes into the fourth colour number how open each corner is (1 = open, 0 = deep in a crevice), by looking around from it."""
    seen = {}
    rays = [(math.radians(e), k / 12 * math.tau, w) for e, w in ((18, 0.45), (48, 0.9)) for k in range(12)] + [(math.pi / 2, 0.0, 2.0)]
    total = sum(w for _, _, w in rays)
    for i, (p, n) in enumerate(zip(mesh.p, mesh.n)):
        key = tuple(round(v, 3) for v in p + n)
        if key not in seen:
            side = (1.0, 0.0, 0.0) if abs(n[0]) < 0.7 else (0.0, 1.0, 0.0)
            t = (n[1] * side[2] - n[2] * side[1], n[2] * side[0] - n[0] * side[2], n[0] * side[1] - n[1] * side[0])
            long = math.sqrt(sum(v * v for v in t))
            t = [v / long for v in t]
            b = (n[1] * t[2] - n[2] * t[1], n[2] * t[0] - n[0] * t[2], n[0] * t[1] - n[1] * t[0])
            x, y, z = p[0] + dx + n[0] * 0.012, p[1] + n[1] * 0.012, p[2] + dz + n[2] * 0.012
            dark = 0.0
            for e, a, w in rays:
                up, u, v = math.sin(e), math.cos(e) * math.cos(a), math.cos(e) * math.sin(a)
                d = [n[k] * up + t[k] * u + b[k] * v for k in range(3)]
                for reach, much in REACH:
                    if field.inside(x + d[0] * reach, y + d[1] * reach, z + d[2] * reach):
                        dark += w * much
                        break
            seen[key] = 1.0 - dark / total
        mesh.c[i] = (*mesh.c[i][:3], seen[key])


def deepen(mesh, start, end):
    """Darkens the plain wall softly in the hollow behind the claws and towards the pillars, as the anime paints it."""
    ease = lambda a, b, v: (lambda t: t * t * (3 - 2 * t))(min(max((v - a) / (b - a), 0.0), 1.0))
    for i, (x, y, z) in enumerate(mesh.p):
        if FACE - 0.001 <= z <= FACE + 0.02 and mesh.n[i][2] > 0.9:
            hollow = 1 - 0.80 * ease(H - 0.12, H + 0.34, y)
            beside = 1 - 0.42 * (1 - ease(0.0, 0.5, min(x - start, end - x)))
            *colour, open_ = mesh.c[i]
            mesh.c[i] = (*colour, open_ * hollow * beside)


def cut_long(mesh, longest):
    """Halves every edge longer than `longest`, until none is left, so that the shading has corners to live in."""
    out = Mesh()
    work = [(mesh.p[k:k + 3], mesh.c[k][:3]) for k in range(0, len(mesh.p), 3)]
    half = lambda a, b: tuple((u + v) / 2 for u, v in zip(a, b))
    while work:
        (a, b, c), colour = work.pop()
        cuts = [math.dist(u, v) > longest for u, v in ((a, b), (b, c), (c, a))]
        if not any(cuts):
            out.tri(a, b, c, colour)
            continue
        while not cuts[0] or (cuts[2] and not cuts[1]):  # turn it so that the cut edges come first
            a, b, c, cuts = b, c, a, cuts[1:] + cuts[:1]
        ab = half(a, b)
        if not cuts[1]:
            new = [(a, ab, c), (ab, b, c)]
        elif not cuts[2]:
            new = [(ab, b, half(b, c)), (a, ab, half(b, c)), (a, half(b, c), c)]
        else:
            new = [(a, ab, half(c, a)), (ab, b, half(b, c)), (half(c, a), half(b, c), c), (ab, half(b, c), half(c, a))]
        work += [(tri, colour) for tri in new]
    return out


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


def bay(scene, name, parent, x, span_name, pillar_x, pillar_name, z=0.0, turn=0, sunk=0.0):
    """One wall bay: `Span` (wall, teeth, brackets) and `Pillar`. Its origin is on the floor at the bay's left end."""
    scene.group(name, parent, (x, 0, z), turn)
    full = name if parent == "." else parent + "/" + name
    scene.part("Span", span_name, full)
    scene.part("Pillar", pillar_name, full, (pillar_x, 0, -sunk))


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
    s.part("MagicCircle", "circle", ".", (0, RIM * FAR, -1.0), material="circle", shadow=False)
    s.part("Blaze", "blaze", ".", (0, 0, 0.35), material="blaze", shadow=False)
    s.group("Corridor")
    s.group("Left", "Corridor")
    s.group("Right", "Corridor")
    for i in range(CORRIDOR_BAYS):
        z = -0.9 - BAY * i
        # each pillar stands at the far end of its bay
        bay(s, "Bay%d" % (i + 1), "Corridor/Left", -CORRIDOR_HALF - 0.04, "span", BAY, "pillar_long", z, 90, SUNK)
        bay(s, "Bay%d" % (i + 1), "Corridor/Right", CORRIDOR_HALF + 0.04, "span", 0.0, "pillar_long", z - BAY, -90, SUNK)
    s.part("Floor", "floor", "Corridor", (0, 0, -0.9), shadow=False)
    end = -0.9 - BAY * CORRIDOR_BAYS - 0.3
    s.part("FarEnd", "far_end", "Corridor", (0, 0, end))
    s.part("FarGlow", "far_glow", "Corridor", (0, 0, end + 0.75), material="far_glow", shadow=False)
    s.save("camelot_wall.tscn")


def main():
    os.makedirs(OUT, exist_ok=True)
    w, edge = PILLAR / 2, BAY + TOWER / 2
    stone = {"span": span(w, BAY - w), "span_left": span(w, BAY), "span_right": span(0.0, BAY - w), "pillar_orange": pillar(ORANGE),
             "pillar_green": pillar(GREEN), "pillar_long": pillar(GOLD, True), "tower": tower(), "far_end": far_end()}
    stone = {name: cut_long(mesh, 1.15) for name, mesh in stone.items()}
    stone["floor"] = floor_slab()
    front = Field([(stone["span"], 0, 0), (stone["pillar_orange"], 0, 0)], 0.0, BAY, wrap=True)
    inner = Field([(stone["span"], 0, 0), (stone["pillar_long"], 0, -SUNK)], 0.0, BAY, wrap=True)
    left = Field([(stone["span_left"], 0, 0), (stone["pillar_orange"], 0, 0), (stone["tower"], edge, 0)], -0.5, BAY + TOWER)
    right = Field([(stone["span_right"], 0, 0), (stone["pillar_green"], BAY, 0), (stone["tower"], -TOWER / 2, 0)], -TOWER, BAY + 0.5)
    for name, field, dx, dz in (("span", front, 0, 0), ("pillar_orange", front, 0, 0), ("pillar_green", front, 0, 0), ("pillar_long", inner, 0, -SUNK),
                                ("span_left", left, 0, 0), ("span_right", right, 0, 0),
                                ("tower", Field([(stone["tower"], 0, 0)], -1.2, 1.2), 0, 0),
                                ("far_end", Field([(stone["far_end"], 0, 0)], -3.2, 3.2), 0, 0)):
        bake(stone[name], field, dx, dz)
    for name, a, b in (("span", w, BAY - w), ("span_left", w, BAY), ("span_right", 0.0, BAY - w)):
        deepen(stone[name], a, b)
    for i, c in enumerate(stone["floor"].c):  # the kerb: a little darker at its foot
        stone["floor"].c[i] = (*c[:3], 0.9 if stone["floor"].p[i][1] > 0.1 else 0.4)
    light = {"circle": circle(), "blaze": blaze(), "far_glow": far_glow()}
    counts = {name: write_glb(name, mesh) for name, mesh in {**stone, **light}.items()}
    scenes()
    main_wall = (counts["span_left"] + counts["span_right"] + counts["pillar_orange"] + counts["pillar_green"] + 2 * counts["tower"]
                 + counts["circle"] + counts["blaze"])
    corridor = 2 * CORRIDOR_BAYS * (counts["span"] + counts["pillar_long"]) + counts["far_end"] + counts["floor"] + counts["far_glow"]
    print(counts)
    print("triangles: gate and wall %d, corridor %d, whole scene %d" % (main_wall, corridor, main_wall + corridor))


main()

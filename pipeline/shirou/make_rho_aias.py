#!/usr/bin/env python3
"""Builds the meshes and painted pictures of Shirou's Rho Aias. Needs numpy, which Blender's own Python has. Run from anywhere (half a minute):
    ~/.local/opt/blender-linux/*/python/bin/python3.13 pipeline/shirou/make_rho_aias.py
Writes into assets/effects/shirou/rho_aias/. Everything is 1 unit in radius; the scene scales it. The shield lies in the x/y
plane and faces +Z (the enemy); the petal shader winds it up and bends it into a shallow bowl.
flower.png: the drawing of the open flower. R = distance to the petal outline, B = distance to the outline of the white curls of the
  half-open flower (both 0.5 on the outline, 1 = REACH inside), G = painted clouds, A = the pale folded tips seen from behind.
paint.png: tiles; R = soft clouds, G = brush strokes along x, B = fine grain.
petals.glb: a disc of radius DISC cut into shards. UV = place in flower.png, UV2 = middle of the shard, COLOR = (0 on the
  shard's border .. 1 in its middle, 0, random per shard).
dome.glb: one round layer. specks.glb: dots. streaks.glb: the long thin rings in front, UV = (across, along), COLOR = (random, small ring?, 0)."""
import json, math, os, random, struct, zlib
import numpy as np

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/effects/shirou/rho_aias")
PETALS, SHARDS, DISC, REACH, SIZE = 7, 130, 1.12, 0.13, 1024
# (distance from the middle, half angle of a petal there in degrees; a seventh of the circle is 25.7): full and nearly touching, dark gaps
# that start as a point and open where the tips round off
WIDTH = [(0.0, 25.7), (0.22, 25.5), (0.32, 24.4), (0.5, 23.4), (0.64, 22.6), (0.76, 20.6), (0.86, 16.5), (0.94, 10.5), (0.985, 5.0), (1.0, 0.0)]
rng = random.Random(11)
nrng = np.random.default_rng(11)


# ---- pictures ------------------------------------------------------------------------------------------------------------
def noise(cells_x, cells_y, w, h):
    """Smooth noise that tiles, 0..1."""
    grid = nrng.random((cells_y, cells_x))
    x, y = np.arange(w) / w * cells_x, np.arange(h) / h * cells_y
    xi, yi = x.astype(int), y.astype(int)
    fx, fy = x - xi, y - yi
    fx, fy = fx * fx * (3 - 2 * fx), (fy * fy * (3 - 2 * fy))[:, None]
    row = lambda j: grid[j % cells_y][:, xi % cells_x] * (1 - fx) + grid[j % cells_y][:, (xi + 1) % cells_x] * fx
    return row(yi) * (1 - fy) + row(yi + 1) * fy


def clouds(cx, cy, octaves, w, h):
    total = sum(noise(cx << n, cy << n, w, h) * 0.55 ** n for n in range(octaves))
    return spread(total)


def spread(a):
    lo, hi = np.percentile(a, (1, 99))
    return np.clip((a - lo) / (hi - lo), 0, 1)


def step(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def torn(points, strength):
    """Moves an outline in and out like torn paper. strength(point) = how deep there."""
    out, n, i = [], len(points), 0
    tooth, height, at = 0, 0.0, 0
    drift = [rng.uniform(-1, 1) for _ in range(n // 14 + 3)]
    for i, p in enumerate(points):
        if at >= tooth:
            tooth, height, at = rng.randint(4, 17), rng.uniform(0.15, 1.0) ** 1.6, 0
        a, b = points[max(i - 1, 0)], points[min(i + 1, n - 1)]
        dx, dy = b[0] - a[0], b[1] - a[1]
        long = math.hypot(dx, dy) or 1.0
        saw = height * (1.0 - at / tooth)  # drops at once, comes back slowly: barbs
        j, f = i // 14, (i % 14) / 14
        slow = drift[j] * (1 - f) + drift[j + 1] * f
        move = strength(p) * (saw + 0.35 * slow)
        out.append((p[0] - dy / long * move, p[1] + dx / long * move))
        at += 1
    return out


def even(points, gap):
    """The same outline with points `gap` apart."""
    out, left = [points[0]], gap
    for a, b in zip(points, points[1:]):
        long = math.hypot(b[0] - a[0], b[1] - a[1])
        at = left
        while at <= long:
            out.append((a[0] + (b[0] - a[0]) * at / long, a[1] + (b[1] - a[1]) * at / long))
            at += gap
        left = at - long
    return out


coords = (np.arange(SIZE) + 0.5) / SIZE * 2 * DISC - DISC
GX, GY = np.meshgrid(coords, -coords)  # row 0 of a picture is its top


def distance_inside(outline):
    """Distance from every pixel to the closed outline, above 0 inside."""
    pts = np.array(even(outline + [outline[0]], DISC / SIZE * 0.7))
    px = 2 * DISC / SIZE
    near = np.full((SIZE, SIZE, 2), 9.0)
    ix = np.clip(((pts[:, 0] + DISC) / px).astype(int), 0, SIZE - 1)
    iy = np.clip(((DISC - pts[:, 1]) / px).astype(int), 0, SIZE - 1)
    near[iy, ix] = pts
    best = np.hypot(near[..., 0] - GX, near[..., 1] - GY)
    jump = 128  # farther than REACH does not matter
    while jump >= 1:
        for dy in (-jump, 0, jump):
            for dx in (-jump, 0, jump):
                if dx or dy:
                    other = np.roll(near, (dy, dx), (0, 1))
                    d = np.hypot(other[..., 0] - GX, other[..., 1] - GY)
                    better = d < best
                    best = np.where(better, d, best)
                    near[better] = other[better]
        jump //= 2
    inside = np.zeros((SIZE, SIZE), bool)
    ends = np.roll(pts, -1, 0)
    for j in range(SIZE):  # count how often a line from the left crosses the outline
        y = GY[j, 0]
        cross = (pts[:, 1] > y) != (ends[:, 1] > y)
        a, b = pts[cross], ends[cross]
        xs = np.sort(a[:, 0] + (y - a[:, 1]) / (b[:, 1] - a[:, 1]) * (b[:, 0] - a[:, 0]))
        inside[j] = np.searchsorted(xs, coords) % 2 == 1
    return np.where(inside, best, -best)


def petal_outline(middle, reach, lean, rough_side):
    half = lambda r: np.interp(r, [w[0] for w in WIDTH], [w[1] for w in WIDTH])
    along = [0.02 + 0.98 * (1 - (1 - n / 90) ** 1.8) for n in range(91)]
    def place(r, side):
        a = math.radians(middle + side * half(r) + lean * max(0.0, r - 0.55) ** 1.4)
        return (r * reach * math.cos(a), r * reach * math.sin(a))
    ring = [place(r, 1) for r in along] + [place(r, -1) for r in reversed(along)]
    bites = [(rng.uniform(0.36, 0.62), rng.choice((-1, 1)), rng.uniform(0.012, 0.03)) for _ in range(3)]
    def strength(p):
        r = math.hypot(*p) / reach
        turn = (math.degrees(math.atan2(p[1], p[0])) - middle + 180) % 360 - 180
        deep = 0.004 + 0.065 * float(step(0.62, 0.92, r)) * (1.0 if turn * rough_side > -3 else 0.4)
        for at, which, depth in bites:
            if turn * which > 0:
                deep += depth * max(0.0, 1 - abs(r - at) / 0.045)
        return deep * float(step(0.1, 0.35, r))
    return torn(even(ring, 0.0065), strength)


def curl_outline(middle, reach, wide, bend):
    """One white-hot curl of the half-open flower: a strip with torn ends that hooks round."""
    ring = []
    for side in (1, -1):
        rows = [n / 50 for n in range(51)]
        for v in (rows if side == 1 else reversed(rows)):
            r = 0.1 + v * (reach - 0.1)
            w = wide * (0.8 + 0.45 * math.sin(v * 2.6)) * (1.0 - 0.35 * v)
            a = math.radians(middle + bend * v * v) + side * w / max(r, 0.12) * 0.8
            ring.append((r * math.cos(a), r * math.sin(a)))
    return torn(even(ring, 0.009), lambda p: 0.012 + 0.035 * float(step(0.55, 0.95, math.hypot(*p) / reach)))


def write_png(name, channels):
    data = np.stack([np.clip(c * 255 + 0.5, 0, 255).astype(np.uint8) for c in channels], -1)
    h, w, n = data.shape
    raw = b"".join(b"\x00" + data[j].tobytes() for j in range(h))
    chunk = lambda kind, body: struct.pack(">I", len(body)) + kind + body + struct.pack(">I", zlib.crc32(kind + body))
    with open(os.path.join(OUT, name), "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, {3: 2, 4: 6}[n], 0, 0, 0))
                + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))
    print(name, w, "x", h)


def flower():
    petal, curl = np.full((SIZE, SIZE), -9.0), np.full((SIZE, SIZE), -9.0)
    r, angle = np.hypot(GX, GY), np.degrees(np.arctan2(GY, GX))
    warp = clouds(5, 5, 4, SIZE, SIZE) - 0.5
    soft, fine = clouds(4, 4, 5, SIZE, SIZE), clouds(16, 16, 4, SIZE, SIZE)
    rays = clouds(46, 3, 3, SIZE, SIZE)  # stretched along the petal once it is laid round the circle
    u = ((angle / 360 + warp * 0.03) % 1.0 * SIZE).astype(int) % SIZE
    v = (np.clip(r / DISC, 0, 0.999) * SIZE).astype(int)
    paint = 0.5 * soft + 0.28 * rays[v, u] + 0.22 * fine
    base, fold = paint, np.zeros((SIZE, SIZE))
    for k in range(PETALS):
        middle = 270.0 + k * 360.0 / PETALS  # one petal points straight down, a gap straight up
        rough = rng.choice((-1, 1))
        d = distance_inside(petal_outline(middle + rng.uniform(-1.1, 1.1), rng.uniform(0.94, 1.03), rng.uniform(-16, 16), rough))
        turn = (angle - middle + 180) % 360 - 180
        mine = d > petal
        paint = np.where(mine, base + rng.uniform(-0.09, 0.09) + 0.1 * rough * np.clip(turn / 25, -1, 1), paint)
        # the tip folds over on one side: pale, with a sharp inner edge
        line = r - (rng.uniform(0.7, 0.78) + rough * turn * -0.008 + warp * 0.22)
        fold = np.where(mine, step(0.0, 0.014, line) * (1 - 0.65 * step(0.02, 0.2, line)), fold)
        petal = np.maximum(petal, d)
        c = distance_inside(curl_outline(middle, rng.uniform(0.78, 1.0), rng.choice((0.1, 0.115, 0.13, 0.075)), rng.uniform(4, 26)))
        for _ in range(3):  # burnt holes
            hr, ha, hs = rng.uniform(0.5, 0.85), math.radians(middle + rng.uniform(0, 14)), rng.uniform(0.008, 0.02)
            c = np.minimum(c, np.hypot(GX - hr * math.cos(ha), (GY - hr * math.sin(ha)) * 0.7) - hs + warp * 0.02)
        curl = np.maximum(curl, c)
    code = lambda d: 0.5 + 0.5 * np.clip(d / REACH, -1, 1)
    write_png("flower.png", [code(petal), spread(paint), code(curl), fold])


def paint_tile():
    w, h = 512, 512
    strokes = 0.6 * clouds(3, 40, 3, w, h) + 0.4 * clouds(9, 9, 3, w, h)
    write_png("paint.png", [clouds(4, 4, 5, w, h), spread(strokes), clouds(24, 24, 3, w, h)])


# ---- meshes --------------------------------------------------------------------------------------------------------------
def cut(shape, a, b):
    """The part of a many-sided shape that lies nearer to a than to b."""
    mx, my, nx, ny = (a[0] + b[0]) / 2, (a[1] + b[1]) / 2, b[0] - a[0], b[1] - a[1]
    side = [(p[0] - mx) * nx + (p[1] - my) * ny for p in shape]
    out = []
    for i, p in enumerate(shape):
        q, sp, sq = shape[(i + 1) % len(shape)], side[i], side[(i + 1) % len(shape)]
        if sp <= 0:
            out.append(p)
        if (sp < 0 < sq) or (sq < 0 < sp):
            t = sp / (sp - sq)
            out.append((p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t))
    return out


def shards(parts=4):
    seeds = [(0.0, 0.0)]
    while len(seeds) < SHARDS:  # spread out, smaller near the middle
        tries = []
        for _ in range(12):
            r, a = DISC * rng.random() ** 0.6, rng.uniform(0, math.tau)
            p = (r * math.cos(a), r * math.sin(a))
            tries.append((min(math.dist(p, s) for s in seeds) / (0.4 + r), p))
        seeds.append(max(tries)[1])
    edge = [(DISC * math.cos(n / 84 * math.tau), DISC * math.sin(n / 84 * math.tau)) for n in range(84)]
    verts = []
    for n, seed in enumerate(seeds):
        shape = edge
        for other in sorted(seeds, key=lambda s: math.dist(s, seed))[1:40]:
            shape = cut(shape, seed, other)
        shape = [(round(x, 5), round(y, 5)) for x, y in shape]
        cx, cy = sum(p[0] for p in shape) / len(shape), sum(p[1] for p in shape) / len(shape)
        rand = (n * 0.61803) % 1.0
        def point(p, q, i, j):  # i of `parts` steps from the middle outwards, j of i steps from p to q
            f, g = i / parts, (j / i if i else 0.0)
            x, y = p[0] + (q[0] - p[0]) * g, p[1] + (q[1] - p[1]) * g
            x, y = cx + (x - cx) * f, cy + (y - cy) * f
            return ((x, y, 0.0), (x / DISC / 2 + 0.5, 0.5 - y / DISC / 2), (cx, cy), (1.0 - f, 0.0, rand, 1.0))
        for p, q in zip(shape, shape[1:] + shape[:1]):
            if math.dist(p, q) < 1e-5:
                continue
            for i in range(parts):
                for j in range(i + 1):
                    verts += [point(p, q, i, j), point(p, q, i + 1, j), point(p, q, i + 1, j + 1)]
                    if j < i:
                        verts += [point(p, q, i, j), point(p, q, i + 1, j + 1), point(p, q, i, j + 1)]
    return verts


def dome(rings=8, around=72, bulge=0.1):
    def point(i, j):
        r, a = i / rings, j / around * math.tau
        return ((r * math.cos(a), r * math.sin(a), bulge * (1 - r * r)), (r, j / around), (0.0, 0.0), (1.0, 1.0, 1.0, 1.0))
    verts = []
    for i in range(rings):
        for j in range(around):
            a, b, c, d = point(i, j), point(i + 1, j), point(i + 1, j + 1), point(i, j + 1)
            verts += [a, b, c] + ([a, c, d] if i else [])
    return verts


def specks(count=420):
    verts = []
    for _ in range(count):
        r, a, z = math.sqrt(rng.uniform(0.04, 2.4)), rng.uniform(0, math.tau), rng.uniform(-0.15, 0.55)
        size, rand = 0.007 + 0.019 * rng.random() ** 3, rng.random()
        x, y = r * math.cos(a), r * math.sin(a)
        corners = [((x + (u - 0.5) * size, y + (v - 0.5) * size, z), (u, v), (x, y), (size * 10, rand, 0.0, 1.0))
                   for u, v in ((0, 0), (1, 0), (1, 1), (0, 1))]
        verts += [corners[n] for n in (0, 1, 2, 0, 2, 3)]
    return verts


# the long streak rings: radius, middle (x, y, z), lean about x and y in degrees, start and length in turns, width, small?
STREAKS = [(0.86, (0.0, -0.05, 0.98), -9, 12, 0.05, 0.86, 0.07, 0), (0.74, (0.05, 0.12, 0.86), 12, -7, 0.4, 0.74, 0.05, 0),
           (1.0, (-0.04, 0.0, 1.16), 4, -14, 0.62, 0.5, 0.06, 0), (0.24, (0.05, 0.1, 0.8), 20, 10, 0.1, 0.93, 0.035, 1),
           (0.17, (-0.08, -0.12, 0.74), -25, 14, 0.5, 0.9, 0.03, 1)]


def streaks(steps=90):
    verts = []
    for n, (radius, at, lean_x, lean_y, start, length, wide, small) in enumerate(STREAKS):
        cx, sx, cy, sy = (f(math.radians(v)) for v in (lean_x, lean_y) for f in (math.cos, math.sin))
        def point(i, j):
            a, r = (start + length * j / steps) * math.tau, radius + (i - 0.5) * wide
            x, y, z = r * math.cos(a), r * math.sin(a), 0.0
            y, z = y * cx - z * sx, y * sx + z * cx
            x, z = x * cy + z * sy, -x * sy + z * cy
            return ((x + at[0], y + at[1], z + at[2]), (i, j / steps), (at[0], at[1]), (n / len(STREAKS), small, 0.0, 1.0))
        for j in range(steps):
            a, b, c, d = point(0, j), point(1, j), point(1, j + 1), point(0, j + 1)
            verts += [a, b, c, a, c, d]
    return verts


def write_glb(name, verts):
    blobs = []
    for n, size in ((0, 3), (1, 2), (2, 2), (3, 4)):
        blobs.append(b"".join(struct.pack("<%df" % size, *v[n]) for v in verts))
    views, offset = [], 0
    for blob in blobs:
        views.append({"buffer": 0, "byteOffset": offset, "byteLength": len(blob), "target": 34962})
        offset += len(blob)
    accessors = [{"bufferView": i, "componentType": 5126, "count": len(verts), "type": t}
                 for i, t in enumerate(("VEC3", "VEC2", "VEC2", "VEC4"))]
    accessors[0]["min"] = [min(v[0][n] for v in verts) for n in range(3)]
    accessors[0]["max"] = [max(v[0][n] for v in verts) for n in range(3)]
    doc = {"asset": {"version": "2.0", "generator": "make_rho_aias.py"}, "scene": 0, "scenes": [{"nodes": [0]}],
           "nodes": [{"name": name, "mesh": 0}],
           "meshes": [{"name": name, "primitives": [{"attributes": {"POSITION": 0, "TEXCOORD_0": 1, "TEXCOORD_1": 2, "COLOR_0": 3}}]}],
           "buffers": [{"byteLength": offset}], "bufferViews": views, "accessors": accessors}
    text = json.dumps(doc).encode()
    text += b" " * (-len(text) % 4)
    binary = b"".join(blobs)
    with open(os.path.join(OUT, name + ".glb"), "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(text) + len(binary)))
        f.write(struct.pack("<II", len(text), 0x4E4F534A) + text)
        f.write(struct.pack("<II", len(binary), 0x004E4942) + binary)
    print(name, len(verts) // 3, "triangles")


os.makedirs(OUT, exist_ok=True)
flower()
paint_tile()
write_glb("petals", shards())
write_glb("dome", dome())
write_glb("specks", specks())
write_glb("streaks", streaks())

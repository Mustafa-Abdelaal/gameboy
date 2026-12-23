#!/usr/bin/env python3
"""Make free effect textures and meshes. Standard library only.

    python3 -I fx_make.py OUTDIR [slash star crack smoke bolt meshes]   (no names = all)

Every PNG uses ONE channel layout, so one shader can draw them all:
    R = coverage (the shape)      G = tone (0 deep, 0.5 body, 1 core)
    B = order (0 appears first and dies first, 1 last: drives sweep, growth and erosion)
Import them as data, not colour (no sRGB). --seed N gives another variant of each.
"""
import math, os, random, struct, sys, zlib


def save_png(path, w, h, px):
    """px(x, y) -> (r, g, b) floats 0..1."""
    raw = bytearray()
    for y in range(h):
        raw.append(0)
        for x in range(w):
            raw.extend(int(max(0.0, min(1.0, c)) * 255 + 0.5) for c in px(x, y))
    def chunk(k, d):
        return struct.pack(">I", len(d)) + k + d + struct.pack(">I", zlib.crc32(k + d))
    with open(path, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0))
                + chunk(b"IDAT", zlib.compress(bytes(raw), 9)) + chunk(b"IEND", b""))
    print("wrote", path)


def noise(x, y, seed=0):
    """Smooth value noise, 0..1."""
    xi, yi = math.floor(x), math.floor(y)
    fx, fy = x - xi, y - yi
    def h(a, b):
        n = (a * 374761393 + b * 668265263 + seed * 1442695041) & 0xffffffff
        n = ((n ^ (n >> 13)) * 1274126177) & 0xffffffff
        return (n ^ (n >> 16)) / 0xffffffff
    fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
    a, b = h(xi, yi) + (h(xi + 1, yi) - h(xi, yi)) * fx, h(xi, yi + 1) + (h(xi + 1, yi + 1) - h(xi, yi + 1)) * fx
    return a + (b - a) * fy


def step(edge0, edge1, x):
    t = max(0.0, min(1.0, (x - edge0) / (edge1 - edge0)))
    return t * t * (3 - 2 * t)


def slash(out, seed):
    """Strip for a blade ribbon or arc mesh: x = along the swing (head at the right), y = 0 outer edge, 1 inner."""
    W, H = 512, 128
    def px(x, y):
        u, v = (x + 0.5) / W, (y + 0.5) / H          # v: 0 = outer (blade tip) edge
        thick = math.sin(math.pi * u ** 1.6) ** 0.8   # fat near the head, pointed at both ends
        tear = noise(u * 9, v * 2, seed) * 0.6 + noise(u * 31, v * 14, seed + 1) * 0.4
        inner = thick * (1.0 - 0.55 * tear * (1.0 - u * 0.6))   # torn inner edge, cleaner at the head
        streak = noise(u * 3, v * 26, seed + 2)
        inside = step(0.0, 0.025, v - 0.02) * step(0.0, 0.035, inner - v)
        if v > inner * 0.55 and streak < 0.34:
            inside = 0.0                             # speed-line gaps in the inner half
        depth = v / max(inner, 1e-3)
        tone = 1.0 if depth < 0.18 else (0.5 if depth < 0.62 else 0.0)
        return inside, tone, u
    save_png(os.path.join(out, "slash_strip.png"), W, H, px)


def star(out, seed):
    """Torn impact star: uneven spikes, one twice as long."""
    S, rng = 512, random.Random(seed)
    n = 9
    spikes = [((i + rng.uniform(-0.3, 0.3)) * math.tau / n, rng.uniform(0.45, 0.68), rng.uniform(0.16, 0.30)) for i in range(n)]
    big = rng.randrange(n)
    spikes[big] = (spikes[big][0], 0.97, spikes[big][2] * 0.8)
    spikes[(big + n // 2) % n] = (spikes[(big + n // 2) % n][0], 0.82, 0.14)
    def px(x, y):
        dx, dy = (x + 0.5) / S * 2 - 1, (y + 0.5) / S * 2 - 1
        r, a = math.hypot(dx, dy), math.atan2(dy, dx)
        edge = 0.2
        for ang, length, half in spikes:
            d = abs((a - ang + math.pi) % math.tau - math.pi)
            if d < half:
                edge = max(edge, 0.2 + (length - 0.2) * (1 - d / half) ** 1.9)
        edge *= 0.9 + 0.2 * noise(a * 14, r * 9, seed)
        cover = step(0.0, 0.012, edge - r)
        depth = r / max(edge, 1e-3)
        tone = 1.0 if (depth < 0.42 or r < 0.16) else (0.5 if depth < 0.8 else 0.0)
        return cover, tone, min(1.0, r)
    save_png(os.path.join(out, "impact_star.png"), S, S, px)


def _segments_field(size, segs, glow):
    """segs: (x0, y0, x1, y1, w0, w1, d0, d1). Returns coverage, glow and order buffers."""
    cov, halo, order = [0.0] * (size * size), [0.0] * (size * size), [1.0] * (size * size)
    for x0, y0, x1, y1, w0, w1, d0, d1 in segs:
        pad = max(w0, w1) + glow
        vx, vy = x1 - x0, y1 - y0
        L2 = vx * vx + vy * vy or 1.0
        for y in range(max(0, int(min(y0, y1) - pad)), min(size, int(max(y0, y1) + pad) + 1)):
            for x in range(max(0, int(min(x0, x1) - pad)), min(size, int(max(x0, x1) + pad) + 1)):
                t = max(0.0, min(1.0, ((x - x0) * vx + (y - y0) * vy) / L2))
                d = math.hypot(x - x0 - vx * t, y - y0 - vy * t)
                w = w0 + (w1 - w0) * t
                c, g = step(-0.8, 0.8, w - d), max(0.0, 1 - max(0.0, d - w) / glow) ** 2
                i = y * size + x
                if g > 0 and (g >= halo[i] or c > cov[i]):
                    order[i] = min(order[i], d0 + (d1 - d0) * t)
                cov[i], halo[i] = max(cov[i], c), max(halo[i], g)
    return cov, halo, order


def crack(out, seed):
    """Ground crack. B is the SPREAD MAP: distance travelled along the crack from the middle."""
    S, rng = 512, random.Random(seed)
    segs, reach = [], S * 0.47
    def walk(x, y, ang, width, dist, left):
        while left > 0 and width > 0.6:
            ln = rng.uniform(16, 34)
            a = ang + rng.uniform(-0.75, 0.75)      # hard corners, so it reads as broken stone
            nx, ny = x + math.cos(a) * ln, y + math.sin(a) * ln
            if math.hypot(nx - S / 2, ny - S / 2) > reach:
                return
            w1 = width * rng.uniform(0.68, 0.86)
            segs.append((x, y, nx, ny, width, w1, dist / reach, (dist + ln) / reach))
            x, y, width, dist, left = nx, ny, w1, dist + ln, left - 1
            if rng.random() < 0.4:
                walk(x, y, a + rng.choice((-1, 1)) * rng.uniform(0.7, 1.3), width * 0.6, dist, left - 2)
    mains = 7
    for i in range(mains):
        walk(S / 2, S / 2, (i + rng.uniform(-0.25, 0.25)) * math.tau / mains, rng.uniform(7, 11), 0.0, 14)
    ring = [(S / 2 + math.cos(i * math.tau / 9) * rng.uniform(30, 56), S / 2 + math.sin(i * math.tau / 9) * rng.uniform(30, 56)) for i in range(9)]
    for i in range(9):                                # broken ring round the crater
        if rng.random() < 0.75:
            segs.append((*ring[i], *ring[(i + 1) % 9], 4.0, 2.5, 0.1, 0.14))
    cov, halo, order = _segments_field(S, segs, 14.0)
    def px(x, y):
        i = y * S + x
        return cov[i], max(cov[i], halo[i] * 0.6), min(1.0, order[i])
    save_png(os.path.join(out, "crack_spread.png"), S, S, px)


def smoke(out, seed):
    """4x4 flipbook of a two-tone toon puff: grows fast, then holes open from inside."""
    CELL, rng = 256, random.Random(seed)
    lobes = [(i * math.tau / 9 + rng.uniform(-0.2, 0.2), rng.uniform(0.85, 1.15), rng.uniform(0.6, 1.0)) for i in range(9)]
    lobes += [(rng.uniform(0, math.tau), rng.uniform(0.0, 0.4), rng.uniform(0.9, 1.25)) for _ in range(3)]
    frames = []
    for f in range(16):
        t = f / 15.0
        grow = 1 - (1 - min(1.0, t * 1.3)) ** 3
        circles = [(math.cos(a) * d * 0.55 * grow, math.sin(a) * d * 0.46 * grow - 0.10 * t, s * (0.13 + 0.17 * grow) * (1 - 0.35 * t)) for a, d, s in lobes]
        holes = max(0.0, (t - 0.35) / 0.65)
        buf = []
        for y in range(CELL):
            for x in range(CELL):
                px_, py_ = (x + 0.5) / CELL * 2 - 1, (y + 0.5) / CELL * 2 - 1
                wob = (noise(px_ * 7, py_ * 7, seed) - 0.5) * 0.07
                def inside(ax, ay):
                    return max(r - math.hypot(ax - cx, ay - cy) for cx, cy, r in circles) + wob
                d = inside(px_, py_)
                cover = step(-0.008, 0.008, d)
                n = noise(px_ * 4.5, py_ * 4.5 + t * 1.5, seed + 5)
                if holes > 0:
                    cover *= step(holes - 0.03, holes + 0.03, n * 0.85 + 0.12)
                lit = inside(px_ + 0.09, py_ + 0.13) > 0          # shadow where a step away from the light leaves the puff
                core = inside(px_ + 0.24, py_ + 0.32) > 0
                tone = 1.0 if core else (0.5 if lit else 0.0)
                buf.append((cover, tone, n))
        frames.append(buf)
    def px(x, y):
        return frames[(y // CELL) * 4 + x // CELL][(y % CELL) * CELL + x % CELL]
    save_png(os.path.join(out, "toon_smoke_4x4.png"), CELL * 4, CELL * 4, px)


def bolt(out, seed):
    """Four lightning bolts side by side (swap one every 2 frames at 60 fps). y = 0 is the sky end."""
    W, S, rng = 1024, 512, random.Random(seed)
    def jag(a, b, off, depth):
        if depth == 0:
            return [a, b]
        m = ((a[0] + b[0]) / 2 + rng.uniform(-off, off), (a[1] + b[1]) / 2 + rng.uniform(-off, off) * 0.3)
        return jag(a, m, off * 0.55, depth - 1)[:-1] + jag(m, b, off * 0.55, depth - 1)
    panels = []
    for _ in range(4):
        trunk = jag((128, 8), (128 + rng.uniform(-20, 20), S - 8), 62, 6)
        lines = [(trunk, 6.0, 2.5, 0.0, 1.0)]
        for _ in range(4):
            i = rng.randrange(6, len(trunk) - 14)
            s = trunk[i]
            end = (min(248, max(8, s[0] + rng.choice((-1, 1)) * rng.uniform(40, 100))), min(S - 8, s[1] + rng.uniform(50, 130)))
            lines.append((jag(s, end, 22, 4), 3.0, 0.5, i / len(trunk), min(1.0, i / len(trunk) + 0.3)))
        segs = []
        for pts, w0, w1, d0, d1 in lines:
            m = len(pts) - 1
            segs += [(*pts[k], *pts[k + 1], w0 + (w1 - w0) * k / m, w0 + (w1 - w0) * (k + 1) / m,
                      d0 + (d1 - d0) * k / m, d0 + (d1 - d0) * (k + 1) / m) for k in range(m)]
        cov, halo, order = [0.0] * (256 * S), [0.0] * (256 * S), [1.0] * (256 * S)
        c2, h2, o2 = _segments_field(S, segs, 9.0)
        for y in range(S):
            cov[y * 256:(y + 1) * 256], halo[y * 256:(y + 1) * 256], order[y * 256:(y + 1) * 256] = c2[y * S:y * S + 256], h2[y * S:y * S + 256], o2[y * S:y * S + 256]
        panels.append((cov, halo, order))
    def px(x, y):
        cov, halo, order = panels[x // 256]
        i = y * 256 + x % 256
        cover = max(cov[i], 1.0 if halo[i] > 0.3 else 0.0)
        tone = 1.0 if cov[i] > 0.5 else 0.5
        return cover, tone, order[i]
    save_png(os.path.join(out, "bolt_4x1.png"), W, S, px)


def meshes(out, seed):
    """OBJ files with the same UV meaning as the strips: u along, v across (0 = outer or top)."""
    def write(name, rows):                   # rows: list of (inner_point, outer_point, u)
        with open(os.path.join(out, name), "w") as f:
            for a, b, u in rows:
                f.write("v %.4f %.4f %.4f\nv %.4f %.4f %.4f\n" % (*b, *a))
                f.write("vt %.4f 1\nvt %.4f 0\n" % (u, u))   # OBJ v points up; Godot flips it
            for i in range(len(rows) - 1):
                p = 2 * i + 1
                f.write("f {0}/{0} {1}/{1} {3}/{3}\nf {0}/{0} {3}/{3} {2}/{2}\n".format(p, p + 1, p + 2, p + 3))
        print("wrote", os.path.join(out, name))
    def arc(deg, r0, r1, n, y0=0.0, y1=0.0):
        rows = []
        for i in range(n + 1):
            a = math.radians(-deg / 2 + deg * i / n)
            c, s = math.sin(a), math.cos(a)
            rows.append(((c * r0, y0, s * r0), (c * r1, y1, s * r1), i / n))
        return rows
    write("arc150.obj", arc(150, 0.55, 1.0, 48))              # flat in XZ, unit outer radius
    write("ring.obj", arc(360, 0.6, 1.0, 72))                 # shockwave on the floor
    write("cone.obj", arc(360, 0.35, 1.0, 48, 0.0, 0.6))      # dust or blast skirt
    write("tube.obj", arc(360, 1.0, 1.0, 48, 0.0, 1.0))       # light pillar
    rng = random.Random(seed)
    t = (1 + 5 ** 0.5) / 2                                    # rocks: a squashed, jittered icosahedron
    ico = [(-1, t, 0), (1, t, 0), (-1, -t, 0), (1, -t, 0), (0, -1, t), (0, 1, t),
           (0, -1, -t), (0, 1, -t), (t, 0, -1), (t, 0, 1), (-t, 0, -1), (-t, 0, 1)]
    tris = ("0 11 5,0 5 1,0 1 7,0 7 10,0 10 11,1 5 9,5 11 4,11 10 2,10 7 6,7 1 8,"
            "3 9 4,3 4 2,3 2 6,3 6 8,3 8 9,4 9 5,2 4 11,6 2 10,8 6 7,9 8 1")
    for n in range(3):
        squash = (rng.uniform(0.8, 1.3), rng.uniform(0.5, 0.9), rng.uniform(0.7, 1.2))
        with open(os.path.join(out, "rock_%d.obj" % n), "w") as f:
            f.write("s off\n")                                # flat faces
            for v in ico:
                k = rng.uniform(0.55, 1.15) / math.hypot(*v) * 0.5      # about 1 m across
                f.write("v %.4f %.4f %.4f\n" % tuple(v[i] * k * squash[i] for i in range(3)))
            for tri in tris.split(","):
                f.write("f %d %d %d\n" % tuple(int(i) + 1 for i in tri.split()))
        print("wrote", os.path.join(out, "rock_%d.obj" % n))


if __name__ == "__main__":
    args = sys.argv[1:]
    seed = 7
    if "--seed" in args:
        i = args.index("--seed")
        seed = int(args[i + 1])
        del args[i:i + 2]
    if not args:
        sys.exit(__doc__)
    os.makedirs(args[0], exist_ok=True)
    for name in args[1:] or ["slash", "star", "crack", "smoke", "bolt", "meshes"]:
        {"slash": slash, "star": star, "crack": crack, "smoke": smoke, "bolt": bolt, "meshes": meshes}[name](args[0], seed)

#!/usr/bin/env python3
"""Draws the pictures the ready-made effects are built from (assets/effects/library/). Standard library only.

    python3 -I tools/fx/make_textures.py OUTDIR [name ...]     (no names = all)

Every PNG is data, not a colour picture (import without sRGB). One channel layout for all:
    R = shape   where the picture is (0.5 is the outline)
    G = tone    0 dark edge, 0.5 body, 1 hot core; the shader paints the palette's colours on these
    B = order   0 appears first and dies first, 1 last (drives growing and breaking apart)
Every shape keeps an empty margin, so no quad edge can show. Same input, same bytes out.
"""
import math, os, random, struct, sys, zlib
from multiprocessing import Pool


def save_png(path, w, h, rows):
    raw = bytearray()
    for row in rows:
        raw.append(0)
        for px in row:
            for c in px:
                raw.append(int(max(0.0, min(1.0, c)) * 255 + 0.5))

    def chunk(k, d):
        return struct.pack(">I", len(d)) + k + d + struct.pack(">I", zlib.crc32(k + d))
    with open(path, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0))
                + chunk(b"IDAT", zlib.compress(bytes(raw), 9)) + chunk(b"IEND", b""))


def noise(x, y, seed=0, wrap=0):
    """Smooth value noise, 0..1. `wrap` = repeats after that many cells."""
    xi, yi = math.floor(x), math.floor(y)
    fx, fy = x - xi, y - yi

    def h(a, b):
        if wrap:
            a, b = a % wrap, b % wrap
        n = (a * 374761393 + b * 668265263 + seed * 1442695041) & 0xffffffff
        n = ((n ^ (n >> 13)) * 1274126177) & 0xffffffff
        return (n ^ (n >> 16)) / 0xffffffff
    fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
    a = h(xi, yi) + (h(xi + 1, yi) - h(xi, yi)) * fx
    b = h(xi, yi + 1) + (h(xi + 1, yi + 1) - h(xi, yi + 1)) * fx
    return a + (b - a) * fy


def ramp(d, soft):
    """0..1 across a border: `d` is the distance inside it."""
    return max(0.0, min(1.0, d / (2 * soft) + 0.5))


def tone(d_body, d_core, soft):
    return 0.5 * ramp(d_body, soft) + 0.5 * ramp(d_core, soft)


def poly_dist(x, y, pts):
    """Distance to a polygon's outline, positive inside."""
    best, inside = 1e9, False
    x0, y0 = pts[-1]
    for x1, y1 in pts:
        vx, vy = x1 - x0, y1 - y0
        wx, wy = x - x0, y - y0
        t = max(0.0, min(1.0, (wx * vx + wy * vy) / (vx * vx + vy * vy or 1e-9)))
        dx, dy = wx - vx * t, wy - vy * t
        d = dx * dx + dy * dy
        if d < best:
            best = d
        if (y0 > y) != (y1 > y) and x < (x1 - x0) * (y - y0) / (y1 - y0) + x0:
            inside = not inside
        x0, y0 = x1, y1
    return math.sqrt(best) * (1 if inside else -1)


def draw(size_w, size_h, fn):
    """fn(x, y) with x, y in -1..1 (y up)."""
    return [[fn((i + 0.5) / size_w * 2 - 1, 1 - (j + 0.5) / size_h * 2) for i in range(size_w)] for j in range(size_h)]


def spiky(spikes, valley, hollow, cuts=5):
    """Outline of a star. spikes: (angle, length); valley: radius between two; hollow: 0 straight sides, 1 needles."""
    pts, n = [], len(spikes)
    for i, (ang, length) in enumerate(spikes):
        nxt = spikes[(i + 1) % n]
        a1 = nxt[0] + (math.tau if i == n - 1 else 0.0)
        mid, low = (ang + a1) / 2, valley * (0.8 + 0.4 * ((i * 7) % 5) / 4)
        tip, dip = (math.cos(ang) * length, math.sin(ang) * length), (math.cos(mid) * low, math.sin(mid) * low)
        tip2 = (math.cos(a1) * nxt[1], math.sin(a1) * nxt[1])
        for a, b, along in ((tip, dip, ang), (dip, tip2, a1)):
            axis = (math.cos(along) * low, math.sin(along) * low)                    # pulls the side in
            bend = tuple((a[c] + b[c]) / 2 * (1 - hollow) + axis[c] * hollow for c in (0, 1))
            for k in range(cuts):
                t = k / cuts
                pts.append(tuple((1 - t) ** 2 * a[c] + 2 * t * (1 - t) * bend[c] + t * t * b[c] for c in (0, 1)))
    return pts


def star_px(seed, n, low, high, valley, core_len, core_valley, rim, hollow, tear):
    rng = random.Random(seed)
    spikes = [((i + (rng.uniform(-0.27, 0.27) if i else 0.0)) * math.tau / n, rng.uniform(low, high)) for i in range(n)]
    for i in range(1, n, 2):
        spikes[i] = (spikes[i][0], spikes[i][1] * 0.72)                 # long, short, long: reads as uneven
    spikes[0] = (0.0, 0.95)                                            # the long one points right
    spikes[n // 2] = (spikes[n // 2][0], 0.80)
    outer = spiky(spikes, valley, hollow)
    inner = spiky([(a, l * core_len) for a, l in spikes], core_valley, hollow)

    def px(x, y):
        r = math.hypot(x, y)
        if r > 0.98:
            return 0, 0, 1
        d = poly_dist(x, y, outer) + (noise(x * 9 + 20, y * 9 + 20, seed) - 0.5) * tear
        c = poly_dist(x, y, inner)
        return ramp(d, 0.012), tone(d - rim * (0.7 + 0.6 * noise(x * 5 + 9, y * 5 + 9, seed + 1)), c, 0.01), min(1.0, r)
    return px


def impact_star(out):
    save_png(out, 512, 512, draw(512, 512, star_px(11, 9, 0.44, 0.66, 0.25, 0.56, 0.130, 0.034, 0.55, 0.0)))


def burst_dark(out):
    save_png(out, 512, 512, draw(512, 512, star_px(23, 13, 0.62, 0.86, 0.42, 0.55, 0.26, 0.05, 0.40, 0.05)))


def glint_star(out):
    def outline(length, short, valley):
        return spiky([(k * math.pi / 4, (length if k % 4 == 2 else length * 0.72) if k % 2 == 0 else short) for k in range(8)], valley, 0.72, 8)
    big, core = outline(0.96, 0.30, 0.125), outline(0.70, 0.17, 0.065)

    def px(x, y):
        d, c = poly_dist(x, y, big), poly_dist(x, y, core)
        return ramp(d, 0.010), tone(d - 0.012, c, 0.007), min(1.0, math.hypot(x, y))
    save_png(out, 512, 512, draw(512, 512, px))


def shock_ring(out):
    def px(x, y):
        r, a = math.hypot(x, y), math.atan2(y, x) / math.tau + 0.5
        if r > 0.98 or r < 0.45:
            return 0, 0, 0
        thick = 0.5 + 0.5 * math.cos((a - 0.62) * math.tau)     # fat on one side, a hair on the other
        wide = 0.012 + 0.25 * thick ** 1.6 * (0.45 + 0.75 * noise(a * 7, 3.5, 5, 7))
        edge = 0.95 - 0.07 * noise(a * 5, 0.5, 8, 5)
        tear = 0.07 * thick * noise(a * 40, r * 5, 9, 40)
        d_out, d_in = edge - r, r - (edge - wide) - tear
        d = min(d_out, d_in)
        order = 0.65 * thick + 0.35 * max(0.0, min(1.0, d_in / 0.2))    # the hair side breaks first
        return ramp(d, 0.008), tone(min(d_out - 0.010, d_in - wide * 0.30), min(d_out - 0.016, wide * 0.42 - d_out), 0.008), order
    save_png(out, 512, 512, draw(512, 512, px))


def burst_lines(out):
    rng, lines = random.Random(4), []
    n = 13
    for i in range(n):
        r0 = rng.uniform(0.22, 0.42)
        ang = (i + rng.uniform(-0.38, 0.38)) * math.tau / n
        aim = abs(math.cos(ang)) ** 1.6                       # long along the blow (left-right), short across it
        lines.append((ang, r0, min(0.97, r0 + 0.12 + 0.62 * aim * rng.uniform(0.75, 1.0)), 0.009 + 0.017 * aim, rng.uniform(0, 0.2)))

    def px(x, y):
        best = (0.0, 0.0, 1.0)
        for ang, r0, r1, w, late in lines:
            c, s = math.cos(ang), math.sin(ang)
            along, side = x * c + y * s, abs(-x * s + y * c)
            if along < r0 - 0.02 or along > r1 + 0.02:
                continue
            t = (along - r0) / (r1 - r0)
            half = w * max(0.0, min(1.0, t / 0.62, (1 - t) / 0.38)) ** 0.8          # fattest toward the head
            d = half - side
            cover = ramp(d, 0.004) if half > 0.0015 else 0.0
            if cover > best[0]:
                best = (cover, tone(d - 0.002, d - half * 0.3, 0.003), min(1.0, max(0.0, late + (1 - late) * t)))
        return best
    save_png(out, 512, 512, draw(512, 512, px))


def comet(out):
    """A flame drop flying up: the head is at the top, the licks trail below."""
    def px(x, y):
        v = (1 - y) / 2                                       # 0 head .. 1 tail
        def half(v, r, end, seed, lick):
            top = 0.27 - r
            if v < top or v > end:
                return -1.0
            if v < 0.27:
                return math.sqrt(max(0.0, r * r - (0.27 - v) ** 2)) * 2 * 0.98
            t = (v - 0.27) / (end - 0.27)
            return r * 1.96 * (1 - t) ** 0.85 * (1 - lick * t * noise(v * 9 + (7 if x > 0 else 0), 0.5, seed))
        sway = 0.10 * math.sin(v * 7.5) * max(0.0, v - 0.3)
        X = abs(x - sway)
        a, b, c = half(v, 0.235, 0.97, 3, 0.75), half(v, 0.185, 0.80, 4, 0.6), half(v, 0.105, 0.52, 5, 0.2)
        gap = noise(x * 4 + 11, v * 5, 8)                     # slits between the licks in the last half
        if v > 0.5 and abs(gap - 0.5) < 0.09 * (v - 0.5) * 2:
            a = -1.0
        return ramp(a - X, 0.012), tone(b - X, c - X, 0.012), 1 - v
    save_png(out, 256, 512, draw(256, 512, px))


def ribbon(out):
    """The trail behind a flying thing: the head is at the top (v 0). Three strands and some flakes, all to a point."""
    #          side at v 0, drift outward, half width, starts, ends
    strands = [(0.00, 0.10, 0.46, 0.00, 1.00), (-0.28, -0.38, 0.28, 0.02, 0.80), (0.28, 0.46, 0.22, 0.05, 0.62)]
    flakes = [(-0.72, 0.86, 0.09, 0.030), (0.62, 0.72, 0.10, 0.028), (0.34, 0.90, 0.07, 0.022), (-0.10, 0.70, 0.07, 0.016)]

    def px(x, y):
        v = (1 - y) / 2
        d, body, core = -1.0, -1.0, -1.0
        for i, (at, drift, wide, start, end) in enumerate(strands):
            if not start <= v <= end:
                continue
            t = (v - start) / (end - start)
            half = wide * min(1.0, t / 0.10 + 0.25) * (1 - t) ** 0.9 * (1 - 0.35 * noise(v * 14 + i * 9, 0.5, 2))
            X = abs(x - at - drift * t ** 1.3 - 0.09 * math.sin(v * 8 + i * 2) * t)
            d, body = max(d, half - X), max(body, half * 0.62 - X)
            if i == 0:
                core = half * 0.34 * max(0.0, 1 - v * 1.5) - X
        for cx, cv, wide, tall in flakes:
            q = 1 - abs(x - cx) / wide - abs(v - cv) / tall
            d, body = max(d, q * wide), max(body, q * wide - 0.03)
        return ramp(d, 0.02), tone(body, core, 0.02), 1 - v
    save_png(out, 128, 512, draw(128, 512, px))


def streak(out):
    """One spark: a sliver, head at the top."""
    def px(x, y):
        v = (1 - y) / 2
        half = 0.62 * max(0.0, min((v - 0.02) / 0.16, (0.98 - v) / 0.80)) ** 0.8
        d = half - abs(x)
        return ramp(d, 0.04) if half > 0 else 0, tone(d - 0.10, half * 0.55 - abs(x) - (0.25 if v > 0.62 else 0.0), 0.04), 1 - v
    save_png(out, 64, 256, draw(64, 256, px))


def pinwheel(out):
    """A folded-paper spark: four blades, each with a lit face and a fold in shadow."""
    lit = [(0.0, 0.0), (0.40, 0.34), (0.05, 0.94)]
    fold = [(0.0, 0.0), (0.05, 0.94), (-0.17, 0.36)]
    heart = [(0.0, 0.34), (0.12, 0.12), (0.34, 0.0), (0.12, -0.12), (0.0, -0.34), (-0.12, -0.12), (-0.34, 0.0), (-0.12, 0.12)]

    def px(x, y):
        best = (-9.0, -9.0, -9.0)
        for k in range(4):
            a = k * math.pi / 2
            X, Y = x * math.cos(a) + y * math.sin(a), -x * math.sin(a) + y * math.cos(a)
            dl, df = poly_dist(X, Y, lit), poly_dist(X, Y, fold)
            glow = min(dl - 0.02, 0.07 - (dl + 0.0)) if X > 0.05 else -9.0     # a hot line along the lit face
            best = (max(best[0], dl, df), max(best[1], dl), max(best[2], min(glow, 0.7 - math.hypot(X, Y))))
        h = poly_dist(x, y, heart)
        return ramp(max(best[0], h), 0.012), tone(max(best[1], h) - 0.004, max(h, best[2]), 0.010), min(1.0, math.hypot(x, y))
    save_png(out, 256, 256, draw(256, 256, px))


def mote(out):
    """A paper or ember flake: a slim leaning diamond, one half lit."""
    shape = [(0.10, 0.88), (0.46, 0.08), (-0.08, -0.88), (-0.46, -0.10)]

    def px(x, y):
        d = poly_dist(x, y, shape)
        side = (x - 0.01) * 0.98 - y * 0.10
        return ramp(d, 0.03), tone(max(side + 0.12, d - 0.16), min(d - 0.10, side), 0.03), noise(x * 2 + 5, y * 2 + 5, 3)
    save_png(out, 128, 128, draw(128, 128, px))


def soft_glow(out):
    def px(x, y):
        g = max(0.0, 1 - math.hypot(x, y) / 0.94)
        return g * g * (3 - 2 * g), 0.5, 1 - g
    save_png(out, 128, 128, draw(128, 128, px))


def chunky_noise(out):
    """Repeats on every side. Big lumps with small teeth: this is what holes are cut from."""
    rows = [[noise(i / 256 * 6, j / 256 * 6, 1, 6) * 0.62 + noise(i / 256 * 13, j / 256 * 13, 2, 13) * 0.28
             + noise(i / 256 * 31, j / 256 * 31, 3, 31) * 0.10 for i in range(256)] for j in range(256)]
    flat = sorted(v for r in rows for v in r)                 # spread evenly over 0..1, so holes open at a steady pace
    import bisect
    save_png(out, 256, 256, [[(bisect.bisect_left(flat, v) / len(flat),) * 3 for v in r] for r in rows])


def _puff_frame(f):
    """The top is the way it travels: a fat head, a thin foot. Two flat tones, no shading inside them."""
    cell, t, rng = 256, f / 15.0, random.Random(100 + f)
    #         x, y, radius
    lobes = [(0.06, 0.34, 0.44), (-0.38, 0.08, 0.36), (0.46, 0.02, 0.27), (0.04, -0.20, 0.42), (-0.12, -0.52, 0.28), (0.06, -0.80, 0.14)]
    grow = min(1.0, 0.93 + 0.30 * t)
    shaken = [((x + rng.uniform(-0.035, 0.035)) * grow, (y + rng.uniform(-0.035, 0.035)) * grow, r * grow * rng.uniform(0.94, 1.05)) for x, y, r in lobes]
    hole = max(0.0, (t - 0.12) / 0.88)

    def px(x, y):
        d = max(r - math.hypot(x - cx, y - cy) for cx, cy, r in shaken)
        lit = max(r * 0.94 - math.hypot(x - cx, y - cy - r * 0.30) for cx, cy, r in shaken[:3])
        n = noise(x * 2.3 + 7, y * 2.3 + 7, 14) * 0.75 + noise(x * 6 + 7, y * 6 + 7 - t * 3, 15) * 0.25
        eaten = 0.72 * n + 0.28 * (y + 1) / 2                     # the foot and the inside go first
        cut = (eaten - (0.14 + 0.66 * hole)) * 0.5 if hole > 0 else 1.0
        return ramp(min(d, cut), 0.010), 0.5 + 0.5 * ramp(lit, 0.010), eaten
    return draw(cell, cell, px)


def puff(out):
    """4x4 little pictures of one toon dust puff: it swells, then holes open from the foot up."""
    frames = [_puff_frame(f) for f in range(16)]
    save_png(out, 1024, 1024, [sum((frames[(j // 256) * 4 + c][j % 256] for c in range(4)), []) for j in range(1024)])


ALL = {"impact_star": impact_star, "burst_dark": burst_dark, "glint_star": glint_star, "shock_ring": shock_ring,
       "burst_lines": burst_lines, "comet": comet, "ribbon": ribbon, "streak": streak, "pinwheel": pinwheel,
       "mote": mote, "soft_glow": soft_glow, "chunky_noise": chunky_noise, "puff_4x4": puff}


def _run(job):
    name, folder = job
    ALL[name](os.path.join(folder, name + ".png"))
    return name


if __name__ == "__main__":
    if len(sys.argv) < 2 or any(n not in ALL for n in sys.argv[2:]):
        sys.exit(__doc__)
    os.makedirs(sys.argv[1], exist_ok=True)
    with Pool(4) as pool:
        for done in pool.imap_unordered(_run, [(n, sys.argv[1]) for n in sys.argv[2:] or ALL]):
            print("wrote", done)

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
from concurrent.futures import ProcessPoolExecutor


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


def _arc(x, y, span=68.0):
    """Where (x, y) is on the cut: how far along (0 tail .. 1 head) and how deep inside its outer line. The arc is a
    circle seen a little from the side; it runs from left to right and bulges up."""
    up = (y - 0.15) / 0.8 + 0.99
    return (math.degrees(math.atan2(x, up)) / span + 1) / 2, 0.99 - math.hypot(x, up)


def _swell(t, a, b):
    """0 at both ends, 1 where it is fattest (at a / (a + b))."""
    if not 0 < t < 1:
        return 0.0
    m = a / (a + b)
    return t ** a * (1 - t) ** b / (m ** a * (1 - m) ** b)


def slash_crescent(out):
    """The body of a cut: a razor edge outside, flat colour behind it, brushed to threads on the inside and at the tail."""
    def px(x, y):
        t, d = _arc(x, y)
        full = 0.34 * _swell(t, 0.95, 0.5)
        if full <= 0 or d < -0.03 or d > 0.4:
            return 0, 0, max(0.0, min(1.0, t))
        thread = 0.65 * noise(t * 2.2 + 3, d * 30 + 2, 3) + 0.35 * noise(t * 5, d * 70, 4)   # long thin lines along the cut
        wide = full * (1.0 - (0.30 + 0.45 * (1 - t)) * thread)
        cover = min(d, wide - d)
        if d > 0.25 * full:                                       # slits open toward the tail and the inside
            cover = min(cover, (thread - 0.30 - 0.32 * (1 - t) * (d / full)) * 0.12)
        rim = 0.045 * _swell(t, 1.1, 0.45)
        body = full * (0.42 + 0.30 * (thread - 0.5)) - d
        return ramp(cover, 0.005), tone(body, rim - d, 0.005), min(1.0, max(0.0, 0.42 * t + 0.45 * (2.4 * thread - 0.7) + 0.13 * (1 - d / full)))
    save_png(out, 768, 768, draw(768, 768, px))


def slash_edge(out):
    """The razor line alone, longer than the body and needle-thin at both ends."""
    def px(x, y):
        t, d = _arc(x, y, 76.0)
        half = 0.019 * _swell(t, 1.3, 0.6)
        side = half - abs(d - 0.008)
        return ramp(side, 0.004) if half > 0.001 else 0, tone(side - 0.002, side - 0.004, 0.003), max(0.0, min(1.0, t))
    save_png(out, 768, 768, draw(768, 768, px))


def slash_brush(out):
    """The dark stroke under a cut: a dry brush pulled along it, wider than the cut on both sides."""
    def px(x, y):
        t, d = _arc(x, y, 72.0)
        d += 0.035 * _swell(t, 0.8, 0.8)
        full = 0.38 * _swell(t, 0.8, 0.7)
        if full <= 0 or d < -0.03 or d > 0.6:
            return 0, 0, max(0.0, min(1.0, t))
        hair = 0.7 * noise(t * 1.8 + 9, d * 34, 12) + 0.3 * noise(t * 4, d * 80, 13)
        cover = min(d, full * (1 - 0.35 * hair) - d, 1.0 if d < full * 0.35 else (hair - 0.36 - 0.22 * abs(t - 0.6)) * 0.14)
        return ramp(cover, 0.006), 0.5, min(1.0, max(0.0, 0.30 * t + 0.70 * (2.4 * hair - 0.7)))
    save_png(out, 768, 768, draw(768, 768, px))


def slash_flecks(out):
    """Slivers thrown off the outer line of a cut, each pointing the way the blade went."""
    rng, bits = random.Random(8), []
    for i in range(15):
        t = 0.30 + 0.66 * (i + rng.random()) / 15
        a = math.radians((2 * t - 1) * 70)
        r = 0.99 + rng.uniform(-0.05, 0.10) * t
        lean = -a * 0.85 + rng.uniform(0.05, 0.30)
        bits.append((r * math.sin(a), 0.15 + (r * math.cos(a) - 0.99) * 0.8, lean, rng.uniform(0.03, 0.10), rng.uniform(0.005, 0.012), t))

    def px(x, y):
        best = (0.0, 0.0, 1.0)
        for cx, cy, lean, long, wide, t in bits:
            c, s = math.cos(lean), math.sin(lean)
            along, side = ((x - cx) * c + (y - cy) * s) / long, abs(-(x - cx) * s + (y - cy) * c)
            if abs(along) < 1:
                d = wide * (1 - abs(along)) ** 0.8 - side
                if ramp(d, 0.003) > best[0]:
                    best = (ramp(d, 0.003), tone(d - 0.001, d - wide * 0.35, 0.002), t)
        return best
    save_png(out, 512, 512, draw(512, 512, px))


def blunt_star(out):
    """A fist or a hammer: a fat, lopsided star of few short wedges round a solid middle. No needles, no ring of rays."""
    long = [0.95, 0.50, 0.66, 0.46, 0.74, 0.52, 0.60]
    turn = [0.0, 0.92, 1.72, 2.70, 3.48, 4.44, 5.36]
    outer = spiky(list(zip(turn, long)), 0.37, 0.18)
    body = spiky([(a, l * 0.80) for a, l in zip(turn, long)], 0.30, 0.18)
    core = spiky([(a, l * 0.38) for a, l in zip(turn, long)], 0.145, 0.18)

    def px(x, y):
        return ramp(poly_dist(x, y, outer), 0.008), tone(poly_dist(x, y, body), poly_dist(x, y, core), 0.007), min(1.0, math.hypot(x, y))
    save_png(out, 512, 512, draw(512, 512, px))


def blunt_wedges(out):
    """Short fat speed wedges round a blow, broad end outside: the air is pushed away, not cut."""
    rng, wedges = random.Random(21), []
    for i in range(8):
        a = (i + rng.uniform(-0.25, 0.25)) * math.tau / 8
        near = rng.uniform(0.40, 0.50)
        wedges.append((a, near, near + rng.uniform(0.26, 0.50), rng.uniform(0.028, 0.055), rng.uniform(0, 0.25)))

    def px(x, y):
        best = (0.0, 0.0, 1.0)
        for a, r0, r1, wide, late in wedges:
            c, s = math.cos(a), math.sin(a)
            along = (x * c + y * s - r0) / (r1 - r0)
            if 0 < along < 1:
                d = wide * min(along / 0.75, (1 - along) / 0.25) - abs(-x * s + y * c)
                if ramp(d, 0.004) > best[0]:
                    best = (ramp(d, 0.004), tone(d - 0.004, d - wide * 0.45, 0.004), min(1.0, late + 0.75 * along))
        return best
    save_png(out, 512, 512, draw(512, 512, px))


def ink_sliver(out):
    """Where a hero was a moment ago: thin upright strokes of ink side by side, torn at their edges, one bright thread."""
    #          x, y of the middle, half height, half width, lean, when it goes (0 first)
    strokes = [(0.00, 0.00, 0.97, 0.115, 0.03, 0.75), (-0.27, 0.20, 0.58, 0.085, 0.05, 0.45), (0.25, -0.24, 0.62, 0.095, 0.02, 0.50),
               (-0.50, -0.18, 0.40, 0.055, 0.06, 0.20), (0.49, 0.22, 0.36, 0.050, 0.04, 0.25), (-0.13, -0.62, 0.32, 0.050, 0.02, 0.35),
               (0.14, 0.64, 0.28, 0.045, 0.04, 0.35), (0.70, -0.34, 0.22, 0.026, 0.05, 0.05), (-0.72, 0.30, 0.20, 0.026, 0.05, 0.05)]

    def px(x, y):
        best = (-1.0, -1.0, -1.0, 1.0)
        for i, (x0, y0, tall, wide, lean, goes) in enumerate(strokes):
            t = (y - y0) / tall
            if abs(t) >= 1:
                continue
            side = x - x0 - lean * t
            torn = 0.55 + 0.75 * noise(y * 11 + i * 7, 0.5 if side > 0 else 3.5, 31)
            half = wide * (1 - abs(t) ** 1.6) * torn
            if half - abs(side) > best[0]:
                best = (half - abs(side), half * 0.55 - abs(side), 0.020 * (1 - t * t) - abs(side) if i == 0 else -1.0, goes)
        d, body, core, goes = best
        return ramp(d, 0.010), tone(body, core, 0.008), min(1.0, max(0.0, goes + 0.45 * (noise(x * 34, y * 2.2, 33) - 0.5)))
    save_png(out, 512, 512, draw(512, 512, px))


def wisps(out):
    """Thin threads of light rising side by side, no two alike, each to a point; they appear and die from the bottom up."""
    rng, threads = random.Random(41), []
    for i in range(10):
        near = i % 3 == 0                                      # every third one is thick and tall, the others are hairs
        threads.append((-0.86 + 1.72 * (i + rng.uniform(-0.3, 0.3)) / 9, rng.uniform(-0.98, -0.55), rng.uniform(0.45, 0.97) if near else rng.uniform(-0.1, 0.7),
                        rng.uniform(0.026, 0.038) if near else rng.uniform(0.009, 0.016), rng.uniform(0, 6)))

    def px(x, y):
        best = (0.0, 0.0, 1.0)
        for x0, low, high, wide, phase in threads:
            t = (y - low) / (high - low)
            if 0 < t < 1:
                d = wide * (math.sin(math.pi * t ** 0.6) ** 1.5) - abs(x - x0 - 0.06 * math.sin(phase + 4.2 * t) * t)
                if ramp(d, 0.004) > best[0]:
                    best = (ramp(d, 0.004), tone(d - 0.002, d - wide * (0.72 + 0.4 * t), 0.004), min(1.0, max(0.0, t)))
        return best
    save_png(out, 512, 512, draw(512, 512, px))


def aura_ring(out):
    """The calm ring under a blessed friend: a thin line that swells and thins, a broken line inside, small lozenges between."""
    def px(x, y):
        r, a = math.hypot(x, y), math.atan2(y, x) / math.tau + 0.5
        line = 0.010 + 0.016 * (0.5 + 0.5 * math.sin(a * math.tau * 3 + 0.6))
        outer = line - abs(r - 0.93)
        dash = (a * 12) % 1.0
        inner = min(0.009 - abs(r - 0.74), (0.36 - abs(dash - 0.5)) * 0.35)
        step = ((a * 12 + 0.5) % 1.0 - 0.5) * math.tau * 0.83 / 12
        gem = 0.042 - abs(r - 0.835) - abs(step) * 1.9
        d = max(outer, inner, gem)
        hot = max(outer - line * 0.6, gem - 0.018)
        return ramp(d, 0.005), tone(1.0, hot, 0.005), (a * 3 + 0.1 * r) % 1.0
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


def _soft_cell(cell, fields, warp):
    """Reads a picture drawn at twice the size (lists of rows) through `warp`, and shrinks it: soft borders, so the
    shader can cut a clean edge at any size. fields: one buffer per channel; warp(x, y) -> x, y in -1..1."""
    big, out = cell * 2, []
    rows = []
    for j in range(big):
        row = []
        for i in range(big):
            x, y = warp((i + 0.5) / cell - 1, 1 - (j + 0.5) / cell)
            a, b = int((x + 1) * cell), int((1 - y) * cell)
            row.append(tuple(f[b][a] for f in fields) if 0 <= a < big and 0 <= b < big else (0.0,) * len(fields))
        rows.append(row)
    kernel = [(o, w) for o, w in zip(range(-2, 4), (0.08, 0.18, 0.24, 0.24, 0.18, 0.08))]
    for c in range(len(fields)):
        thin = [[sum(w * rows[j][min(big - 1, max(0, 2 * i + o))][c] for o, w in kernel) for i in range(cell)] for j in range(big)]
        out.append([[sum(w * thin[min(big - 1, max(0, 2 * j + o))][i] for o, w in kernel) for i in range(cell)] for j in range(cell)])
    return [[tuple(out[c][j][i] for c in range(len(fields))) for i in range(cell)] for j in range(cell)]


def _flame_balls(t):
    """The fire cloud at `t` (0..1) as balls: x, y, depth, radius. Few and uneven, so that it reads as one mass:
    a cap that rolls outward over its top, a stem that thins, and a skirt that runs out over the floor."""
    rng, out = random.Random(21), []
    ease = 1 - (1 - t) ** 2.2
    high, wide, thick = -0.02 + 0.40 * ease, 0.27 + 0.19 * ease, 0.20 + 0.04 * ease
    for ring, count in ((0.1, 6), (1.7, 5), (3.3, 5), (4.8, 5)):
        for k in range(count):
            around = (k + rng.uniform(-0.3, 0.3) + ring) * math.tau / count
            roll = ring + rng.uniform(-0.35, 0.35) - 1.8 * ease
            far = wide + thick * math.cos(roll)
            out.append((far * math.sin(around), high + thick * math.sin(roll) + rng.uniform(-0.04, 0.04),
                        far * math.cos(around), rng.choice((0.14, 0.20, 0.27, 0.31)) * (1 - 0.10 * t)))
    out.append((-0.05, high + 0.13, 0.0, 0.36))
    for k in range(9):                                                      # the stem
        up = (k / 9 + 0.35 * ease) % 1.0
        out.append((rng.uniform(-0.09, 0.09) * (1 + 0.6 * (1 - up)), -0.84 + up * (high + 0.72), rng.uniform(-0.1, 0.1),
                    (0.27 - 0.10 * math.sin(up * math.pi)) * (1 - 0.25 * ease)))
    for k in range(12):                                                     # the skirt
        around, far = (k + rng.uniform(-0.3, 0.3)) * math.tau / 12, 0.26 + 0.44 * ease
        size = rng.choice((0.10, 0.15, 0.22)) * (1 - 0.15 * t)
        out.append((far * math.sin(around), -0.90 + size * 0.6, far * math.cos(around) * 0.8, size))
    return out


def _flame_frame(f, count, cell):
    """The cloud is lit from its own hot heart, low inside: what faces the heart is hot, the crust outside is dark."""
    big, t = cell * 2, f / (count - 1.0)
    balls = _flame_balls(t)
    depth = [[-9.0] * big for _ in range(big)]
    shape, heat, order = ([[0.0] * big for _ in range(big)] for _ in range(3))
    heart = -0.52 + 0.34 * t                                                # height of the hot heart
    crust = 0.02 - 0.16 * t                                                 # the dark takes over from outside
    for n, (bx, by, bz, br) in enumerate(balls):
        for j in range(max(0, int((1 - by - br) * cell)), min(big, int((1 - by + br) * cell) + 1)):
            py = 1 - (j + 0.5) / cell
            y = (py - by) / br
            for i in range(max(0, int((bx - br + 1) * cell)), min(big, int((bx + br + 1) * cell) + 1)):
                px = (i + 0.5) / cell - 1
                x = (px - bx) / br
                q = x * x + y * y
                if q >= 1:
                    continue
                z = math.sqrt(1 - q)
                if bz + z * br <= depth[j][i]:
                    continue
                depth[j][i] = bz + z * br
                hx, hy, hz = -px, heart - py, 0.16
                away = math.sqrt(hx * hx + hy * hy + hz * hz)
                glow = 0.62 * (x * hx + y * hy + z * hz) / away + 0.66 - 0.60 * away
                shape[j][i] = 1.0
                heat[j][i] = 1.0 if glow > 0.52 + 0.30 * t else (0.0 if glow < 0.10 - crust else 0.5)
                order[j][i] = max(0.0, min(1.0, 0.30 + 0.38 * (by + 0.9) + 0.20 * ((n * 7) % 5) / 4))

    def warp(x, y):                                                         # pulls the round balls into licks
        k = 0.040 + 0.030 * t
        wx = noise(x * 5.5 + 9, y * 4.2 + 9 - t * 2.2, 31) - 0.5 + 0.5 * (noise(x * 13 + 9, y * 9 + 9 - t * 4, 32) - 0.5)
        wy = noise(x * 6.5 + 9, y * 3.6 + 9 - t * 2.2, 33) - 0.5 + 0.6 * (noise(x * 15 + 9, y * 6 + 9 - t * 4, 34) - 0.5)
        return x + wx * k * 1.9, y - 0.35 * k + wy * k * 2.2
    return _soft_cell(cell, (shape, heat, order), warp)


def flame_cloud(out):
    """4x3 little pictures of a fire blast: a ball that opens into a mushroom, hot low inside, dark outside."""
    cell, count = 384, 12
    with ProcessPoolExecutor(4) as pool:
        frames = list(pool.map(_flame_frame, range(count), [count] * count, [cell] * count))
    save_png(out, cell * 4, cell * 3, [sum((frames[(j // cell) * 4 + c][j % cell] for c in range(4)), []) for j in range(cell * 3)])


def _smoke_frame(f):
    """Flat smoke: one torn sheet with drifting holes, no balls. Wide soft borders, two flat tones."""
    cell, t = 256, f / 15.0

    def value(x, y):
        bx, by = noise(x * 2.1 + 9, y * 2.6 + 9 - t * 0.7, 41) - 0.5, noise(x * 2.1 + 30, y * 2.6 + 9 + t * 0.5, 42) - 0.5
        X, Y = x + bx * 0.75, y + by * 0.60
        n = 0.62 * noise(X * 2.3 + 9, Y * 3.4 + 9 - t * 0.9, 43) + 0.28 * noise(X * 5.2 + 9, Y * 7 + 9 - t * 1.6, 44) + 0.10 * noise(X * 12 + 9, Y * 15 + 9 - t * 2.2, 45)
        away = (X / 0.86) ** 2 + ((Y + 0.06) / 0.66) ** 2
        return n, 1.02 - 0.80 * away + (n - 0.5) * 1.9 - 0.95 * t ** 1.3

    def px(x, y):
        n, here = value(x, y)
        margin = max(0.0, min(1.0, (0.97 - max(abs(x), abs(y))) / 0.14))
        lit = here - value(x - 0.03, y + 0.13)[1]
        return max(0.0, min(1.0, 0.5 + (here - 0.42) * 0.85)) * margin, max(0.0, min(1.0, 0.75 + lit * 1.1)), n
    return draw(cell, cell, px)


def smoke_sheet(out):
    """4x4 little pictures of thin flat smoke that drifts, tears and goes."""
    with ProcessPoolExecutor(4) as pool:
        frames = list(pool.map(_smoke_frame, range(16)))
    save_png(out, 1024, 1024, [sum((frames[(j // 256) * 4 + c][j % 256] for c in range(4)), []) for j in range(1024)])


def _seg(x, y, x0, y0, x1, y1):
    """Distance to a line piece, and how far along it (0..1)."""
    vx, vy = x1 - x0, y1 - y0
    t = max(0.0, min(1.0, ((x - x0) * vx + (y - y0) * vy) / (vx * vx + vy * vy or 1e-9)))
    return math.hypot(x - x0 - vx * t, y - y0 - vy * t), t


def floor_crack(out):
    """Straight, angular cracks running out from the middle: a dark gap with a thin hot line at the bottom.
    Order = the way travelled along the crack."""
    rng, segs = random.Random(8), []

    def walk(x, y, ang, width, far, left):
        turn, last = rng.choice((-1, 1)), -1
        while left > 0 and width > 0.005:
            step, a = rng.uniform(0.20, 0.34), ang + turn * rng.uniform(0.10, 0.40)
            nx, ny, thin = x + math.cos(a) * step, y + math.sin(a) * step, width * rng.uniform(0.58, 0.74)
            if math.hypot(nx, ny) > 0.96:
                break
            last = len(segs)
            segs.append((x, y, nx, ny, width, thin, far, far + step))
            if rng.random() < 0.45 and left > 2:
                walk(nx, ny, a - turn * rng.uniform(0.7, 1.15), thin * 0.8, far + step, left - 3)
            x, y, width, far, left, turn = nx, ny, thin, far + step, left - 1, -turn
        if last >= 0:
            segs[last] = segs[last][:5] + (0.0,) + segs[last][6:]            # ends in a point
    for i in range(7):
        walk(0.0, 0.0, (i + rng.uniform(-0.28, 0.28)) * math.tau / 7, rng.uniform(0.060, 0.095), 0.0, 5)

    def px(x, y):
        best, order, share = -1.0, 1.0, 0.0
        for x0, y0, x1, y1, w0, w1, f0, f1 in segs:
            if min(x0, x1) - 0.09 < x < max(x0, x1) + 0.09 and min(y0, y1) - 0.09 < y < max(y0, y1) + 0.09:
                d, t = _seg(x, y, x0, y0, x1, y1)
                wide = w0 + (w1 - w0) * t
                if wide - d > best:
                    best, order, share = wide - d, f0 + (f1 - f0) * t, d / max(wide, 1e-4)
        hot = 0.24 * max(0.0, 1 - math.hypot(x, y) / 0.80)                  # the line gets thinner outward and stops
        return ramp(best, 0.008), tone((hot + 0.10 - share) * 0.05 if hot else -1.0, (hot - share) * 0.05, 0.004), min(1.0, order / 1.15)
    save_png(out, 512, 512, draw(512, 512, px))


def floor_ring(out):
    """A wave running out over the floor: sharp hot front, torn tail behind it, different all the way round."""
    def px(x, y):
        r, a = math.hypot(x, y), math.atan2(y, x) / math.tau + 0.5
        if r > 0.985 or r < 0.40:
            return 0, 0, 0
        slow, teeth = noise(a * 9, 0.5, 51, 9), noise(a * 46, r * 4, 52, 46)
        front = 0.955 - 0.05 * noise(a * 14, 0.5, 53, 14)
        wide = 0.06 + 0.16 * slow ** 1.5 + 0.30 * teeth ** 2 * (0.3 + slow)
        d_out, d_in = front - r, r - (front - wide)
        gap = noise(a * 23, r * 7, 54, 23) - 0.27 - max(0.0, 0.10 - d_in) * 1.2         # slits in the tail
        d = min(d_out, d_in, gap * 0.12)
        return ramp(d, 0.012), tone(min(d_out - 0.004, d_in - wide * 0.38), min(d_out - 0.007, wide * 0.30 - d_out), 0.010), 0.25 + 0.55 * max(0.0, min(1.0, 1 - d_out / 0.25)) * (0.6 + 0.4 * slow)
    save_png(out, 512, 512, draw(512, 512, px))


def slab(out):
    """A flat broken plate of floor seen from the side: long and thin, sharp corners, a lit top, a dark broken side."""
    whole = [(-0.94, 0.10), (-0.22, 0.44), (0.60, 0.36), (0.95, -0.04), (0.42, -0.42), (-0.10, -0.30), (-0.62, -0.36)]
    face = [(-0.90, 0.11), (-0.20, 0.41), (0.58, 0.33), (0.88, 0.00), (0.26, -0.10), (-0.30, -0.06)]

    def px(x, y):
        d, f = poly_dist(x, y, whole), poly_dist(x, y, face)
        return ramp(d, 0.03), tone(f, min(f, 0.055 - f, y - 0.12), 0.02), noise(x * 2 + 5, y * 2 + 5, 3)
    save_png(out, 128, 128, draw(128, 128, px))


def _hex(x, y, turn=0.0):
    """Distance from the middle measured as a hexagon (1 = on the sides), and 0..1 from a corner to a side's middle."""
    a = math.atan2(y, x) - turn
    part = (a / (math.tau / 6)) % 1.0
    return math.hypot(x, y) * math.cos((part - 0.5) * math.tau / 6), abs(part - 0.5) * 2


def _sigil(out, lines):
    """lines(x, y) -> how deep inside a line, and its place in the order (drawn from the corners inward)."""
    def px(x, y):
        d, order = lines(x, y)
        return ramp(d, 0.008), tone(d - 0.008, d - 0.017, 0.006), order
    save_png(out, 512, 512, draw(512, 512, px))


def sigil_outer(out):
    def lines(x, y):
        h, side = _hex(x, y)
        d = max(0.045 - abs(h - 0.79), 0.015 - abs(h - 0.685))
        if side < 0.42:
            d = max(d, min(0.050 - abs(h - 0.745), (0.09 - abs(side - 0.20)) if side < 0.32 else -1.0))   # plates on the sides
        if side > 0.80:
            d = max(d, 0.066 - abs(h - 0.79))                                                             # heavy corners
        return d, 1 - side
    _sigil(out, lines)


def sigil_middle(out):
    """The clockwork: a cog around the outside, three hexagons nested and turned against each other, rune marks."""
    def lines(x, y):
        r, a = math.hypot(x, y), (math.atan2(y, x) / math.tau) % 1.0
        tooth = 0.085 if abs((a * 18) % 1.0 - 0.5) < 0.25 else 0.0
        d = min(0.985 - 0.085 + tooth - r, r - 0.835)                       # the cog
        for size, turn, half in ((0.70, 0.0, 0.026), (0.52, math.tau / 18, 0.021), (0.37, math.tau / 9, 0.026)):
            d = max(d, half - abs(_hex(x, y, turn)[0] - size * math.cos(math.pi / 6)))
        mark, n = (a * 12) % 1.0 - 0.5, int(a * 12)                         # short marks, long and doubled by turns
        across = mark * math.tau * r / 12
        if 0.725 < r < 0.800:
            d = max(d, 0.013 - abs(abs(across) - (0.032 if n % 3 else 0.0)))
        if r < 0.24:
            d = max(d, 0.016 - abs(r - 0.17), 0.055 - r)                    # the axle
        return d, abs(mark) * 2
    _sigil(out, lines)


def light_shaft(out):
    """A column of light: strands that begin at different heights and stand on the floor. Order = from the top down."""
    rng = random.Random(3)
    strands = [(0.0, 0.50, 0.03)] + [(rng.uniform(-0.66, 0.66), rng.uniform(0.05, 0.20), rng.uniform(0.05, 0.42)) for _ in range(15)]

    def px(x, y):
        v = (1 - y) / 2                                                     # 0 top .. 1 floor
        d, core = -1.0, -1.0
        for i, (at, wide, top) in enumerate(strands):
            if v < top or v > 0.985:
                continue
            t = min(1.0, (v - top) / (0.42 if i else 0.30))
            foot = 1 + 0.35 * max(0.0, (v - 0.86) / 0.14) ** 2
            half = wide * t ** 0.7 * foot * (0.90 + 0.20 * noise(v * 16 + i * 5, 0.5, 6))
            X = abs(x - at * foot)
            d = max(d, half - X)
            core = max(core, half * (0.52 if i == 0 else 0.25) - X)
        d = min(d, (0.985 - v) * 3)
        return ramp(d, 0.02), tone(d - 0.055, core, 0.02), v
    save_png(out, 256, 512, draw(256, 512, px))


def core_orb(out):
    """Gathered power: a hot ball in a ragged, turning skin."""
    def px(x, y):
        r, a = math.hypot(x, y), math.atan2(y, x)
        swirl = a / math.tau + 0.5 + r * 0.55
        skin = 0.60 + 0.30 * noise(swirl * 9, r * 2.0, 61, 9) ** 1.6
        return ramp(skin - r, 0.02), tone(skin - 0.13 - r, 0.44 + 0.06 * noise(swirl * 9, 0.5, 62, 9) - r, 0.015), min(1.0, r)
    save_png(out, 256, 256, draw(256, 256, px))


def soot_smudges(out):
    """Comic soot on a face seen from the front (WornLook): wiped smudges on both cheeks, the nose, the chin, one brow."""
    # middle, half length, half width, angle, seed; the face is a square, y up, the eyes at -0.14
    marks = ((-0.37, -0.47, 0.24, 0.13, 22, 71), (-0.30, -0.67, 0.15, 0.06, 18, 72), (0.40, -0.52, 0.19, 0.11, -28, 73),
             (0.02, -0.50, 0.085, 0.065, -8, 74), (0.13, -0.87, 0.12, 0.055, 10, 75), (0.30, 0.20, 0.18, 0.065, -14, 76))

    def px(x, y):
        d = -1.0
        for mx, my, long, wide, angle, seed in marks:
            a = math.radians(angle)
            u = ((x - mx) * math.cos(a) + (y - my) * math.sin(a)) / long
            v = (-(x - mx) * math.sin(a) + (y - my) * math.cos(a)) / wide
            wiped = 0.36 * (noise(v * 2.2, u * 0.6 + 5, seed) - 0.5) + 0.22 * (noise(u * 3, v * 3, seed + 9) - 0.5)
            d = max(d, (1.0 - math.hypot(u, v) + wiped) * wide)
        shape = ramp(d - 0.012, 0.022) * (0.72 + 0.28 * noise(x * 18, y * 18, 77))
        return shape, 0.5, 0.0
    save_png(out, 256, 256, draw(256, 256, px))


def scorch(out):
    """Burnt ground seen from above: a black middle, tongues of soot shot outward, paler ash between them."""
    def px(x, y):
        r, a = math.hypot(x, y), math.atan2(y, x) / math.tau + 0.5
        tongues = 0.50 + 0.30 * noise(a * 17, 0.5, 91, 17) ** 1.4 + 0.16 * noise(a * 47, r * 2, 92, 47)
        spots = noise(x * 9 + 9, y * 9 + 9, 93) - 0.5
        n = noise(x * 5 + 20, y * 5 + 20, 94)
        return max(0.0, min(1.0, 0.5 + (tongues - r + spots * 0.16) * 1.6)) * min(1.0, (1.0 - r) / 0.06 if r < 1 else 0.0), max(0.0, min(1.0, r * 0.75 + (n - 0.5) * 0.7 - 0.08)), min(1.0, 1 - r)
    save_png(out, 512, 512, draw(512, 512, px))


def soil_spray(out):
    """A sheet of soil thrown up, seen from the side: ragged fingers and loose clods, lit on top. It stands on the
    MIDDLE of the picture (the lower half is empty), so a card that grows stays on the floor. Order = the tips die first."""
    rng = random.Random(23)
    clods = [(rng.uniform(-0.85, 0.85), rng.uniform(0.35, 0.95), rng.uniform(0.008, 0.024)) for _ in range(30)]

    def body(x, y):
        lean = x / (0.34 + 0.62 * y)                                        # the fan: narrow at the foot, wide on top
        fingers = 0.42 + 0.50 * noise(lean * 5.5 + 9, 0.7, 95) ** 1.3 + 0.14 * noise(lean * 17 + 9, y * 1.5, 96)
        tall = fingers * (1.0 - 0.55 * lean * lean)
        holes = noise(lean * 9 + 9, y * 5 + 9, 97)
        return min(tall - y, (1.0 - abs(lean)) * 0.4, (holes - 0.20 - 0.22 * y) * 0.4)

    def px(x, y):
        if y < 0.0:
            return 0, 0, 0
        d = body(x, y)
        for cx, cy, r in clods:
            d = max(d, r * (0.55 + 0.9 * noise(math.atan2(y - cy, x - cx) * 1.6 + cx * 40, r * 90, 88)) - math.hypot(x - cx, y - cy))
        up = d - max(body(x + 0.03, y + 0.05), -0.1)
        n = noise(x * 13 + 9, y * 9 + 9, 98)
        return ramp(d, 0.010), max(0.0, min(1.0, 0.30 + up * 7 + (n - 0.5) * 0.55 + 0.25 * y)), min(1.0, y)
    save_png(out, 512, 512, draw(512, 512, px))


def paper_bit(out):
    """A torn scrap of paper with one fold: one half lit, the other in shade."""
    whole = [(-0.70, 0.62), (0.28, 0.80), (0.78, 0.30), (0.60, -0.55), (-0.05, -0.78), (-0.82, -0.38)]

    def px(x, y):
        torn = 0.10 * (noise(x * 7 + 9, y * 7 + 9, 99) - 0.5)
        return ramp(poly_dist(x, y, whole) + torn, 0.03), 0.95 if y > 0.55 * x - 0.1 else 0.45, 0.5
    save_png(out, 128, 128, draw(128, 128, px))


ALL = {"impact_star": impact_star, "burst_dark": burst_dark, "glint_star": glint_star, "shock_ring": shock_ring,
       "burst_lines": burst_lines, "comet": comet, "ribbon": ribbon, "streak": streak, "pinwheel": pinwheel,
       "mote": mote, "soft_glow": soft_glow, "chunky_noise": chunky_noise, "puff_4x4": puff,
       "flame_cloud": flame_cloud, "smoke_sheet": smoke_sheet,
       "floor_crack": floor_crack, "floor_ring": floor_ring, "slab": slab, "sigil_outer": sigil_outer,
       "sigil_middle": sigil_middle, "light_shaft": light_shaft, "core_orb": core_orb,
       "slash_crescent": slash_crescent, "slash_edge": slash_edge, "slash_brush": slash_brush, "slash_flecks": slash_flecks,
       "blunt_star": blunt_star, "blunt_wedges": blunt_wedges, "ink_sliver": ink_sliver, "wisps": wisps, "aura_ring": aura_ring,
       "soot_smudges": soot_smudges,
       "scorch": scorch, "soil_spray": soil_spray, "paper_bit": paper_bit}


def _run(job):
    name, folder = job
    ALL[name](os.path.join(folder, name + ".png"))
    return name


if __name__ == "__main__":
    if len(sys.argv) < 2 or any(n not in ALL for n in sys.argv[2:]):
        sys.exit(__doc__)
    os.makedirs(sys.argv[1], exist_ok=True)
    with ProcessPoolExecutor(4) as pool:
        for done in pool.map(_run, [(n, sys.argv[1]) for n in sys.argv[2:] or ALL]):
            print("wrote", done)

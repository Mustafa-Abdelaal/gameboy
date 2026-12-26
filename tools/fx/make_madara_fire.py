#!/usr/bin/env python3
"""Draws the two pictures of Madara's wall of fire (assets/effects/madara/). Standard library only.

    python3 -I tools/fx/make_madara_fire.py assets/effects/madara

Data, not colour pictures (import without sRGB), both repeat at their edges:
    fire_licks.png  R = the drawing: how hot (0.13 dark gap, 0.36 orange base, 0.61 golden lobe, 0.9 its pale inside),
                    G = big curling tongues that shape the outline (1 = the middle of one), B and A = two soft noises
    fire_smoke.png  R = how thick a cloud bank is (0.5 = a lump's outline), G = its shade (1 = lit)
The shader turns R into the fire's few colours, so the edges of the lobes stay as drawn.
"""
import math, os, random, struct, sys, zlib


def save_png(path, size, channels, height=None):
    height = height or size
    raw = bytearray()
    for y in range(height):
        raw.append(0)
        for x in range(size):
            for c in channels:
                raw.append(int(max(0.0, min(1.0, c[y * size + x])) * 255 + 0.5))
    kind = 6 if len(channels) == 4 else 2

    def chunk(k, d):
        return struct.pack(">I", len(d)) + k + d + struct.pack(">I", zlib.crc32(k + d))
    with open(path, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", size, height, 8, kind, 0, 0, 0))
                + chunk(b"IDAT", zlib.compress(bytes(raw), 9)) + chunk(b"IEND", b""))


def stamp(field, size, cx, cy, r):
    for y in range(int(cy - r), int(cy + r) + 1):
        dy2 = (y - cy) ** 2
        row = (y % size) * size
        for x in range(int(cx - r), int(cx + r) + 1):
            v = 1.0 - math.sqrt((x - cx) ** 2 + dy2) / r
            i = row + x % size
            if v > field[i]:
                field[i] = v


def tongue(field, size, rng, x, y, length, width, lean, hook):
    """A flame tongue: a wide root that thins to a point and curls over more the further it goes."""
    angle, s = -math.pi / 2 + lean, 0.0
    phase = rng.uniform(0, math.tau)
    while s < 1.0:
        r = width * (1.0 - s) ** 0.95 * (0.85 + 0.15 * math.sin(s * 11 + phase))
        if r < 1.5:
            break
        stamp(field, size, x, y, r)
        step = max(r * 0.22, 1.5)
        angle += hook * s * s * step / length * 4.0 + math.sin(s * 7 + phase) * step / length * 1.1
        x += math.cos(angle) * step
        y += math.sin(angle) * step
        s += step / length


def tongues(size, seed, cells, length, width):
    rng, field = random.Random(seed), [0.0] * (size * size)
    step = size / cells
    for j in range(cells):
        for i in range(cells):
            x = (i + rng.random() + 0.5 * (j % 2)) * step
            y = (j + rng.random()) * step
            hook = rng.choice((-1, 1)) * rng.uniform(0.6, 2.4)
            long = rng.uniform(*length)
            tongue(field, size, rng, x, y, long, rng.uniform(*width), rng.uniform(-0.55, 0.55), hook)
            if rng.random() < 0.7:  # a smaller lick splitting off its side
                tongue(field, size, rng, x, y - long * 0.2, long * 0.55, width[0] * 0.55, -math.copysign(0.8, hook), -hook)
    return field


def noise(size, seed, cells, octaves):
    rng = random.Random(seed)
    out, weight, total = [0.0] * (size * size), 1.0, 0.0
    for _ in range(octaves):
        grid = [rng.random() for _ in range(cells * cells)]
        cell = []
        for p in range(size):
            f = p * cells / size
            i = int(f)
            t = f - i
            cell.append((i % cells, (i + 1) % cells, t * t * (3 - 2 * t)))
        for y in range(size):
            j0, j1, ty = cell[y]
            a, b = j0 * cells, j1 * cells
            for x in range(size):
                i0, i1, tx = cell[x]
                top = grid[a + i0] + (grid[a + i1] - grid[a + i0]) * tx
                low = grid[b + i0] + (grid[b + i1] - grid[b + i0]) * tx
                out[y * size + x] += (top + (low - top) * ty) * weight
        total += weight
        cells *= 2
        weight *= 0.55
    lo, hi = min(out), max(out)
    return [(v - lo) / (hi - lo) for v in out]


def blob(tone, size, chain, value, paler, soft_tail):
    """One drawn lobe: a chain of circles (x, y, radius, how far down the tail 0..1). Crisp at its edge, soft inside,
    paler towards its middle; the tail melts back into the colour under it."""
    depth, tail = {}, {}
    for cx, cy, r, s in chain:
        for y in range(int(cy - r - 2), int(cy + r + 3)):
            dy2 = (y - cy) ** 2
            for x in range(int(cx - r - 2), int(cx + r + 3)):
                d = r - math.sqrt((x - cx) ** 2 + dy2)
                if d > -1.5:
                    k = (y % size) * size + x % size
                    if d > depth.get(k, -9.0):
                        depth[k], tail[k] = d, s
    deepest = max(depth.values())
    for k, d in depth.items():
        edge = min(1.0, (d + 1.0) / 2.0)
        inner = min(1.0, max(0.0, (d / deepest - 0.2) / 0.65))
        v = value + (paler - value) * inner * inner * (3 - 2 * inner)
        if soft_tail:
            gone = min(1.0, max(0.0, (tail[k] - 0.45) / 0.55))
            edge *= 1.0 - gone * gone
        tone[k] += (v - tone[k]) * edge


def petal(rng, x, y, length, width, bend, billow):
    """A lobe that points up (towards smaller y): its chain of circles. A billow has a round bumpy head, a lick a point."""
    chain, n = [], 48
    for i in range(n):
        s = i / (n - 1)  # 0 = the tip, 1 = the end of the tail
        swell = math.sin(math.pi * min(1.0, 0.16 + s * 0.84) ** (0.55 if billow else 0.9))
        r = max(3.0, width * max(0.08, swell))
        chain.append((x + bend * (s - 0.35) ** 2 * length, y + (s - 0.4) * length, r, s))
    if billow:
        for a in (-2.6, -1.9, -1.2, -0.5, 0.2, 3.2):
            a += rng.uniform(-0.2, 0.2)
            cx, cy = x + math.cos(a) * width * 0.75, y - length * 0.17 + math.sin(a) * width * 0.75
            r = width * rng.uniform(0.3, 0.55)
            chain.append((cx, cy, r, 0.2))
            if rng.random() < 0.6:  # the lump runs out into a point that leans away from the middle
                for i in range(1, 12):
                    k = i / 11
                    chain.append((cx + math.cos(a) * r * 1.5 * k, cy - r * 1.9 * k + math.sin(a) * r * 0.4 * k, max(3.0, r * (1 - k)), 0.1))
    return chain


def painting(size):
    """The drawing of the fire: a strong orange base, a few darker gaps, large golden billows and licks, pale inside."""
    rng = random.Random(21)
    tone = [0.36] * (size * size)

    def scatter(cells, jitter):
        step = size / cells
        out = [((i + rng.random() * jitter + 0.5 * (j % 2)) * step, (j + rng.random() * jitter) * step)
               for j in range(cells) for i in range(cells)]
        rng.shuffle(out)
        return out
    for x, y in scatter(3, 0.9):  # darker orange, under the lobes: only slivers of it stay
        blob(tone, size, petal(rng, x, y, rng.uniform(300, 420), rng.uniform(70, 95), rng.uniform(-0.5, 0.5), False), 0.13, 0.13, True)
    for n, (x, y) in enumerate(scatter(4, 0.7)):
        billow = n % 2 == 0
        length = rng.uniform(250, 420) if billow else rng.uniform(280, 440)
        width = rng.uniform(72, 112) if billow else rng.uniform(44, 68)
        blob(tone, size, petal(rng, x, y, length, width, rng.uniform(-0.8, 0.8), billow), 0.61, rng.uniform(0.78, 0.92), True)
    for x, y in scatter(3, 1.0):  # a few loose licks over them
        blob(tone, size, petal(rng, x, y, rng.uniform(190, 260), rng.uniform(24, 36), rng.uniform(-1.2, 1.2), False), 0.66, 0.84, True)
    return waver(tone, size)


def waver(field, size):
    """Pushes the whole drawing about a little, so that no edge is a clean curve."""
    big = [noise(size, 31, 6, 2), noise(size, 32, 6, 2)]
    fine = [noise(size, 33, 20, 1), noise(size, 34, 20, 1)]
    out = [0.0] * (size * size)
    for i in range(size * size):
        x = (i % size) + (big[0][i] - 0.5) * 70 + (fine[0][i] - 0.5) * 20
        y = (i // size) + (big[1][i] - 0.5) * 70 + (fine[1][i] - 0.5) * 20
        x0, y0 = math.floor(x), math.floor(y)
        tx, ty = x - x0, y - y0
        a, b = (y0 % size) * size, ((y0 + 1) % size) * size
        top = field[a + x0 % size] * (1 - tx) + field[a + (x0 + 1) % size] * tx
        low = field[b + x0 % size] * (1 - tx) + field[b + (x0 + 1) % size] * tx
        out[i] = top * (1 - ty) + low * ty
    return out


def bank(width, height):
    """A cloud bank that repeats both ways: R = how thick (0.5 = a lump's outline), G = its light (1 = lit from above)."""
    rng = random.Random(11)
    shape, shade = [0.0] * (width * height), [0.55] * (width * height)
    lumps = [((i + rng.random() + 0.5 * (j % 2)) * width / 7, (j + rng.random() * 0.7) * height / 4, rng.uniform(55, 100))
             for j in range(4) for i in range(7)]
    lumps.sort(key=lambda l: l[1])
    for cx, cy, r in lumps:
        for y in range(int(cy - r * 1.4), int(cy + r * 1.4)):
            for x in range(int(cx - r * 1.4), int(cx + r * 1.4)):
                d = 1.0 - math.hypot(x - cx, y - cy) / r
                if d <= -0.4:
                    continue
                i = (y % height) * width + x % width
                shape[i] = max(shape[i], min(1.0, 0.5 + d * 0.9))
                if d > -0.05:
                    lit = max(0.0, min(1.0, 0.55 - (y - cy) / r * 0.7))
                    mix = max(0.0, min(1.0, (d + 0.05) / 0.2))
                    shade[i] += (lit - shade[i]) * mix
    return shape, shade


def main():
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    size = 1024
    save_png(os.path.join(out, "fire_licks.png"), size,
             [painting(size), tongues(size, 3, 4, (260, 440), (90, 140)), noise(size, 5, 8, 3), noise(size, 9, 8, 3)])
    shape, shade = bank(1024, 512)
    save_png(os.path.join(out, "fire_smoke.png"), 1024, [shape, shade, [0.0] * len(shape)], 512)


if __name__ == "__main__":
    main()

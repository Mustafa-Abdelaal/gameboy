#!/usr/bin/env python3
"""Draws the two pictures of Madara's wall of fire (assets/effects/madara/). Standard library only.

    python3 -I tools/fx/make_madara_fire.py assets/effects/madara

Data, not colour pictures (import without sRGB), both repeat at their edges:
    fire_licks.png  R = big curling tongues, G = small tongues (1 = the middle of a tongue), B and A = two soft noises
    fire_smoke.png  R = shape of a cauliflower smoke puff (0.5 = outline), G = its shade (1 = lit)
The tongues and puffs are soft ramps, so the shader cuts them into hard bands that stay crisp at any size.
"""
import math, os, random, struct, sys, zlib


def save_png(path, size, channels):
    raw = bytearray()
    for y in range(size):
        raw.append(0)
        for x in range(size):
            for c in channels:
                raw.append(int(max(0.0, min(1.0, c[y * size + x])) * 255 + 0.5))
    kind = 6 if len(channels) == 4 else 2

    def chunk(k, d):
        return struct.pack(">I", len(d)) + k + d + struct.pack(">I", zlib.crc32(k + d))
    with open(path, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", size, size, 8, kind, 0, 0, 0))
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


def puff(size):
    """Round lumps of smoke: shape, and a lit upper side on every lump."""
    rng = random.Random(11)
    shape, shade = [0.0] * (size * size), [0.0] * (size * size)
    lumps = [(0.5, 0.55, 0.27)]
    for k in range(13):
        a = math.tau * k / 13 + rng.uniform(-0.2, 0.2)
        lumps.append((0.5 + math.cos(a) * 0.27, 0.53 + math.sin(a) * 0.22, rng.uniform(0.1, 0.17)))
    lumps.sort(key=lambda l: l[1])
    for cx, cy, r in lumps:
        for y in range(size):
            for x in range(size):
                dx, dy = x / size - cx, y / size - cy
                d = 1.0 - math.hypot(dx, dy) / r
                if d <= -0.25:
                    continue
                i = y * size + x
                shape[i] = max(shape[i], 0.5 + d * 0.5)
                if d > 0:
                    shade[i] = 1.0 if math.hypot(dx + r * 0.18, dy + r * 0.25) < r * 0.78 else 0.45
    return shape, shade


def main():
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    size = 1024
    save_png(os.path.join(out, "fire_licks.png"), size,
             [tongues(size, 3, 5, (220, 400), (70, 120)), tongues(size, 7, 10, (100, 190), (28, 50)),
              noise(size, 5, 8, 4), noise(size, 9, 8, 4)])
    shape, shade = puff(512)
    save_png(os.path.join(out, "fire_smoke.png"), 512, [shape, shade, [0.0] * len(shape)])


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""Draws the pictures of Madara's wall of fire (assets/effects/madara/).

    uv run --with numpy --with pillow tools/fx/make_madara_fire.py assets/effects/madara

Data, not colour pictures (import without sRGB). fire_petals.png repeats at its edges. It is laid out as a fan: across =
the angle around the point the fire bursts from, up = the logarithm of the distance to it, so a petal grows as it flies
outward and scrolling the picture makes the whole fire burst outward without end.
    fire_petals.png  R = how far inside the yellow of a petal (0.5 = its drawn edge; below = the orange around it)
                     G = the stains inside a petal (0 = orange stain, 1 = pale highlight)
                     B, A = where the root of the petal under this point lies, sideways and up, seen from here
                            (0.5 and 0.9 = here, one picture = the whole range). The outline of the fire is tested at
                            the root, so a petal is drawn whole or not at all.
    fire_smoke.png   R = how thick a cloud bank is (0.5 = a lump's outline), G = its shade (1 = lit)
"""
import math, os, random, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

SIZE = 1024
SS = 2          # drawn this much larger, then shrunk
ROOT_SIDE = 0.5  # what B says when the root lies straight below
ROOT_HERE = 0.9  # what A says when the root lies here
ROOT_GRID = 64  # roots per picture, the same number as in madara_fire_common.gdshaderinc


def smooth(t):
    return t * t * (3 - 2 * t)


def noise(size, seed, cells, octaves, stretch=1):
    """Soft noise 0..1 that repeats at the edges. stretch > 1 draws it out upward."""
    rng = np.random.default_rng(seed)
    out, weight = np.zeros((size, size)), 1.0
    p = np.arange(size)
    for _ in range(octaves):
        rows = max(1, cells // stretch)
        grid = rng.random((rows, cells))
        fx, fy = p * cells / size, p * rows / size
        x0, y0 = fx.astype(int), fy.astype(int)
        tx, ty = smooth(fx - x0)[None, :], smooth(fy - y0)[:, None]
        a, b = grid[y0 % rows][:, x0 % cells], grid[y0 % rows][:, (x0 + 1) % cells]
        c, d = grid[(y0 + 1) % rows][:, x0 % cells], grid[(y0 + 1) % rows][:, (x0 + 1) % cells]
        out += ((a + (b - a) * tx) * (1 - ty) + (c + (d - c) * tx) * ty) * weight
        cells *= 2
        weight *= 0.55
    lo, hi = np.percentile(out, 1), np.percentile(out, 99)
    return np.clip((out - lo) / (hi - lo), 0, 1)


def petal(rng, wide, long):
    """Outline of one petal, root at (0, 0), growing up (+y): a slim foot, a full belly, a head torn into pointed licks."""
    lean = rng.uniform(-0.35, 0.35)
    # the two sides, from the root up to the shoulders
    shoulder = rng.uniform(0.5, 0.64)
    left, right = [], []
    for i in range(14):
        s = i / 13
        w = wide * (0.1 + 0.9 * math.sin(s * math.pi / 2) ** rng.uniform(1.15, 1.35))
        y = s * shoulder * long
        left.append((-w * rng.uniform(0.97, 1.03), y))
        right.append((w * rng.uniform(0.97, 1.03), y))
    # the head: pointed licks side by side, highest in the middle, a deep notch between each
    n = int(rng.integers(3, 6))
    edges = np.concatenate([[0], (np.arange(1, n) + rng.uniform(-0.3, 0.3, n - 1)) / n, [1]])
    side = 1 if rng.random() < 0.5 else -1
    def base(e):
        return (2 * e - 1) * wide, long * (shoulder + (1 - shoulder) * 0.35 * math.sqrt(max(0.0, 1 - (2 * e - 1) ** 2)))
    head = []
    for k in range(n):
        (ax, ay), (bx, by) = base(edges[k]), base(edges[k + 1])
        mid = edges[k] + edges[k + 1] - 1
        high = long * (1 - shoulder) * (0.35 + 0.65 * math.sqrt(1 - mid * mid)) * rng.uniform(0.55, 1.25)
        blow = wide * (side * rng.uniform(0.0, 0.35) + mid * 0.45)
        def lick(t, edge):   # t 0 = its foot, 1 = its point; edge -1 = left side, 1 = right side
            half = (bx - ax) / 2 * (1 - t) ** 1.15 * (1 + 0.55 * math.sin(math.pi * min(1, t * 1.3)))
            foot = ay + (by - ay) * (edge + 1) / 2
            return (ax + bx) / 2 + blow * t ** 1.8 + edge * half, foot + high * t
        head += [lick(i / 12, -1) for i in range(12)] + [lick(1 - i / 12, 1) for i in range(12)]
    points = np.array(left + head + right[::-1])
    points[:, 0] += lean * wide * (points[:, 1] / long) ** 2 * 1.4
    return points


def scatter(rng, across, up):
    """Places on a loose brick grid over one picture."""
    out = []
    for j in range(up):
        for i in range(across):
            out.append(((i + 0.5 * (j % 2) + rng.uniform(-0.3, 0.3)) / across, (j + rng.uniform(-0.35, 0.35)) / up))
    return out


def petals(size):
    s = size * SS
    rng = np.random.default_rng(11)
    layer = []
    def root(v):   # on a grid the shader can round to: every point of a petal then finds exactly the same root
        return round(v * ROOT_GRID) / ROOT_GRID
    for x, y in scatter(rng, 4, 5):
        wide = rng.uniform(0.085, 0.15)
        layer.append((root(x), root(y), petal(rng, wide, wide * rng.uniform(2.3, 3.3)), rng.uniform(-0.3, 0.3), wide, rng.random() > 0.07))
    for x, y in scatter(rng, 3, 4):   # slim licks between them
        wide = rng.uniform(0.03, 0.05)
        layer.append((root(x), root(y), petal(rng, wide, wide * rng.uniform(3.5, 5.0)), rng.uniform(-0.4, 0.4), wide, True))
    # Three pictures high: the inner petals lie over the feet of the outer ones, also across the seam.
    fill = Image.new("L", (s, 3 * s), 0)
    roots = [Image.new("F", (s, 3 * s), 0.0) for _ in range(2)]  # sideways, up
    df, dx_, dy_ = [ImageDraw.Draw(i) for i in [fill] + roots]
    todo = [(x, y + k, p, a, w, b) for x, y, p, a, w, b in layer for k in (-1, 0, 1, 2, 3)]
    todo.sort(key=lambda t: -t[1])
    for x, y, p, turn, wide, big in todo:
        c, n = math.cos(turn), math.sin(turn)
        q = np.stack([p[:, 0] * c + p[:, 1] * n, -p[:, 0] * n + p[:, 1] * c], 1)
        middle = np.array([0.0, p[:, 1].max() * 0.5])
        middle = np.array([middle[1] * n, middle[1] * c])
        # the orange rim: a larger copy pushed up and to one side, so the line round a petal swells and thins
        rim = middle + (q - middle) * 1.1 + np.array([0.12 * wide * math.copysign(1, turn), 0.10 * wide])
        for dx in (-1, 0, 1):
            def at(points):
                return [((x + dx + a) * s, (2 - (y + b)) * s) for a, b in points]
            df.polygon(at(rim), fill=0)
            dx_.polygon(at(rim), fill=float(x + dx))
            dy_.polygon(at(rim), fill=float(y))
            df.polygon(at(q), fill=255 if big else 0)
            # slits of orange torn into the head
            for m in range(3):
                h = rng.uniform(0.35, 0.8) * p[:, 1].max()
                o = rng.uniform(-0.5, 0.5) * wide
                l = rng.uniform(0.2, 0.42) * p[:, 1].max()
                t = rng.uniform(0.012, 0.03) * (wide / 0.12)
                slit = np.array([[o, h], [o + t, h + l * 0.45], [o + t * 0.6 + o * 0.25, h + l], [o - t * 0.2, h + l * 0.5]])
                slit = np.stack([slit[:, 0] * c + slit[:, 1] * n, -slit[:, 0] * n + slit[:, 1] * c], 1)
                if dx == 0:
                    df.polygon(at(slit), fill=0)
    return waver(np.asarray(fill, float) / 255, *[np.asarray(r) for r in roots])


def waver(fill, side, up, amount=0.035):
    """Pushes the drawing about a little, so that no edge is a clean curve; then takes the middle picture of the three."""
    n = fill.shape[1]
    def push(seed):
        z = np.tile(noise(SIZE, seed, 10, 3) - 0.5, (3, 3))[SIZE - 8:2 * SIZE + 8, SIZE - 8:2 * SIZE + 8]
        z = np.asarray(Image.fromarray(z.astype(np.float32)).resize((n + 16 * SS, n + 16 * SS), Image.BILINEAR))
        return z[8 * SS:-8 * SS, 8 * SS:-8 * SS] * amount * n
    y, x = np.mgrid[0:n, 0:n]
    sx, sy = np.round(x + push(31)).astype(int), np.round(y + n + push(32)).astype(int)
    turns = np.floor_divide(sx, n)
    sx -= turns * n
    side = side[sy, sx] + turns - (x + 0.5) / n
    up = up[sy, sx] - (2 - (y + n + 0.5) / n)
    return fill[sy, sx], np.clip(side + ROOT_SIDE, 0, 1), np.clip(up + ROOT_HERE, 0, 1)


def wrap_blur(a, r):
    n = a.shape[0]
    im = Image.fromarray((np.tile(a, (3, 3))[n - 64:2 * n + 64, n - 64:2 * n + 64] * 255).astype(np.uint8))
    return np.asarray(im.filter(ImageFilter.GaussianBlur(r)), float)[64:-64, 64:-64] / 255


def shrink(a, k):
    n = a.shape[0] // k
    return a.reshape(n, k, n, k).mean((1, 3))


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
    fill, side, up = petals(SIZE)
    r = shrink(wrap_blur(fill, 3.0), SS)
    b, a = side[::SS, ::SS], up[::SS, ::SS]   # never blended between two petals
    stain = noise(SIZE, 5, 9, 4) * 0.62 + noise(SIZE, 6, 14, 2, 3) * 0.38
    g = np.clip((stain - 0.5) * 1.25 + 0.5, 0, 1)
    pic = np.stack([r, g, b, a], -1)
    Image.fromarray((pic * 255 + 0.5).astype(np.uint8), "RGBA").save(os.path.join(out, "fire_petals.png"), optimize=True)
    smoke = [np.reshape(c, (512, 1024)) for c in bank(1024, 512)]
    pic = np.stack(smoke + [np.zeros((512, 1024))], -1)
    Image.fromarray((np.clip(pic, 0, 1) * 255 + 0.5).astype(np.uint8), "RGB").save(os.path.join(out, "fire_smoke.png"), optimize=True)


if __name__ == "__main__":
    main()

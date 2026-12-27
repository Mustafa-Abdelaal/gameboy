#!/usr/bin/env python3
"""Draws the pictures of Madara's wall of fire (assets/effects/madara/).

    uv run --with numpy --with pillow --with scipy tools/fx/make_madara_fire.py assets/effects/madara

Data, not colour pictures (import without sRGB). fire_petals.png repeats at its edges. It is laid out as a fan: across =
the angle around the point the fire bursts from, up = the logarithm of the distance to it, so a lobe grows as it flies
outward and scrolling the picture makes the whole fire burst outward without end.
    fire_petals.png  R = how far inside a yellow lobe (0.5 = its drawn edge; below = the orange around it), a slope
                         of EDGE pictures to both sides
                     G = soft puffs inside a lobe (0 = golden crease, 1 = pale middle)
                     B, A = where the root of the lobe under this point lies, sideways and up, seen from here
                            (0.5 and 0.9 = here, one picture = the whole range). The outline of the fire is tested at
                            the root, so a lobe is drawn whole or not at all.
    fire_smoke.png   R = how thick a cloud bank is (0.5 = a lump's outline), G = its shade (1 = lit)
"""
import math, os, random, sys
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import distance_transform_edt

SIZE = 1024
SS = 2          # drawn this much larger, then shrunk
ROOT_SIDE = 0.5  # what B says when the root lies straight below
ROOT_HERE = 0.9  # what A says when the root lies here
EDGE = 0.045    # how far the slope of R reaches on each side of a drawn edge, in pictures
LAYOUT_SEED = 11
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


def lobe(rng, wide):
    """Outline of one lobe, root at (0, 0), growing up (+y): a slim foot, then a round billowing head whose edge is made of
    puffs, with here and there a hooked tongue between two of them."""
    tall = wide * rng.uniform(1.0, 1.35)            # half the head's height
    middle = tall + wide * rng.uniform(0.35, 0.7)   # the head's middle, above the root
    puffs = int(rng.integers(7, 10))
    edges = np.cumsum(rng.uniform(0.6, 1.4, puffs))
    edges = edges / edges[-1] * math.tau
    swell = rng.uniform(0.14, 0.3, puffs)
    tongue = [rng.uniform(0.3, 0.65) if rng.random() < 0.6 else 0.0 for _ in range(puffs)]
    hook = rng.uniform(-0.5, 0.5, puffs)
    points = []
    for k in range(puffs):
        a0, a1 = edges[k - 1] - (math.tau if k == 0 else 0), edges[k]
        for i in range(24):
            t = i / 24
            a = a0 + (a1 - a0) * t
            r = 0.82 + swell[k] * math.sin(math.pi * t) ** 0.8
            if tongue[k] and t > 0.72:   # a tongue on the shoulder of this puff, bent over
                s = 1 - abs((t - 0.86) / 0.14)
                r += tongue[k] * s ** 1.5
                a += hook[k] * 0.35 * s ** 2
            x, y = math.sin(a) * wide * r, middle + math.cos(a) * tall * r
            if math.cos(a) < 0:   # below its middle it narrows to the foot
                low = -math.cos(a)
                x *= 1 - 0.55 * low ** 2
                y -= low ** 3 * middle * 0.3
            points.append((x, y))
    points = np.array(points)
    points[:, 0] += rng.uniform(-0.12, 0.12) * points[:, 1] ** 2 / wide
    return points


def scatter(rng, across, up):
    """Places on a loose brick grid over one picture."""
    out = []
    for j in range(up):
        for i in range(across):
            out.append(((i + 0.5 * (j % 2) + rng.uniform(-0.3, 0.3)) / across, (j + rng.uniform(-0.35, 0.35)) / up))
    return out


def lobes(size):
    s = size * SS
    rng = np.random.default_rng(LAYOUT_SEED)
    layer = []
    def root(v):   # on a grid the shader can round to: every point of a lobe then finds exactly the same root
        return round(v * ROOT_GRID) / ROOT_GRID
    for x, y in scatter(rng, 2, 3):
        wide = rng.uniform(0.17, 0.235)
        layer.append((root(x), root(y), lobe(rng, wide), rng.uniform(-0.22, 0.22), wide))
    for x, y in scatter(rng, 2, 2):   # a few smaller ones that push out between them
        wide = rng.uniform(0.07, 0.11)
        layer.append((root(x + 0.25), root(y), lobe(rng, wide), rng.uniform(-0.5, 0.5), wide))
    # Three pictures high: the inner lobes lie over the feet of the outer ones, also across the seam.
    fill = Image.new("L", (s, 3 * s), 0)
    roots = [Image.new("F", (s, 3 * s), 0.0) for _ in range(2)]  # sideways, up
    df, dx_, dy_ = [ImageDraw.Draw(i) for i in [fill] + roots]
    todo = [(x, y + k, p, a, w) for x, y, p, a, w in layer for k in (-1, 0, 1, 2, 3)]
    todo.sort(key=lambda t: -t[1])
    for x, y, p, turn, wide in todo:
        c, n = math.cos(turn), math.sin(turn)
        def turned(points):
            return np.stack([points[:, 0] * c + points[:, 1] * n, -points[:, 0] * n + points[:, 1] * c], 1)
        q = turned(p)
        middle = q.mean(0)
        # the orange gap round it: a larger copy pushed up and to one side, so the gap swells and thins
        rim = middle + (q - middle) * 1.1 + np.array([0.13 * wide * math.copysign(1, turn), 0.08 * wide])
        # one or two orange wedges torn into it from its edge, pointing at its root
        cuts = []
        mine = np.random.default_rng(int(wide * 1e6))   # the same cuts in every copy of this lobe
        for _ in range(int(mine.integers(1, 3)) if wide > 0.12 else 0):
            side, high, deep = mine.uniform(-0.7, 0.7), p[:, 1].max(), mine.uniform(0.3, 0.55)
            t = np.linspace(0, 1, 14)
            half = wide * mine.uniform(0.1, 0.2) * t ** 1.3
            line = np.stack([side * wide * (0.35 + 0.75 * t) + 0.12 * wide * np.sin(t * 3 + side * 5), high * (1.06 - deep * (1 - t))], 1)
            cuts.append(turned(np.concatenate([line + np.stack([half, 0 * t], 1), (line - np.stack([half, 0 * t], 1))[::-1]])))
        for dx in (-1, 0, 1):
            def at(points):
                return [((x + dx + a) * s, (2 - (y + b)) * s) for a, b in points]
            df.polygon(at(rim), fill=0)
            dx_.polygon(at(rim), fill=float(x + dx))
            dy_.polygon(at(rim), fill=float(y))
            df.polygon(at(q), fill=255)
            for cut in cuts:
                df.polygon(at(cut), fill=0)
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


def slope(fill, reach):
    """How far inside the drawn shape a point lies: 0.5 = its edge, 1 = `reach` pictures inside, 0 = as far outside."""
    n = fill.shape[0]
    a = np.tile(fill > 0.5, (3, 3))[n // 2:-(n // 2), n // 2:-(n // 2)]
    d = (distance_transform_edt(a) - distance_transform_edt(~a)) / n
    m = (a.shape[0] - n) // 2
    return np.clip(0.5 + 0.5 * d[m:m + n, m:m + n] / reach, 0, 1)


def puffs(size, seed, cells):
    """Soft round puffs that repeat at the edges: 1 = the middle of a puff, 0 = the crease between two."""
    rng = np.random.default_rng(seed)
    spots = (np.stack(np.meshgrid(np.arange(cells), np.arange(cells)), -1).reshape(-1, 2) + rng.random((cells * cells, 2))) / cells
    y, x = np.mgrid[0:size, 0:size] / size
    out = np.zeros((size, size))
    for sx, sy in spots:
        dx, dy = (x - sx + 0.5) % 1 - 0.5, (y - sy + 0.5) % 1 - 0.5
        out += np.exp(-24.0 * np.hypot(dx, dy) * cells / 2.2)   # a soft minimum of all distances
    near = -np.log(out + 1e-9)
    lo, hi = np.percentile(near, 1), np.percentile(near, 99)
    return 1 - np.clip((near - lo) / (hi - lo), 0, 1)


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
    fill, side, up = lobes(SIZE)
    r = slope(shrink(fill, SS), EDGE)
    b, a = side[::SS, ::SS], up[::SS, ::SS]   # never blended between two lobes
    stain = puffs(SIZE, 5, 6) * 0.45 + puffs(SIZE, 8, 13) * 0.25 + noise(SIZE, 6, 12, 3) * 0.3
    g = np.clip((stain - np.median(stain)) * 1.1 + 0.5, 0, 1)
    pic = np.stack([r, g, b, a], -1)
    Image.fromarray((pic * 255 + 0.5).astype(np.uint8), "RGBA").save(os.path.join(out, "fire_petals.png"), optimize=True)
    smoke = [np.reshape(c, (512, 1024)) for c in bank(1024, 512)]
    pic = np.stack(smoke + [np.zeros((512, 1024))], -1)
    Image.fromarray((np.clip(pic, 0, 1) * 255 + 0.5).astype(np.uint8), "RGB").save(os.path.join(out, "fire_smoke.png"), optimize=True)


if __name__ == "__main__":
    main()

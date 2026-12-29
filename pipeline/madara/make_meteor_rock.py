"""Makes the two rocks of Madara's ultimate as real stone, and the blocks they break into. numpy and pillow, no Blender or Godot.

  uv run --with numpy --with pillow python -I pipeline/madara/make_meteor_rock.py [first] [second] [--size=1024]

Writes assets/effects/madara/meteor/:
  <name>.glb           the whole rock, one mesh, about 1 in radius (the scene gives the metres), +Y up
  <name>_blocks.glb    the same rock cut into 13 blocks (Block0..Block11 round a Core), each a mesh of its own round its own middle.
                       Put together they are the whole rock to the last corner, so swapping one for the other can't be seen
  <name>_bumps.jpg     which way the surface points, for every direction from the middle (a cube map: six squares side by side)
  <name>_tone.jpg      red = how light the stone is, green = how open to the light (hollows are dark), blue = how brown

The shape is one function of the direction from the middle (surface()): how far away the surface is there. The mesh takes the large and
middle parts from it, the pictures take all of it, so the light falls into the same craters that the outline shows.
The clouds, dust and crumbs: make_meteor_parts.py. Reference: inbox/madara/footage/c4 (13:53 to 14:08). Old meshes: make_meteor.py (assets/props/madara), still used by the present set.
"""
import json
import os
import struct
import sys

import numpy as np
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "assets", "effects", "madara", "meteor")
PAD = 40                    # texels computed past the edge of each cube face, so that slopes and hollows fit across the seams
CORE = "Core"
REACH = 0.12                # how far from a break the corner colour still knows it (CRACK_REACH in rock.gdshader)

# grid: how fine the ball is (20 * grid^2 triangles). bites: (where, how wide, how deep): pieces that are missing from the outline
ROCKS = {
    "first": dict(seed=11, grid=64, bites=(((0.62, 0.66, 0.42), 0.50, 0.13), ((-0.85, 0.30, -0.40), 0.30, 0.07), ((-0.25, -0.75, 0.65), 0.24, 0.05))),
    "second": dict(seed=58, grid=80, bites=(((-0.70, 0.45, 0.55), 0.46, 0.12), ((0.80, -0.10, 0.60), 0.32, 0.08), ((0.25, -0.90, -0.30), 0.27, 0.05),
                                            ((0.35, 0.90, -0.30), 0.40, 0.10))),
}


def normed(a):
    return a / np.linalg.norm(a, axis=-1, keepdims=True)


def step(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


class Noise:
    def __init__(self, seed):
        rng = np.random.default_rng(seed)
        self.perm = rng.permutation(256)
        self.value = rng.uniform(-1, 1, 256).astype(np.float32)

    def __call__(self, p):
        """Smooth noise from -1 to 1."""
        i = np.floor(p).astype(np.int32)
        f = (p - i).astype(np.float32)
        u = f * f * f * (f * (f * 6 - 15) + 10)
        x0, x1 = self.perm[i[:, 0] & 255], self.perm[(i[:, 0] + 1) & 255]

        def row(dy, dz):
            y, z = i[:, 1] + dy, i[:, 2] + dz
            a = self.value[self.perm[(self.perm[(x0 + y) & 255] + z) & 255]]
            b = self.value[self.perm[(self.perm[(x1 + y) & 255] + z) & 255]]
            return a + (b - a) * u[:, 0]

        low, high = row(0, 0), row(0, 1)
        low += (row(1, 0) - low) * u[:, 1]
        high += (row(1, 1) - high) * u[:, 1]
        return low + (high - low) * u[:, 2]

    def fbm(self, p, octaves):
        total, size = 0.0, 1.0
        for k in range(octaves):
            total = total + self(p * 2.03 ** k + k * 17.3) * size
            size *= 0.52
        return total

    def three(self, p, octaves):
        return np.stack([self.fbm(p + s, octaves) for s in (3.1, 41.7, 89.3)], 1)


def bowls(p, rng, count, small, large, power, warp, n):
    """Craters and stones: for each point 0 outside .. 1 in the middle, and the ring round them, both times their width."""
    deep, rim = np.zeros(len(p), np.float32), np.zeros(len(p), np.float32)
    bent = normed(p + warp * n.three(p * 1.1 / (small + large), 2)).astype(np.float32)
    for _ in range(count):
        c = normed(rng.normal(size=3)).astype(np.float32)
        wide = small + (large - small) * rng.uniform() ** power
        close = np.nonzero(bent @ c > np.cos(min(wide * 1.7, 3.0)))[0]
        if not len(close):
            continue
        t = np.linalg.norm(bent[close] - c, axis=1) / wide
        deep[close] = np.maximum(deep[close], (1 - step(0.45, 1.0, t)) * wide)
        rim[close] = np.maximum(rim[close], np.clip(1 - np.abs(t - 1.08) / 0.34, 0, 1) ** 2 * wide)
    return deep, rim


def plates(p, count, rng):
    """For points on the ball: how far from the border between the two nearest of `count` random places, and which one is nearest."""
    seeds = normed(rng.normal(size=(count, 3))).astype(np.float32)
    edge, own = np.empty(len(p), np.float32), np.empty(len(p), np.int32)
    for i in range(0, len(p), 20000):
        near = p[i:i + 20000] @ seeds.T
        rows = np.arange(len(near))
        best = near.argmax(1)
        top = near[rows, best]
        near[rows, best] = -9
        edge[i:i + 20000] = np.sqrt(np.maximum(2 - 2 * near.max(1), 0)) - np.sqrt(np.maximum(2 - 2 * top, 0))
        own[i:i + 20000] = best
    return edge, own


def ledges(field, high):
    """Turns a smooth field into flakes: flat steps with a steep torn edge. -> (height, how close under an edge, on top of one)"""
    part = field - np.floor(field)
    return high * (np.floor(field) + step(0.72, 1.0, part) - 0.5 * part), step(0.45, 0.80, part) * (1 - step(0.86, 1.0, part)), step(0.86, 0.98, part)


def surface(d, spec, fine):
    """-> how far the surface is from the middle, how light the stone is, how brown. fine: also the parts too small for the mesh."""
    seed = spec["seed"]
    n = Noise(seed)
    rng = np.random.default_rng(seed + 100)
    d = d.astype(np.float32)
    warp = n.three(d * 2.6, 4)
    bent = normed(d + 0.10 * warp).astype(np.float32)

    # LARGE. A lumpy ball with flat broken sides
    r = 1.0 + 0.035 * n.fbm(d * 1.4 + 5, 3)
    for _ in range(34):
        side, away = normed(rng.normal(size=3)), rng.uniform(0.925, 1.0)
        along = bent @ side.astype(np.float32)
        flat = np.where(along > 0.3, away / np.maximum(along, 0.3), 9.0)
        r = np.minimum(r, flat + 0.012 * warp[:, 0])
    # pieces that are missing: a cliff all round, a torn floor
    tone = np.zeros(len(d), np.float32)
    ragged = normed(d + 0.16 * warp + 0.05 * n.three(d * 11, 3))
    for where, wide, deep in spec["bites"]:
        off = np.linalg.norm(ragged - normed(np.array(where)), axis=1) / wide
        inside = 1 - step(0.80, 1.0, off)
        r -= deep * inside * (0.75 + 0.35 * n.fbm(d * 5 + 3, 3))
        tone += 0.10 * inside
    # layers: the stone lies in beds, tilted; each breaks off in a ledge. Not everywhere
    tilt = normed(np.array((0.25, 1.0, -0.35) if seed % 2 else (-0.45, 1.0, 0.2))).astype(np.float32)
    bed = (d @ tilt) * 11.0 + 1.3 * n.fbm(d * 2.2 + 20, 5)
    part = bed - np.floor(bed)
    shown = step(-0.15, 0.35, n.fbm(d * 1.9 + 31, 3))
    r += 0.022 * shown * (step(0.0, 0.8, part) - step(0.86, 1.0, part) - 0.4) if fine else 0.010 * shown * (step(0.0, 0.6, part) - step(0.6, 1.0, part))
    tone += shown * (0.10 * n(np.stack([np.floor(bed) * 7.7] * 3, 1)) - 0.16 * step(0.86, 0.97, part))
    # the surface comes off in flakes, longer along the beds than across them
    lying = d + (d @ tilt)[:, None] * tilt * 1.4
    # steps under 1.2: torn islands. More steps give rings of lines, which look like wood
    flakes = [(3.4, 1.1, 0.0075), (6.5, 1.0, 0.0065), (11.0, 1.0, 0.0050), (17.0, 1.1, 0.0036), (28.0, 1.0, 0.0024), (52.0, 1.0, 0.0012)] * fine      # too fine for the mesh: its outline would get teeth
    dry = step(0.02, 0.40, n.fbm(d * 2.3 + 55, 4))         # pale patches where the skin has come off
    for often, steps, high in flakes:
        up, under, top = ledges(n.fbm(lying * often + 0.035 * warp * often + often * 3.1, 6) * steps * 1.6 + 0.15, high)
        r += up
        tone += (0.10 + 0.22 * dry) * top - 0.24 * under
    # large craters: a flat torn floor, a raised rim
    deep, rim = bowls(d, rng, 15, 0.10, 0.30, 1.6, 0.05, n)
    r += -0.36 * deep + 0.12 * rim
    tone += -1.10 * deep + 1.0 * rim

    # MIDDLE. Craters, long cracks, ribs of harder stone
    deep, rim = bowls(d, rng, 190, 0.022, 0.085, 2.2, 0.02, n)
    r += -0.26 * deep + 0.10 * rim
    tone += -1.5 * deep + 1.6 * rim
    r += 0.005 * (1 - 2 * np.abs(n.fbm(bent * 6.5, 4 if fine else 2))) + 0.010 * n.fbm(d * 9 + 3, 4 if fine else 2)
    for count, wide, deep, often in ((38, 0.016, 0.030, 1.9), (420, 0.007, 0.010, 3.7)):
        edge, _ = plates(normed(d + 0.06 * warp + 0.02 * n.three(d * 13, 3)).astype(np.float32), count, rng)
        crack = (1 - step(0.0, wide, edge)) * step(0.05, 0.35, n.fbm(d * often + 70, 3))      # in pieces: whole cells would read as petals
        r -= deep * crack
        tone -= 0.40 * crack
    tone += 0.16 * n.fbm(d * 1.7 + 40, 3) + 0.24 * n.fbm(bent * 7 + 2, 5) + 0.12 * dry
    brown = 0.5 + 0.55 * n.fbm(d * 2.1 + 80, 4)
    if not fine:
        return r, None, None

    # SMALL. Pits, stones that stick out in heaps, thin cracks, grain
    deep, rim = bowls(d, rng, 1500, 0.005, 0.024, 3.0, 0.004, n)
    r += -0.30 * deep + 0.12 * rim
    tone += -6.0 * deep + 4.0 * rim
    heaps = step(-0.1, 0.4, n.fbm(d * 3.3 + 90, 3))
    stones, _ = bowls(d, rng, 2600, 0.004, 0.018, 2.5, 0.006, n)
    r += 0.42 * stones * heaps
    tone += 5.0 * stones * heaps * (0.4 + n(d * 55))
    r += 0.0030 * n.fbm(bent * 24, 5) + 0.0025 * (1 - np.abs(n.fbm(d * 38, 3)))
    tone += 0.16 * n.fbm(d * 30 + 7, 5)
    return r, tone, brown


# ---------------------------------------------------------------- the pictures

def face_ways(k, size, pad):
    """The directions of the texels of cube face k (+X -X +Y -Y +Z -Z), the way graphics cards read a cube map."""
    a = (np.arange(-pad, size + pad) + 0.5) / size * 2 - 1
    s, t = np.meshgrid(a, a)
    one = np.ones_like(s)
    x, y, z = ((one, -t, -s), (-one, -t, s), (s, one, t), (s, -one, -t), (s, -t, one), (-s, -t, -one))[k]
    return normed(np.stack((x, y, z), -1))


def blurred(a, wide):
    for axis in (0, 1):
        for _ in range(2):
            total = np.cumsum(np.concatenate((np.repeat(np.take(a, [0], axis), wide + 1, axis), a, np.repeat(np.take(a, [-1], axis), wide, axis)), axis), axis, dtype=np.float64)
            a = np.take(total, range(2 * wide + 1, total.shape[axis]), axis) - np.take(total, range(0, total.shape[axis] - 2 * wide - 1), axis)
            a = a / (2 * wide + 1)
    return a


def pictures(name, spec, size):
    bumps, tones = [], []
    for k in range(6):
        ways = face_ways(k, size, PAD)
        flat = ways.reshape(-1, 3)
        parts = [surface(flat[i:i + 400000], spec, True) for i in range(0, len(flat), 400000)]
        r, tone, brown = (np.concatenate(p).reshape(ways.shape[:2]) for p in zip(*parts))
        at = ways * r[..., None]
        n = normed(np.cross(np.gradient(at, axis=0), np.gradient(at, axis=1)))
        n *= np.sign(np.sum(n * ways, -1, keepdims=True))
        wide = size // 128
        open_ = 0.62 + 14.0 * (r - blurred(r, wide)) + 5.0 * (r - blurred(r, wide * 4))
        inner = slice(PAD, PAD + size)
        bumps.append(((n * 0.5 + 0.5) * 255)[inner, inner])
        tones.append((np.stack((0.48 + 0.62 * tone, open_, brown), -1) * 255)[inner, inner])
        print("  %s: side %d of 6" % (name, k + 1), flush=True)
    for what, faces in (("bumps", bumps), ("tone", tones)):
        picture = Image.fromarray(np.clip(np.concatenate(faces, 1), 0, 255).astype(np.uint8))
        path = os.path.join(OUT, "%s_%s.jpg" % (name, what))
        picture.save(path, quality=86, subsampling=0)
        print("WROTE %s  %d x %d, %d KB" % (os.path.basename(path), *picture.size, os.path.getsize(path) // 1024))


# ---------------------------------------------------------------- the meshes

def ball(grid):
    """A ball of 20 * grid^2 triangles, radius 1, faces counter-clockwise seen from outside."""
    t = (1 + 5 ** 0.5) / 2
    v = normed(np.array(((-1, t, 0), (1, t, 0), (-1, -t, 0), (1, -t, 0), (0, -1, t), (0, 1, t), (0, -1, -t), (0, 1, -t),
                         (t, 0, -1), (t, 0, 1), (-t, 0, -1), (-t, 0, 1)), float))
    f = ((0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8),
         (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1))
    places, faces = [], []
    for a, b, c in f:
        first = len(places)
        row = lambda i: first + i * (i + 1) // 2
        for i in range(grid + 1):
            for j in range(i + 1):
                places.append(v[a] * (grid - i) + v[b] * (i - j) + v[c] * j)
        for i in range(grid):
            for j in range(i + 1):
                faces.append((row(i) + j, row(i + 1) + j, row(i + 1) + j + 1))
                if j < i:
                    faces.append((row(i) + j, row(i + 1) + j + 1, row(i) + j + 1))
    places = normed(np.array(places))
    _, first, back = np.unique(np.round(places, 6), axis=0, return_index=True, return_inverse=True)
    return places[first], back.reshape(-1)[np.array(faces)]


def smooth_normals(v, faces):
    c = v[faces]
    n = np.cross(c[:, 1] - c[:, 0], c[:, 2] - c[:, 0])
    out = np.zeros_like(v)
    for k in range(3):
        np.add.at(out, faces[:, k], n)
    return normed(out)


class Cut:
    """Where the rock breaks: 12 plates on the ball with torn, angular borders, and the core under them."""
    def __init__(self, seed):
        rng = np.random.default_rng(seed + 500)
        k = np.arange(12) + 0.5
        up, turn = 1 - 2 * k / 12, np.pi * (1 + 5 ** 0.5) * k
        flat = np.sqrt(1 - up * up)
        self.seeds = normed(np.stack((np.cos(turn) * flat, up, np.sin(turn) * flat), 1) + rng.normal(size=(12, 3)) * 0.20)
        self.pull = rng.uniform(-0.05, 0.05, 12)
        self.deep = rng.uniform(0.40, 0.56, 12)
        self.noise = Noise(seed + 501)

    def plate(self, d):
        bent = d + 0.05 * self.noise.three(d * 2.2, 2) + 0.025 * self.noise.three(d * 9, 2)
        return np.argmax(bent @ self.seeds.T + self.pull, 1)

    def core(self, d):
        """How far the core's surface is: flat sides, one under each plate."""
        along = np.maximum(d @ self.seeds.T, 1e-3)
        return np.min(self.deep / along, 1)


def blocks(d, faces, spec):
    """-> [(name, middle, places, normals, rock places, inside?, nearness to a break, faces)]"""
    cut = Cut(spec["seed"])
    mark = cut.plate(d)
    # new corners exactly on the borders: on every edge between two plates, and inside the triangles where three meet
    extra, on_edge = [], {}
    def between(a, b):
        key = (min(a, b), max(a, b))
        if key not in on_edge:
            on_edge[key] = len(d) + len(extra)
            extra.append(key)
        return on_edge[key]
    own = [[] for _ in range(12)]
    ma = mark[faces]
    same = (ma[:, 0] == ma[:, 1]) & (ma[:, 1] == ma[:, 2])
    for k in range(12):
        own[k] = [tuple(f) for f in faces[same & (ma[:, 0] == k)]]
    middles = []
    for f in faces[~same]:
        m = mark[f]
        if len(set(m)) == 3:
            c = -1 - len(middles)
            middles.append(f)
            for i in range(3):
                a, b, e = f[i], f[(i + 1) % 3], f[(i + 2) % 3]
                own[mark[a]] += [(a, between(a, b), c), (a, c, between(e, a))]
        else:
            i = next(i for i in range(3) if m[(i + 1) % 3] == m[(i + 2) % 3])
            a, b, e = f[i], f[(i + 1) % 3], f[(i + 2) % 3]
            ab, ea = between(a, b), between(e, a)
            own[mark[a]].append((a, ab, ea))
            own[mark[b]] += [(ab, b, e), (ab, e, ea)]
    pairs = np.array(extra)
    lo, hi = d[pairs[:, 0]].copy(), d[pairs[:, 1]].copy()
    for _ in range(12):
        mid = normed(lo + hi)
        left = (cut.plate(mid) == mark[pairs[:, 0]])[:, None]
        lo, hi = np.where(left, mid, lo), np.where(left, hi, mid)
    # keep a little away from the old corners: no slivers
    a, b = d[pairs[:, 0]], d[pairs[:, 1]]
    share = np.clip(np.sum((normed(lo + hi) - a) * (b - a), 1) / np.sum((b - a) ** 2, 1), 0.12, 0.88)[:, None]
    ways = np.concatenate((d, normed(a + (b - a) * share), normed(d[np.array(middles)].mean(1))))
    count = len(ways)
    fix = lambda i: i if i >= 0 else len(d) + len(extra) + (-1 - i)
    far, _, _ = surface(ways, spec, False)
    border = ways[len(d):]
    near = np.zeros(count, np.float32)
    for i in range(0, count, 4000):
        near[i:i + 4000] = np.sqrt(np.maximum(2 - 2 * np.max(ways[i:i + 4000] @ border.T, 1), 0))
    near = np.clip(1 - near / REACH, 0, 1)

    out = []
    skins = [np.array([[fix(i) for i in t] for t in own[k]]) for k in range(12)]
    whose = {(a, b): k for k, f in enumerate(skins) for t in f for a, b in ((t[0], t[1]), (t[1], t[2]), (t[2], t[0]))}
    for k, f in enumerate(skins):
        used, back = np.unique(f, return_inverse=True)
        top = ways[used] * far[used, None]
        skin = back.reshape(-1, 3)
        parts = [(top, smooth_normals(top, skin), np.zeros(len(top)), near[used], skin)]
        edges = np.concatenate((f[:, (0, 1)], f[:, (1, 2)], f[:, (2, 0)]))
        known = set(map(tuple, edges))
        rim = np.array([e for e in edges if (e[1], e[0]) not in known])
        # the broken sides: down to the core in uneven steps. The bend depends only on the place, so neighbours fit
        rows, shares = [], (0.0, 0.15, 0.55, 1.0)
        for share in shares:
            row = []
            for end in (0, 1):
                w = ways[rim[:, end]]
                at = w * (far[rim[:, end]] + (cut.core(w) - far[rim[:, end]]) * share)[:, None]
                push = 0.030 * cut.noise.three(at * 3.5 + 7, 2)
                row.append(at + push * min(1.0, share * 5) * (1 - share) ** 0.3)
            rows.append(row)
        across = np.array([whose[(b, a)] for a, b in rim])
        for other in np.unique(across):
            side = across == other
            quads = []
            for (a0, b0), (a1, b1) in zip(rows, rows[1:]):
                quads += [np.stack((b0, a0, a1), 1)[side], np.stack((b0, a1, b1), 1)[side]]
            parts.append(broken(np.concatenate(quads)))
        # the side to the core, flat
        a1, b1 = rows[-1]
        heart = cut.seeds[k] * cut.deep[k]
        parts.append(broken(np.stack((b1, a1, np.broadcast_to(heart, a1.shape)), 1)))
        out.append(joined("Block%d" % k, parts))
    cd, cf = ball(10)
    corner = (cd * (cut.core(cd) * (0.97 + 0.03 * cut.noise.fbm(cd * 5, 3)))[:, None])[cf]
    out.append(joined(CORE, [broken(np.array([t])) for t in corner]))
    return out


def broken(corners):
    """Triangles of one broken side -> one part of a block. All its corners face the same way, so it is lit as one flat face."""
    way = np.cross(corners[:, 1] - corners[:, 0], corners[:, 2] - corners[:, 0]).sum(0)
    v, back = np.unique(np.round(corners.reshape(-1, 3), 6), axis=0, return_inverse=True)
    faces = back.reshape(-1, 3)
    faces = faces[(faces[:, 0] != faces[:, 1]) & (faces[:, 1] != faces[:, 2]) & (faces[:, 2] != faces[:, 0])]
    return v, np.broadcast_to(way / max(np.linalg.norm(way), 1e-9), v.shape), np.ones(len(v)), np.zeros(len(v)), faces


def joined(name, parts):
    first, faces = 0, []
    for p in parts:
        faces.append(p[4] + first)
        first += len(p[0])
    v, n, inside, near = (np.concatenate([p[i] for p in parts]) for i in range(4))
    middle = (v.min(0) + v.max(0)) / 2 if name != CORE else np.zeros(3)
    return name, middle, v - middle, n, v, inside, near, np.concatenate(faces)


def glb(name, pieces):
    """pieces as blocks() gives them. UV and UV2.x hold the corner's place in the whole rock, UV2.y = 1 on broken inner sides,
    the red of the corner colour how near it is to a border between blocks."""
    blob, views, accessors, meshes, nodes = b"", [], [], [], []

    def put(a, kind, target, bounds=False):
        nonlocal blob
        views.append(dict(buffer=0, byteOffset=len(blob), byteLength=a.nbytes, target=target))
        blob += a.tobytes()
        more = dict(min=a.min(0).tolist(), max=a.max(0).tolist()) if bounds else {}
        accessors.append(dict(bufferView=len(views) - 1, componentType=5125 if a.dtype == np.uint32 else 5126, count=len(a), type=kind, **more))
        return len(accessors) - 1

    for piece, middle, v, n, rock, inside, near, faces in pieces:
        colour = np.ones((len(v), 4), np.float32)
        colour[:, :3] = near[:, None]
        attributes = dict(POSITION=put(v.astype(np.float32), "VEC3", 34962, True), NORMAL=put(n.astype(np.float32), "VEC3", 34962),
                          TEXCOORD_0=put(rock[:, :2].astype(np.float32), "VEC2", 34962),
                          TEXCOORD_1=put(np.stack((rock[:, 2], inside), 1).astype(np.float32), "VEC2", 34962), COLOR_0=put(colour, "VEC4", 34962))
        index = put(faces.astype(np.uint32).reshape(-1), "SCALAR", 34963)
        meshes.append(dict(name=piece, primitives=[dict(attributes=attributes, indices=index, material=0)]))
        nodes.append(dict(name=piece, mesh=len(meshes) - 1, translation=[float(x) for x in middle]))
    nodes.append(dict(name="Root"))         # a second, empty node keeps Godot's scene root apart from a single mesh
    doc = dict(asset=dict(version="2.0", generator="pipeline/madara/make_meteor_rock.py"), scene=0, scenes=[dict(nodes=list(range(len(nodes))))],
               nodes=nodes, meshes=meshes, materials=[dict(name="stone", pbrMetallicRoughness=dict(metallicFactor=0.0, roughnessFactor=1.0))],
               buffers=[dict(byteLength=len(blob))], bufferViews=views, accessors=accessors)
    text = json.dumps(doc, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    path = os.path.join(OUT, name + ".glb")
    with open(path, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(text) + 8 + len(blob)))
        f.write(struct.pack("<II", len(text), 0x4E4F534A) + text)
        f.write(struct.pack("<II", len(blob), 0x004E4942) + blob)
    print("WROTE %s  %d meshes, %d triangles, %d KB" % (os.path.basename(path), len(pieces), sum(len(p[7]) for p in pieces), os.path.getsize(path) // 1024))


def rock(name, spec, size):
    d, faces = ball(spec["grid"])
    r, _, _ = surface(d, spec, False)
    v = d * r[:, None]
    print("%s: radius %.3f to %.3f" % (name, r.min(), r.max()))
    glb(name, [("Rock", np.zeros(3), v, smooth_normals(v, faces), v, np.zeros(len(v)), np.zeros(len(v)), faces)])
    glb(name + "_blocks", blocks(d, faces, spec))
    if size:
        pictures(name, spec, size)


def main():
    os.makedirs(OUT, exist_ok=True)
    words = [a for a in sys.argv[1:] if not a.startswith("--")] or list(ROCKS)
    size = next((int(a.split("=")[1]) for a in sys.argv if a.startswith("--size=")), 1024)
    for name in words:
        rock(name, ROCKS[name], size)


if __name__ == "__main__":
    main()

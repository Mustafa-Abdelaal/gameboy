"""Makes the meshes of Madara's ultimate (Tengai Shinsei). numpy only, no Blender or Godot.

  uv run --with numpy python -I pipeline/madara/make_meteor.py

Writes assets/props/madara/meteor_{one,two,chunk,shell,puff}.glb. Every mesh has radius about 1: the set scene
(content/presentation/stage_sets/madara_tengai.tscn) gives the real size. +Y is up.

one, two   the two meteors: near-perfect round bodies of rock. Plates, grooves and pits are pushed into the mesh and
           their shade is painted into the vertex colours; the fine grain comes from the textures of meteor_rock.gdshader.
chunk      a broken stone of the same rock, for the debris of the impacts.
shell      a smooth ball; meteor_air.gdshader draws the torn air on it.
puff       a lumpy ball for the fire, smoke and dust of the impacts. The game tints it.
"""
import json
import os
import struct

import numpy as np

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "assets", "props", "madara")


def normed(a):
    return a / np.linalg.norm(a, axis=-1, keepdims=True)


def ico(subdivisions):
    """A ball of triangles, radius 1, faces counter-clockwise seen from outside."""
    t = (1 + 5 ** 0.5) / 2
    verts = normed(np.array(((-1, t, 0), (1, t, 0), (-1, -t, 0), (1, -t, 0), (0, -1, t), (0, 1, t), (0, -1, -t), (0, 1, -t),
                             (t, 0, -1), (t, 0, 1), (-t, 0, -1), (-t, 0, 1)), float))
    faces = np.array(((0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8),
                      (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)))
    for _ in range(subdivisions - 1):
        edges = np.sort(np.concatenate((faces[:, (0, 1)], faces[:, (1, 2)], faces[:, (2, 0)])), axis=1)
        uniq, back = np.unique(edges, axis=0, return_inverse=True)
        middle = back.reshape(3, -1).T + len(verts)
        verts = np.concatenate((verts, normed(verts[uniq[:, 0]] + verts[uniq[:, 1]])))
        a, b, c = faces.T
        ab, bc, ca = middle.T
        faces = np.concatenate([np.stack(f, 1) for f in ((a, ab, ca), (b, bc, ab), (c, ca, bc), (ab, bc, ca))])
    return verts, faces


class Noise:
    def __init__(self, seed):
        rng = np.random.default_rng(seed)
        self.perm = rng.permutation(256)
        self.value = rng.uniform(-1, 1, 256)

    def __call__(self, p):
        """Smooth noise from -1 to 1."""
        i = np.floor(p).astype(int)
        f = p - i
        u = f * f * (3 - 2 * f)

        def at(dx, dy, dz):
            x, y, z = i[:, 0] + dx, i[:, 1] + dy, i[:, 2] + dz
            return self.value[self.perm[(self.perm[(self.perm[x & 255] + y) & 255] + z) & 255]]

        def along_x(dy, dz):
            a = at(0, dy, dz)
            return a + (at(1, dy, dz) - a) * u[:, 0]

        low = along_x(0, 0) + (along_x(1, 0) - along_x(0, 0)) * u[:, 1]
        high = along_x(0, 1) + (along_x(1, 1) - along_x(0, 1)) * u[:, 1]
        return low + (high - low) * u[:, 2]

    def fbm(self, p, octaves):
        """About -1 to 1."""
        total, size = 0.0, 1.0
        for k in range(octaves):
            total = total + self(p * 2.03 ** k + k * 17.3) * size
            size *= 0.55
        return total


def cells(p, count, seed):
    """For each point of the ball: which of `count` plates it is on, how far from that plate's edge, and each plate's height."""
    rng = np.random.default_rng(seed)
    seeds = normed(rng.normal(size=(count, 3)))
    near = np.empty(len(p), int)
    edge = np.empty(len(p))
    for a in range(0, len(p), 20000):
        dist = np.sqrt(np.maximum(2 - 2 * p[a:a + 20000] @ seeds.T, 0))
        order = np.argpartition(dist, 1, axis=1)[:, :2]
        two = np.take_along_axis(dist, order, 1)
        near[a:a + 20000] = order[np.arange(len(order)), np.argmin(two, 1)]
        edge[a:a + 20000] = np.abs(two[:, 1] - two[:, 0])
    return near, edge, rng.uniform(-1, 1, count)


def pits(p, count, seed, small, large):
    """How deep in a pit and how much on its rim, both already scaled by the pit's width."""
    rng = np.random.default_rng(seed)
    deep, rim = np.zeros(len(p)), np.zeros(len(p))
    for _ in range(count):
        c = normed(rng.normal(size=3))
        wide = small + (large - small) * rng.uniform() ** 4
        close = np.nonzero(p @ c > np.cos(wide * 1.6))[0]
        t = np.linalg.norm(p[close] - c, axis=1) / wide
        deep[close] = np.maximum(deep[close], np.clip(1 - t * t, 0, 1) * wide)
        rim[close] = np.maximum(rim[close], np.clip(1 - np.abs(t - 1.15) / 0.3, 0, 1) * wide)
    return deep, rim


def meteor(subdivisions, seed):
    """-> places, faces, shade per vertex (0..1)."""
    d, faces = ico(subdivisions)
    n = Noise(seed)
    # bent places, so that plate edges and patches are torn and never straight
    bent = normed(d + 0.09 * np.stack([n.fbm(d * 7 + s, 4) for s in (3.1, 11.7, 29.3)], 1))
    large, ledge, lhigh = cells(bent, 60, seed + 1)
    small, sedge, shigh = cells(bent, 700, seed + 2)
    some = np.clip(n.fbm(d * 2.4 + 5, 3) * 1.6, 0, 1)         # where the small plates show
    lcrack = np.clip(1 - ledge / 0.02, 0, 1) * np.clip(n.fbm(d * 3.1 + 9, 3) * 2 + 0.3, 0, 1)
    scrack = np.clip(1 - sedge / 0.012, 0, 1) * some
    deep, rim = pits(d, 1100, seed + 3, 0.012, 0.09)
    ridge = 1 - np.abs(n.fbm(bent * 11, 4))
    r = (1.0 + 0.007 * n.fbm(d * 1.5, 3) + 0.005 * n.fbm(d * 6, 4) + 0.004 * ridge
         + 0.0035 * lhigh[large] + 0.003 * shigh[small] * some
         - 0.006 * lcrack - 0.003 * scrack - 0.16 * deep + 0.07 * rim + 0.0025 * n.fbm(d * 40, 3))
    shade = (0.5 + 0.2 * n.fbm(d * 1.9 + 40, 4) + 0.16 * n.fbm(bent * 8 + 2, 4) + 0.06 * lhigh[large] + 0.06 * shigh[small] * some
             - 0.22 * lcrack - 0.14 * scrack - 2.6 * deep + 3.0 * rim + 0.2 * n(d * 70) * np.clip(n.fbm(d * 9, 2), 0, 1))
    return d * r[:, None], faces, np.clip(shade, 0.04, 1.0)


def chunk(seed):
    d, faces = ico(3)
    n = Noise(seed)
    r = 1.0 + 0.45 * n.fbm(d * 1.6, 3) + 0.16 * n.fbm(d * 5, 2)
    return d * r[:, None], faces, np.clip(0.5 + 0.3 * n.fbm(d * 3, 3), 0, 1)


def puff(seed):
    """Flat faces in flat bands: light below, darker above."""
    d, faces = ico(3)
    n = Noise(seed)
    v = d * (1.0 + 0.6 * np.abs(n(d * 2.3)) + 0.1 * n(d * 6.0))[:, None]
    corners = v[faces]
    normal = normed(np.cross(corners[:, 1] - corners[:, 0], corners[:, 2] - corners[:, 0]))
    heat = -normal[:, 1] + 0.35 * n(corners[:, 0] * 1.7)
    band = np.select((heat > 0.45, heat > -0.1, heat > -0.55), (1.0, 0.68, 0.44), 0.3)
    flat = corners.reshape(-1, 3)
    return flat, np.arange(len(flat)).reshape(-1, 3), np.repeat(band, 3)


def normals(v, faces):
    c = v[faces]
    n = np.cross(c[:, 1] - c[:, 0], c[:, 2] - c[:, 0])
    out = np.zeros_like(v)
    for k in range(3):
        np.add.at(out, faces[:, k], n)
    return normed(out)


def glb(name, v, faces, shade):
    """One mesh called `name`. A second, empty node keeps Godot's scene root apart from the mesh."""
    col = np.ones((len(v), 4), np.float32)
    col[:, :3] = shade[:, None]
    parts = (v.astype(np.float32), normals(v, faces).astype(np.float32), col, faces.astype(np.uint32).reshape(-1))
    blob, views = b"", []
    for i, a in enumerate(parts):
        data = a.tobytes()
        views.append(dict(buffer=0, byteOffset=len(blob), byteLength=len(data), target=34963 if i == 3 else 34962))
        blob += data
    size = len(v)
    doc = dict(asset=dict(version="2.0", generator="pipeline/madara/make_meteor.py"), scene=0, scenes=[dict(nodes=[0, 1])],
               nodes=[dict(name=name, mesh=0), dict(name="Root")],
               meshes=[dict(name=name, primitives=[dict(attributes=dict(POSITION=0, NORMAL=1, COLOR_0=2), indices=3, material=0)])],
               materials=[dict(name="painted", pbrMetallicRoughness=dict(metallicFactor=0.0, roughnessFactor=1.0))],
               buffers=[dict(byteLength=len(blob))], bufferViews=views,
               accessors=[dict(bufferView=0, componentType=5126, count=size, type="VEC3", min=parts[0].min(0).tolist(), max=parts[0].max(0).tolist()),
                          dict(bufferView=1, componentType=5126, count=size, type="VEC3"), dict(bufferView=2, componentType=5126, count=size, type="VEC4"),
                          dict(bufferView=3, componentType=5125, count=int(parts[3].size), type="SCALAR")])
    text = json.dumps(doc, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    path = os.path.join(OUT, "meteor_%s.glb" % name.lower())
    with open(path, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(text) + 8 + len(blob)))
        f.write(struct.pack("<II", len(text), 0x4E4F534A) + text)
        f.write(struct.pack("<II", len(blob), 0x004E4942) + blob)
    print("WROTE %s  %d faces" % (os.path.basename(path), len(faces)))


def main():
    os.makedirs(OUT, exist_ok=True)
    glb("One", *meteor(7, 11))
    glb("Two", *meteor(7, 58))
    glb("Chunk", *chunk(4))
    d, faces = ico(6)
    glb("Shell", d, faces, np.ones(len(d)))
    glb("Puff", *puff(5))


main()

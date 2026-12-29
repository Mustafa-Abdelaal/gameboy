#!/usr/bin/env python3
"""Builds the meshes of Shirou's Rho Aias (plain Python, no libraries). Run from anywhere:
    python3 pipeline/shirou/make_rho_aias.py
Writes petals.glb, dome.glb and specks.glb into assets/effects/shirou/rho_aias/. Everything is 1 unit in radius; the scene
scales it. The shield lies in the x/y plane and faces +Z (the enemy); the shader bends it into a shallow bowl.
petals: TEXCOORD_0 = (across -1..1, along 0..1), TEXCOORD_1 = middle of the shard a triangle breaks off with,
COLOR = (half width / 0.4, length, random per shard)."""
import json, math, os, random, struct

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/effects/shirou/rho_aias")
PETALS, ACROSS, ALONG, SHARDS = 7, 44, 20, 18
ROOT_R = 0.05
# (distance from the middle, half width of a petal there): narrow at the middle, wide further out, dark gaps between
WIDTH = [(0.0, 0.012), (0.2, 0.074), (0.4, 0.152), (0.6, 0.248), (0.72, 0.3), (0.82, 0.295), (0.9, 0.23), (1.0, 0.11)]
rng = random.Random(7)


def lerp_table(table, x):
    for (a, va), (b, vb) in zip(table, table[1:]):
        if x <= b:
            return va + (vb - va) * max(0.0, x - a) / (b - a)
    return table[-1][1]


def tip(u, teeth):
    """How far the petal reaches at place u across it: rounded corners, a deep notch in the middle, ragged teeth."""
    notch = 0.12 * max(0.0, 1.0 - abs(u - teeth[0]) / 0.2)
    ragged = sum(depth * max(0.0, 1.0 - abs(u - at) / wide) for at, wide, depth in teeth[1])
    return 1.0 - 0.17 * abs(u) ** 2.0 - notch - ragged


def petal(k):
    angle = math.radians(270.0) + k * math.tau / PETALS  # one petal points straight down, a gap straight up
    ax, ay = math.cos(angle), math.sin(angle)
    teeth = (rng.uniform(-0.06, 0.06),
             [(at + rng.uniform(-0.07, 0.07), rng.uniform(0.07, 0.13), rng.uniform(0.015, 0.045))
              for at in (-0.82, -0.56, -0.32, 0.34, 0.6, 0.84)])
    side = [(rng.uniform(0.45, 0.92), rng.choice((-1, 1)), rng.uniform(0.018, 0.035)) for _ in range(5)]

    def point(i, j):
        u = -1.0 + 2.0 * i / ACROSS
        v = j / ALONG
        end = tip(u, teeth)
        r = ROOT_R + v * (end - ROOT_R)
        w = lerp_table(WIDTH, r)
        for at, which, depth in side:  # small bites out of the long edges
            if which * u > 0:
                w -= depth * max(0.0, 1.0 - abs(r - at) / 0.04) * abs(u)
        s = u * w
        return ((ax * r - ay * s, ay * r + ax * s), (u, v), (w / 0.4, end - ROOT_R))

    seeds = [(rng.uniform(-0.3, 0.3), rng.uniform(0.08, 0.97)) for _ in range(SHARDS)]
    tris = []
    for i in range(ACROSS):
        for j in range(ALONG):
            a, b, c, d = point(i, j), point(i + 1, j), point(i + 1, j + 1), point(i, j + 1)
            for tri in ((a, b, c), (a, c, d)):
                mx, my = (sum(p[0][n] for p in tri) / 3 for n in (0, 1))
                r, s = mx * ax + my * ay, -mx * ay + my * ax
                which = min(range(SHARDS), key=lambda n: (seeds[n][1] - r) ** 2 + (seeds[n][0] - s) ** 2)
                sr, ss = seeds[which][1], seeds[which][0] * min(1.0, seeds[which][1])
                middle = (ax * sr - ay * ss, ay * sr + ax * ss)
                tris.append((tri, middle, ((k * SHARDS + which) * 0.61803) % 1.0))
    verts = []
    for tri, middle, rand in tris:
        for pos, uv, data in tri:
            verts.append(((pos[0], pos[1], 0.0), uv, middle, (data[0], data[1], rand, 1.0)))
    return verts


def dome(rings=10, around=72, bulge=0.2):
    def point(i, j):
        r, a = i / rings, j / around * math.tau
        return ((r * math.cos(a), r * math.sin(a), bulge * (1 - r * r)), (r, j / around), (0.0, 0.0), (1.0, 1.0, 1.0, 1.0))
    verts = []
    for i in range(rings):
        for j in range(around):
            a, b, c, d = point(i, j), point(i + 1, j), point(i + 1, j + 1), point(i, j + 1)
            verts += [a, b, c] + ([a, c, d] if i else [])
    return verts


def specks(count=260):
    verts = []
    for _ in range(count):
        r, a, z = math.sqrt(rng.uniform(0.04, 1.9)), rng.uniform(0, math.tau), rng.uniform(-0.15, 0.55)
        size, rand = rng.uniform(0.008, 0.024), rng.random()
        x, y = r * math.cos(a), r * math.sin(a)
        corners = [((x + (u - 0.5) * size, y + (v - 0.5) * size, z), (u, v), (x, y), (size * 10, rand, 0.0, 1.0))
                   for u, v in ((0, 0), (1, 0), (1, 1), (0, 1))]
        verts += [corners[n] for n in (0, 1, 2, 0, 2, 3)]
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
write_glb("petals", [v for k in range(PETALS) for v in petal(k)])
write_glb("dome", dome())
write_glb("specks", specks())

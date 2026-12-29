"""Makes the meshes round Madara's meteors: the cloud they come through and the dust and crumbs they leave. Plain Python.

  python3 pipeline/madara/make_meteor_parts.py

Writes assets/effects/madara/meteor/{cloud_deck,cloud_wisps,trail_dust,trail_crumbs}.glb, all in radii of the rock. The shaders of the same
names in that folder move them; what each corner carries is said there.
"""
import json
import math
import os
import random
import struct

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "assets", "effects", "madara", "meteor")


def glb(name, places, uv, uv2, faces):
    blob, views, accessors = b"", [], []
    flat = [i for f in faces for i in f]
    for data, kind, wide, code, what in ((places, "VEC3", 3, "f", 5126), (uv, "VEC2", 2, "f", 5126), (uv2, "VEC2", 2, "f", 5126), (flat, "SCALAR", 1, "I", 5125)):
        numbers = data if wide == 1 else [x for row in data for x in row]
        raw = struct.pack("<%d%s" % (len(numbers), code), *numbers)
        views.append(dict(buffer=0, byteOffset=len(blob), byteLength=len(raw), target=34963 if wide == 1 else 34962))
        accessors.append(dict(bufferView=len(views) - 1, componentType=what, count=len(numbers) // wide, type=kind))
        blob += raw
    columns = list(zip(*struct.iter_unpack("<3f", blob[:len(places) * 12])))
    accessors[0].update(min=[min(c) for c in columns], max=[max(c) for c in columns])
    doc = dict(asset=dict(version="2.0", generator="pipeline/madara/make_meteor_parts.py"), scene=0, scenes=[dict(nodes=[0, 1])],
               nodes=[dict(name="Mesh", mesh=0), dict(name="Root")],
               meshes=[dict(name=name, primitives=[dict(attributes=dict(POSITION=0, TEXCOORD_0=1, TEXCOORD_1=2), indices=3)])],
               buffers=[dict(byteLength=len(blob))], bufferViews=views, accessors=accessors)
    text = json.dumps(doc, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    with open(os.path.join(OUT, name + ".glb"), "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(text) + 8 + len(blob)))
        f.write(struct.pack("<II", len(text), 0x4E4F534A) + text)
        f.write(struct.pack("<II", len(blob), 0x004E4942) + blob)
    print("WROTE %s.glb  %d triangles" % (name, len(faces)))


def deck(around=128, rings=30):
    """Two sheets, the upper one first, so that from below the lower one is drawn over it."""
    places, uv, uv2, faces = [], [], [], []
    for sheet in (0, 1):
        first = len(places)
        for i in range(rings + 1):
            for j in range(around + 1):
                turn = 2 * math.pi * j / around
                places.append((math.cos(turn), 0.0, math.sin(turn)))
                uv.append(((i / rings) ** 1.8, float(sheet)))
                uv2.append((0.0, 0.0))
        for i in range(rings):
            for j in range(around):
                a = first + i * (around + 1) + j
                b = a + around + 1
                faces += [(a, b, b + 1), (a, b + 1, a + 1)]
    glb("cloud_deck", places, uv, uv2, faces)


def squares(name, count, seed):
    rng = random.Random(seed)
    places, uv, uv2, faces = [], [], [], []
    for k in range(count):
        a, own = len(places), ((k + rng.random()) / count, rng.random())
        for corner in ((0, 0), (1, 0), (1, 1), (0, 1)):
            places.append((corner[0] - 0.5, corner[1] - 0.5, 0.0))
            uv.append(corner)
            uv2.append(own)
        faces += [(a, a + 1, a + 2), (a, a + 2, a + 3)]
    glb(name, places, uv, uv2, faces)


def crumbs(count, seed):
    """Sharp splinters: a box with every corner pushed about."""
    rng = random.Random(seed)
    places, uv, uv2, faces = [], [], [], []
    for k in range(count):
        a = len(places)
        size = 0.006 + 0.034 * rng.random() ** 4
        own, more = ((k + rng.random()) / count, rng.random()), (rng.random(), rng.random())
        for c in range(8):
            corner = [(1 if c >> i & 1 else -1) * rng.uniform(0.35, 1.0) * wide for i, wide in enumerate((1.0, 0.62, 0.8))]
            places.append(tuple(size * x for x in corner))
            uv.append(more)
            uv2.append(own)
        for f in ((0, 2, 3, 1), (4, 5, 7, 6), (0, 1, 5, 4), (2, 6, 7, 3), (0, 4, 6, 2), (1, 3, 7, 5)):
            faces += [tuple(a + f[i] for i in (0, 1, 2)), tuple(a + f[i] for i in (0, 2, 3))]
    glb("trail_crumbs", places, uv, uv2, faces)


deck()
squares("cloud_wisps", 22, 1)
squares("trail_dust", 90, 2)
crumbs(260, 3)

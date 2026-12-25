"""Makes the rocks of Madara's ultimate (Tengai Shinsei) and a picture of them. Plain Python, no Blender or Godot.

  python3 -I pipeline/madara/make_meteor.py

Writes assets/props/madara/meteor_{rock,chunk,flame,puff}.glb and trash/madara_meteor/meteor_model.png.
The colours are painted on the faces (flat toon bands), so the game draws them unlit. Each mesh has radius 1: the
set scene (content/presentation/stage_sets/madara_tengai.tscn) gives the real size and the tint. +Y is up.
"""
import json
import math
import os
import random
import struct
import zlib

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "assets", "props", "madara")
PICTURE = os.path.join(ROOT, "trash", "madara_meteor", "meteor_model.png")


# ---------------------------------------------------------------- small maths

def add(a, b):
    return (a[0] + b[0], a[1] + b[1], a[2] + b[2])


def sub(a, b):
    return (a[0] - b[0], a[1] - b[1], a[2] - b[2])


def mul(a, s):
    return (a[0] * s, a[1] * s, a[2] * s)


def dot(a, b):
    return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]


def cross(a, b):
    return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])


def length(a):
    return math.sqrt(dot(a, a))


def norm(a):
    d = length(a) or 1.0
    return (a[0] / d, a[1] / d, a[2] / d)


_PERM = list(range(256))
random.Random(1).shuffle(_PERM)


def noise(p):
    """Smooth noise from -1 to 1."""
    def at(x, y, z):
        return _PERM[(_PERM[(_PERM[x & 255] + y) & 255] + z) & 255] / 127.5 - 1.0
    i = [math.floor(v) for v in p]
    f = [v - w for v, w in zip(p, i)]
    u = [t * t * (3 - 2 * t) for t in f]
    x, y, z = i
    low = [at(x, y, z + k) + (at(x + 1, y, z + k) - at(x, y, z + k)) * u[0] for k in (0, 1)]
    high = [at(x, y + 1, z + k) + (at(x + 1, y + 1, z + k) - at(x, y + 1, z + k)) * u[0] for k in (0, 1)]
    a, b = (low[k] + (high[k] - low[k]) * u[1] for k in (0, 1))
    return a + (b - a) * u[2]


def lin(r, g, b):
    """A colour as seen on screen -> the linear numbers a mesh stores."""
    return tuple(((c / 255.0) / 12.92) if c / 255.0 <= 0.04045 else (((c / 255.0) + 0.055) / 1.055) ** 2.4 for c in (r, g, b))


def mix(a, b, t):
    t = max(0.0, min(1.0, t))
    return tuple(x + (y - x) * t for x, y in zip(a, b))


def ico(subdivisions):
    """A ball of triangles, radius 1, faces counter-clockwise seen from outside."""
    t = (1 + 5 ** 0.5) / 2
    verts = [norm(v) for v in ((-1, t, 0), (1, t, 0), (-1, -t, 0), (1, -t, 0), (0, -1, t), (0, 1, t), (0, -1, -t), (0, 1, -t), (t, 0, -1), (t, 0, 1), (-t, 0, -1), (-t, 0, 1))]
    faces = [(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8),
             (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)]
    for _ in range(subdivisions - 1):
        middles = {}

        def middle(a, b):
            key = (a, b) if a < b else (b, a)
            if key not in middles:
                middles[key] = len(verts)
                verts.append(norm(add(verts[a], verts[b])))
            return middles[key]

        out = []
        for a, b, c in faces:
            ab, bc, ca = middle(a, b), middle(b, c), middle(c, a)
            out += [(a, ab, ca), (b, bc, ab), (c, ca, bc), (ab, bc, ca)]
        faces = out
    return verts, faces


# ---------------------------------------------------------------- the meshes: lists of (3 corners, 3 colours with alpha)

def rock(subdivisions, seed, craters, lumpy):
    """A cratered rock. Its under side faces the air it falls through, so that side burns."""
    rng = random.Random(seed)
    verts, faces = ico(subdivisions)
    offset = (rng.uniform(-9, 9), rng.uniform(-9, 9), rng.uniform(-9, 9))
    holes = []
    while len(holes) < craters:
        d = norm((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0, 1)))
        wide = rng.choice((0.46, 0.34, 0.28, 0.22, 0.18, 0.18, 0.14))
        if all(length(sub(d, h[0])) > (wide + h[1]) * 0.75 for h in holes):
            holes.append((d, wide))
    kind, out = [], []             # per vertex: how deep in a crater (1 = middle), how much on a rim
    for d in verts:
        r = 1.0 + lumpy * noise(add(mul(d, 1.6), offset)) + lumpy * 0.45 * noise(add(mul(d, 4.1), offset)) + lumpy * 0.2 * noise(add(mul(d, 9.0), offset))
        deep = rim = 0.0
        for c, wide in holes:
            t = length(sub(d, c)) / wide
            if t < 1.0:
                r -= wide * 0.34 * (1.0 - t * t)
                deep = max(deep, 1.0 - t)
            elif t < 1.45:
                lift = 1.0 - abs(t - 1.18) / 0.27
                if lift > 0:
                    r += wide * 0.13 * lift
                    rim = max(rim, lift)
        out.append(mul(d, r))
        kind.append((deep, rim))

    seeds = [norm((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0, 1))) for _ in range(17)]
    tris = []
    for f in faces:
        a, b, c = (out[i] for i in f)
        n = norm(cross(sub(b, a), sub(c, a)))
        d = norm(mul(add(add(a, b), c), 1 / 3))
        heat = -d[1] * 0.65 - n[1] * 0.35          # 1 = straight down, into the fire
        deep = sum(kind[i][0] for i in f) / 3.0
        rim = sum(kind[i][1] for i in f) / 3.0
        near = sorted(length(sub(d, s)) for s in seeds)
        crack = near[1] - near[0] < (0.085 if subdivisions > 4 else 0.1)
        # flat bands of rock, lit by its own fire from below and a little by the sky from above
        if heat > 0.7:
            base = lin(170, 80, 42)
        elif heat > 0.35:
            base = lin(108, 58, 44)
        elif heat > -0.2:
            base = lin(76, 52, 50)
        else:
            base = lin(80, 66, 74) if n[1] * 0.7 + n[2] * 0.3 > 0.45 else lin(54, 43, 51)
        grain = 1.0 + 0.3 * noise(add(mul(d, 6.5), offset))
        col = tuple(min(1.0, x * grain) for x in base)
        if rim > 0.35:
            col = mix(col, lin(232, 128, 56) if heat > 0.1 else lin(116, 90, 90), 0.65)
        if deep > 0.3:
            col = mix(col, lin(34, 22, 26), 0.75)
        if deep > 0.6 and heat > -0.15:
            col = mix(lin(190, 58, 16), lin(255, 168, 52), heat)
        if crack and heat > -0.35:
            col = mix(lin(224, 66, 14), lin(255, 222, 110), heat * 1.2)
        if heat > 0.82 and noise(add(mul(d, 3.0), offset)) > 0.0:
            col = mix(col, lin(255, 196, 96), (heat - 0.82) * 5.0)
        tris.append(((a, b, c), [col + (1.0,)] * 3))
    return tris


def puff(seed):
    """A lumpy ball for fire, smoke, dust and cloud: light below, darker above, in flat bands. The game tints it."""
    rng = random.Random(seed)
    verts, faces = ico(3)
    offset = (rng.uniform(-9, 9), rng.uniform(-9, 9), rng.uniform(-9, 9))
    out = [mul(v, 1.0 + 0.6 * abs(noise(add(mul(v, 2.3), offset))) + 0.1 * noise(add(mul(v, 6.0), offset))) for v in verts]
    tris = []
    for f in faces:
        a, b, c = (out[i] for i in f)
        n = norm(cross(sub(b, a), sub(c, a)))
        heat = -n[1] + 0.35 * noise(add(mul(a, 1.7), offset))
        v = 1.0 if heat > 0.45 else 0.68 if heat > -0.1 else 0.44 if heat > -0.55 else 0.3
        tris.append(((a, b, c), [(v, v, v, 1.0)] * 3))
    return tris


def flame(seed):
    """Tongues of fire that stream up and away behind a falling rock of radius 1."""
    rng = random.Random(seed)
    tris = []
    sides, rings = 5, 6

    def tongue(foot, way, long, thick, hot):
        across = norm(cross(way, (0.3, 0.1, 0.95)))
        other = norm(cross(way, across))
        bend = add(mul(across, rng.uniform(-0.28, 0.28)), mul(other, rng.uniform(-0.28, 0.28)))
        loops, shades = [], []
        for i in range(rings + 1):
            s = i / rings
            centre = add(add(foot, mul(way, long * s)), mul(bend, long * s * s))
            radius = thick * (1.0 - s) ** 0.8 * (1.0 + 0.3 * math.sin(s * 9.0 + rng.uniform(0, 6)))
            loop = []
            for k in range(sides):
                a = 2 * math.pi * k / sides + s * 1.7
                loop.append(add(centre, mul(add(mul(across, math.cos(a)), mul(other, math.sin(a))), radius)))
            loops.append(loop)
            col = mix(lin(255, 214, 110), lin(255, 112, 24), s * 2.0) if s < 0.5 else mix(lin(255, 112, 24), lin(150, 18, 12), s * 2.0 - 1.0)
            shades.append(col + (hot * (1.0 - s) ** 1.3,))
        for i in range(rings):
            for k in range(sides):
                p, q, r, t = loops[i][k], loops[i][(k + 1) % sides], loops[i + 1][(k + 1) % sides], loops[i + 1][k]
                tris.append(((p, q, r), [shades[i], shades[i], shades[i + 1]]))
                tris.append(((p, r, t), [shades[i], shades[i + 1], shades[i + 1]]))

    for i in range(22):
        turn = 2 * math.pi * i / 22 + rng.uniform(-0.15, 0.15)
        height = rng.uniform(-0.25, 0.55)
        ring = math.sqrt(1 - height * height)
        foot = mul((math.cos(turn) * ring, height, math.sin(turn) * ring), rng.uniform(0.9, 1.02))
        way = norm((foot[0] * 0.22, 1.0, foot[2] * 0.22))
        tongue(foot, way, rng.uniform(1.3, 3.2), rng.uniform(0.16, 0.34), rng.uniform(0.55, 0.9))
    for i in range(6):
        foot = (rng.uniform(-0.5, 0.5), rng.uniform(0.7, 0.9), rng.uniform(-0.5, 0.5))
        tongue(foot, norm((foot[0] * 0.15, 1.0, foot[2] * 0.15)), rng.uniform(2.6, 4.2), rng.uniform(0.3, 0.5), 0.6)
    return tris


# ---------------------------------------------------------------- the files

def glb(path, name, tris):
    """One mesh called `name`, flat faces. A second, empty node keeps Godot's scene root apart from the mesh."""
    pos, nor, col = [], [], []
    for corners, colours in tris:
        a, b, c = corners
        n = norm(cross(sub(b, a), sub(c, a)))
        for p, k in zip(corners, colours):
            pos.append(p)
            nor.append(n)
            col.append(k)
    blob = b"".join(struct.pack("<3f", *p) for p in pos) + b"".join(struct.pack("<3f", *n) for n in nor) + b"".join(struct.pack("<4f", *c) for c in col)
    size = len(pos)
    doc = dict(asset=dict(version="2.0", generator="pipeline/madara/make_meteor.py"), scene=0, scenes=[dict(nodes=[0, 1])],
               nodes=[dict(name=name, mesh=0), dict(name="Root")],
               meshes=[dict(name=name, primitives=[dict(attributes=dict(POSITION=0, NORMAL=1, COLOR_0=2), material=0)])],
               materials=[dict(name="painted", pbrMetallicRoughness=dict(metallicFactor=0.0, roughnessFactor=1.0))],
               buffers=[dict(byteLength=len(blob))],
               bufferViews=[dict(buffer=0, byteOffset=0, byteLength=size * 12, target=34962), dict(buffer=0, byteOffset=size * 12, byteLength=size * 12, target=34962),
                            dict(buffer=0, byteOffset=size * 24, byteLength=size * 16, target=34962)],
               accessors=[dict(bufferView=0, componentType=5126, count=size, type="VEC3", min=[min(p[i] for p in pos) for i in range(3)], max=[max(p[i] for p in pos) for i in range(3)]),
                          dict(bufferView=1, componentType=5126, count=size, type="VEC3"), dict(bufferView=2, componentType=5126, count=size, type="VEC4")])
    text = json.dumps(doc, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    blob += b"\0" * (-len(blob) % 4)
    with open(path, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(text) + 8 + len(blob)))
        f.write(struct.pack("<II", len(text), 0x4E4F534A) + text)
        f.write(struct.pack("<II", len(blob), 0x004E4942) + blob)


def picture(path, things, wide=1280, high=960, scale=200.0):
    """things: [(tris, centre on screen in units, size, adds light)] seen from the front and a little below."""
    bg = lin(20, 16, 30)
    pix = [bg] * (wide * high)
    depth = [-1e9] * (wide * high)
    tip = math.radians(-14)

    def seen(p):
        y = p[1] * math.cos(tip) - p[2] * math.sin(tip)
        z = p[1] * math.sin(tip) + p[2] * math.cos(tip)
        return (p[0], y, z)

    for tris, (cx, cy), size, glows in things:
        for corners, colours in tris:
            a, b, c = (seen(mul(p, size)) for p in corners)
            pts = [(wide / 2 + (cx + p[0]) * scale, high / 2 - (cy + p[1]) * scale, p[2]) for p in (a, b, c)]
            area = (pts[1][0] - pts[0][0]) * (pts[2][1] - pts[0][1]) - (pts[2][0] - pts[0][0]) * (pts[1][1] - pts[0][1])
            if abs(area) < 1e-6 or (not glows and area > 0):
                continue
            for y in range(max(int(min(p[1] for p in pts)), 0), min(int(max(p[1] for p in pts)) + 1, high)):
                for x in range(max(int(min(p[0] for p in pts)), 0), min(int(max(p[0] for p in pts)) + 1, wide)):
                    w = []
                    for i in range(3):
                        p, q = pts[(i + 1) % 3], pts[(i + 2) % 3]
                        w.append(((q[0] - p[0]) * (y + 0.5 - p[1]) - (q[1] - p[1]) * (x + 0.5 - p[0])) / area)
                    if min(w) < 0:
                        continue
                    z = sum(k * p[2] for k, p in zip(w, pts))
                    i = y * wide + x
                    if z <= depth[i]:          # behind what is there already
                        continue
                    k = tuple(sum(w[n] * colours[n][j] for n in range(3)) for j in range(4))
                    if glows:
                        pix[i] = tuple(min(1.0, pix[i][j] + k[j] * k[3] * 0.8) for j in range(3))
                    else:
                        pix[i], depth[i] = k[:3], z

    def screen(c):
        return int(round(255 * (c * 12.92 if c <= 0.0031308 else 1.055 * c ** (1 / 2.4) - 0.055)))

    raw = b"".join(b"\0" + bytes(screen(v) for p in pix[y * wide:(y + 1) * wide] for v in p) for y in range(high))
    chunk = lambda tag, data: struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data))
    with open(path, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", wide, high, 8, 2, 0, 0, 0)) + chunk(b"IDAT", zlib.compress(raw, 6)) + chunk(b"IEND", b""))


def main():
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(os.path.dirname(PICTURE), exist_ok=True)
    made = dict(rock=rock(5, 11, 13, 0.2), chunk=rock(2, 4, 3, 0.42), flame=flame(7), puff=puff(5))
    for name, tris in made.items():
        glb(os.path.join(OUT, "meteor_%s.glb" % name), name.capitalize(), tris)
        print("WROTE meteor_%s.glb  %d faces" % (name, len(tris)))
    # the burning rock with its flames, the rock alone, a broken piece and the ball of fire and smoke
    picture(PICTURE, [(made["rock"], (-2.0, -0.9), 1.0, False), (made["flame"], (-2.0, -0.9), 1.0, True),
                      (made["rock"], (0.75, -0.9), 1.0, False), (made["chunk"], (2.6, -1.3), 0.45, False), (made["puff"], (2.5, 0.8), 0.55, False)])
    print("PICTURE " + PICTURE)


main()

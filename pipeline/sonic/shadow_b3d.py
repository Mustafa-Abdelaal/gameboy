#!/usr/bin/env python3
"""Shadow and Super Shadow from the Sonic World DX .b3d files to the two skins of Sonic (M17).

    python3 -I pipeline/sonic/shadow_b3d.py <folder with model.b3d, super.b3d and the textures> [--report]
    python3 -I pipeline/sonic/shadow_b3d.py <that folder> --anims <out.glb> h40/moves.json   (moves of super.b3d, H40)

Writes for each look, under assets/characters/sonic/skins/<look>_real/: the .glb (skeleton with blue Sonic's bone
names, so his bone map and every one of his clips fit), its .import file, the model scene, the colour pictures, the
shade strips and content/presentation/toon/sonic_<look>_toon.tres. The files are only read. Standard library only.

What it changes on the way (Blitz3D is left-handed, so one axis is mirrored and every triangle turned over):
- eyelid triangles are left out: the game they come from poses them in code, so in the file they are shut;
- the white balls under Super Shadow's shoes (the jet flame effect) are left out;
- the nose is pushed back into the muzzle, as repair.py does for blue Sonic;
- the see-through edges of the chest fur are laid over the body colour (the game's shader has no see-through);
- gold rings get a plain gold picture, and Super Shadow's pale fur is painted a brighter, warmer yellow.
"""
import collections
import json
import math
import os
import shutil
import struct
import sys
import zlib

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from b3d_reader import load  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(ROOT, "tools", "pipeline"))

HEIGHT = 0.989  # top of blue Sonic's spikes in his .glb, metres; soles at 0
NOSE_PUSH = 0.35  # share of the nose's own length it moves back into the face
FUR_SOLID = 2.5  # the chest fur is thin in the file (made to be drawn in layers), so it is thickened
NAMES = {"chr_Shadow_HD": "Reference", "HipsTranslate": "HipsTranslation", "hips": "Hips", "spine": "Spine",
         "chest": "Spine1", "neck": "Neck", "head": "Head"}
for side in "LR":
    for old, new in (("Shoulder", "Shoulder_"), ("arm", "UpperArm_"), ("forearm", "ForeArm_"), ("hand", "Hand_"),
                     ("hip", "Thigh_"), ("leg", "Calf_"), ("foot", "Foot_"), ("toe", "Toe_")):
        NAMES[old + side] = new + side

# look -> source file, brush name -> part
LOOKS = {
    "shadow": ("model.b3d", {"ShadowBody": "body", "ChestFur": "fur", "Cloth": "cloth", "EyeWhites": "white",
                             "Eyris": "eye", "GoldCuffs": "gold", "ShoeWhites": "shoe", "ShoeReds": "shoe",
                             "ShoeJets": "shoe"}),
    "supershadow": ("super.b3d", {"chr_shadow_body01_dif_HD_png": "body", "chr_shadow_fur_dif_HD_png": "fur",
                                  "chr_shadow_cloth_dif_HD_png": "cloth", "null_bmp": "white", "sha_eye_png": "eye",
                                  "unnamed": "gold", "chr_shadow_shoes_dif_HD_png": "shoe", "Material": "shoe",
                                  "Material1": "shoe", "Material2": None, "Material3": "body"}),
}
TEXTURES = {"body": "chr_shadow_body01_dif_HD.png", "fur": "chr_shadow_fur_dif_HD.png",
            "cloth": "chr_shadow_cloth_abd.png", "eye": "shadow_eye.png", "shoe": "chr_shadow_shoes_abd.png"}
SUPER_BODY = "chr_superahadow_body01_dif_HD.png"
FLAT = {"white": (245, 245, 245), "gold": (240, 188, 48)}
# part -> shade colour (warm light, cool light), ink width, edge light, shine
TOON = {"body": ((0.70, 0.66, 0.74), (0.66, 0.66, 0.80), 0.8, 0.55, 0.0),
        "fur": ((0.82, 0.80, 0.84), (0.74, 0.74, 0.86), 0.5, 0.3, 0.0),
        "cloth": ((0.78, 0.72, 0.78), (0.72, 0.70, 0.82), 0.8, 0.4, 0.0),
        "white": ((0.86, 0.82, 0.86), (0.82, 0.82, 0.90), 0.0, 0.0, 0.0),
        "eye": ((0.92, 0.90, 0.92), (0.88, 0.88, 0.94), 0.0, 0.0, 0.0),
        "gold": ((0.78, 0.58, 0.34), (0.70, 0.56, 0.44), 1.0, 0.3, 0.4),
        "shoe": ((0.76, 0.68, 0.74), (0.70, 0.68, 0.80), 1.0, 0.4, 0.0)}
SUPER_SHADE = ((0.92, 0.72, 0.52), (0.86, 0.70, 0.62))


def read_png(path, under=None):
    """(width, height, rgb). A see-through picture is laid over the colour `under`."""
    d = open(path, "rb").read()
    p, idat, palette, trns = 8, b"", b"", b""
    while p < len(d):
        n = struct.unpack(">I", d[p:p + 4])[0]
        t, body = d[p + 4:p + 8], d[p + 8:p + 8 + n]
        if t == b"IHDR":
            w, h, depth, kind, _, _, lace = struct.unpack(">IIBBBBB", body)
        elif t == b"PLTE":
            palette = body
        elif t == b"tRNS":
            trns = body
        elif t == b"IDAT":
            idat += body
        p += 12 + n
    assert depth == 8 and not lace, (path, depth, lace)
    c = {0: 1, 2: 3, 3: 1, 4: 2, 6: 4}[kind]
    raw, prev, out, q = zlib.decompress(idat), bytearray(w * c), bytearray(), 0
    for _ in range(h):
        f, line = raw[q], bytearray(raw[q + 1:q + 1 + w * c])
        q += 1 + w * c
        for i in range(w * c):
            a = line[i - c] if i >= c else 0
            b = prev[i]
            e = prev[i - c] if i >= c else 0
            if f == 1:
                line[i] = (line[i] + a) & 255
            elif f == 2:
                line[i] = (line[i] + b) & 255
            elif f == 3:
                line[i] = (line[i] + (a + b) // 2) & 255
            elif f == 4:
                g = a + b - e
                pa, pb, pc = abs(g - a), abs(g - b), abs(g - e)
                line[i] = (line[i] + (a if pa <= pb and pa <= pc else b if pb <= pc else e)) & 255
        out += line
        prev = line
    rgb = bytearray()
    for i in range(0, len(out), c):
        if kind == 3:
            rgb += palette[out[i] * 3:out[i] * 3 + 3]
        elif c <= 2:
            rgb += bytes([out[i]]) * 3
        else:
            px = out[i:i + 3]
            if c == 4 and under:
                a = min(1.0, out[i + 3] * FUR_SOLID / 255.0)
                px = bytes(int(px[j] * a + under[j] * (1.0 - a) + 0.5) for j in range(3))
            rgb += px
    return w, h, rgb


def write_png(path, w, h, rgb):
    def chunk(t, b):
        return struct.pack(">I", len(b)) + t + b + struct.pack(">I", zlib.crc32(t + b))
    rows = b"".join(b"\0" + bytes(rgb[y * w * 3:(y + 1) * w * 3]) for y in range(h))
    data = (b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0))
            + chunk(b"IDAT", zlib.compress(rows, 9)) + chunk(b"IEND", b""))
    with open(path, "wb") as f:
        f.write(data)
    return data


def golden(rgb):
    """The pale khaki fur painted a warm bright yellow; red stripes, the muzzle and dark lines stay."""
    for i in range(0, len(rgb), 3):
        r, g, b = rgb[i:i + 3]
        if g > 0.82 * r and g > b and g > 90:
            light = min(1.0, max(r, g) / 205.0)
            rgb[i:i + 3] = bytes((min(255, int(255 * light)), int(214 * light), int(62 * light)))
    return rgb


def body_colour(folder, look):
    """The body's commonest colour: what shows through the thin edges of the chest fur."""
    w, h, rgb = read_png(os.path.join(folder, SUPER_BODY if look == "supershadow" else TEXTURES["body"]))
    if look == "supershadow":
        rgb = golden(rgb)
    return collections.Counter(bytes(rgb[i:i + 3]) for i in range(0, len(rgb), 3)).most_common(1)[0][0]


def ramp(path, shade):
    """A 256 x 16 shade strip: the shade colour, turning white in the last eighth (what toon.gdshader reads)."""
    row = bytearray()
    for x in range(256):
        lit = max(0.0, (x - 224) / 31.0)
        base = 0.96 + 0.04 * x / 255.0
        row += bytes(int(255 * (s * base * (1 - lit) + lit)) for s in shade)
    write_png(path, 256, 16, row * 16)


def mul(a, b):
    return [[sum(a[i][k] * b[k][j] for k in range(4)) for j in range(4)] for i in range(4)]


def local(n):
    w, x, y, z = n["rot"]
    w = -w  # Blitz3D turns the other way round from glTF
    r = [[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
         [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
         [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]]
    s, t = n["scale"], n["pos"]
    return [[r[i][0] * s[0], r[i][1] * s[1], r[i][2] * s[2], t[i]] for i in range(3)] + [[0, 0, 0, 1]]


def quat(r):
    """(x, y, z, w) of a 3x3 rotation."""
    t = r[0][0] + r[1][1] + r[2][2]
    if t > 0:
        s = math.sqrt(t + 1) * 2
        q = [(r[2][1] - r[1][2]) / s, (r[0][2] - r[2][0]) / s, (r[1][0] - r[0][1]) / s, s / 4]
    else:
        i = max(range(3), key=lambda a: r[a][a])
        j, k = (i + 1) % 3, (i + 2) % 3
        s = math.sqrt(1 + r[i][i] - r[j][j] - r[k][k]) * 2
        q = [0, 0, 0, (r[k][j] - r[j][k]) / s]
        q[i], q[j], q[k] = s / 4, (r[j][i] + r[i][j]) / s, (r[k][i] + r[i][k]) / s
    n = math.sqrt(sum(v * v for v in q))
    return [v / n for v in q]


def read(source):
    """Nodes with world matrices, and the one mesh with four bone weights per vertex."""
    m = load(source)
    nodes, world = m["nodes"], []
    for n in nodes:
        world.append(local(n) if n["parent"] < 0 else mul(world[n["parent"]], local(n)))
    mesh = m["meshes"][0]
    weights = [[] for _ in mesh["v"]]
    for i, n in enumerate(nodes):
        for v, w in n["weights"]:
            if w > 0:
                weights[v].append((w, i))
    head = next(i for i, n in enumerate(nodes) if n["name"] == "head")
    for v, list_ in enumerate(weights):
        list_.sort(reverse=True)
        weights[v] = list_[:4] or [(1.0, head)]
    return m, nodes, world, mesh, weights


def key_at(keys, frames, frame, what):
    """The key value at `frame`: the keys on both sides of it, mixed."""
    if frame in frames:
        return keys[frame][what]
    before = [f for f in frames if f < frame]
    after = [f for f in frames if f > frame]
    a, b = (before or after)[-1 if before else 0], (after or before)[0 if after else -1]
    u = (frame - a) / (b - a) if b != a else 0.0
    va, vb = keys[a][what], keys[b][what]
    if what == "rot" and sum(x * y for x, y in zip(va, vb)) < 0:
        vb = [-x for x in vb]
    mixed = [x + (y - x) * u for x, y in zip(va, vb)]
    if what == "rot":
        size = math.sqrt(sum(x * x for x in mixed)) or 1.0
        mixed = [x / size for x in mixed]
    return mixed


def world_at(nodes, frame):
    """World matrices of every node at one frame of the file's single timeline."""
    world = []
    for n in nodes:
        posed = dict(n)
        for what in ("pos", "rot"):
            frames = sorted(f for f, k in n.get("values", {}).items() if what in k)
            if frames:
                posed[what] = key_at(n["values"], frames, frame, what)
        world.append(local(posed) if n["parent"] < 0 else mul(world[n["parent"]], local(posed)))
    return world


def bone_places(nodes, world, mirror, move):
    """(rotation 3x3, place) of every node, world, without scale, in the .glb's axes and size."""
    bones = []
    for w in world:
        cols = [[w[r][c] for r in range(3)] for c in range(3)]
        cols = [[v / math.sqrt(sum(x * x for x in col)) for v in col] for col in cols]
        rot = [[mirror[r] * cols[c][r] * mirror[c] for c in range(3)] for r in range(3)]
        bones.append((rot, move([w[r][3] for r in range(3)])))
    return bones


def node_local(nodes, bones, i):
    """(translation, rotation) of node i inside its parent. Node 0 holds the mesh and is left out."""
    rot, place = bones[i]
    parent = nodes[i]["parent"]
    if parent > 0:
        prot, pplace = bones[parent]
        d = [place[j] - pplace[j] for j in range(3)]
        place = [sum(prot[r][c] * d[r] for r in range(3)) for c in range(3)]
        rot = [[sum(prot[x][r] * rot[x][c] for x in range(3)) for c in range(3)] for r in range(3)]
    return place, quat(rot)


def build(look, folder, anims=None, anim_path=None):
    """The skin files of one look. With `anims` [(name, [(seconds, frame)])] instead: only one .glb at `anim_path`
    holding the skeleton, the mesh without pictures and those animations."""
    source, parts = LOOKS[look]
    m, nodes, world, mesh, weights = read(os.path.join(folder, source))
    names = [NAMES.get(n["name"], n["name"].replace("MouthReference_L", "MouthReference")) for n in nodes]
    at = {n["name"]: i for i, n in enumerate(nodes)}
    main = [nodes[w[0][1]]["name"] for w in weights]
    faces = {}  # part -> triangles
    dropped = {"eyelid": 0, "jet": 0}
    for tri, brush in mesh["tris"]:
        part = parts[m["brush"][brush][0]]
        if part is None:
            dropped["jet"] += 1
        elif all(main[v].startswith("EyeLid") for v in tri):
            dropped["eyelid"] += 1
        else:
            faces.setdefault(part, []).append(tri)
    used = sorted({v for tris in faces.values() for t in tris for v in t})
    pts = mesh["v"]
    forward = world[at["toeL"]][2][3] - world[at["footL"]][2][3]
    mirror = (-1, 1, 1) if forward > 0 else (1, 1, -1)  # face +Z, and his left stays at +X
    low, high = min(pts[v][1] for v in used), max(pts[v][1] for v in used)
    k = HEIGHT / (high - low)

    def move(p):
        return [mirror[0] * p[0] * k, (p[1] - low) * k, mirror[2] * p[2] * k]

    pos = {v: move(pts[v]) for v in used}
    nose = [v for v in used if main[v] == "Nose"]
    push = (max(pos[v][2] for v in nose) - min(pos[v][2] for v in nose)) * NOSE_PUSH
    for v in nose:
        pos[v][2] -= push

    bones = bone_places(nodes, world, mirror, move)

    normals = {v: [0.0, 0.0, 0.0] for v in used}
    shared = {}  # seam copies of a vertex share their normal
    for part, tris in faces.items():
        for i, (a, b, c) in enumerate(tris):
            tris[i] = (a, c, b)  # the mirror turned it inside out
            u = [pos[c][j] - pos[a][j] for j in range(3)]
            w = [pos[b][j] - pos[a][j] for j in range(3)]
            n = [u[1] * w[2] - u[2] * w[1], u[2] * w[0] - u[0] * w[2], u[0] * w[1] - u[1] * w[0]]
            for v in (a, b, c):
                s = shared.setdefault(tuple(round(x, 6) for x in pos[v]), [0.0, 0.0, 0.0])
                for j in range(3):
                    s[j] += n[j]
    for v in used:
        n = shared[tuple(round(x, 6) for x in pos[v])]
        size = math.sqrt(sum(x * x for x in n)) or 1.0
        normals[v] = [x / size for x in n]
    # which way do the triangles of the source face? Compare with the direction away from the body part's bone.
    out = sum(1 if sum(normals[v][j] * (pos[v][j] - bones[weights[v][0][1]][1][j]) for j in range(3)) > 0 else -1
              for v in used)
    if out < 0:
        normals = {v: [-x for x in n] for v, n in normals.items()}
        for tris in faces.values():
            tris[:] = [(a, c, b) for a, b, c in tris]

    dest = os.path.join(ROOT, "assets", "characters", "sonic", "skins", look + "_real")
    if anims is None:
        os.makedirs(dest, exist_ok=True)
    stem = "sonic_%s_real" % look
    pictures = {}
    for part in ([] if anims else faces):
        path = os.path.join(dest, "%s_%s.png" % (stem, part))
        if part in FLAT:
            pictures[part] = write_png(path, 4, 4, bytearray(FLAT[part]) * 16)
        else:
            src = os.path.join(folder, SUPER_BODY if look == "supershadow" and part == "body" else TEXTURES[part])
            w, h, rgb = read_png(src, body_colour(folder, look) if part == "fur" else None)
            if look == "supershadow" and part == "body":
                rgb = golden(rgb)
            pictures[part] = write_png(path, w, h, rgb)

    blob, views, accessors = bytearray(), [], []

    def accessor(data, ctype, kind, count, **more):
        while len(blob) % 4:
            blob.append(0)
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(data)})
        blob.extend(data)
        accessors.append(dict(bufferView=len(views) - 1, componentType=ctype, type=kind, count=count, **more))
        return len(accessors) - 1

    def floats(rows, kind, **more):
        return accessor(b"".join(struct.pack("<%df" % len(r), *r) for r in rows), 5126, kind, len(rows), **more)

    n_nodes = len(nodes) - 1  # node 0 is the mesh holder; bones are nodes 1.. -> gltf 0..
    gl = []
    for i in range(1, len(nodes)):
        place, turn = node_local(nodes, bones, i)
        node = {"name": names[i], "translation": place, "rotation": turn}
        kids = [j - 1 for j, n in enumerate(nodes) if n["parent"] == i]
        if kids:
            node["children"] = kids
        gl.append(node)
    inverse = []
    for i in range(1, len(nodes)):
        rot, place = bones[i]
        back = [-sum(rot[r][c] * place[r] for r in range(3)) for c in range(3)]
        inverse.append([rot[0][0], rot[0][1], rot[0][2], 0, rot[1][0], rot[1][1], rot[1][2], 0,
                        rot[2][0], rot[2][1], rot[2][2], 0, back[0], back[1], back[2], 1])
    ibm = floats(inverse, "MAT4")

    images, textures, materials, primitives = [], [], [], []
    for part, tris in faces.items():
        ids = sorted({v for t in tris for v in t})
        new = {v: i for i, v in enumerate(ids)}
        attributes = {
            "POSITION": floats([pos[v] for v in ids], "VEC3", min=[min(pos[v][j] for v in ids) for j in range(3)],
                               max=[max(pos[v][j] for v in ids) for j in range(3)]),
            "NORMAL": floats([normals[v] for v in ids], "VEC3"),
            "TEXCOORD_0": floats([mesh["uv"][v] for v in ids], "VEC2"),
            "JOINTS_0": accessor(b"".join(struct.pack("<4H", *([i - 1 for _, i in weights[v]] + [0] * 4)[:4])
                                          for v in ids), 5123, "VEC4", len(ids)),
            "WEIGHTS_0": floats([([w / sum(x for x, _ in weights[v]) for w, _ in weights[v]] + [0.0] * 4)[:4]
                                 for v in ids], "VEC4")}
        index = accessor(b"".join(struct.pack("<3H", *(new[v] for v in t)) for t in tris), 5123, "SCALAR",
                         len(tris) * 3)
        if anims:
            primitives.append({"attributes": attributes, "indices": index})
            continue
        while len(blob) % 4:
            blob.append(0)
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(pictures[part])})
        blob.extend(pictures[part])
        images.append({"bufferView": len(views) - 1, "mimeType": "image/png", "name": part})
        textures.append({"source": len(images) - 1})
        materials.append({"name": part, "pbrMetallicRoughness": {"baseColorTexture": {"index": len(textures) - 1},
                                                                  "metallicFactor": 0.0, "roughnessFactor": 0.8}})
        primitives.append({"attributes": attributes, "indices": index, "material": len(materials) - 1})

    mesh_name = "Shadow"
    gl.append({"name": mesh_name, "mesh": 0, "skin": 0})
    gl.append({"name": "Armature", "children": [len(gl) - 1, 0]})
    g = {"asset": {"version": "2.0", "generator": "pipeline/sonic/shadow_b3d.py", "extras": {"sonic_repair": 1}},
         "scene": 0, "scenes": [{"nodes": [len(gl) - 1]}], "nodes": gl,
         "meshes": [{"name": mesh_name, "primitives": primitives}],
         "skins": [{"joints": list(range(n_nodes)), "inverseBindMatrices": ibm, "skeleton": 0}],
         "materials": materials, "textures": textures, "images": images, "accessors": accessors,
         "bufferViews": views, "buffers": [{"byteLength": len(blob)}]}
    if anims:
        del g["materials"], g["textures"], g["images"]
        g["animations"] = []
        for name, keys in anims:
            frames = [f for _, f in keys]
            poses = [bone_places(nodes, world_at(nodes, f), mirror, move) for f in frames]
            times = accessor(b"".join(struct.pack("<f", t) for t, _ in keys), 5126, "SCALAR",
                             len(keys), min=[0.0], max=[keys[-1][0]])
            samplers, channels = [], []
            for i in range(1, len(nodes)):
                track = [node_local(nodes, p, i) for p in poses]
                for t in range(1, len(track)):  # keep each turn on the short way
                    if sum(x * y for x, y in zip(track[t - 1][1], track[t][1])) < 0:
                        track[t] = (track[t][0], [-x for x in track[t][1]])
                for path, column, kind in (("translation", 0, "VEC3"), ("rotation", 1, "VEC4")):
                    samplers.append({"input": times, "output": floats([row[column] for row in track], kind)})
                    channels.append({"sampler": len(samplers) - 1, "target": {"node": i - 1, "path": path}})
            g["animations"].append({"name": name, "samplers": samplers, "channels": channels})
        g["buffers"] = [{"byteLength": len(blob)}]
    text = json.dumps(g, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    blob += b"\0" * (-len(blob) % 4)
    glb = anim_path or os.path.join(dest, stem + ".glb")
    with open(glb, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(blob)))
        f.write(struct.pack("<I4s", len(text), b"JSON") + text)
        f.write(struct.pack("<I4s", len(blob), b"BIN\x00") + blob)

    total = sum(len(t) for t in faces.values())
    xs, zs = [p[0] for p in pos.values()], [p[2] for p in pos.values()]
    print("%s: source %d bones %d triangles, box %s" % (
        look, sum(n["bone"] for n in nodes), len(mesh["tris"]),
        [(round(min(p[j] for p in pts), 2), round(max(p[j] for p in pts), 2)) for j in range(3)]))
    print("  glb %d bones %d triangles (left out: %s), box x %.3f %.3f y %.3f %.3f z %.3f %.3f, mirror %s, outward %d"
          % (n_nodes, total, dropped, min(xs), max(xs), min(pos[v][1] for v in used),
             max(pos[v][1] for v in used), min(zs), max(zs), mirror, abs(out)))
    print("  Hand_L x %.3f, Toe_L z - Foot_L z %.3f, nose pushed %.3f, mean bone distance %.3f"
          % (bones[at["handL"]][1][0], bones[at["toeL"]][1][2] - bones[at["footL"]][1][2], push,
             sum(math.dist(pos[v], bones[weights[v][0][1]][1]) for v in used) / len(used)))
    if anims is None:
        project_files(look, dest, stem, glb, mesh_name, list(faces))


def project_files(look, dest, stem, glb, mesh_name, parts):
    """The .import (blue Sonic's bone map), the model scene, the toon strips and the toon preset."""
    os.chdir(ROOT)
    import pipeline  # tools/pipeline/pipeline.py: the same import settings `add-skin` writes
    rel = lambda p: os.path.relpath(p, ROOT).replace(os.sep, "/")
    with open("pipeline/sonic/bonemap.json") as f:
        bonemap = json.load(f)["map"]
    if not os.path.exists(glb + ".import"):
        with open(glb + ".import", "w") as f:
            f.write(pipeline.import_template(rel(glb), bonemap))
    scene = open("assets/characters/sonic/sonic_model.tscn").read()
    scene = scene.replace("res://assets/characters/sonic/sonic.glb", "res://" + rel(glb))
    scene = scene.split('\n[node name="MouthR"')[0].rstrip("\n") + "\n"
    with open(os.path.join(dest, stem + "_model.tscn"), "w") as f:
        f.write(scene)
    light = os.path.join(dest, stem + "_light.png")
    shutil.copyfile("assets/characters/madara/toon/lightmap_lit.png", light)

    head = ['[gd_resource type="Resource" script_class="ToonPreset" format=3]', "",
            '[ext_resource type="Script" path="res://game/content_types/toon_preset.gd" id="s_preset"]',
            '[ext_resource type="Script" path="res://game/content_types/toon_surface.gd" id="s_surface"]',
            '[ext_resource type="Texture2D" path="res://%s" id="light"]' % rel(light)]
    subs = []
    for i, part in enumerate(parts):
        warm, cool, ink, rim, shine = TOON[part]
        if look == "supershadow" and part == "body":
            warm, cool = SUPER_SHADE
        for tone, shade in (("warm", warm), ("cool", cool)):
            strip = os.path.join(dest, "%s_%s_%s.png" % (stem, part, tone))
            ramp(strip, shade)
            head.append('[ext_resource type="Texture2D" path="res://%s" id="%s_%s"]' % (rel(strip), part, tone))
        base = os.path.join(dest, "%s_%s.png" % (stem, part))
        head.append('[ext_resource type="Texture2D" path="res://%s" id="%s"]' % (rel(base), part))
        eight = lambda v: ", ".join(["%g" % v] * 8)
        subs.append("\n".join([
            '[sub_resource type="Resource" id="s%d"]' % i, 'script = ExtResource("s_surface")',
            'mesh_name = "%s"' % mesh_name, "surface_index = %d" % i, "kind = 0", 'base = ExtResource("%s")' % part,
            'light_map = ExtResource("light")', 'ramp_warm = ExtResource("%s_warm")' % part,
            'ramp_cool = ExtResource("%s_cool")' % part, "spec_shininess = PackedFloat32Array(%s)" % eight(10),
            "spec_roughness = PackedFloat32Array(%s)" % eight(0.3 if shine else 0.02),
            "spec_strength = PackedFloat32Array(%s)" % eight(shine), "rim_strength = %g" % rim,
            "outline_width = %g" % ink, "outline_color = Color(0.09, 0.07, 0.1, 1)"]))
    body = ["[resource]", 'script = ExtResource("s_preset")', 'id = "sonic_%s_toon"' % look, 'head_bone = &"Head"',
            "head_forward_axis = Vector3(0, 0, 1)", "head_right_axis = Vector3(-1, 0, 0)", "outline_enabled = true",
            "outline_width_px = 2", "outline_z_push = 0.004", "rim_width = 0.25",
            'surfaces = Array[ExtResource("s_surface")]([%s])'
            % ", ".join('SubResource("s%d")' % i for i in range(len(parts)))]
    with open("content/presentation/toon/sonic_%s_toon.tres" % look, "w") as f:
        f.write("\n".join(head) + "\n\n" + "\n\n".join(subs) + "\n\n" + "\n".join(body) + "\n")


def sequences(path):
    """(frames a second, {name: (first, last)}) from the file's ANIM and SEQS blocks."""
    d = open(path, "rb").read()
    fps = struct.unpack_from("<f", d, d.index(b"ANIM\x0c\0\0\0") + 16)[0]
    found, at = {}, d.find(b"SEQS")
    while at >= 0:
        end = d.index(b"\0", at + 8)
        found[d[at + 8:end].decode("latin1")] = struct.unpack_from("<2i", d, end + 1)
        at = d.find(b"SEQS", end)
    return fps, found


def chains(spec, fps, seqs):
    """h40/moves.json -> [(clip name, [(seconds, frame)])]; prints each clip's length and hit times."""
    out = []
    for name, clip in spec["clips"].items():
        keys, starts, at = [], [], 0.0
        for seq, speed, hold in clip["parts"]:
            first, last = seqs[seq]
            at += spec["gap"] if keys else 0.0
            starts.append((at, speed))
            keys += [(at + (f - first) / fps / speed, f) for f in range(first, last + 1)]
            at = keys[-1][0]
            if hold:
                at += hold
                keys.append((at, last))
        hits = [round(starts[i][0] + t / starts[i][1], 2) for i, t in clip.get("hits", [])]
        print("  %-24s %.2f s  hits %s" % (name, at, hits))
        out.append((name, keys))
    return out


if __name__ == "__main__":
    src_folder = os.path.abspath(sys.argv[1])
    if "--anims" in sys.argv:  # --anims out.glb moves.json
        at = sys.argv.index("--anims")
        with open(sys.argv[at + 2]) as f:
            spec = json.load(f)
        clips = chains(spec, *sequences(os.path.join(src_folder, LOOKS["supershadow"][0])))
        build("supershadow", src_folder, clips, os.path.abspath(sys.argv[at + 1]))
        sys.exit(0)
    for name in LOOKS:
        build(name, src_folder)

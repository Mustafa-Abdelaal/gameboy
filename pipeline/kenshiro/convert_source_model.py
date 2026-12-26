"""Kenshiro's original file (a Blender-made .dae: one skeleton, 116 skinned pieces, 9 pictures) to one .glb.

Usage: python3 -I convert_source_model.py <Kenshiro.dae> <out.glb>
(the .dae lies in inbox/PlayStation 4 - Fist of the North Star_ Lost Paradise - Characters - Kenshiro (Default)/, its pictures beside it)

What it changes on the way:
- Z up, looking along +Y becomes Y up, looking along +Z. Size stays (metres, 1.89 m with the hair).
- The low-detail copies ([l3]...) and the two see-through eye layers (gloss and soft shadow) are left out: our drawing style has
  no see-through layers, so they would hide the iris.
- All hair strands become one piece; the other pieces keep their names (the style settings use them).
- The hips become the first bone, with the spine under them, and the point they turn around moves down to just above the legs.
- Face bones get plain names that end in _L / _R (`_eyelid_l_n` -> `eyelid_L`), which tools/anim/face_bones.gd needs.
- Lash and hair strips keep their see-through pictures: the game cuts them out (`piece_cut` in manifest.json).
"""
import json
import math
import os
import re
import struct
import sys
import xml.etree.ElementTree as ET

NS = "{http://www.collada.org/2005/11/COLLADASchema}"
IDENTITY = [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]
LEAVE_OUT = re.compile(r"^\[l3\]|eye_shadow|eyelens")
HAIR = re.compile(r"ns_hair")
HIPS, SPINE = "ketu_c_n", "kosi_c_n"
HIPS_ABOVE_LEGS = 0.04  # metres


def floats(text):
    return [float(x) for x in text.split()]


def mul(a, b):
    return [sum(a[i * 4 + k] * b[k * 4 + j] for k in range(4)) for i in range(4) for j in range(4)]


def point(m, p, w=1.0):
    return [m[i * 4] * p[0] + m[i * 4 + 1] * p[1] + m[i * 4 + 2] * p[2] + m[i * 4 + 3] * w for i in range(3)]


def unit(v):
    d = math.sqrt(sum(c * c for c in v)) or 1.0
    return [c / d for c in v]


def turned(v):
    return [-v[0], v[2], v[1]]


def rigid(rows, pos):
    return [*rows[0], pos[0], *rows[1], pos[1], *rows[2], pos[2], 0, 0, 0, 1]


def rigid_inverse(m):
    rows = [[m[j * 4 + i] for j in range(3)] for i in range(3)]
    return rigid(rows, [-sum(rows[i][k] * m[k * 4 + 3] for k in range(3)) for i in range(3)])


def quaternion(m):
    a, b, c, d, e, f, g, h, i = m[0], m[1], m[2], m[4], m[5], m[6], m[8], m[9], m[10]
    t = a + e + i
    if t > 0:
        s = math.sqrt(t + 1) * 2
        q = [(h - f) / s, (c - g) / s, (d - b) / s, s / 4]
    elif a > e and a > i:
        s = math.sqrt(1 + a - e - i) * 2
        q = [s / 4, (b + d) / s, (c + g) / s, (h - f) / s]
    elif e > i:
        s = math.sqrt(1 + e - a - i) * 2
        q = [(b + d) / s, s / 4, (f + h) / s, (c - g) / s]
    else:
        s = math.sqrt(1 + i - a - e) * 2
        q = [(c + g) / s, (f + h) / s, s / 4, (d - b) / s]
    return unit(q)


def source(parent, ref):
    s = next(x for x in parent.findall(NS + "source") if x.get("id") == ref.lstrip("#"))
    names = s.find(NS + "Name_array")
    if names is not None:
        return names.text.split()
    stride = int(s.find(NS + "technique_common/" + NS + "accessor").get("stride", "1"))
    a = floats(s.find(NS + "float_array").text)
    return [a[i:i + stride] for i in range(0, len(a), stride)]


def inputs(element):
    out = {}
    for x in element.findall(NS + "input"):
        out.setdefault(x.get("semantic"), (x.get("source"), int(x.get("offset", "0"))))
    return out


def plain_name(name):
    """`_eyelid_l_n` -> `eyelid_L`, `_jaw_c_n` -> `jaw`, `_lip_top_c_n` -> `lip_top`; body bones keep their names."""
    if not name.startswith("_"):
        return name
    return re.sub(r"_c$", "", re.sub(r"_([lr])$", lambda m: "_" + m.group(1).upper(), re.sub(r"_n$", "", name[1:])))


def read_skeleton(root):
    """{name: (parent name or None, world matrix in glTF directions)}, parents first."""
    joints = {}

    def walk(node, world, parent):
        m = node.find(NS + "matrix")
        if m is not None:
            world = mul(world, floats(m.text))
        if node.get("type") == "JOINT":
            name = node.get("sid") or node.get("name")
            columns = [turned(unit([world[i * 4 + j] for i in range(3)])) for j in range(3)]
            joints[name] = (parent, rigid([[columns[j][i] for j in range(3)] for i in range(3)],
                                          turned([world[3], world[7], world[11]])))
            parent = name
        for child in node.findall(NS + "node"):
            walk(child, world, parent)

    for n in root.find(NS + "library_visual_scenes/" + NS + "visual_scene").findall(NS + "node"):
        walk(n, IDENTITY, None)
    return joints


def read_weights(skin):
    """Per vertex: up to four (weight, bone name), adding up to 1."""
    w = skin.find(NS + "vertex_weights")
    winputs = inputs(w)
    names = source(skin, inputs(skin.find(NS + "joints"))["JOINT"][0])
    values = [x[0] for x in source(skin, winputs["WEIGHT"][0])]
    pairs = [int(x) for x in w.find(NS + "v").text.split()]
    step = 1 + max(o for _, o in winputs.values())
    out, at = [], 0
    for count in (int(x) for x in w.find(NS + "vcount").text.split()):
        got = []
        for _ in range(count):
            got.append((values[pairs[at + winputs["WEIGHT"][1]]], names[pairs[at + winputs["JOINT"][1]]]))
            at += step
        got = sorted((g for g in got if g[0] > 0), reverse=True)[:4]
        total = sum(g[0] for g in got)
        out.append([(g[0] / total, g[1]) for g in got])
    return out


def main(src, dst):
    root = ET.parse(src).getroot()
    joints = read_skeleton(root)
    titles = {n.find(NS + "instance_controller").get("url").lstrip("#"): n.get("name")
              for n in root.iter(NS + "node") if n.find(NS + "instance_controller") is not None}
    geometries = {g.get("id"): g.find(NS + "mesh") for g in root.iter(NS + "geometry")}
    effects = {}  # material id -> picture file
    pictures = {i.get("id"): i.find(NS + "init_from").text for i in root.iter(NS + "image")}
    for m in root.iter(NS + "material"):
        effect = next(e for e in root.iter(NS + "effect") if e.get("id") == m.find(NS + "instance_effect").get("url").lstrip("#"))
        image = next((x.text for x in effect.iter(NS + "init_from") if x.text in pictures), None)
        effects[m.get("id")] = os.path.basename(pictures[image].replace("%20", " ")) if image else None

    pieces = {}  # name -> {picture: [corner rows, triangle indices]}
    for controller in root.iter(NS + "controller"):
        title = titles[controller.get("id")]
        if LEAVE_OUT.search(title):
            continue
        skin = controller.find(NS + "skin")
        mesh = geometries[skin.get("source").lstrip("#")]
        bsm = floats(skin.find(NS + "bind_shape_matrix").text)
        spots = [turned(point(bsm, p)) for p in source(mesh, inputs(mesh.find(NS + "vertices"))["POSITION"][0])]
        weights = read_weights(skin)
        name = "[l0]ns_hair" if HAIR.search(title) else title
        for tri in mesh.findall(NS + "triangles"):
            if not int(tri.get("count")):
                continue
            tin = inputs(tri)
            step = 1 + max(int(x.get("offset", "0")) for x in tri.findall(NS + "input"))
            normals, uvs = source(mesh, tin["NORMAL"][0]), source(mesh, tin["TEXCOORD"][0])
            p = [int(x) for x in tri.find(NS + "p").text.split()]
            rows, order = pieces.setdefault(name, {}).setdefault(effects[tri.get("material")], ([], []))
            seen = {}
            for i in range(0, len(p), step):
                v, n, t = (p[i + tin[k][1]] for k in ("VERTEX", "NORMAL", "TEXCOORD"))
                if (v, n, t) not in seen:
                    seen[v, n, t] = len(rows)
                    rows.append((spots[v], unit(turned(point(bsm, normals[n], 0.0))), [uvs[t][0], 1 - uvs[t][1]], weights[v]))
                order.append(seen[v, n, t])

    low = min(r[0][1] for groups in pieces.values() for rows, _ in groups.values() for r in rows)

    # skeleton: hips first, the spine under them, only bones that move something (or hold one that does)
    parent = {n: j[0] for n, j in joints.items()}
    world = {n: rigid([j[1][0:3], j[1][4:7], j[1][8:11]], [j[1][3], j[1][7] - low, j[1][11]]) for n, j in joints.items()}
    parent[HIPS], parent[SPINE] = None, HIPS
    legs = [m[7] for n, m in world.items() if re.fullmatch(r"asi1_[lr]_n", n)]
    world[HIPS][7] = max(legs) + HIPS_ABOVE_LEGS
    keep = set()
    for name in {b for groups in pieces.values() for rows, _ in groups.values() for r in rows for _, b in r[3]}:
        while name is not None:
            keep.add(name)
            name = parent[name]
    order_of = [HIPS]
    while len(order_of) < len(keep):
        order_of += [n for n in joints if n in keep and n not in order_of and parent[n] in order_of]
    index = {n: i for i, n in enumerate(order_of)}

    blob, views, accessors = bytearray(), [], []

    def view(data, target=None):
        blob.extend(b"\0" * (-len(blob) % 4))
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(data)} | ({"target": target} if target else {}))
        blob.extend(data)
        return len(views) - 1

    def accessor(rows, fmt, component, kind, target=34962, minmax=False):
        a = {"bufferView": view(b"".join(struct.pack("<" + fmt, *r) for r in rows), target),
             "componentType": component, "count": len(rows), "type": kind}
        if minmax:
            a["min"], a["max"] = ([f(r[i] for r in rows) for i in range(len(rows[0]))] for f in (min, max))
        accessors.append(a)
        return len(accessors) - 1

    images, textures, materials, material_of = [], [], [], {}
    nodes, meshes = [{"name": "Armature", "children": [1 + len(pieces)]}], []
    for name in sorted(pieces):
        primitives = []
        for picture, (rows, order) in pieces[name].items():
            if picture not in material_of:
                with open(os.path.join(os.path.dirname(src), picture), "rb") as f:
                    images.append({"name": os.path.splitext(picture)[0], "mimeType": "image/png", "bufferView": view(f.read())})
                textures.append({"source": len(images) - 1})
                materials.append({"name": re.sub(r"out$", "", images[-1]["name"]), "doubleSided": True, "pbrMetallicRoughness": {
                    "baseColorTexture": {"index": len(textures) - 1}, "metallicFactor": 0.0, "roughnessFactor": 1.0}})
                material_of[picture] = len(materials) - 1
            padded = [r[3] + [(0.0, order_of[0])] * (4 - len(r[3])) for r in rows]
            primitives.append({"material": material_of[picture], "attributes": {
                "POSITION": accessor([[r[0][0], r[0][1] - low, r[0][2]] for r in rows], "3f", 5126, "VEC3", minmax=True),
                "NORMAL": accessor([r[1] for r in rows], "3f", 5126, "VEC3"),
                "TEXCOORD_0": accessor([r[2] for r in rows], "2f", 5126, "VEC2"),
                "JOINTS_0": accessor([[index[g[1]] for g in w] for w in padded], "4H", 5123, "VEC4"),
                "WEIGHTS_0": accessor([[g[0] for g in w] for w in padded], "4f", 5126, "VEC4"),
            }, "indices": accessor([[i] for i in order], "I", 5125, "SCALAR", 34963)})
        nodes.append({"name": name, "mesh": len(meshes), "skin": 0})
        meshes.append({"name": name, "primitives": primitives})

    first = len(nodes)
    for name in order_of:
        up = parent[name]
        local = world[name] if up is None else mul(rigid_inverse(world[up]), world[name])
        nodes.append({"name": plain_name(name), "translation": [local[3], local[7], local[11]], "rotation": quaternion(local)})
        if up is not None:
            nodes[first + index[up]].setdefault("children", []).append(first + index[name])
    bind = accessor([[m[r * 4 + c] for c in range(4) for r in range(4)] for m in (rigid_inverse(world[n]) for n in order_of)],
                    "16f", 5126, "MAT4", None)

    gltf = {"asset": {"version": "2.0", "generator": "pipeline/kenshiro/convert_source_model.py"}, "scene": 0,
            "scenes": [{"nodes": list(range(first))}], "nodes": nodes, "meshes": meshes,
            "skins": [{"joints": [first + i for i in range(len(order_of))], "inverseBindMatrices": bind, "skeleton": first}],
            "materials": materials, "textures": textures, "images": images,
            "accessors": accessors, "bufferViews": views, "buffers": [{"byteLength": len(blob)}]}
    text = json.dumps(gltf).encode()
    text += b" " * (-len(text) % 4)
    blob.extend(b"\0" * (-len(blob) % 4))
    with open(dst, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(text) + len(blob)))
        f.write(struct.pack("<II", len(text), 0x4E4F534A) + text + struct.pack("<II", len(blob), 0x004E4942) + bytes(blob))
    height = max(r[0][1] for groups in pieces.values() for rows, _ in groups.values() for r in rows) - low
    print("pieces %d, bones %d, triangles %d, height %.3f m" % (len(pieces), len(order_of), sum(
        accessors[p["indices"]]["count"] for m in meshes for p in m["primitives"]) // 3, height))
    print("bones:", " ".join("%s<%s" % (plain_name(n), plain_name(parent[n] or "-")) for n in order_of))


main(*sys.argv[1:3])

#!/usr/bin/env python3
"""Turn the downloaded .dae of Jotaro or of his stand Star Platinum into a .glb Blender and Godot can open.

  uv run --with numpy --with pillow python -I pipeline/jotaro/convert_model.py <jotaro|star_platinum> <the .dae> <out.glb> <height in metres>

The numbers are read straight from the file (nothing from the download is run): the points, the pictures' places, the bones
where the skin says they are. A .dae of this pack is 12 to 15 pieces on one skeleton whose bones are called joint0, joint1 ...;
the .glb has their real names without the model's own beginning ("l_upperarm"), one mesh "Face" and one per other piece.
The .glb is in metres, Y up, facing +Z, standing on Y = 0.
"""
import io, json, struct, sys
import xml.etree.ElementTree as ET
from pathlib import Path
import numpy as np
from PIL import Image

NS = "{http://www.collada.org/2005/11/COLLADASchema}"
AXES = np.array([[1, 0, 0], [0, 0, 1], [0, -1, 0]], float)  # Max: Z up, facing -Y. glTF: Y up, facing +Z.
# geometry of the file: (mesh, material). A piece that is not named here is left out: the clear shells in front of the
# eyes, whose picture is not in the download.
PIECES = {
    "jotaro": ("_jtr01t0_", {
        "body_1": ("Coat", "coat"), "body_2": ("Shirt", "shirt"), "body_3": ("Hands", "hands"), "body_4": ("Belt", "belt"),
        "face_1": ("Cap", "cap_badge"), "face_2": ("Cap", "cap_hair"), "face_3": ("Face", "eyelash"), "face_4": ("Face", "face"),
        "lower_teeth_1": ("Face", "teeth"), "upper_teeth_1": ("Face", "teeth"), "tongue_1": ("Face", "teeth"),
        "eye_l_Layer_2": ("Eyes", "eyes"), "eye_r_Layer_2": ("Eyes", "eyes")}),
    "star_platinum": ("_stp01t0_", {
        "body_1": ("Body", "body"), "body_2": ("Cloth", "cloth"), "body_3": ("Armour", "armour"),
        "face_1": ("Face", "face"), "face_2": ("Hair", "hair"),
        "lower_teeth_1": ("Face", "teeth"), "upper_teeth_1": ("Face", "teeth"), "tongue_1": ("Face", "teeth"),
        "eye_l_Layer_2": ("Eyes", "eyes"), "eye_r_Layer_2": ("Eyes", "eyes")}),
}

# Face shapes: a face shape is a saved second position of the face. The model has no shapes but it has face bones, so each
# shape is the face with these bones moved: millimetres to the outside of the face, up, forward. A name without l_ or r_ is
# meant for both sides.
SHAPES = {"jotaro": {
    "Blink": {"eye_02": (0, -9, 2), "eye_03": (0, -11, 2.5), "eye_04": (0, -9, 2), "eye_01": (0, -3, 1), "eye_08": (0, -3, 1), "eye_05": (0, 1, 1), "eye_06": (0, 1, 1), "eye_07": (0, 1, 1)},
    "Eyes_Narrow": {"eye_02": (0, -3.5, .8), "eye_03": (0, -4, 1), "eye_04": (0, -3, .8), "eye_05": (0, 1.5, .4), "eye_06": (0, 2, .4), "eye_07": (0, 1.5, .4)},
    "Eyes_Wide": {"eye_02": (0, 2.5, 0), "eye_03": (0, 3, 0), "eye_04": (0, 2.5, 0), "eye_05": (0, -1, 0), "eye_06": (0, -1.5, 0), "eye_07": (0, -1, 0)},
    "Brows_Stern": {"mayu_01": (-2, -5, 1.5), "mayu_02": (-1, -4, 1), "mayu_03": (0, -1.5, 0), "mayu_04": (0, 1, 0), "mayu_05": (0, 2, 0)},
    "Brows_Pain": {"mayu_01": (-1.5, 3, 0), "mayu_02": (-1, 1, 0), "mayu_03": (0, -2, 0), "mayu_04": (0, -4, 0), "mayu_05": (0, -4, 0)},
    "Mouth_Open": {"c_lip_10": (0, -19, -3), "lip_05": (0, -18, -3), "lip_06": (0, -16, -2), "lip_07": (-1, -11, -1), "lip_04": (-2, -5, 0), "c_lip_00": (0, 3, 0), "lip_01": (0, 3, 0), "lip_02": (0, 2.5, 0),
                   "lip_03": (-1, 0, 0), "jaw": (0, -17, -3), "lower_teeth": (0, -15, -3), "tongue01": (0, -13, -3), "cheek_02": (0, -7, -1), "upper_teeth": (0, 1, 0)},
    "Mouth_Grit": {"c_lip_10": (0, -6, -1), "lip_05": (0, -6, -1), "lip_06": (1, -5.5, -1), "lip_07": (3, -4, -2), "lip_04": (5, -1, -3), "c_lip_00": (0, 3, 0), "lip_01": (0, 3.5, 0), "lip_02": (1, 3.5, 0),
                   "lip_03": (3, 2, -1.5), "jaw": (0, -2, 0), "upper_teeth": (0, -1, 2), "lower_teeth": (0, 0, 2)},
    "Mouth_Frown": {"lip_04": (1, -4, -.5), "lip_03": (.5, -2, 0), "lip_07": (.5, -2, 0)},
    "Mouth_Smirk": {"l_lip_04": (3, 4, -1.5), "l_lip_03": (2, 2.5, -.5), "l_lip_07": (2, 2.5, -.5)},
}}


def tag(e, path):
    return e.findall("/".join(NS + p for p in path.split("/")))


def table(parent, ref):
    s = next(x for x in tag(parent, "source") if x.get("id") == ref[1:])
    names = s.find(NS + "Name_array")
    if names is not None:
        return names.text.split()
    step = int(s.find(f"{NS}technique_common/{NS}accessor").get("stride", 1))
    return np.array(s.find(NS + "float_array").text.split(), float).reshape(-1, step)


def ins(e):
    return {x.get("semantic"): (x.get("source"), int(x.get("offset", 0))) for x in tag(e, "input")}


def whole(e):
    return np.array(e.text.split(), int)


def unit(a):
    return a / np.maximum(np.linalg.norm(a, axis=-1, keepdims=True), 1e-9)


class Glb:
    def __init__(self):
        self.bin = bytearray()
        self.j = dict(asset={"version": "2.0", "generator": "gameboy pipeline/jotaro/convert_model.py"}, scene=0, scenes=[{"nodes": []}],
                      nodes=[], meshes=[], accessors=[], bufferViews=[], materials=[], textures=[], images=[], samplers=[{}])
        self.pictures = {}

    def view(self, data):
        self.bin += b"\0" * (-len(self.bin) % 4)
        self.j["bufferViews"].append({"buffer": 0, "byteOffset": len(self.bin), "byteLength": len(data)})
        self.bin += data
        return len(self.j["bufferViews"]) - 1

    def data(self, a, kind, box=False):
        row = {"bufferView": self.view(a.tobytes()), "componentType": {"f4": 5126, "u4": 5125, "u2": 5123}[a.dtype.str[1:]], "count": len(a), "type": kind}
        if box:
            row["min"], row["max"] = a.min(0).tolist(), a.max(0).tolist()
        self.j["accessors"].append(row)
        return len(self.j["accessors"]) - 1

    def picture(self, path):
        if path not in self.pictures:
            image, png = Image.open(path), io.BytesIO()
            image.convert("RGBA" if "eyelash" in path.name else "RGB").save(png, "PNG")
            self.j["images"].append({"name": path.stem, "mimeType": "image/png", "bufferView": self.view(png.getvalue())})
            self.j["textures"].append({"source": len(self.j["images"]) - 1, "sampler": 0})
            self.pictures[path] = len(self.j["textures"]) - 1
        return self.pictures[path]

    def material(self, name, path):
        for i, m in enumerate(self.j["materials"]):
            if m["name"] == name:
                return i
        m = {"name": name, "doubleSided": True, "pbrMetallicRoughness": {"baseColorTexture": {"index": self.picture(path)}, "metallicFactor": 0, "roughnessFactor": 0.9}}
        if name == "eyelash":
            m.update(alphaMode="MASK", alphaCutoff=0.5)
        self.j["materials"].append(m)
        return len(self.j["materials"]) - 1

    def save(self, path):
        self.bin += b"\0" * (-len(self.bin) % 4)
        self.j["buffers"] = [{"byteLength": len(self.bin)}]
        js = json.dumps(self.j).encode()
        js += b" " * (-len(js) % 4)
        path.write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(js) + len(self.bin)) + struct.pack("<I4s", len(js), b"JSON") + js + struct.pack("<I4s", len(self.bin), b"BIN\0") + self.bin)


def quaternion(m):
    """x, y, z, w of a turn matrix."""
    k = np.array([[m[0, 0] - m[1, 1] - m[2, 2], 0, 0, 0], [m[0, 1] + m[1, 0], m[1, 1] - m[0, 0] - m[2, 2], 0, 0],
                  [m[0, 2] + m[2, 0], m[1, 2] + m[2, 1], m[2, 2] - m[0, 0] - m[1, 1], 0], [m[2, 1] - m[1, 2], m[0, 2] - m[2, 0], m[1, 0] - m[0, 1], np.trace(m)]])
    return np.linalg.eigh(k)[1][:, -1]


def shape_moves(shape, bone_names):
    """How far each bone goes in metres, for a shape of SHAPES."""
    out = np.zeros((len(bone_names), 3))
    for name, (outward, up, forward) in shape.items():
        for full, side in ((name, 1 if name.startswith("l_") else 0), ("l_" + name, 1), ("r_" + name, -1)):
            if full in bone_names:
                out[bone_names.index(full)] = np.array([outward * side, up, forward]) / 1000
    return out


def main(who, dae, out, height):
    beginning, wanted = PIECES[who]
    root = ET.parse(dae).getroot()
    images = {i.get("id"): i.find(NS + "init_from").text for i in root.iter(NS + "image")}
    picture_of = {}
    for e in root.iter(NS + "effect"):
        picture_of[e.get("id")] = images[next(e.iter(NS + "surface")).find(NS + "init_from").text]
    effect_of = {m.get("id"): m.find(NS + "instance_effect").get("url")[1:] for m in root.iter(NS + "material")}
    controllers = {c.get("id"): c.find(NS + "skin").get("source")[1:] for c in root.iter(NS + "controller")}
    worn = {}  # geometry: its picture (each piece has its own list of what the material names in it stand for)
    for use in root.iter(NS + "instance_controller"):
        worn[controllers[use.get("url")[1:]]] = picture_of[effect_of[next(use.iter(NS + "instance_material")).get("target")[1:]]]
    skins = {c.find(NS + "skin").get("source")[1:]: c.find(NS + "skin") for c in root.iter(NS + "controller")}
    geometry = {g.get("id").removeprefix("geom-" + beginning): g for g in root.iter(NS + "geometry")}

    # the bones, parents first, where the skin says they were when the points were tied to them
    names, parent = {}, {}

    def walk(node, above):
        if node.get("type") == "JOINT":
            names[node.get("sid")], parent[node.get("sid")] = node.get("name"), above
            above = node.get("sid")
        for child in tag(node, "node"):
            walk(child, above)

    for n in tag(root, "library_visual_scenes/visual_scene/node"):
        walk(n, None)
    skin = next(iter(skins.values()))
    ties = ins(skin.find(NS + "joints"))
    bones = table(skin, ties["JOINT"][0])
    assert set(bones) == set(names), "the skin does not name every bone"
    bones = list(names)
    bind = {n: np.linalg.inv(m.reshape(4, 4)) for n, m in zip(table(skin, ties["JOINT"][0]), table(skin, ties["INV_BIND_MATRIX"][0]))}

    points = {k: table(g.find(NS + "mesh"), ins(g.find(f"{NS}mesh/{NS}vertices"))["POSITION"][0]) @ AXES.T for k, g in geometry.items()}
    for row in ("lower_teeth", "upper_teeth"):  # their points are counted from their own bone, not from the floor
        bone = next(b for b in bones if names[b] == beginning + row)
        points[row + "_1"] = points[row + "_1"] + AXES @ bind[bone][:3, 3]
    low = min(points[k][:, 1].min() for k in wanted)
    size = height / (max(points[k][:, 1].max() for k in wanted) - low)
    place = lambda p: (p - [0, low, 0]) * size
    world = {}
    for b in bones:
        m = np.eye(4)
        m[:3, :3], m[:3, 3] = AXES @ unit(bind[b][:3, :3].T).T, place(AXES @ bind[b][:3, 3])
        world[b] = m

    glb = Glb()
    for i, b in enumerate(bones):
        local = np.linalg.inv(world[parent[b]]) @ world[b] if parent[b] else world[b]
        kids = [k for k, c in enumerate(bones) if parent[c] == b]
        glb.j["nodes"].append({"name": names[b].removeprefix(beginning), "translation": local[:3, 3].tolist(), "rotation": quaternion(local[:3, :3]).tolist(), **({"children": kids} if kids else {})})
    glb.j["nodes"][0]["name"], glb.j["nodes"][1]["name"] = "trall", "root"
    glb.j["scenes"][0]["nodes"].append(0)
    inverse = np.array([np.linalg.inv(world[b]).T.ravel() for b in bones], "<f4")
    inverse[:, [3, 7, 11]], inverse[:, 15] = 0, 1
    glb.j["skins"] = [{"joints": list(range(len(bones))), "inverseBindMatrices": glb.data(inverse, "MAT4")}]

    meshes, triangles = {}, 0
    for piece, (mesh, material) in wanted.items():
        g, tied = geometry[piece].find(NS + "mesh"), skins["geom-" + beginning + piece]
        order = [bones.index(n) for n in table(tied, ins(tied.find(NS + "joints"))["JOINT"][0])]
        w = tied.find(NS + "vertex_weights")
        win, count = ins(w), whole(w.find(NS + "vcount"))
        pairs, share = whole(w.find(NS + "v")).reshape(-1, 2), table(tied, win["WEIGHT"][0])[:, 0]
        ids, weights = np.zeros((len(count), 4), "<u2"), np.zeros((len(count), 4), "<f4")
        point = np.repeat(np.arange(len(count)), count)
        slot = np.arange(len(pairs)) - np.repeat(np.cumsum(count) - count, count)
        ids[point, slot], weights[point, slot] = np.array(order)[pairs[:, win["JOINT"][1]]], share[pairs[:, win["WEIGHT"][1]]]
        weights /= weights.sum(1, keepdims=True)
        tri = g.find(NS + "triangles")
        tin = ins(tri)
        p = whole(tri.find(NS + "p")).reshape(-1, 1 + max(o for _, o in tin.values()))
        corners, index = np.unique(p[:, [tin["VERTEX"][1], tin["NORMAL"][1], tin["TEXCOORD"][1]]], axis=0, return_inverse=True)
        uv = table(g, tin["TEXCOORD"][0])[corners[:, 2], :2] * [1, -1] + [0, 1]
        path = dae.parent / worn["geom-" + beginning + piece].removeprefix("./")
        targets = []
        for shape in (SHAPES.get(who, {}) if mesh == "Face" else {}).values():
            moves = shape_moves(shape, [names[b].removeprefix(beginning) for b in bones])
            targets.append({"POSITION": glb.data((moves[ids] * weights[:, :, None]).sum(1)[corners[:, 0]].astype("<f4"), "VEC3", True)})
        meshes.setdefault(mesh, []).append({**({"targets": targets} if targets else {}), "attributes": {
            "POSITION": glb.data(place(points[piece])[corners[:, 0]].astype("<f4"), "VEC3", True),
            "NORMAL": glb.data((unit(table(g, tin["NORMAL"][0])) @ AXES.T)[corners[:, 1]].astype("<f4"), "VEC3"),
            "TEXCOORD_0": glb.data(uv.astype("<f4"), "VEC2"), "JOINTS_0": glb.data(ids[corners[:, 0]], "VEC4"), "WEIGHTS_0": glb.data(weights[corners[:, 0]], "VEC4")},
            "indices": glb.data(index.ravel().astype("<u4"), "SCALAR"), "material": glb.material(material, path)})
        triangles += len(index.ravel()) // 3
    for mesh, prims in meshes.items():
        shapes = list(SHAPES[who]) if "targets" in prims[0] else []
        glb.j["meshes"].append({"name": mesh, "primitives": prims, **({"weights": [0] * len(shapes), "extras": {"targetNames": shapes}} if shapes else {})})
        glb.j["nodes"].append({"name": mesh, "mesh": len(glb.j["meshes"]) - 1, "skin": 0})
        glb.j["scenes"][0]["nodes"].append(len(glb.j["nodes"]) - 1)
    glb.save(out)
    print(f"{out.name}: {len(bones)} bones, {triangles} triangles, {height:.2f} m tall, made {size:.5f} times as big")
    for b in bones:
        n = names[b].removeprefix(beginning)
        if n in ("pelvis", "head", "l_hand", "r_hand", "l_foot", "l_wep_d"):
            print(f"  {n}: {world[b][:3, 3].round(3).tolist()}")


main(sys.argv[1], Path(sys.argv[2]), Path(sys.argv[3]), float(sys.argv[4]))

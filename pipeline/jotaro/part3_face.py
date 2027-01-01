#!/usr/bin/env python3
"""Gives the Part 3 body a face and irises, before part3_skin.py's style step.

    part3_face.py <jotaro_part3_storm.glb> <out.glb>      (part3_skin.py calls it)

1. One mesh "Face" (face skin, brows, teeth, tongue), with the same face shapes as the Part 4 face: the SHAPES of
   convert_model.py, made by moving the face bones (both bodies are the same JoJo rig). So one face library fits both.
2. Irises: an eye is a white disc with the iris picture (jotaro_part3_iris.png, iris_dump.py) placed by the disc's
   second UV map. The picture is flattened onto white and becomes the eye's picture, on that map.
"""
import ast
import io
import json
import os
import struct
import sys

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
FACE = ("face (1) [skin]", "face (3) [gakuran]", "face (4) [gakuran]", "lower teeth (1) [skin]", "upper teeth (1) [skin]",
        "tongue (1) [skin]")  # face (2) and (5) are the cap and its badge
PARTS = {5126: "f", 5121: "B", 5123: "H", 5125: "I"}
WIDTH = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}


def shapes():
    # read from the text: convert_model.py needs packages this script does not
    tree = ast.parse(open(os.path.join(HERE, "convert_model.py"), encoding="utf-8").read())
    node = next(n for n in tree.body if isinstance(n, ast.Assign) and getattr(n.targets[0], "id", "") == "SHAPES")
    return ast.literal_eval(node.value)["jotaro"]


def main(source, out):
    data = open(source, "rb").read()
    length = struct.unpack("<I", data[12:16])[0]
    gltf = json.loads(data[20:20 + length])
    binary = bytearray(data[28 + length:])

    def read(index):
        a = gltf["accessors"][index]
        view = gltf["bufferViews"][a["bufferView"]]
        row = "<%d%s" % (WIDTH[a["type"]], PARTS[a["componentType"]])
        start = view.get("byteOffset", 0) + a.get("byteOffset", 0)
        step = view.get("byteStride", struct.calcsize(row))
        return [struct.unpack_from(row, binary, start + i * step) for i in range(a["count"])]

    def add_view(chunk):
        binary.extend(b"\0" * (-len(binary) % 4))
        gltf["bufferViews"].append({"buffer": 0, "byteOffset": len(binary), "byteLength": len(chunk)})
        binary.extend(chunk)
        return len(gltf["bufferViews"]) - 1

    def add_points(points):
        view = add_view(b"".join(struct.pack("<3f", *p) for p in points))
        gltf["accessors"].append({"bufferView": view, "componentType": 5126, "count": len(points), "type": "VEC3",
                                  "min": [min(p[i] for p in points) for i in range(3)],
                                  "max": [max(p[i] for p in points) for i in range(3)]})
        return len(gltf["accessors"]) - 1

    nodes = {n["name"]: n for n in gltf["nodes"] if "mesh" in n}
    skin = gltf["skins"][nodes[FACE[0]]["skin"]]
    bones = [gltf["nodes"][i]["name"].replace(" ", "_") for i in skin["joints"]]
    moves = []  # per shape: how far each bone goes (metres; +x is his left, +y up, +z forward)
    for shape in shapes().values():
        move = [(0.0, 0.0, 0.0)] * len(bones)
        for name, (outward, up, forward) in shape.items():
            for full, side in ((name, 1 if name.startswith("l_") else 0), ("l_" + name, 1), ("r_" + name, -1)):
                if full in bones:
                    move[bones.index(full)] = (outward * side / 1000, up / 1000, forward / 1000)
        moves.append(move)

    primitives = []
    for name in FACE:
        for prim in gltf["meshes"][nodes[name]["mesh"]]["primitives"]:
            ids = read(prim["attributes"]["JOINTS_0"])
            weights = read(prim["attributes"]["WEIGHTS_0"])
            targets = []
            for move in moves:
                points = []
                for four, share in zip(ids, weights):
                    total = sum(share) or 1
                    points.append(tuple(sum(move[b][i] * w for b, w in zip(four, share)) / total for i in range(3)))
                targets.append({"POSITION": add_points(points)})
            prim["targets"] = targets
            primitives.append(prim)
    names = list(shapes())
    face = nodes[FACE[0]]
    gltf["meshes"][face["mesh"]] = {"name": "Face", "primitives": primitives, "weights": [0] * len(names),
                                    "extras": {"targetNames": names}}
    face["name"] = "Face"
    for name in FACE[1:]:  # left behind as empty nodes would be: taken out of the tree
        del nodes[name]["mesh"], nodes[name]["skin"]
        index = gltf["nodes"].index(nodes[name])
        for holder in gltf["nodes"] + gltf["scenes"]:
            for key in ("children", "nodes"):
                if index in holder.get(key, []):
                    holder[key].remove(index)

    # Blender's holder node goes, as in the Part 4 body: the face library looks for the skeleton's Face at the top
    top = gltf["scenes"][0]["nodes"]
    for index in list(top):
        node = gltf["nodes"][index]
        if node["name"].endswith("[C]"):
            assert not {"translation", "rotation", "scale", "matrix"} & set(node), "the holder node moves the body"
            top.remove(index)
            top.extend(node.pop("children"))

    iris = Image.open(os.path.join(HERE, "source", "jotaro_part3_iris.png")).convert("RGBA")
    flat = Image.alpha_composite(Image.new("RGBA", iris.size, (255, 255, 255, 255)), iris).convert("RGB")
    png = io.BytesIO()
    flat.save(png, "PNG")
    gltf["images"].append({"name": "t_3jtr01_iris", "mimeType": "image/png", "bufferView": add_view(png.getvalue())})
    gltf.setdefault("samplers", []).append({})  # no wrap mode written = repeat: the iris is centred on the corner
    gltf["textures"].append({"source": len(gltf["images"]) - 1, "sampler": len(gltf["samplers"]) - 1})
    for name, node in nodes.items():
        if not name.startswith("eye_"):
            continue
        for prim in gltf["meshes"][node["mesh"]]["primitives"]:
            prim["attributes"]["TEXCOORD_0"] = prim["attributes"]["TEXCOORD_1"]
            colour = gltf["materials"][prim["material"]]["pbrMetallicRoughness"]
            colour["baseColorTexture"] = {"index": len(gltf["textures"]) - 1}

    binary.extend(b"\0" * (-len(binary) % 4))
    gltf["buffers"] = [{"byteLength": len(binary)}]
    text = json.dumps(gltf).encode()
    text += b" " * (-len(text) % 4)
    with open(out, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(binary)))
        f.write(struct.pack("<I4s", len(text), b"JSON") + text + struct.pack("<I4s", len(binary), b"BIN\0") + binary)
    print("FACE %s: %d pieces, %d shapes" % (out, len(primitives), len(names)))


main(*sys.argv[1:])

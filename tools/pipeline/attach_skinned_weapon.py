#!/usr/bin/env python3
"""Put a Star Rail weapon that moves on its own bones into the hero's model, in place.

    python3 -I tools/pipeline/attach_skinned_weapon.py <hero model.glb> <Others.glb> <mesh name> [bone to leave out ...]

Some weapons (Boothill's revolver) are not a prop held by the hand: the mesh is skinned to gun bones of the
body skeleton, and the battle clips move those bones (into the hand, apart, away). The step `weapon` of the
one-command import builds a static prop, which leaves such a gun floating beside the hero.

<Others.glb> is the export's *_Model_Others.fbx turned into a .glb (tools/blender/convert_to_glb.py) and rescaled
like the body (tools/pipeline/rescale_mesh.py <file> 100). The mesh is copied into the model with a skin of its own,
whose joints are the model's bones of the same names. Then import the clips again (`--from clips`) so the bones
that are new to the skeleton get their tracks, give the mesh its picture (apply_textures.py --map <mesh>=<file>, and
toon_setup.py --weapon <mesh>), and remove weapon_scene from the skin.

Pieces on the bones named after the mesh name are left out: the game hides spare pieces itself (Boothill's extra
muzzle and loose bullets), and without that they lie on the floor beside the hero.
"""
import os
import struct
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "anim"))
from unity_anim_to_glb import read_glb, write_glb  # noqa: E402


def main(model_path, others_path, mesh_name, *leave_out):
    js, binary = read_glb(model_path)
    src, src_bin = read_glb(others_path)
    if any(m.get("name") == mesh_name for m in js["meshes"]):
        raise SystemExit("%s already holds the mesh %s" % (model_path, mesh_name))
    binary = bytearray(binary)
    by_name = {n.get("name"): i for i, n in enumerate(js["nodes"])}
    node = next(n for n in src["nodes"] if "mesh" in n and src["meshes"][n["mesh"]].get("name") == mesh_name)
    views, accessors = {}, {}

    def view(i):
        if i not in views:
            v = dict(src["bufferViews"][i])
            start = v.get("byteOffset", 0)
            binary.extend(b"\0" * (-len(binary) % 4))
            v["byteOffset"] = len(binary)
            v["buffer"] = 0
            binary.extend(src_bin[start:start + v["byteLength"]])
            js["bufferViews"].append(v)
            views[i] = len(js["bufferViews"]) - 1
        return views[i]

    def accessor(i):
        if i not in accessors:
            a = dict(src["accessors"][i])
            a["bufferView"] = view(a["bufferView"])
            js["accessors"].append(a)
            accessors[i] = len(js["accessors"]) - 1
        return accessors[i]

    def read(i):
        a = src["accessors"][i]
        v = src["bufferViews"][a["bufferView"]]
        fmt = "<%d%s" % ({"SCALAR": 1, "VEC4": 4}[a["type"]], {5121: "B", 5123: "H", 5125: "I", 5126: "f"}[a["componentType"]])
        step = v.get("byteStride", struct.calcsize(fmt))
        start = v.get("byteOffset", 0) + a.get("byteOffset", 0)
        return [struct.unpack_from(fmt, src_bin, start + k * step) for k in range(a["count"])]

    def kept(prim):
        """The triangles whose corners mostly follow bones that stay, as a new index accessor."""
        joints, weights = read(prim["attributes"]["JOINTS_0"]), read(prim["attributes"]["WEIGHTS_0"])
        gone = {k for k, (j, w) in enumerate(zip(joints, weights))
                if src["nodes"][skin["joints"][j[w.index(max(w))]]]["name"] in leave_out}
        index = [x[0] for x in read(prim["indices"])]
        out = [v for t in range(0, len(index), 3) if not gone.intersection(index[t:t + 3]) for v in index[t:t + 3]]
        binary.extend(b"\0" * (-len(binary) % 4))
        js["bufferViews"].append({"buffer": 0, "byteOffset": len(binary), "byteLength": 4 * len(out)})
        binary.extend(struct.pack("<%dI" % len(out), *out))
        js["accessors"].append({"bufferView": len(js["bufferViews"]) - 1, "componentType": 5125, "count": len(out), "type": "SCALAR"})
        return len(js["accessors"]) - 1

    skin = src["skins"][node["skin"]]
    mesh = src["meshes"][node["mesh"]]
    primitives = []
    for prim in mesh["primitives"]:
        p = {"attributes": {k: accessor(v) for k, v in prim["attributes"].items()}}
        if "indices" in prim:
            p["indices"] = kept(prim) if leave_out else accessor(prim["indices"])
        primitives.append(p)
    missing = [src["nodes"][j]["name"] for j in skin["joints"] if src["nodes"][j]["name"] not in by_name]
    if missing:
        raise SystemExit("the model has no bone called %s" % ", ".join(missing))
    js["skins"].append({"joints": [by_name[src["nodes"][j]["name"]] for j in skin["joints"]],
                        "inverseBindMatrices": accessor(skin["inverseBindMatrices"])})
    js["meshes"].append({"name": mesh_name, "primitives": primitives})
    js["nodes"].append({"name": mesh_name, "mesh": len(js["meshes"]) - 1, "skin": len(js["skins"]) - 1})
    # beside the body mesh: under the same parent (or at the scene's top)
    body = next(i for i, n in enumerate(js["nodes"]) if "skin" in n)
    new = len(js["nodes"]) - 1
    parent = next((n for n in js["nodes"] if body in n.get("children", [])), None)
    (parent["children"] if parent is not None else js["scenes"][js.get("scene", 0)]["nodes"]).append(new)
    js["buffers"][0]["byteLength"] = len(binary)
    write_glb(model_path, js, bytes(binary))
    print("%s <- %s on %d bones" % (model_path, mesh_name, len(skin["joints"])))


if __name__ == "__main__":
    if len(sys.argv) < 4:
        print(__doc__)
        sys.exit(2)
    main(*sys.argv[1:])

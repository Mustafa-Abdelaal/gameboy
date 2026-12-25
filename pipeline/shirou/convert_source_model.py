#!/usr/bin/env python3
"""Turn Shirou's downloaded Source-engine model (.mdl + .vvd + .vtx + .vtf) into a .glb Blender and Godot can open.

The download holds the body, bones and face shapes in Valve's own formats. This reads the numbers straight from the
files (no add-on, nothing from the download is run) and writes one .glb per outfit plus one with the weapons.

  uv run --with numpy --with pillow python -I pipeline/shirou/convert_source_model.py <pack>/usermod <new output folder>

Left out on purpose: the pack is also made for adult pictures and he is a schoolboy, so its private body parts, their
bones and shapes, the undressed outfits and all skin under the clothes never reach the .glb.
Size: Source units are inches; the .glb is in metres, Y up, facing +Z, standing on Y = 0.
"""
import io, json, struct, sys
from pathlib import Path
import numpy as np
from PIL import Image

INCH = 0.0254
AXES = np.array([[1, 0, 0], [0, 0, 1], [0, -1, 0]], float)  # Source: Z up, facing -Y. glTF: Y up, facing +Z.
OUTFITS = {  # output name: (model file, {body part: model name})
    "shirou_uniform": ("shirou emiya uniform", {"Shirou": "Idle", "Hair": "Hair", "Shirt": "Uniform shirt", "Pants": "Uniform pants", "Shoes": "Shoes"}),
    "shirou_casual": ("shirou emiya", {"Shirou": "Idle", "Hair": "Hair", "Shirt": "Casual shirt", "Pants": "Casual pants", "Shoes": "Shoes"}),
    "shirou_archer_card": ("shirou emiya archer card", {"Shirou": "Idle", "Hair": "Hair 2", "Arm_sleeve": "Archer arm sleeve", "Shirt": "Archer shirt", "Dress": "Dress", "Pants": "Archer pants", "Shoes": "Archer shoes"}),
}
WEAPONS = ("shirou emiya uniform", {"Weapon_left": ["Sword L", "Bow"], "Weapon_right": ["Sword R", "Arrow"]})
NEVER_MESH = {"genitalia", "genitalia2"}
NEVER_BONE = ("penis", "ball")
NEVER_SHAPE = ("penis", "anus", "fly open", "pants down", "clipping")  # "clipping" only shrinks skin we already cut away
COVERED = ("bip_pelvis", "bip_spine_0", "bip_spine_1", "bip_spine_2", "bip_hip", "bip_knee", "bip_foot", "bip_toe", "leg ")
SLEEVES = ("bip_upperarm", "arm left shoulder", "arm right shoulder")
FACE_MATERIALS = {"skin", "eyes", "sclera", "black", "hair", "mouth"}


def text(b, o):
    return b[o:b.index(b"\0", o)].decode("latin1")


def ints(b, o, n=1):
    return struct.unpack_from("<%di" % n, b, o)


class Source:
    """One model: bones, vertices, triangles and face shapes."""

    def __init__(self, folder, stem):
        find = lambda end: next(p for p in folder.iterdir() if p.name.lower() == stem + end).read_bytes()
        self.b = b = find(".mdl")
        assert b[:4] == b"IDST" and ints(b, 4)[0] == 49, "not a version 49 .mdl"
        self.vertices(find(".vvd"))
        self.x = find(".dx90.vtx")
        assert ints(self.x, 0)[0] == 7, "not a version 7 .vtx"
        self.names, self.parents, inverse = [], [], []
        count, at = ints(b, 156, 2)
        for i in range(count):
            o = at + 216 * i
            self.names.append(text(b, o + ints(b, o)[0]))
            self.parents.append(ints(b, o + 4)[0])
            inverse.append(np.vstack([np.frombuffer(b, "<f4", 12, o + 96).reshape(3, 4), [0, 0, 0, 1]]))
        self.bind = [np.linalg.inv(m) for m in inverse]
        count, at = ints(b, 156 + 48, 2)
        self.textures = [text(b, at + 64 * i + ints(b, at + 64 * i)[0]) for i in range(count)]
        count, at = ints(b, 156 + 104, 2)
        self.shapes = [text(b, at + 4 * i + ints(b, at + 4 * i)[0]) for i in range(count)]
        self.shape_scale = struct.unpack_from("<f", b, 392)[0] if ints(b, 152)[0] & 0x200000 else 1 / 4096

    def vertices(self, v):
        assert v[:4] == b"IDSV"
        fixups, fix_at, data_at = ints(v, 48, 3)
        kind = np.dtype([("w", "<f4", 3), ("b", "u1", 3), ("n", "u1"), ("pos", "<f4", 3), ("nor", "<f4", 3), ("uv", "<f4", 2)])
        raw = np.frombuffer(v, kind, ints(v, 16)[0], data_at)
        if fixups:  # the file keeps vertices sorted by detail level; put them back in model order
            rows = [ints(v, fix_at + 12 * i, 3) for i in range(fixups)]
            raw = np.concatenate([raw[s:s + n] for lod, s, n in rows if lod >= 0])
        self.v = raw

    def meshes(self, part_name, model_name):
        """(material, first vertex, vertex count, triangles, {shape: (indexes, offsets)}) of one model."""
        b, x = self.b, self.x
        parts, at = ints(b, 156 + 76, 2)
        for p in range(parts):
            o = at + 16 * p
            name_at, models, _, models_at = ints(b, o, 4)
            if text(b, o + name_at) != part_name:
                continue
            for m in range(models):
                mo = o + models_at + 148 * m
                if text(b, mo) != model_name + ".dmx":
                    continue
                count, meshes_at, _, first = ints(b, mo + 72, 4)
                xp = ints(x, 32)[0] + 8 * p
                xm = xp + ints(x, xp + 4)[0] + 8 * m
                xl = xm + ints(x, xm + 4)[0]  # the first, most detailed level
                for k in range(count):
                    me = mo + meshes_at + 116 * k
                    mat, _, verts, offset, flexes, flex_at = ints(b, me, 6)
                    xk = xl + ints(x, xl + 4)[0] + 9 * k
                    yield self.textures[mat], first // 48 + offset, verts, self.triangles(xk), self.flexes(me + flex_at, flexes)
                return
        raise SystemExit(f"no model {model_name} in part {part_name}")

    def triangles(self, xk):
        x, out = self.x, []
        groups, at = ints(x, xk, 2)
        for g in range(groups):
            o = xk + at + 33 * g  # version 49 files: 33 bytes a group, 35 a strip
            nv, va, ni, ia, ns, sa = ints(x, o, 6)
            ids = np.array([struct.unpack_from("<H", x, o + va + 9 * i + 4)[0] for i in range(nv)])
            for s in range(ns):
                assert x[o + sa + 35 * s + 18] & 1, "a triangle strip: only lists are read here"
            out.append(ids[np.frombuffer(x, "<u2", ni, o + ia)].reshape(-1, 3))
        return np.concatenate(out)

    def flexes(self, at, count):
        out = {}
        for i in range(count):
            o = at + 60 * i
            shape, verts, va = ints(self.b, o)[0], *ints(self.b, o + 20, 2)
            step = 18 if self.b[o + 32] == 1 else 16
            rows = [struct.unpack_from("<HBB6h", self.b, o + va + step * j) for j in range(verts)]
            a = np.array(rows, float).reshape(-1, 9)
            out[self.shapes[shape]] = (a[:, 0].astype(int), a[:, 3:6] * self.shape_scale, a[:, 6:9] * self.shape_scale)
        return out


class Glb:
    def __init__(self):
        self.bin = bytearray()
        self.j = dict(asset={"version": "2.0", "generator": "gameboy convert_source_model.py"}, scene=0, scenes=[{"nodes": []}], nodes=[], meshes=[], accessors=[], bufferViews=[], materials=[], textures=[], images=[], samplers=[{}])
        self.made = {}

    def view(self, data):
        while len(self.bin) % 4:
            self.bin.append(0)
        self.j["bufferViews"].append({"buffer": 0, "byteOffset": len(self.bin), "byteLength": len(data)})
        self.bin += data
        return len(self.j["bufferViews"]) - 1

    def data(self, a, kind, box=False):
        code = {"f": 5126, "I": 5125, "H": 5123}[a.dtype.char if a.dtype.char != "L" else "I"]
        row = {"bufferView": self.view(a.tobytes()), "componentType": code, "count": len(a), "type": kind}
        if box:
            row["min"], row["max"] = a.min(0).tolist(), a.max(0).tolist()
        self.j["accessors"].append(row)
        return len(self.j["accessors"]) - 1

    def material(self, name, picture):
        if name not in self.made:
            png = io.BytesIO()
            picture.save(png, "PNG")
            self.j["images"].append({"name": name, "mimeType": "image/png", "bufferView": self.view(png.getvalue())})
            self.j["textures"].append({"source": len(self.j["images"]) - 1, "sampler": 0})
            self.j["materials"].append({"name": name, "doubleSided": True, "pbrMetallicRoughness": {"baseColorTexture": {"index": len(self.j["textures"]) - 1}, "metallicFactor": 0, "roughnessFactor": 0.9}})
            self.made[name] = len(self.j["materials"]) - 1
        return self.made[name]

    def save(self, path):
        while len(self.bin) % 4:
            self.bin.append(0)
        self.j["buffers"] = [{"byteLength": len(self.bin)}]
        js = json.dumps({k: v for k, v in self.j.items() if v != []}).encode()
        js += b" " * (-len(js) % 4)
        path.write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(js) + len(self.bin)) + struct.pack("<I4s", len(js), b"JSON") + js + struct.pack("<I4s", len(self.bin), b"BIN\0") + self.bin)


def texture(folder, material):
    """The picture of a material: its .vmt names it, the .vtf holds it (DXT compressed, biggest size last)."""
    vmt = next(p for p in folder.iterdir() if p.name.lower() == material.lower() + ".vmt").read_text("latin1")
    line = next(l for l in vmt.lower().splitlines() if '"$basetexture"' in l)
    name = line.split('"')[3].replace("\\", "/").split("/")[-1] + ".vtf"
    b = next(p for p in folder.iterdir() if p.name.lower() == name).read_bytes()
    w, h = struct.unpack_from("<HH", b, 16)
    kind = {13: 1, 15: 3}[struct.unpack_from("<i", b, 52)[0]]
    size = w * h // 2 if kind == 1 else w * h
    return Image.frombytes("RGBA", (w, h), b[-size:], "bcn", kind).convert("RGB")


def turn(v):
    return (np.asarray(v, float) @ AXES.T).astype("f4")


def add_primitive(glb, src, first, count, tris, shapes, shape_names, material, picture, joint_of, lift):
    v = src.v[first:first + count]
    used = np.unique(tris)
    back = np.full(count, -1)
    back[used] = np.arange(len(used))
    pos, nor = turn(v["pos"]) * INCH + np.float32([0, lift, 0]), turn(v["nor"])
    t = tris.copy()
    face = np.cross(pos[t[:, 1]] - pos[t[:, 0]], pos[t[:, 2]] - pos[t[:, 0]])
    if (face * nor[t].sum(1)).sum(1).mean() < 0:
        t = t[:, ::-1]
    attr = {"POSITION": glb.data(pos[used].astype("f4"), "VEC3", True), "NORMAL": glb.data((nor / np.maximum(np.linalg.norm(nor, axis=1, keepdims=True), 1e-6))[used].astype("f4"), "VEC3"), "TEXCOORD_0": glb.data(v["uv"][used].astype("f4"), "VEC2")}
    if joint_of:
        ids, w = np.zeros((count, 4), "<u2"), np.zeros((count, 4), "<f4")
        for k in range(3):
            on = v["n"] > k
            ids[on, k] = [joint_of[src.names[i]] for i in v["b"][on, k]]
            w[on, k] = v["w"][on, k]
        w /= w.sum(1, keepdims=True)
        attr["JOINTS_0"], attr["WEIGHTS_0"] = glb.data(ids[used], "VEC4"), glb.data(w[used].astype("f4"), "VEC4")
    prim = {"attributes": attr, "indices": glb.data(back[t].astype("<u4").ravel(), "SCALAR"), "material": glb.material(material, picture)}
    if shape_names:
        prim["targets"] = []
        for name in shape_names:
            d, dn = np.zeros((count, 3)), np.zeros((count, 3))
            if name in shapes:
                i, a, an = shapes[name]
                d[i], dn[i] = a, an
            prim["targets"].append({"POSITION": glb.data((turn(d) * INCH)[used].astype("f4"), "VEC3", True), "NORMAL": glb.data(turn(dn)[used].astype("f4"), "VEC3")})
    return prim


def visible(src, first, tris, sleeves):
    """Only the triangles of skin that the clothes leave bare."""
    v = src.v[first:]
    hidden = COVERED + (SLEEVES if sleeves else ())
    top = np.array([src.names[i].lower().startswith(hidden) for i in v["b"][np.arange(len(v)), v["w"].argmax(1)]])
    return tris[~top[tris].any(1)]


def outfit(pack, textures, out, name):
    stem, parts = OUTFITS[name]
    src, glb = Source(pack, stem), Glb()
    keep = [i for i, n in enumerate(src.names) if not n.lower().startswith(NEVER_BONE)]
    joint_of = {src.names[i]: k for k, i in enumerate(keep)}
    picked = {p: list(src.meshes(p, m)) for p, m in parts.items()}
    lift = -INCH * min(src.v["pos"][f:f + n, 2].min() for ms in picked.values() for _, f, n, _, _ in ms)
    turned = {}
    for i in keep:
        g = np.eye(4)
        g[:3, :3], g[:3, 3] = AXES @ src.bind[i][:3, :3], AXES @ src.bind[i][:3, 3] * INCH + [0, lift, 0]
        turned[i] = g
    for i in keep:
        p = src.parents[i]
        local = np.linalg.inv(turned[p]) @ turned[i] if p >= 0 else turned[i]
        kids = [joint_of[src.names[c]] for c in keep if src.parents[c] == i]
        glb.j["nodes"].append({"name": src.names[i], "matrix": local.T.ravel().tolist(), **({"children": kids} if kids else {})})
        if p < 0:
            glb.j["scenes"][0]["nodes"].append(joint_of[src.names[i]])
    inverse = np.array([np.linalg.inv(turned[i]).T.ravel() for i in keep], "f4")
    inverse[:, [3, 7, 11]], inverse[:, 15] = 0, 1
    glb.j["skins"] = [{"joints": list(range(len(keep))), "inverseBindMatrices": glb.data(inverse, "MAT4")}]
    cache, total, moving = {}, 0, []
    for part, meshes in picked.items():
        groups = {"Face": [], "Skin": []} if part == "Shirou" else {part: []}
        names = sorted({s for _, _, _, _, sh in meshes for s in sh if not s.lower().startswith(NEVER_SHAPE) and "penis" not in s.lower()}, key=src.shapes.index) if part == "Shirou" else []
        for mat, first, count, tris, shapes in meshes:
            if mat.lower() in NEVER_MESH:
                continue
            face = part == "Shirou" and mat.lower() in FACE_MATERIALS
            if part == "Shirou" and not face:
                tris = visible(src, first, tris, name != "shirou_archer_card")
            pic = cache.setdefault(mat, texture(textures, mat))
            groups["Face" if face else "Skin" if part == "Shirou" else part].append(add_primitive(glb, src, first, count, tris, shapes, names if face else [], mat, pic, joint_of, lift))
            total += len(tris)
        for label, prims in groups.items():
            mesh = {"name": label, "primitives": prims}
            if label == "Face":
                mesh["weights"], mesh["extras"] = [0] * len(names), {"targetNames": names}
                moving = names
            glb.j["meshes"].append(mesh)
            glb.j["nodes"].append({"name": label, "mesh": len(glb.j["meshes"]) - 1, "skin": 0})
            glb.j["scenes"][0]["nodes"].append(len(glb.j["nodes"]) - 1)
    glb.save(out / f"{name}.glb")
    top = max(src.v["pos"][f:f + n, 2].max() for ms in picked.values() for _, f, n, _, _ in ms) * INCH + lift
    print(f"{name}.glb: {len(keep)} bones, {total} triangles, {top:.2f} m tall, {len(moving)} face shapes: {', '.join(moving)}")


def weapons(pack, textures, out):
    stem, parts = WEAPONS
    src, glb = Source(pack, stem), Glb()
    for part, models in parts.items():
        for model in models:
            prims, points = [], []
            for mat, first, count, tris, _ in src.meshes(part, model):
                prims.append(add_primitive(glb, src, first, count, tris, {}, [], mat, texture(textures, mat), None, 0))
                points.append(src.v["pos"][first:first + count] * INCH)
                bones = sorted({src.names[i] for r in src.v[first:first + count] for i in r["b"][:r["n"]]})
            glb.j["meshes"].append({"name": model, "primitives": prims})
            glb.j["nodes"].append({"name": model, "mesh": len(glb.j["meshes"]) - 1})
            glb.j["scenes"][0]["nodes"].append(len(glb.j["nodes"]) - 1)
            p = np.concatenate(points)
            print(f"weapon {model}: longest side {np.ptp(p, 0).max():.2f} m, bones {bones}")
    glb.save(out / "shirou_pack_weapons.glb")


if __name__ == "__main__":
    usermod, out = Path(sys.argv[1]), Path(sys.argv[2])
    pack, textures = usermod / "models/Fate Series", usermod / "materials/models/Fate Series/Shirou Emiya"
    out.mkdir(parents=True, exist_ok=True)
    for name in OUTFITS:
        outfit(pack, textures, out, name)
    weapons(pack, textures, out)

#!/usr/bin/env python3
"""Turn FGO Arcade model files (*_obj.bin + *_tex.bin) into .glb files Blender can open.

Usage:  python3 -I tools/pipeline/fgo_arcade_export.py <input> <out_dir> [--prefix mash] [--png]

<input> is one folder holding *_obj.bin, or a folder of such folders. Each gives one .glb with
the mesh, UVs, skeleton (bone tree), skin weights (how much each bone moves each vertex) and
colour textures. With --prefix, "svt_0011_s01" is written as <prefix>_s01.glb and
"wp_0011_t01" as <prefix>_weapon_t01.glb. --png also saves every texture (normal, shine and
mask maps included) under <out_dir>/textures/<name>/.
Face shapes (blink, mouth, expressions) become glTF morph targets, which Blender shows as shape
keys, under the game's own names. One face pose is spread over several parts: "close" is
eyelid_close, eyelashes_close, eyehole_close, face_close and cheek_close together.
Standard library only. Not exported: toon ramps, environment maps.
"""
import argparse
import json
import math
import re
import struct
import sys
import zlib
from pathlib import Path

BASE = 0x50  # every offset in the model header counts from here
BC1, BC3, BC4, BC5 = 104, 109, 112, 115  # texture compression codes used by these files
SLOT_COLOUR, SLOT_ALPHA = 0, 16  # what a material's texture slot is for


# ---------------------------------------------------------------- textures

def colours565(c):
    r, g, b = c >> 11, (c >> 5) & 63, c & 31
    return ((r << 3) | (r >> 2), (g << 2) | (g >> 4), (b << 3) | (b >> 2))


def bc_alpha(block):
    """8-byte single-channel block -> 16 values."""
    a, b = block[0], block[1]
    if a > b:
        pal = [a, b] + [((7 - i) * a + i * b) // 7 for i in range(1, 7)]
    else:
        pal = [a, b] + [((5 - i) * a + i * b) // 5 for i in range(1, 5)] + [0, 255]
    bits = int.from_bytes(block[2:8], "little")
    return [pal[(bits >> (3 * i)) & 7] for i in range(16)]


def bc_colour(block, punch):
    c0, c1, bits = struct.unpack("<HHI", block)
    a, b = colours565(c0), colours565(c1)
    if c0 > c1 or not punch:
        pal = [a + (255,), b + (255,),
               tuple((2 * x + y) // 3 for x, y in zip(a, b)) + (255,),
               tuple((x + 2 * y) // 3 for x, y in zip(a, b)) + (255,)]
    else:
        pal = [a + (255,), b + (255,),
               tuple((x + y) // 2 for x, y in zip(a, b)) + (255,), (0, 0, 0, 0)]
    pal = [bytes(p) for p in pal]
    return [pal[(bits >> (2 * i)) & 3] for i in range(16)]


def decode(fmt, w, h, data):
    """Compressed texture -> RGBA bytes."""
    out = bytearray(w * h * 4)
    size = 8 if fmt in (BC1, BC4) else 16
    bw, bh = (w + 3) // 4, (h + 3) // 4
    cache = {}
    for by in range(bh):
        for bx in range(bw):
            o = (by * bw + bx) * size
            block = data[o:o + size]
            px = cache.get(block)
            if px is None:
                if fmt == BC1:
                    px = bc_colour(block, True)
                elif fmt == BC3:
                    px = [c[:3] + bytes((a,)) for c, a in
                          zip(bc_colour(block[8:], False), bc_alpha(block[:8]))]
                elif fmt == BC4:
                    px = [bytes((v, v, v, 255)) for v in bc_alpha(block)]
                else:
                    px = []
                    for r, g in zip(bc_alpha(block[:8]), bc_alpha(block[8:])):
                        x, y = r / 127.5 - 1, g / 127.5 - 1
                        z = math.sqrt(max(0.0, 1 - x * x - y * y))
                        px.append(bytes((r, g, int(z * 127.5 + 127.5), 255)))
                cache[block] = px
            n = 4 * min(4, w - bx * 4)
            for row in range(min(4, h - by * 4)):
                p = ((by * 4 + row) * w + bx * 4) * 4
                out[p:p + n] = b"".join(px[row * 4:row * 4 + 4])[:n]
    return out


def png(w, h, rgba):
    def chunk(tag, body):
        return struct.pack(">I", len(body)) + tag + body + struct.pack(">I", zlib.crc32(tag + body))
    raw = b"".join(b"\0" + bytes(rgba[y * w * 4:(y + 1) * w * 4]) for y in range(h))
    return (b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0))
            + chunk(b"IDAT", zlib.compress(raw, 6)) + chunk(b"IEND", b""))


class Textures:
    def __init__(self, path):
        d = self.d = path.read_bytes()
        count = struct.unpack_from("<H", d)[0]
        p = 2
        self.list = []  # (name, offset)
        for _ in range(count):
            n = d[p]
            name = d[p + 1:p + 1 + n].decode("ascii", "replace")
            self.list.append((name, struct.unpack_from("<I", d, p + 1 + n)[0]))
            p += 5 + n
        self.cache = {}

    def get(self, i):
        """-> (w, h, rgba) of the largest mip, or None if it is not a flat compressed image."""
        if i not in self.cache:
            o = self.list[i][1]
            self.cache[i] = None
            if self.d[o:o + 4] == b"TXP\x04":
                sub = o + struct.unpack_from("<I", self.d, o + 12)[0]
                sig, w, h, fmt, _, size = struct.unpack_from("<4s5I", self.d, sub)
                if sig == b"TXP\x02" and fmt in (BC1, BC3, BC4, BC5):
                    self.cache[i] = (w, h, decode(fmt, w, h, self.d[sub + 24:sub + 24 + size]))
        return self.cache[i]


# ---------------------------------------------------------------- model

class Model:
    def __init__(self, path):
        d = self.d = path.read_bytes()
        if struct.unpack_from("<I", d)[0] != 0x05062500 or struct.unpack_from("<Q", d, 0x2C)[0] != BASE:
            raise ValueError(f"{path.name}: not an FGO Arcade model file")
        h = struct.unpack_from("<48Q", d, BASE)

        count, off = h[38], h[39] + BASE
        self.strings = []
        for _ in range(count):
            n = struct.unpack_from("<H", d, off)[0]
            self.strings.append(d[off + 2:off + 2 + n].decode("utf-8", "replace"))
            off += 3 + n

        block = h[25] + BASE
        n_nodes = struct.unpack_from("<I", d, block + 0x28)[0]
        self.nodes = []
        for i in range(n_nodes):
            o = block + 0x50 + i * 96
            m = struct.unpack_from("<12f", d, o)
            u = struct.unpack_from("<12I", d, o + 48)
            parent = u[2] if u[2] < n_nodes else -1
            local = [list(m[0:4]), list(m[4:8]), list(m[8:12]), [0, 0, 0, 1]]
            self.nodes.append({"name": self.strings[u[0]], "parent": parent, "local": local})
        for i, node in enumerate(self.nodes):
            p = node["parent"]
            if p >= i:
                raise ValueError("bone listed before its parent")
            node["world"] = node["local"] if p < 0 else mul(self.nodes[p]["world"], node["local"])

        hang_helpers(self.nodes)
        hang_spine_and_skirt(self.nodes)

        # A part's bone list holds positions in this "bones that move the mesh" table, not node numbers.
        n_skin = struct.unpack_from("<I", d, block + 0x30)[0]
        o_skin = struct.unpack_from("<Q", d, block + 0x20)[0] + BASE
        skin_nodes = struct.unpack_from(f"<{n_skin}I", d, o_skin)

        n_groups, o_groups, n_sub, o_sub = h[3], h[4] + BASE, h[5], h[6] + BASE
        o_index, o_palette = h[10] + BASE, h[11] + BASE
        o_vertex = (h[14] + BASE + 4 * h[15] + 7) & ~7

        stride, flags, group_parts = {}, {}, []
        for g in range(n_groups):
            u = struct.unpack_from("<20I", d, o_groups + g * 80)
            group_parts.append(range(u[4], u[4] + u[3]))
            for s in group_parts[g]:
                flags[s], stride[s] = u[6], u[7]

        # Face shapes: h[28] sets (eyelid, oral, ...), each naming the shapes of one group of parts.
        n_sets, o_sets, n_names, o_names = h[28], h[29] + BASE, h[30], h[31] + BASE
        names = [self.strings[struct.unpack_from("<I", d, o_names + i * 8)[0]] for i in range(n_names)]
        shapes = {}  # part number -> shape names
        for k in range(n_sets):
            u = struct.unpack_from("<24I", d, o_sets + k * 96)
            first, group, count = u[2], u[18], u[19]
            for s in group_parts[group]:
                shapes[s] = names[first:first + count]

        self.materials = []
        for m in range(h[15]):
            u = struct.unpack_from("<46I", d, h[16] + BASE + m * 184)
            self.materials.append({"name": self.strings[u[0]], "first": u[2]})
        slots = [struct.unpack_from("<2I", d, h[18] + BASE + s * 56) for s in range(h[17])]
        firsts = sorted({m["first"] for m in self.materials}) + [len(slots)]
        for m in self.materials:
            end = next(f for f in firsts if f > m["first"])
            m["tex"] = {}
            for tex, kind in slots[m["first"]:end]:
                m["tex"].setdefault(kind, tex)

        self.meshes = []
        for s in range(n_sub):
            u = struct.unpack_from("<52I", d, o_sub + s * 208)
            v_off, n_index, i_off, n_vert, material = u[1:6]
            n_pal, pal_off = u[23], u[24]
            palette = [skin_nodes[x] for x in struct.unpack_from(f"<{n_pal}H", d, o_palette + 2 * pal_off)]
            st, fl = stride[s], flags[s]
            colour, skinned = bool(fl & 0x80), bool(fl & 0x200)
            expect = 24 + 4 * colour + 4 * bool(fl & 0x100) + 8 * skinned  # 0x100: a second UV set
            if st != expect:
                raise ValueError(f"part {s}: vertex size {st} does not match its layout {fl:#x}")
            pos, nrm, uv, joints, weights = [], [], [], [], []
            # UVs are stored squeezed into the part's own box: stored number * scale + offset.
            su, sv, ou, ov = struct.unpack_from("<4f", d, o_sub + s * 208 + 28)
            ou, ov = ou - math.floor(ou), ov - math.floor(ov)  # the picture repeats
            for v in range(n_vert):
                o = o_vertex + v_off + v * st
                pos.append(struct.unpack_from("<3f", d, o))
                nrm.append(normal(d, o + 12))
                a, b = struct.unpack_from("<2H", d, o + 20)
                uv.append((a * su + ou, b * sv + ov))
                if skinned:
                    k = o + st - 8
                    w = list(d[k:k + 4])
                    j = [palette[x] if wt else 0 for x, wt in zip(d[k + 4:k + 8], w)]
                else:
                    w, j = [255, 0, 0, 0], [palette[0], 0, 0, 0]
                total = sum(w) or 1
                weights.append(tuple(x / total for x in w))
                joints.append(tuple(j))
            strip, tris = [], []
            for x in struct.unpack_from(f"<{n_index}H", d, o_index + i_off) + (0xFFFF,):
                if x != 0xFFFF:
                    strip.append(x)
                    continue
                for k in range(len(strip) - 2):
                    a, b, c = strip[k:k + 3]
                    if a != b and b != c and a != c:
                        tris += (b, a, c) if k & 1 else (a, b, c)
                strip = []
            if tris and max(tris) >= n_vert:
                raise ValueError(f"part {s}: triangle points past the last vertex")
            # Each shape is a whole copy of the part's vertices, stored right after the part.
            targets = []
            for t, name in enumerate(shapes.get(s, ()), 1):
                start = v_off + t * n_vert * st
                if start + n_vert * st > h[7]:
                    raise ValueError(f"part {s}: shape {name} runs past the vertex data")
                moved, turned = [], []
                for v in range(n_vert):
                    o = o_vertex + start + v * st
                    moved.append(tuple(a - b for a, b in zip(struct.unpack_from("<3f", d, o), pos[v])))
                    turned.append(tuple(a - b for a, b in zip(normal(d, o + 12), nrm[v])))
                targets.append((name, moved, turned))
            self.meshes.append({"material": material, "pos": pos, "nrm": nrm, "uv": uv, "targets": targets,
                                "joints": joints, "weights": weights, "tris": tris})


def normal(d, o):
    """The surface direction, packed as three 10-bit numbers."""
    packed = struct.unpack_from("<I", d, o)[0]
    n = [((((packed >> k) & 1023) ^ 512) - 512) / 511 for k in (0, 10, 20)]
    length = math.sqrt(sum(c * c for c in n)) or 1.0
    return tuple(c / length for c in n)


def hang_helpers(nodes):
    """The game copies the movement of the real bones onto helper bones that sit beside them.
    Blender has no such rule, so hang each helper under the bone it copies (rest pose unchanged).
    Without this, moving an arm or leg tears the mesh."""
    def under(i, top):
        while i >= 0:
            if nodes[i]["name"].startswith(top):
                return True
            i = nodes[i]["parent"]
        return False
    real = {n["name"]: i for i, n in enumerate(nodes) if under(i, "SKEL_CMN")}
    moves = []
    for i, n in enumerate(nodes):
        if not (under(i, "SKEL_SUB") or under(i, "WP_POS")):
            continue
        twist = re.fullmatch(r"s(arm|thigh)_([lr])_(?:ex_)?lo_ac", n["name"])
        if twist:
            target = f"{twist[1]}_{twist[2]}"
        elif n["name"].endswith(("_m", "_wp")):
            target = n["name"].rsplit("_", 1)[0]
        else:
            continue
        if target not in real:
            target += "_jo"
        if target in real:
            moves.append((i, real[target]))
    for i, parent in moves:
        rehang(nodes, i, parent)


def hang_spine_and_skirt(nodes):
    """The game keeps the spine and the hips side by side under "root", but a humanoid needs the
    spine to be a child of the hips, or the body tears apart when the hips move. The skirt plates
    are stored under the spine, so they go to the hips too (rest pose unchanged)."""
    index = {n["name"]: i for i, n in enumerate(nodes)}
    hips = index.get("lowerbody_jo")
    if hips is None:
        return
    for i, n in enumerate(nodes):
        if n["name"] == "upperbody_jo" or re.fullmatch(r"skirt.*_exp", n["name"]):
            rehang(nodes, i, hips)


def rehang(nodes, i, parent):
    """Give a bone a new parent without moving it."""
    nodes[i]["parent"] = parent
    nodes[i]["local"] = mul(rigid_inverse(nodes[parent]["world"]), nodes[i]["world"])


def mul(a, b):
    return [[sum(a[r][k] * b[k][c] for k in range(4)) for c in range(4)] for r in range(4)]


def rigid_inverse(m):
    """Inverse of a 3x4 transform (handles scale too)."""
    a = [row[:3] for row in m[:3]]
    c = [[a[(i + 1) % 3][(j + 1) % 3] * a[(i + 2) % 3][(j + 2) % 3]
          - a[(i + 1) % 3][(j + 2) % 3] * a[(i + 2) % 3][(j + 1) % 3] for j in range(3)] for i in range(3)]
    det = sum(a[0][j] * c[0][j] for j in range(3))
    inv = [[c[j][i] / det for j in range(3)] for i in range(3)]
    t = [-sum(inv[i][k] * m[k][3] for k in range(3)) for i in range(3)]
    return [inv[i] + [t[i]] for i in range(3)] + [[0, 0, 0, 1]]


# ---------------------------------------------------------------- glb

class Glb:
    def __init__(self):
        self.bin = bytearray()
        self.j = {"asset": {"version": "2.0", "generator": "fgo_arcade_export"}, "bufferViews": [],
                  "accessors": [], "images": [], "textures": [], "materials": [], "meshes": [],
                  "nodes": [], "skins": [], "scenes": [{"nodes": []}], "scene": 0}

    def view(self, blob, target=None):
        self.bin += b"\0" * (-len(self.bin) % 4)
        v = {"buffer": 0, "byteOffset": len(self.bin), "byteLength": len(blob)}
        if target:
            v["target"] = target
        self.bin += blob
        self.j["bufferViews"].append(v)
        return len(self.j["bufferViews"]) - 1

    def accessor(self, rows, code, comp, kind, target=None, bounds=False):
        flat = [x for row in rows for x in row] if kind != "SCALAR" else rows
        a = {"bufferView": self.view(struct.pack(f"<{len(flat)}{code}", *flat), target),
             "componentType": comp, "count": len(rows), "type": kind}
        if bounds:
            a["min"] = [min(c) for c in zip(*rows)]
            a["max"] = [max(c) for c in zip(*rows)]
        self.j["accessors"].append(a)
        return len(self.j["accessors"]) - 1

    def save(self, path):
        self.bin += b"\0" * (-len(self.bin) % 4)
        self.j["buffers"] = [{"byteLength": len(self.bin)}]
        for key in [k for k, v in self.j.items() if v == []]:
            del self.j[key]
        text = json.dumps(self.j, separators=(",", ":")).encode()
        text += b" " * (-len(text) % 4)
        path.write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(self.bin))
                         + struct.pack("<I4s", len(text), b"JSON") + text
                         + struct.pack("<I4s", len(self.bin), b"BIN\0") + self.bin)


def export(model, tex, path):
    g = Glb()
    nodes = model.nodes
    # The bone tree is every node except the empty "mesh group" nodes (*_gp and their children).
    bones, skip = [], set()
    for i, n in enumerate(nodes):
        if n["name"].endswith("_gp") or n["parent"] in skip:
            skip.add(i)
        else:
            bones.append(i)
    used = {j for m in model.meshes for js, ws in zip(m["joints"], m["weights"])
            for j, w in zip(js, ws) if w}
    if used - set(bones):
        bones = list(range(len(nodes)))
    slot = {node: k for k, node in enumerate(bones)}
    for i in bones:
        n = nodes[i]
        m = n["local"]
        g.j["nodes"].append({"name": n["name"],
                             "matrix": [m[r][c] if r < 3 else float(c == 3) for c in range(4) for r in range(4)]})
    for i in bones:
        p = nodes[i]["parent"]
        if p < 0:
            g.j["scenes"][0]["nodes"].append(slot[i])
        else:
            g.j["nodes"][slot[p]].setdefault("children", []).append(slot[i])
    inverse = []
    for i in bones:
        m = rigid_inverse(nodes[i]["world"])
        inverse.append([m[r][c] for c in range(4) for r in range(4)])
    g.j["skins"].append({"joints": list(range(len(bones))),
                         "inverseBindMatrices": g.accessor(inverse, "f", 5126, "MAT4")})

    images = {}
    used_materials = sorted({m["material"] for m in model.meshes})
    for mi in used_materials:
        mat = model.materials[mi]
        out = {"name": mat["name"], "doubleSided": True,
               "pbrMetallicRoughness": {"metallicFactor": 0.0, "roughnessFactor": 1.0}}
        colour, alpha = mat["tex"].get(SLOT_COLOUR), mat["tex"].get(SLOT_ALPHA)
        image = tex.get(colour) if colour is not None else None
        if image:
            key = (colour, alpha)
            if key not in images:
                w, h, rgba = image
                mask = tex.get(alpha) if alpha is not None else None
                if mask:
                    rgba = bytearray(rgba)
                    mw, mh, m = mask
                    for y in range(h):
                        for x in range(w):
                            rgba[(y * w + x) * 4 + 3] = m[((y * mh // h) * mw + x * mw // w) * 4]
                holes = min(rgba[3::4]) < 250
                view = g.view(png(w, h, rgba))
                g.j["images"].append({"name": tex.list[colour][0], "bufferView": view, "mimeType": "image/png"})
                g.j["textures"].append({"source": len(g.j["images"]) - 1})
                images[key] = (len(g.j["textures"]) - 1, holes)
            index, holes = images[key]
            out["pbrMetallicRoughness"]["baseColorTexture"] = {"index": index}
            if holes:
                out["alphaMode"] = "BLEND" if "cheek" in mat["name"] else "MASK"
        if "cheek" in mat["name"]:
            # The blush layer. The game's art shows it only on embarrassed faces, so it starts
            # invisible; raise the last number (0 to 1) to show it.
            out["pbrMetallicRoughness"]["baseColorFactor"] = [1.0, 1.0, 1.0, 0.0]
        g.j["materials"].append(out)

    triangles = 0
    for k, m in enumerate(model.meshes):
        if not m["tris"]:
            continue
        name = f"{k:02d}_{model.materials[m['material']]['name']}"
        joints = [tuple(slot[j] if w else 0 for j, w in zip(js, ws)) for js, ws in zip(m["joints"], m["weights"])]
        prim = {"attributes": {
            "POSITION": g.accessor(m["pos"], "f", 5126, "VEC3", 34962, True),
            "NORMAL": g.accessor(m["nrm"], "f", 5126, "VEC3", 34962),
            "TEXCOORD_0": g.accessor(m["uv"], "f", 5126, "VEC2", 34962),
            "JOINTS_0": g.accessor(joints, "H", 5123, "VEC4", 34962),
            "WEIGHTS_0": g.accessor(m["weights"], "f", 5126, "VEC4", 34962)},
            "indices": g.accessor(m["tris"], "H", 5123, "SCALAR", 34963),
            "material": used_materials.index(m["material"])}
        triangles += len(m["tris"]) // 3
        mesh = {"name": name, "primitives": [prim]}
        if m["targets"]:
            prim["targets"] = [{"POSITION": g.accessor(moved, "f", 5126, "VEC3", 34962, True),
                                "NORMAL": g.accessor(turned, "f", 5126, "VEC3", 34962)}
                               for _, moved, turned in m["targets"]]
            mesh["weights"] = [0.0] * len(m["targets"])
            mesh["extras"] = {"targetNames": [t[0] for t in m["targets"]]}
        g.j["meshes"].append(mesh)
        g.j["nodes"].append({"name": name, "mesh": len(g.j["meshes"]) - 1, "skin": 0})
        g.j["scenes"][0]["nodes"].append(len(g.j["nodes"]) - 1)
    g.save(path)
    names = [nodes[i]["name"] for i in bones]
    print(f"{path.name}: {len(g.j['meshes'])} parts, {triangles} triangles, {len(bones)} bones "
          f"({len(used)} move the mesh), {len(images)} textures, "
          f"{len({t[0] for m in model.meshes for t in m['targets']})} face shapes")
    return names


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("input", type=Path)
    ap.add_argument("out_dir", type=Path)
    ap.add_argument("--prefix")
    ap.add_argument("--png", action="store_true")
    a = ap.parse_args()
    files = sorted(a.input.glob("*_obj.bin")) or sorted(a.input.glob("*/*_obj.bin"))
    if not files:
        sys.exit(f"no *_obj.bin under {a.input}")
    a.out_dir.mkdir(parents=True, exist_ok=True)
    for f in files:
        stem = f.name[:-len("_obj.bin")]
        name = stem
        if a.prefix:
            kind, _, variant = stem.split("_")
            name = f"{a.prefix}_{'weapon_' if kind == 'wp' else ''}{variant}"
        model = Model(f)
        tex = Textures(f.with_name(stem + "_tex.bin"))
        export(model, tex, a.out_dir / f"{name}.glb")
        if a.png:
            folder = a.out_dir / "textures" / name
            folder.mkdir(parents=True, exist_ok=True)
            for i, (label, _) in enumerate(tex.list):
                image = None if "ramp" in label else tex.get(i)
                if image:
                    safe = "".join(c if c.isalnum() or c in "_-" else "_" for c in label)
                    (folder / f"{safe}.png").write_bytes(png(*image))


if __name__ == "__main__":
    main()

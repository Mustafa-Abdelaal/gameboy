#!/usr/bin/env python3
"""A Cursed Clash skeletal mesh (retoc unpack, no game files needed) to a skinned .glb.

python3 -I tools/jjk/sk_to_glb.py <SK_*.uasset> <out.glb> [--texture <slot regex>=<png>]... [--drop <slot regex>]

Proven on Gojo (SK_CP_051_00) only. It does not read the engine's property tables (that needs a "mappings" file from
the game); it finds the skeleton and the buffers by their shape and checks that the counts add up.
"""
import argparse
import json
import re
import struct
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from uasset_common import Package  # noqa: E402

# Flat colours for materials whose texture is in the game, not in the mod. First match wins.
FLAT = [(r'Hair', (0.82, 0.84, 0.88)), (r'Eyes', (0.12, 0.45, 0.85)), (r'Face|Skin', (0.80, 0.55, 0.43)),
        (r'Glass|Lens|Metal', (0.03, 0.03, 0.04)), (r'.', (0.05, 0.05, 0.07))]
DROP = r'Outline|Toonline|Decal|Lens'     # shells drawn by the game's own shaders; they would cover the body


def u32(b, o):
    return struct.unpack_from('<I', b, o)[0]


def find_skeleton(p):
    b, n = p.b, len(p.names)
    for o in range(p.header_size, len(b) - 128):
        c = u32(b, o)
        if not 20 < c < 1000 or o + 8 + 92 * c > len(b) or u32(b, o + 4 + 12 * c) != c:
            continue
        bones = [struct.unpack_from('<IIi', b, o + 4 + 12 * i) for i in range(c)]
        if all(a < n and (par == -1 if i == 0 else 0 <= par < i) for i, (a, _, par) in enumerate(bones)):
            poses = [struct.unpack_from('<10d', b, o + 8 + 12 * c + 80 * i) for i in range(c)]
            return o, [(p.names[a], par) for a, _, par in bones], poses
    sys.exit('no reference skeleton found')


def find_materials(p, end):
    """Material slot names in order: (negative import index, slot name, 0, ...) entries before the skeleton."""
    out = []
    for o in range(p.header_size, end - 16):
        imp, name, num, zero = struct.unpack_from('<iIII', p.b, o)
        if -200 < imp < 0 and name < len(p.names) and p.names[name].startswith('MI_') and num == 0 and zero == 0:
            out.append(p.names[name])
    return out


def find_buffers(b, start):
    for o in range(start, len(b) - 16):
        if u32(b, o) == 12 and u32(b, o + 8) == 12 and u32(b, o + 4) == u32(b, o + 12) and 100 < u32(b, o + 4) < 500000:
            count = u32(b, o + 4)
            for i in range(o - 9, start, -1):
                size = b[i]
                if size in (2, 4) and u32(b, i + 1) == size and i + 9 + size * u32(b, i + 5) == o:
                    return i, o, count, u32(b, i + 5), size
    sys.exit('no vertex buffers found')


def find_sections(b, start, end, bones, verts, indices):
    """Sections follow each other: their triangles add up to the index count, their vertices to the vertex count."""
    out, base_i, base_v, o = [], 0, 0, start
    while base_i < indices:
        while o < end and not (b[o] == 1 and b[o + 1] in (0, 1) and struct.unpack_from('<i', b, o + 4)[0] == base_i
                               and 0 <= struct.unpack_from('<h', b, o + 2)[0] < 100 and 0 < u32(b, o + 8) * 3 <= indices - base_i):
            o += 1
        if o >= end:
            sys.exit('sections do not add up')
        material, tris = struct.unpack_from('<h', b, o + 2)[0], u32(b, o + 8)
        for j in range(o + 12, o + 80):
            k = u32(b, j)
            if not 0 < k <= bones:
                continue
            bone_map = struct.unpack_from('<%dH' % k, b, j + 4)
            nv, influences = struct.unpack_from('<II', b, j + 4 + 2 * k)
            if max(bone_map) < bones and 0 < nv <= verts - base_v and 1 <= influences <= 12:
                break
        else:
            o += 1          # it only looked like a section
            continue
        out.append((material, base_i, tris, base_v, nv, bone_map))
        base_i, base_v, o = base_i + 3 * tris, base_v + nv, j
    if base_v != verts:
        sys.exit('sections cover %d of %d vertices' % (base_v, verts))
    return out


def read_mesh(path):
    p = Package(path)
    b = p.b
    skel_at, bones, poses = find_skeleton(p)
    idx_at, pos_at, verts, indices, isize = find_buffers(b, skel_at)
    index = struct.unpack_from('<%d%s' % (indices, 'H' if isize == 2 else 'I'), b, idx_at + 9)
    pos = [struct.unpack_from('<3f', b, pos_at + 16 + 12 * i) for i in range(verts)]
    o = pos_at + 16 + 12 * verts + 2                       # strip flags
    uv_count, nv, full_uv, precise = struct.unpack_from('<4I', b, o)
    if nv != verts or precise:
        sys.exit('unexpected tangent buffer')
    o += 16
    size, num = struct.unpack_from('<2I', b, o)
    normals = [struct.unpack_from('<3b', b, o + 8 + size * i + 4) for i in range(verts)]
    o += 8 + size * num
    size, num = struct.unpack_from('<2I', b, o)
    uvs = [struct.unpack_from('<2f' if full_uv else '<2e', b, o + 8 + size * uv_count * i) for i in range(verts)]
    o += 8 + size * num
    variable, influences, total, nv, wide = struct.unpack_from('<5I', b, o + 2)
    size, num = struct.unpack_from('<2I', b, o + 22)
    if variable or wide or nv != verts or num != 2 * influences * verts:
        sys.exit('unexpected skin weight buffer')
    weights = [struct.unpack_from('<%dB' % (2 * influences), b, o + 30 + 2 * influences * i) for i in range(verts)]
    sections = find_sections(b, skel_at, idx_at, len(bones), verts, indices)
    return (bones, poses, find_materials(p, skel_at), sections, index, pos, normals, uvs, weights, influences)


def matrix(t, q, s):
    x, y, z, w = q
    r = [[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
         [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
         [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]]
    return [[r[i][0] * s[0], r[i][1] * s[1], r[i][2] * s[2], t[i]] for i in range(3)] + [[0, 0, 0, 1]]


def mul(a, b):
    return [[sum(a[i][k] * b[k][j] for k in range(4)) for j in range(4)] for i in range(4)]


def inverse(m):
    a = [row[:] + [1.0 if i == j else 0.0 for j in range(4)] for i, row in enumerate(m)]
    for c in range(4):
        pivot = max(range(c, 4), key=lambda r: abs(a[r][c]))
        a[c], a[pivot] = a[pivot], a[c]
        a[c] = [v / a[c][c] for v in a[c]]
        for r in range(4):
            if r != c:
                a[r] = [v - a[r][c] * w for v, w in zip(a[r], a[c])]
    return [row[4:] for row in a]


class Glb:
    def __init__(self):
        self.bin = bytearray()
        self.j = {'asset': {'version': '2.0'}, 'bufferViews': [], 'accessors': [], 'materials': [], 'images': [],
                  'textures': [], 'nodes': []}

    def view(self, data):
        while len(self.bin) % 4:
            self.bin.append(0)
        self.j['bufferViews'].append({'buffer': 0, 'byteOffset': len(self.bin), 'byteLength': len(data)})
        self.bin += data
        return len(self.j['bufferViews']) - 1

    def accessor(self, fmt, component, kind, rows, bounds=False):
        data = b''.join(struct.pack('<' + fmt, *r) for r in rows)
        a = {'bufferView': self.view(data), 'componentType': component, 'count': len(rows), 'type': kind}
        if bounds:
            a['min'] = [min(c) for c in zip(*rows)]
            a['max'] = [max(c) for c in zip(*rows)]
        self.j['accessors'].append(a)
        return len(self.j['accessors']) - 1

    def save(self, path):
        self.j['buffers'] = [{'byteLength': len(self.bin)}]
        for key in ('images', 'textures'):
            if not self.j[key]:
                del self.j[key]
        text = json.dumps(self.j).encode()
        text += b' ' * (-len(text) % 4)
        self.bin += bytes(-len(self.bin) % 4)
        with open(path, 'wb') as f:
            f.write(struct.pack('<III', 0x46546C67, 2, 28 + len(text) + len(self.bin)))
            f.write(struct.pack('<II', len(text), 0x4E4F534A) + text)
            f.write(struct.pack('<II', len(self.bin), 0x004E4942) + self.bin)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('mesh')
    ap.add_argument('out')
    ap.add_argument('--texture', action='append', default=[])
    ap.add_argument('--drop', default=DROP)
    args = ap.parse_args()
    bones, poses, slots, sections, index, pos, normals, uvs, weights, inf = read_mesh(args.mesh)

    # UE is centimetres, Z up, left-handed; swapping Y and Z gives glTF's Y up, right-handed, facing +Z.
    def point(v):
        return (v[0] * 0.01, v[2] * 0.01, v[1] * 0.01)

    g = Glb()
    world, nodes = [], g.j['nodes']
    for i, ((name, parent), d) in enumerate(zip(bones, poses)):
        t, q, s = point(d[4:7]), (-d[0], -d[2], -d[1], d[3]), (d[7], d[9], d[8])
        local = matrix(t, q, s)
        world.append(local if parent < 0 else mul(world[parent], local))
        nodes.append({'name': name, 'translation': t, 'rotation': q, 'scale': s})
        if parent >= 0:
            nodes[parent].setdefault('children', []).append(i)
    ibm = [[inverse(m)[r][c] for c in range(4) for r in range(4)] for m in world]
    skin = {'joints': list(range(len(bones))), 'inverseBindMatrices': g.accessor('16f', 5126, 'MAT4', ibm)}

    made = {}
    for slot_regex, png in (t.split('=', 1) for t in args.texture):
        g.j['images'].append({'bufferView': g.view(Path(png).read_bytes()), 'mimeType': 'image/png'})
        g.j['textures'].append({'source': len(g.j['images']) - 1})
        made[slot_regex] = len(g.j['textures']) - 1

    def material(slot):
        pbr = {'metallicFactor': 0.0, 'roughnessFactor': 0.9}
        texture = next((n for r, n in made.items() if re.search(r, slot)), None)
        if texture is None:
            pbr['baseColorFactor'] = list(next(c for r, c in FLAT if re.search(r, slot))) + [1.0]
        else:
            pbr['baseColorTexture'] = {'index': texture}
        g.j['materials'].append({'name': slot, 'pbrMetallicRoughness': pbr, 'doubleSided': True})
        return len(g.j['materials']) - 1

    primitives = []
    for mat, base_i, tris, base_v, nv, bone_map in sections:
        slot = slots[mat] if mat < len(slots) else 'material_%d' % mat
        if args.drop and re.search(args.drop, slot) or tris < 2:
            continue
        verts = range(base_v, base_v + nv)
        joints, shares = [], []
        for v in verts:
            pairs = sorted(zip(weights[v][inf:], weights[v][:inf]), reverse=True)[:4]
            total = sum(w for w, _ in pairs) or 1
            pairs += [(0, 0)] * (4 - len(pairs))
            joints.append([bone_map[k] if w else 0 for w, k in pairs])
            shares.append([w / total for w, _ in pairs])
        normal = []
        for v in verts:
            x, y, z = normals[v]
            length = (x * x + y * y + z * z) ** 0.5 or 1.0
            normal.append((x / length, z / length, y / length))
        faces = [(index[i] - base_v, index[i + 1] - base_v, index[i + 2] - base_v)
                 for i in range(base_i, base_i + 3 * tris, 3)]
        attributes = {'POSITION': g.accessor('3f', 5126, 'VEC3', [point(pos[v]) for v in verts], True),
                      'NORMAL': g.accessor('3f', 5126, 'VEC3', normal),
                      'TEXCOORD_0': g.accessor('2f', 5126, 'VEC2', [uvs[v] for v in verts]),
                      'JOINTS_0': g.accessor('4H', 5123, 'VEC4', joints),
                      'WEIGHTS_0': g.accessor('4f', 5126, 'VEC4', shares)}
        primitives.append({'attributes': attributes, 'material': material(slot),
                           'indices': g.accessor('I', 5125, 'SCALAR', [(i,) for f in faces for i in f])})
        print('%-28s %6d triangles %6d vertices' % (slot, tris, nv))
    nodes.append({'name': Path(args.mesh).stem, 'mesh': 0, 'skin': 0})
    g.j.update(meshes=[{'primitives': primitives}], skins=[skin], scenes=[{'nodes': [0, len(nodes) - 1]}], scene=0)
    g.save(args.out)
    print('%d bones, %d material slots, wrote %s' % (len(bones), len(slots), args.out))


if __name__ == '__main__':
    main()

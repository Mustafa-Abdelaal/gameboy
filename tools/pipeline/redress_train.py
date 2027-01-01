#!/usr/bin/env python3
"""Dress Caelus's body (the train_base skin) as Train Heartnet: cut parts off the model and paint new textures.

    python3 -I tools/pipeline/redress_train.py [--preview FOLDER]

Run it after tools/pipeline/graft_gun.py (H50-body.md has the order). It only deletes faces and moves the gun's
texture spots; it builds no new shapes. It writes *_train.png copies of the body, hair and body light map textures (the originals stay)
and edits assets/characters/train_base/train_base.glb in place; on an already dressed model it only repaints.
--preview FOLDER also draws front/back pictures of the result with no Godot, for a quick look. Stdlib only.
"""
import collections
import colorsys
import os
import struct
import sys
import zlib

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools", "anim"))
sys.path.insert(0, os.path.join(ROOT, "tools", "pipeline"))
from unity_anim_to_glb import read_glb, write_glb  # noqa: E402
from graft_gun import reader  # noqa: E402

HERE = os.path.join(ROOT, "assets", "characters", "train_base")
GLB = os.path.join(HERE, "train_base.glb")
TEX = os.path.join(HERE, "train_base_Avatar_PlayerBoy_00_%s%s.png")
BODY_TRIANGLES = 15465  # the uncut body; the part numbers below only fit this mesh
SIZE = 1024

# Parts of the Body mesh (pieces that share no corner), numbered from the biggest.
COAT = 0  # coat, sleeves, hood, gloves and the hanging ribbons
SHIRT, TROUSERS, HIPS, BOOTS = 1, 2, 5, (3, 4)
REMOVE = {6, 9, 13, 37, 38, 46, 47, 48,  # chain and medal on the hip
          7, 19, 20, 21, 22, 25, 33, 34,  # emblem, coins, clips and yellow strap on the back
          14, 15, 16, 23, 24, 26, 27, 31, 32, 35, 36, 39,  # yellow lapels, shoulder straps, badge, chest pins
          44, 45}  # clasps on the coat tail
WAIST = 1.06  # metres; coat pieces that end below this are the long skirt
HOOD_TOP = 1.46  # the one coat piece that rises this high

# flat colours painted at these spots of the body texture, for the gun
GUN_BLACK, GUN_STEEL, GUN_GOLD = (1000, 420), (1000, 440), (1000, 460)
# The light map says which material a spot is (it picks the shading colours). These are the values under the
# neck's bare skin. The former gloves keep their leather values otherwise, and look paler than the face.
SKIN_LIGHT = (255, 100, 0, 5)
BARE = ("hand", "wrist", "forearm")


def png_read(path):
    data = open(path, "rb").read()
    i, idat = 8, bytearray()
    while i < len(data):
        n = struct.unpack(">I", data[i:i + 4])[0]
        kind, chunk = data[i + 4:i + 8], data[i + 8:i + 8 + n]
        if kind == b"IHDR":
            w, h, depth, colour = struct.unpack(">IIBB", chunk[:10])
            assert depth == 8 and colour in (2, 6), path
        elif kind == b"IDAT":
            idat += chunk
        i += 12 + n
    bpp = 4 if colour == 6 else 3
    raw, step, out, prev, p = zlib.decompress(bytes(idat)), w * bpp, bytearray(), bytearray(w * bpp), 0
    for _ in range(h):
        f, line = raw[p], bytearray(raw[p + 1:p + 1 + step])
        p += 1 + step
        for x in range(step):
            if f == 0:
                break
            a = line[x - bpp] if x >= bpp else 0
            b, c = prev[x], prev[x - bpp] if x >= bpp else 0
            if f == 1:
                add = a
            elif f == 2:
                add = b
            elif f == 3:
                add = (a + b) // 2
            else:
                q = a + b - c
                pa, pb, pc = abs(q - a), abs(q - b), abs(q - c)
                add = a if pa <= pb and pa <= pc else b if pb <= pc else c
            line[x] = (line[x] + add) & 255
        out += line
        prev = line
    return w, h, bpp, out


def png_write(path, w, h, bpp, data):
    raw = bytearray()
    for y in range(h):
        raw.append(0)
        raw += data[y * w * bpp:(y + 1) * w * bpp]

    def chunk(k, d):
        return struct.pack(">I", len(d)) + k + d + struct.pack(">I", zlib.crc32(k + d))

    head = struct.pack(">IIBBBBB", w, h, 8, 6 if bpp == 4 else 2, 0, 0, 0)
    open(path, "wb").write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", head) + chunk(b"IDAT", zlib.compress(bytes(raw), 9))
                           + chunk(b"IEND", b""))


def load(js, binary, name):
    read = reader(js, binary)
    node = next(n for n in js["nodes"] if n.get("name") == name and "mesh" in n)
    prim = js["meshes"][node["mesh"]]["primitives"][0]
    index = [x[0] for x in read(prim["indices"])]
    return {"prim": prim, "P": read(prim["attributes"]["POSITION"]), "U": read(prim["attributes"]["TEXCOORD_0"]),
            "T": [tuple(index[i:i + 3]) for i in range(0, len(index), 3)]}


def groups(mesh, tris, by_place):
    """The connected pieces of tris, biggest first. by_place also joins corners that only share a position."""
    par, seen = {}, {}

    def find(x):
        par.setdefault(x, x)
        while par[x] != x:
            par[x] = par[par[x]]
            x = par[x]
        return x

    if by_place:
        for i, v in enumerate(mesh["P"]):
            key = tuple(round(c, 4) for c in v)
            if key in seen:
                par[find(i)] = find(seen[key])
            else:
                seen[key] = i
    for t in tris:
        a, b, c = mesh["T"][t]
        root = find(a)
        par[find(b)] = root
        par[find(c)] = root
    out = collections.defaultdict(list)
    for t in tris:
        out[find(mesh["T"][t][0])].append(t)
    return sorted(out.values(), key=lambda x: (-len(x), x[0]))


def bounds(mesh, tris):
    points = [mesh["P"][i] for t in tris for i in mesh["T"][t]]
    return [min(p[k] for p in points) for k in range(3)], [max(p[k] for p in points) for k in range(3)]


def centre_colour(mesh, t, tex):
    w, h, bpp, data = tex
    u = sum(mesh["U"][i][0] for i in mesh["T"][t]) / 3
    v = sum(mesh["U"][i][1] for i in mesh["T"][t]) / 3
    o = (min(h - 1, int(v * h)) * w + min(w - 1, int(u * w))) * bpp
    return [x / 255 for x in data[o:o + 3]]


def is_gold(rgb):
    h, s, v = colorsys.rgb_to_hsv(*rgb)
    return s > 0.3 and 0.06 < h < 0.17 and v > 0.45


def sort_out(mesh, tex):
    """{triangle: what it is} for every Body triangle that stays. Missing triangles are cut off."""
    kind = {}
    for number, part in enumerate(groups(mesh, range(len(mesh["T"])), True)):
        if number in REMOVE:
            continue
        if number != COAT:
            low, high = bounds(mesh, part)
            name = ("hand" if max(-low[0], high[0]) > 0.4 else "jacket" if low[1] > 1.15 and number != SHIRT else
                    "cuff" if number in (10, 11) else "shirt" if number == SHIRT else "trousers" if number in (TROUSERS, HIPS)
                    else "boots" if number in BOOTS else "belt")
            kind.update({t: name for t in part})
            continue
        for piece in groups(mesh, part, False):
            low, high = bounds(mesh, piece)
            reach = max(abs(low[0]), abs(high[0]))
            if len(piece) <= 12 and high[1] > 1.39 and reach < 0.16:
                continue  # stubs of the removed shoulder straps
            gold = sum(is_gold(centre_colour(mesh, t, tex)) for t in piece) / len(piece)
            if high[1] > HOOD_TOP or (reach < 0.3 and high[1] <= WAIST):
                continue  # hood, long skirt
            if gold > 0.6 and (low[1] < 0.9 or low[2] < -0.09 or reach < 0.2):
                continue  # ribbons
            if reach > 0.43 or (reach > 0.36 and high[1] < 0.95):
                name = "hand"  # glove and fingers
            elif reach > 0.36 and high[1] < 1.08:
                name = "wrist"
            elif reach > 0.3 and high[1] < 1.15 and low[1] > 0.98:
                name = "forearm"
            elif reach > 0.22 and low[1] > 1.06 and high[1] < 1.2:
                name = "cuff"
            else:
                name = "jacket"
            kind.update({t: name for t in piece})
    return kind


def raster(points):
    (x0, y0), (x1, y1), (x2, y2) = points
    d = (y1 - y2) * (x0 - x2) + (x2 - x1) * (y0 - y2)
    if abs(d) < 1e-9:
        return
    for y in range(int(min(y0, y1, y2)) - 1, int(max(y0, y1, y2)) + 2):
        for x in range(int(min(x0, x1, x2)) - 1, int(max(x0, x1, x2)) + 2):
            a = ((y1 - y2) * (x + 0.5 - x2) + (x2 - x1) * (y + 0.5 - y2)) / d
            b = ((y2 - y0) * (x + 0.5 - x2) + (x0 - x2) * (y + 0.5 - y2)) / d
            yield x, y, a, b, 1 - a - b


def shade(light, base):
    """base colour, darkened or lifted by how light the old texel was against the coat's usual grey."""
    return [min(255, int(c * light)) for c in base]


def new_colour(kind, rgb):
    r, g, b = rgb
    h, s, v = colorsys.rgb_to_hsv(r, g, b)
    skin = v > 0.8 and 0.01 < h < 0.1 and 0.08 < s < 0.35
    if v < 0.12 and kind not in ("cuff", "wrist", "forearm"):
        return None  # drawn lines stay (not the ribbon wraps drawn on the arms)
    if kind == "jacket":
        # every other colour goes blue, with only a little of the old light and shade, so no trim or emblem shows
        return shade(max(0.75, min(1.15, v / 0.36)), (38, 52, 112))
    if kind == "cuff":
        return shade(0.55 + v * 0.7, (226, 224, 232))
    if kind in ("hand", "wrist", "forearm"):
        if skin:
            return None
        return shade(0.9 + v * 0.15, (249, 220, 206))
    if kind == "trousers":
        return shade(min(1.5, v / 0.34), (33, 31, 38)) if v < 0.75 else None
    if kind == "boots":
        return shade(min(1.6, v / 0.34), (46, 36, 34)) if v < 0.75 else shade(v, (80, 70, 68))
    if kind == "belt":
        return None if is_gold(rgb) else shade(min(1.6, v / 0.4), (74, 46, 32))
    return None


def tattoo(x, y):
    """Is the chest point (x, y) in metres on the ink of XIII? Drawn on his left, just under the collarbone."""
    u, v = (x - 0.018) / 0.042, (y - 1.352) / 0.03  # 0..1 across and up the mark
    if not (0 <= u <= 1 and 0 <= v <= 1):
        return False
    if v < 0.09 or v > 0.91:
        return True  # top and bottom bar
    cross = min(abs(u - (0.03 + 0.34 * v)), abs(u - (0.37 - 0.34 * v)))
    return cross < 0.055 or min(abs(u - c) for c in (0.54, 0.74, 0.94)) < 0.05


def paint(mesh, kind, original):
    w, h, bpp, data = original
    assert (w, h) == (SIZE, SIZE)
    out, done = bytearray(data), {}
    order = ["shirt", "jacket", "trousers", "belt", "boots", "forearm", "wrist", "hand", "cuff"]
    for name in order:
        for t, what in kind.items():
            if what != name:
                continue
            tri = mesh["T"][t]
            for x, y, a, b, c in raster([(mesh["U"][i][0] * w, mesh["U"][i][1] * h) for i in tri]):
                inside = min(a, b, c) >= -0.02
                if not (0 <= x < w and 0 <= y < h) or (not inside and (x, y) in done):
                    continue
                if not inside and min(a, b, c) < -0.6:
                    continue
                done[(x, y)] = inside
                o = (y * w + x) * bpp
                colour = new_colour(name, [v / 255 for v in data[o:o + 3]])
                if name == "shirt" and inside:
                    point = [a * mesh["P"][tri[0]][k] + b * mesh["P"][tri[1]][k] + c * mesh["P"][tri[2]][k] for k in range(3)]
                    if point[2] > 0 and tattoo(point[0], point[1]):
                        colour = (52, 40, 48)
                    elif point[2] < -0.02 and point[1] < 1.43:
                        colour = (38, 52, 112)  # the shirt's back showed where the hood was
                if colour:  # a spot two pieces share keeps the colour one of them gave it
                    out[o:o + 3] = bytes(colour)
    for (sx, sy), colour in ((GUN_BLACK, (26, 25, 30)), (GUN_STEEL, (122, 124, 136)), (GUN_GOLD, (214, 142, 48))):
        for y in range(sy - 7, sy + 8):
            for x in range(sx - 7, sx + 8):
                out[(y * w + x) * bpp:(y * w + x) * bpp + 3] = bytes(colour)
    return w, h, bpp, out


def skin_light(mesh, kind, original):
    """The light map with the skin material on the bare arms and hands."""
    w, h, bpp, data = original
    assert bpp == 4
    out = bytearray(data)
    for t, name in kind.items():
        if name not in BARE:
            continue
        for x, y, a, b, c in raster([(mesh["U"][i][0] * w, mesh["U"][i][1] * h) for i in mesh["T"][t]]):
            if min(a, b, c) >= -0.6 and 0 <= x < w and 0 <= y < h:
                out[(y * w + x) * 4:(y * w + x) * 4 + 4] = bytes(SKIN_LIGHT)
    return w, h, bpp, out


def brown_hair(original):
    w, h, bpp, data = original
    out = bytearray(data)
    stops = [(0, (12, 6, 4)), (100, (42, 22, 14)), (150, (86, 46, 24)), (182, (112, 64, 32)), (215, (172, 118, 62)),
             (255, (226, 180, 112))]
    table = []
    for light in range(256):
        low, high = next((a, b) for a, b in zip(stops, stops[1:]) if a[0] <= light <= b[0])
        f = (light - low[0]) / (high[0] - low[0])
        table.append(bytes(int(low[1][k] + f * (high[1][k] - low[1][k])) for k in range(3)))
    for o in range(0, len(out), bpp):
        out[o:o + 3] = table[(data[o] * 3 + data[o + 1] * 6 + data[o + 2]) // 10]
    return w, h, bpp, out


def paint_gun(js, binary):
    """Point each gun corner at a black, steel or gold spot. Gun bone space: barrel -Y, up +Z."""
    gun = load(js, binary, "Body_Weapon")
    low, high = bounds(gun, range(len(gun["T"])))
    at = js["accessors"][gun["prim"]["attributes"]["TEXCOORD_0"]]
    start = js["bufferViews"][at["bufferView"]]["byteOffset"] + at.get("byteOffset", 0)
    for i, p in enumerate(gun["P"]):
        along = (high[1] - p[1]) / (high[1] - low[1])  # 0 at the back of the grip, 1 at the muzzle
        up = (p[2] - low[2]) / (high[2] - low[2])  # 0 at the bottom of the grip, 1 on the sights
        spot = GUN_GOLD if along > 0.93 or up < 0.07 or (along > 0.45 and up < 0.62) else \
            GUN_STEEL if along > 0.45 and up > 0.8 else GUN_BLACK
        struct.pack_into("<2f", binary, start + i * 8, spot[0] / SIZE, spot[1] / SIZE)


def main(preview=""):
    js, binary = read_glb(GLB)
    binary = bytearray(binary)
    original = png_read(TEX % ("Body_Color_A", ""))
    dressed = js["asset"].get("extras", {}).get("train_dress")
    body = load(js, binary, "Body")
    if dressed:
        kind = {t: name for name, ts in dressed.items() for t in ts}
    else:
        if len(body["T"]) != BODY_TRIANGLES:
            raise SystemExit("the body mesh changed (%d triangles); the part numbers no longer fit" % len(body["T"]))
        kind = sort_out(body, original)
        stay = sorted(kind)
        accessor = js["accessors"][body["prim"]["indices"]]
        view = js["bufferViews"][accessor["bufferView"]]
        start = view["byteOffset"] + accessor.get("byteOffset", 0)
        code = {5123: "H", 5125: "I"}[accessor["componentType"]]
        flat = [i for t in stay for i in body["T"][t]]
        struct.pack_into("<%d%s" % (len(flat), code), binary, start, *flat)
        accessor["count"] = len(flat)
        kind = {new: kind[old] for new, old in enumerate(stay)}
        body["T"] = [body["T"][t] for t in stay]
        paint_gun(js, binary)
        saved = collections.defaultdict(list)
        for t, name in kind.items():
            saved[name].append(t)
        js["asset"].setdefault("extras", {})["train_dress"] = saved
        print("cut %d of %d body triangles" % (BODY_TRIANGLES - len(stay), BODY_TRIANGLES))
    textures = {"Body_Color_A": paint(body, kind, original), "Hair_Color": brown_hair(png_read(TEX % ("Hair_Color", "")))}
    for part, picture in textures.items():
        png_write(TEX % (part, "_train"), *picture)
        print("wrote", TEX % (part, "_train"))
    png_write(TEX % ("Body_LightMap", "_train"), *skin_light(body, kind, png_read(TEX % ("Body_LightMap", ""))))
    print("wrote", TEX % ("Body_LightMap", "_train"))
    embed(js, binary, textures)
    write_glb(GLB, js, bytes(binary))
    if preview:
        draw(js, binary, preview, textures)


def embed(js, binary, textures):
    """Put the painted pictures inside the .glb too: Godot writes its pictures out from there on every import.
    Their new names (*_train.png) keep the original files untouched."""
    for image in js["images"]:
        for part in textures:
            if image["name"] in ("Avatar_PlayerBoy_00_%s.png" % part, "Avatar_PlayerBoy_00_%s_train.png" % part):
                image["name"] = "Avatar_PlayerBoy_00_%s_train.png" % part
                painted = open(TEX % (part, "_train"), "rb").read()
                view = js["bufferViews"][image["bufferView"]]
                if bytes(binary[view.get("byteOffset", 0):view.get("byteOffset", 0) + view["byteLength"]]) != painted:
                    binary.extend(b"\0" * (-len(binary) % 4))
                    view["byteOffset"], view["byteLength"] = len(binary), len(painted)
                    binary.extend(painted)
    js["buffers"][0]["byteLength"] = len(binary)
    for material in js["materials"]:
        if material["name"] == "Hades":  # the gun shows the black, steel and gold spots without the toon look too
            body = next(m for m in js["materials"] if m["name"].endswith("Body_Color_A"))
            material["pbrMetallicRoughness"] = dict(body["pbrMetallicRoughness"])


def draw(js, binary, folder, textures):
    """Front and back pictures of the dressed model (arms down-and-out rest pose), drawn here in Python."""
    scale, width, height = 520, 546, 910
    face = png_read(TEX % ("Face_Color", ""))
    gun_texture = textures["Body_Color_A"]
    image = bytearray((90, 110, 140)) * (width * 2 * height)
    for view, side in enumerate((1, -1)):
        depth = [-9e9] * (width * height)
        for name, tex in (("Body", textures["Body_Color_A"]), ("Face", face), ("Hair", textures["Hair_Color"]),
                          ("Body_Weapon", gun_texture)):
            mesh = load(js, binary, name)
            tw, th, bpp, data = tex
            for tri in mesh["T"]:
                points = [mesh["P"][i] for i in tri]
                if name == "Body_Weapon":
                    # out of its bone's space, only for the picture: beside his left hand, barrel forward
                    points = [(0.6 + p[0], 0.9 + p[2], -p[1]) for p in points]
                flat = [(width / 2 + side * p[0] * scale, (1.72 - p[1]) * scale) for p in points]
                for x, y, a, b, c in raster(flat):
                    if min(a, b, c) < -0.02 or not (0 <= x < width and 0 <= y < height):
                        continue
                    z = side * (a * points[0][2] + b * points[1][2] + c * points[2][2])
                    if z <= depth[y * width + x]:
                        continue
                    depth[y * width + x] = z
                    u = a * mesh["U"][tri[0]][0] + b * mesh["U"][tri[1]][0] + c * mesh["U"][tri[2]][0]
                    v = a * mesh["U"][tri[0]][1] + b * mesh["U"][tri[1]][1] + c * mesh["U"][tri[2]][1]
                    o = (min(th - 1, max(0, int(v * th))) * tw + min(tw - 1, max(0, int(u * tw)))) * bpp
                    at = (y * width * 2 + view * width + x) * 3
                    image[at:at + 3] = data[o:o + 3]
    os.makedirs(folder, exist_ok=True)
    png_write(os.path.join(folder, "preview.png"), width * 2, height, 3, image)


if __name__ == "__main__":
    main(sys.argv[2] if len(sys.argv) > 2 and sys.argv[1] == "--preview" else "")

"""The number work of tools/pipeline/style_fit.py, run inside Blender only because its Python has numpy.

The .glb is changed by editing its data arrays; bones, weights and piece names are never re-exported.
    tools/blender/run_blender.sh tools/blender/style_fit_blender.py pipeline/<id>/work/style_settings.json
"""
import copy
import fnmatch
import json
import os
import re
import struct
import sys
import tempfile
import zlib

import bpy
import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
TYPES = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
WIDTH = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}
ROUND_KINDS = ("hair", "face", "skin")
FLAT_KINDS = ("eyes", "brows", "mouth")  # never blurred or lifted, no shadow, no outline
LUMA = np.array([0.2126, 0.7152, 0.0722], np.float32)


def path_of(*parts):
    return os.path.join(ROOT, *parts)


# --- glb ----------------------------------------------------------------------------------------

class Glb:
    def __init__(self, path):
        data = open(path, "rb").read()
        n = struct.unpack("<I", data[12:16])[0]
        self.g = json.loads(data[20:20 + n])
        self.bin = bytearray(data[28 + n:])

    def view(self, i):
        v = self.g["bufferViews"][i]
        start = v.get("byteOffset", 0)
        return bytes(self.bin[start:start + v["byteLength"]])

    def read(self, i):
        a = self.g["accessors"][i]
        dtype, width, count = TYPES[a["componentType"]], WIDTH[a["type"]], a["count"]
        if "sparse" in a or "bufferView" not in a:  # face shapes often store only the points that move
            out = self.read_dense(a, dtype, width, count) if "bufferView" in a else np.zeros((count, width), dtype)
            sp = a.get("sparse")
            if sp:
                at = self.items(sp["indices"], TYPES[sp["indices"]["componentType"]], 1, sp["count"])[:, 0]
                out[at] = self.items(sp["values"], dtype, width, sp["count"])
        else:
            out = self.read_dense(a, dtype, width, count)
        if a.get("normalized") and dtype != np.float32:
            out = out.astype(np.float32) / np.iinfo(dtype).max
        return out

    def items(self, ref, dtype, width, count):
        start = self.g["bufferViews"][ref["bufferView"]].get("byteOffset", 0) + ref.get("byteOffset", 0)
        size = np.dtype(dtype).itemsize * width * count
        return np.frombuffer(bytes(self.bin[start:start + size]), dtype).reshape(count, width)

    def read_dense(self, a, dtype, width, count):
        v = self.g["bufferViews"][a["bufferView"]]
        size = np.dtype(dtype).itemsize * width
        stride = v.get("byteStride", size)
        start = v.get("byteOffset", 0) + a.get("byteOffset", 0)
        raw = np.frombuffer(bytes(self.bin[start:start + stride * (count - 1) + size]), np.uint8)
        rows = raw[(np.arange(count)[:, None] * stride + np.arange(size)[None, :])]
        return rows.reshape(-1).view(dtype).reshape(count, width).copy()

    def add(self, array, like, component=None):
        """Append an array as a new accessor shaped like accessor `like`; returns its index."""
        acc = self.g["accessors"][like]
        component = component or acc["componentType"]
        dtype = TYPES[component]
        if acc.get("normalized") and dtype != np.float32:
            array = np.round(array * np.iinfo(dtype).max)
        array = np.ascontiguousarray(array.astype(dtype))
        row = array.dtype.itemsize * (array.shape[1] if array.ndim > 1 else 1)
        pad = (-row) % 4 if acc["type"] != "SCALAR" else 0
        if pad:
            array = np.concatenate([array, np.zeros((len(array), pad // array.dtype.itemsize), dtype)], 1)
        while len(self.bin) % 4:
            self.bin.append(0)
        view = {"buffer": 0, "byteOffset": len(self.bin), "byteLength": array.nbytes}
        if pad:
            view["byteStride"] = row + pad
        self.bin += array.tobytes()
        self.g["bufferViews"].append(view)
        new = {"bufferView": len(self.g["bufferViews"]) - 1, "componentType": component, "type": acc["type"],
               "count": len(array)}
        if acc.get("normalized") and component != 5126:
            new["normalized"] = True
        if "min" in acc and acc["type"] == "VEC3":
            new["min"] = [float(x) for x in array[:, :3].min(0)]
            new["max"] = [float(x) for x in array[:, :3].max(0)]
        self.g["accessors"].append(new)
        return len(self.g["accessors"]) - 1

    def write(self, path):
        while len(self.bin) % 4:
            self.bin.append(0)
        self.g["buffers"][0]["byteLength"] = len(self.bin)
        text = json.dumps(self.g, separators=(",", ":")).encode()
        text += b" " * ((-len(text)) % 4)
        with open(path, "wb") as f:
            f.write(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(self.bin)))
            f.write(struct.pack("<I4s", len(text), b"JSON") + text)
            f.write(struct.pack("<I4s", len(self.bin), b"BIN\0") + bytes(self.bin))

    def mesh_nodes(self):
        """(node, mesh) for the pieces the scene really shows (dropped pieces stay unused in the file)."""
        seen, stack = set(), list(self.g["scenes"][self.g.get("scene", 0)]["nodes"])
        while stack:
            i = stack.pop()
            seen.add(i)
            stack += self.g["nodes"][i].get("children", [])
        return [(n, self.g["meshes"][n["mesh"]]) for i, n in enumerate(self.g["nodes"]) if i in seen and "mesh" in n]

    def image_of(self, material):
        tex = self.g["materials"][material].get("pbrMetallicRoughness", {}).get("baseColorTexture")
        return None if tex is None else self.g["textures"][tex["index"]]["source"]


# --- geometry -----------------------------------------------------------------------------------

def unit(v):
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-12)


def groups(*arrays):
    """Index of the group of equal rows for every row."""
    key = np.concatenate([a.reshape(len(a), -1).astype(np.int64) for a in arrays], 1)
    return np.unique(key, axis=0, return_inverse=True)[1].reshape(-1)


def place_key(pos):
    return np.round(pos / 1e-4)


def weight_key(part):
    joints = np.where(part["WEIGHTS_0"] > 1e-4, part["JOINTS_0"].astype(np.int64), 0)
    pairs = joints * 1000 + np.round(part["WEIGHTS_0"] * 500).astype(np.int64)
    return np.sort(pairs, axis=1)


def face_normals(pos, tris, vertex_normals):
    fn = np.cross(pos[tris[:, 1]] - pos[tris[:, 0]], pos[tris[:, 2]] - pos[tris[:, 0]])
    flip = (fn * vertex_normals[tris].sum(1)).sum(1) < 0  # agree with the authored normals
    return np.where(flip[:, None], -fn, fn)


def smooth_normals(part, crease):
    pos, tris = part["POSITION"], part["indices"]
    fn = face_normals(pos, tris, part["NORMAL"])
    own = np.zeros_like(pos)
    for c in range(3):
        a, b, d = pos[tris[:, c]], pos[tris[:, (c + 1) % 3]], pos[tris[:, (c + 2) % 3]]
        angle = np.arccos(np.clip((unit(b - a) * unit(d - a)).sum(1), -1, 1))
        np.add.at(own, tris[:, c], unit(fn) * angle[:, None])
    loose = np.linalg.norm(own, axis=1) < 1e-9
    own[loose] = part["NORMAL"][loose]
    g = groups(place_key(pos), weight_key(part)) if "WEIGHTS_0" in part else groups(place_key(pos))
    direction = unit(own)
    limit = np.cos(np.radians(np.broadcast_to(crease, len(pos)))) - 1e-6
    order = np.argsort(g, kind="stable")
    cuts = np.flatnonzero(np.diff(g[order])) + 1
    out = direction.copy()
    for members in np.split(order, cuts):
        if len(members) > 1:
            d = direction[members]
            near = (d @ d.T) >= limit[members][:, None]
            out[members] = unit(near.astype(np.float32) @ own[members])
    part["NORMAL"] = out.astype(np.float32)


def subdivide(part, max_move, crease, floor, top):
    """Each triangle into four. Old points never move; new edge points follow the curve of the normals."""
    pos, tris = part["POSITION"], part["indices"]
    place = groups(place_key(pos))
    fn = face_normals(pos, tris, part["NORMAL"])
    at_place = np.zeros((place.max() + 1, 3))
    for c in range(3):
        np.add.at(at_place, place[tris[:, c]], fn)
    normal = unit(at_place)[place]
    edges = np.concatenate([tris[:, [0, 1]], tris[:, [1, 2]], tris[:, [2, 0]]])
    pairs, which = np.unique(np.sort(edges, 1), axis=0, return_inverse=True)
    which = which.reshape(-1)
    a, b = pairs[:, 0], pairs[:, 1]
    placed = np.sort(place[edges], 1)
    _, place_edge, uses = np.unique(placed, axis=0, return_inverse=True, return_counts=True)
    open_edge = np.zeros(len(pairs), bool)
    open_edge[which] = uses[place_edge.reshape(-1)] == 1  # a border stays straight, so pieces do not part
    pa, pb, na, nb = pos[a], pos[b], normal[a], normal[b]
    move = -(((pb - pa) * na).sum(1)[:, None] * na + ((pa - pb) * nb).sum(1)[:, None] * nb) / 8
    move[open_edge | ((na * nb).sum(1) < np.cos(np.radians(crease)))] = 0
    length = np.linalg.norm(move, axis=1)
    move *= np.minimum(1, max_move / np.maximum(length, 1e-12))[:, None]
    mid = (pa + pb) / 2 + move
    mid[:, 1] = np.clip(mid[:, 1], floor, top)  # the height must not change
    n0 = len(pos)
    new = {}
    for name in part:
        if name in ("indices", "targets", "POSITION", "JOINTS_0", "WEIGHTS_0"):
            continue
        value = (part[name][a] + part[name][b]) / 2
        new[name] = unit(value) if name == "NORMAL" else value
    new["POSITION"] = mid
    if "WEIGHTS_0" in part:
        joints = np.concatenate([part["JOINTS_0"][a], part["JOINTS_0"][b]], 1).astype(np.int64)
        weights = np.concatenate([part["WEIGHTS_0"][a], part["WEIGHTS_0"][b]], 1) / 2
        for i in range(8):  # add up a bone that both ends share
            for j in range(i + 1, 8):
                same = (joints[:, i] == joints[:, j]) & (weights[:, j] > 0)
                weights[same, i] += weights[same, j]
                weights[same, j] = 0
        best = np.argsort(-weights, axis=1, kind="stable")[:, :4]
        w = np.take_along_axis(weights, best, 1)
        new["WEIGHTS_0"] = w / np.maximum(w.sum(1, keepdims=True), 1e-12)
        new["JOINTS_0"] = np.where(w > 0, np.take_along_axis(joints, best, 1), 0)
    for name, value in new.items():
        part[name] = np.concatenate([part[name], value.astype(part[name].dtype)])
    for target in part.get("targets", []):  # a new point moves half as far as its two ends together
        for name, value in target.items():
            target[name] = np.concatenate([value, (value[a] + value[b]) / 2]).astype(value.dtype)
    n = len(tris)
    m01, m12, m20 = n0 + which[:n], n0 + which[n:2 * n], n0 + which[2 * n:]
    v0, v1, v2 = tris[:, 0], tris[:, 1], tris[:, 2]
    part["indices"] = np.concatenate([np.stack(t, 1) for t in
                                      ((v0, m01, m20), (m01, v1, m12), (m20, m12, v2), (m01, m12, m20))])
    return float(np.linalg.norm(move, axis=1).max())


# --- which kind of piece ------------------------------------------------------------------------

RULES = (("eyes", r"eye_?[lr](?![a-z])|eye_ken|iris|eyelens|eye_shadow|eye_di|oniku|(?<![a-z])eyes?(?![a-z])"), ("brows", r"lash|brow"),
         ("mouth", r"teeth|tooth|tongue|mouth"), ("hair", r"hair|(?<![a-z])kami(?![a-z])"), ("face", r"face|(?<![a-z])kao(?![a-z])"),
         ("metal", r"metal|swoe?rd|swoed|glass"), ("skin", r"skin|hand"))


def guess_kind(texts):
    # eyelashes before eyes: "eyelashes_di" holds no eye pattern, "eye_shadow" uses the lash texture
    for text in texts:
        for kind, rule in RULES:
            if re.search(rule, text):
                return kind
    return "cloth"


def texels(x, loaded):
    """The colours under a piece's points and triangle middles."""
    rgb = loaded[x["image"]][1]
    uv = np.concatenate([np.concatenate([p["TEXCOORD_0"], p["TEXCOORD_0"][p["indices"]].mean(1)]) for p in x["parts"]])
    at = ((uv - np.floor(uv)) * [rgb.shape[1], rgb.shape[0]]).astype(int)
    return rgb[np.clip(at[:, 1], 0, rgb.shape[0] - 1), np.clip(at[:, 0], 0, rgb.shape[1] - 1)]


def find_bare_skin(pieces, loaded, s):
    """A "cloth" piece that is mostly the colour of the face is bare skin (arms without telling names)."""
    faces = [x for x in pieces if x["kind"] == "face"]
    if not faces:
        return
    lab = to_lab(np.concatenate([texels(x, loaded) for x in faces]))
    face = np.median(lab[skin_weight(lab) > 0.5], axis=0)
    for x in pieces:
        if x["kind"] != "cloth" or any(fnmatch.fnmatchcase(x["name"], p) or fnmatch.fnmatchcase(x["material"], p)
                                       for p in s.get("pieces", {})):
            continue
        bones = np.concatenate([p["JOINTS_0"][p["WEIGHTS_0"] > 0.05] for p in x["parts"] if "WEIGHTS_0" in p] or [[0]])
        if len(np.unique(bones)) < 3:  # follows one bone or two: a sword or a stick, not a limb
            continue
        lab = to_lab(texels(x, loaded))
        near = (np.hypot(*(lab[:, 1:] - face[1:]).T) < s["bare_skin_colour_distance"]) \
            & (np.abs(lab[:, 0] - face[0]) < s["bare_skin_lightness_distance"])
        if near.mean() > s["bare_skin_share"]:
            x["kind"] = "skin"


def classify(pieces, overrides):
    stems = {re.sub(r"\.\d+$", "", x["name"]) for x in pieces}
    for x in pieces:
        texts = [x["material"].lower()]
        if len(stems) > 1:  # names like "|model|arm:S_SKIN.003" on every piece say nothing
            # one material of a mesh: its own name says more than the mesh's
            texts.insert(0 if x["surface_index"] < 0 else 1, x["name"].lower())
        x["kind"] = guess_kind(texts)
    eyes = [x for x in pieces if x["kind"] == "eyes"]
    if eyes:  # a skin piece reaching above the eyes and narrow is the face
        eye_y = np.median([x["centre"][1] for x in eyes])
        for x in pieces:
            if x["kind"] == "skin" and x["max"][1] > eye_y and x["max"][0] - x["min"][0] < 0.5:
                x["kind"] = "face"
    for x in pieces:
        for pattern, kind in overrides.items():
            if fnmatch.fnmatchcase(x["name"], pattern) or fnmatch.fnmatchcase(x["material"], pattern):
                x["kind"] = kind


# --- one material that mixes kinds: decided triangle by triangle --------------------------------

# the sorts a triangle can be; the place in this list is its material ID in the light map
IDS = ("cloth", "neutral", "skin", "hair", "metal", "steel", "flat")
ROLES = (("head", r"head"), ("neck", r"neck"), ("hand", r"hand|thumb|index|middle|ring|little"),
         ("arm", r"shoulder|arm"), ("foot", r"foot|toe"), ("leg", r"leg"), ("hips", r"hips"), ("torso", r"spine|chest"))


def bone_roles(glb, cid, node):
    """For every joint of the piece's skin: which body part it belongs to, and whether it is an armour bone."""
    nodes = glb.g["nodes"]
    parent = {c: i for i, n in enumerate(nodes) for c in n.get("children", [])}
    path = path_of("pipeline", cid, "bonemap.json")
    humanoid = {v: k for k, v in json.load(open(path))["map"].items()} if os.path.exists(path) else {}
    roles, armour = [], []
    for joint in glb.g["skins"][node["skin"]]["joints"]:
        role, plate, i = "torso", False, joint
        while i is not None:
            name = nodes[i].get("name", "")
            plate = plate or bool(re.search(r"armou?r|armer|pauldron|plate", name.lower()))
            standard = humanoid.get(name) or (name.split(":")[-1] if name.startswith("mixamo") else None) \
                or (None if humanoid else name)
            found = next((r for r, rule in ROLES if standard and re.search(rule, standard.lower())), None)
            if found:
                role = found
                break
            i = parent.get(i)
        roles.append(role)
        armour.append(plate)
    return np.array(roles), np.array(armour)


def triangle_islands(part):
    """A number per triangle: triangles that touch (share a place) get the same one."""
    place = groups(place_key(part["POSITION"]))[part["indices"]]
    label = np.arange(place.max() + 1)
    while True:
        low = label[place].min(1)
        new = label.copy()
        for c in range(3):
            np.minimum.at(new, place[:, c], low)
        new = new[new]
        if np.array_equal(new, label):
            return np.unique(label[place[:, 0]], return_inverse=True)[1].reshape(-1)
        label = new


def mixed_kinds(x, glb, cid, rgb, s):
    """Per triangle of a piece that mixes kinds: an index into IDS. None when it does not mix."""
    part = x["parts"][0]
    if len(x["parts"]) != 1 or "skin" not in x["node"] or "JOINTS_0" not in part:
        return None
    roles, plates = bone_roles(glb, cid, x["node"])
    tris = part["indices"]
    strongest = part["JOINTS_0"][np.arange(len(part["POSITION"])), part["WEIGHTS_0"].argmax(1)].astype(int)[tris]
    bone = np.where(strongest[:, 1] == strongest[:, 2], strongest[:, 1], strongest[:, 0])
    role = roles[bone]
    head = role == "head"
    if head.mean() < 0.05 or np.isin(role, ("leg", "hips")).mean() < 0.05:
        return None
    uv = part["TEXCOORD_0"][tris].mean(1)
    at = ((uv - np.floor(uv)) * [rgb.shape[1], rgb.shape[0]]).astype(int)
    lab = to_lab(rgb[np.clip(at[:, 1], 0, rgb.shape[0] - 1), np.clip(at[:, 0], 0, rgb.shape[1] - 1)])
    chroma = np.hypot(lab[:, 1], lab[:, 2])
    pos = part["POSITION"][tris]
    middle = pos.mean(1)
    front = unit(face_normals(part["POSITION"], tris, part["NORMAL"]))[:, 2] > 0.5  # the model looks along +Z
    seen = head & front & (skin_weight(lab) > 0.5) & (lab[:, 0] > 45)
    if seen.mean() < 0.005:
        return None
    face = np.median(lab[seen], axis=0)
    away = np.hypot(*(lab[:, 1:] - face[1:]).T)
    light = np.abs(lab[:, 0] - face[0]) < s["bare_skin_lightness_distance"]
    face_like = head & light & (away < s["bare_skin_colour_distance"])
    skin_like = light & (away < s["mixed_skin_colour_distance"])
    plate = plates[bone]
    armour = plate.copy()
    if plate.any():  # plates on ordinary bones (a chest plate) are found by the armour's own colour
        colours, count = np.unique(np.round(lab[plate]), axis=0, return_counts=True)
        for colour in colours[count > 0.1 * plate.sum()]:
            if np.hypot(*colour[1:]) > s["neutral_chroma"] * 1.5:
                armour |= np.linalg.norm(lab - colour, axis=1) < s["mixed_armour_colour_distance"]
    neutral = chroma < s["neutral_chroma"]
    kind = np.where(neutral, IDS.index("neutral"), IDS.index("cloth"))
    kind[skin_like] = IDS.index("skin")
    kind[armour] = np.where(neutral[armour], IDS.index("steel"), IDS.index("metal"))
    kind[head] = IDS.index("hair")
    kind[face_like] = IDS.index("skin")
    # eyeballs, teeth and the like: small separate parts just behind the front of the face
    if face_like.any():
        lo, hi = middle[face_like].min(0), middle[face_like].max(0)
        island = triangle_islands(part)
        for i in np.unique(island[head]):
            own = island == i
            size = pos[own].reshape(-1, 3).max(0) - pos[own].reshape(-1, 3).min(0)
            centre = middle[own].mean(0)
            if size.max() < 0.1 and abs(centre[0] - (lo[0] + hi[0]) / 2) < 0.06 and lo[1] < centre[1] < hi[1] \
                    and centre[2] < hi[2]:
                kind[own] = IDS.index("flat")
    x["face_points"] = part["POSITION"][tris[face_like]].reshape(-1, 3)
    return kind


def vertex_values(part, kind, table):
    """A value per point from a value per kind of triangle."""
    out = np.zeros(len(part["POSITION"]), np.float32)
    out[part["indices"].reshape(-1)] = np.repeat(np.array([table[k] for k in IDS], np.float32)[kind], 3)
    return out


def id_map(shape, triangles):
    """The material ID of every pixel: the sort most triangles on it have. triangles: (uv, kind) pairs."""
    h, w = shape[:2]
    votes = np.zeros(h * w * len(IDS), np.int32)
    steps = 12
    bary = np.array([(i, j, steps - i - j) for i in range(steps + 1) for j in range(steps + 1 - i)]) / steps
    bary = bary * 0.96 + 0.04 / 3  # stay off the very edge, which may belong to the neighbour
    for uv, kind in triangles:
        uv = uv - np.floor(uv.mean(1, keepdims=True))
        for start in range(0, len(uv), 2000):
            pts = (bary @ uv[start:start + 2000]).reshape(-1, 2)
            x = np.clip((pts[:, 0] * w).astype(int), 0, w - 1)
            y = np.clip((pts[:, 1] * h).astype(int), 0, h - 1)
            k = np.repeat(kind[start:start + 2000], len(bary))
            np.add.at(votes, (y * w + x) * len(IDS) + k, 1)
    votes = votes.reshape(h, w, len(IDS))
    ids = votes.argmax(2)
    total = votes.sum(2)
    mixed = float((total - votes.max(2)).sum() / max(total.sum(), 1))
    return ids, round(mixed, 3)


def flat_share(rgb, mask):
    """How much of a picture is exactly one colour with its neighbours: high for drawn, flat-coloured art."""
    same = np.ones(mask.shape, bool)
    for shift, axis in ((1, 0), (-1, 0), (1, 1), (-1, 1)):
        same &= (np.abs(np.roll(rgb, shift, axis) - rgb).max(2) < 2.5 / 255)
    return round(float(same[mask].mean()), 3)


# --- textures -----------------------------------------------------------------------------------

def load_image(path):
    img = bpy.data.images.load(path)
    img.alpha_mode = "CHANNEL_PACKED"
    w, h = img.size
    px = np.empty(w * h * 4, np.float32)
    img.pixels.foreach_get(px)
    bpy.data.images.remove(img)
    return px.reshape(h, w, 4)[::-1, :, :].copy()  # top row first


def save_png(path, px):
    data = np.clip(np.round(px * 255), 0, 255).astype(np.uint8)
    h, w, c = data.shape
    rows = data.reshape(h, w * c)
    delta = rows.copy()
    delta[1:] -= rows[:-1]
    raw = np.concatenate([np.full((h, 1), 2, np.uint8), delta], 1).tobytes()

    def chunk(tag, body):
        return struct.pack(">I", len(body)) + tag + body + struct.pack(">I", zlib.crc32(tag + body))

    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, {3: 2, 4: 6}[c], 0, 0, 0))
                + chunk(b"IDAT", zlib.compress(raw, 6)) + chunk(b"IEND", b""))


def coverage(shape, parts):
    """Which pixels of a texture the pieces really use."""
    h, w = shape[:2]
    mask = np.zeros((h, w), bool)
    for part in parts:
        uv = part["TEXCOORD_0"][part["indices"]].astype(np.float64)
        uv = uv - np.floor(uv.mean(1, keepdims=True))
        steps = 24
        bary = np.array([(i, j, steps - i - j) for i in range(steps + 1) for j in range(steps + 1 - i)]) / steps
        for start in range(0, len(uv), 2000):
            pts = (bary @ uv[start:start + 2000]).reshape(-1, 2)
            x = np.clip((pts[:, 0] * w).astype(int), 0, w - 1)
            y = np.clip((pts[:, 1] * h).astype(int), 0, h - 1)
            mask[y, x] = True
    return mask if mask.any() else np.ones((h, w), bool)


def calm(rgb, radius, threshold, step=1):
    """Blur that leaves drawn lines alone: neighbours count less the more their colour differs."""
    total = np.zeros_like(rgb)
    weight = np.zeros(rgb.shape[:2] + (1,), np.float32)
    for dy in range(-radius, radius + 1):
        for dx in range(-radius, radius + 1):
            other = np.roll(rgb, (dy * step, dx * step), (0, 1))
            diff = ((other - rgb) ** 2).sum(2, keepdims=True)
            w = np.exp(-diff / (2 * threshold ** 2) - (dx * dx + dy * dy) / (2.0 * radius * radius)).astype(np.float32)
            total += other * w
            weight += w
    return total / weight


XYZ = np.array([[0.4124, 0.3576, 0.1805], [0.2126, 0.7152, 0.0722], [0.0193, 0.1192, 0.9505]], np.float32)
WHITE = np.array([0.9505, 1.0, 1.089], np.float32)


def to_lab(rgb):
    lin = np.where(rgb <= 0.04045, rgb / 12.92, ((rgb + 0.055) / 1.055) ** 2.4)
    v = lin @ XYZ.T / WHITE
    f = np.where(v > 0.008856, np.cbrt(v), 7.787 * v + 16 / 116)
    return np.stack([116 * f[..., 1] - 16, 500 * (f[..., 0] - f[..., 1]), 200 * (f[..., 1] - f[..., 2])], -1).astype(np.float32)


def to_rgb(lab):
    fy = (lab[..., 0] + 16) / 116
    f = np.stack([fy + lab[..., 1] / 500, fy, fy - lab[..., 2] / 200], -1)
    v = np.where(f > 0.206893, f ** 3, (f - 16 / 116) / 7.787) * WHITE
    lin = np.clip(v @ np.linalg.inv(XYZ).T, 0, 1)
    return np.where(lin <= 0.0031308, lin * 12.92, 1.055 * lin ** (1 / 2.4) - 0.055).astype(np.float32)


def ramp01(value, low, high):
    return np.clip((value - low) / (high - low), 0, 1)


def box(a, radius):
    for axis in (0, 1):
        n = a.shape[axis]
        pad = [(0, 0)] * a.ndim
        pad[axis] = (radius + 1, radius)
        total = np.cumsum(np.pad(a, pad, mode="edge").astype(np.float64), axis)
        a = np.take(total, range(2 * radius + 1, n + 2 * radius + 1), axis) - np.take(total, range(n), axis)
        a = a / (2 * radius + 1)
    return a


def skin_weight(lab):
    """0..1: how much a pixel of a skin piece is bare skin (not a brow, collar or eye white)."""
    chroma = np.hypot(lab[..., 1], lab[..., 2])
    hue = np.degrees(np.arctan2(lab[..., 2], lab[..., 1]))
    return ramp01(lab[..., 0], 22, 34) * ramp01(chroma, 5, 12) * ((hue > 15) & (hue < 90))


def one_skin(rgb, mask, target, radius, delight):
    """Take the painted light out of skin and move its average to the target colour (both in CIELAB)."""
    lab = to_lab(rgb)
    for _ in range(6):  # a few pixels past the used area, so no seam shows
        mask = mask | np.roll(mask, 1, 0) | np.roll(mask, -1, 0) | np.roll(mask, 1, 1) | np.roll(mask, -1, 1)
    w = skin_weight(lab) * mask
    if not (w > 0.5).any():
        return rgb
    top, under = lab * w[..., None], w[..., None].astype(np.float64)
    for _ in range(2):
        top, under = box(top, radius), box(under, radius)
    low = top / np.maximum(under, 1e-6)
    middle = np.median(low[w > 0.5], axis=0)
    new = lab - low + target + (low - middle) * (1 - delight)
    new = lab + (new - lab) * w[..., None]
    return to_rgb(new.astype(np.float32))


def skin_pixels(rgb):
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    high, low = rgb.max(-1), rgb.min(-1)
    sat = (high - low) / np.maximum(high, 1e-6)
    hue = (g - b) / np.maximum(high - low, 1e-6) * 60  # valid where red is the biggest
    return (r >= g) & (g >= b) & (hue >= 3) & (hue <= 48) & (sat > 0.12) & (sat < 0.8) & (high > 0.2)


def texture_numbers(samples):
    """samples: list of (rgb, mask, is_skin)."""
    noise, lums, skin = [], [], []
    for rgb, mask, is_skin in samples:
        lum = rgb @ LUMA
        soft = sum(np.roll(lum, (dy, dx), (0, 1)) for dy in (-1, 0, 1) for dx in (-1, 0, 1)) / 9
        noise.append(np.abs(lum - soft)[mask])
        lums.append(lum[mask])
        if is_skin:
            chosen = mask & skin_pixels(rgb)
            skin.append(lum[chosen])
    lums = np.concatenate(lums)
    skin = np.concatenate(skin) if skin else np.zeros(0)
    return {"texture_noise": round(float(np.concatenate(noise).mean()), 4),
            "darkest_tone": round(float(np.percentile(lums, 1)), 3),
            "lightest_tone": round(float(np.percentile(lums, 99)), 3),
            "skin_lightness": round(float(np.median(skin)), 3) if len(skin) else None}


def split_share(parts):
    """Share of places where the surface has more than one normal (seen as a hard facet edge)."""
    pos = np.concatenate([x["POSITION"] for x in parts])
    nor = np.concatenate([x["NORMAL"] for x in parts])
    g = groups(place_key(pos))
    mean = np.zeros((g.max() + 1, 3))
    np.add.at(mean, g, nor)
    off = (unit(mean)[g] * unit(nor)).sum(1) < np.cos(np.radians(5))
    split = np.zeros(len(mean), bool)
    np.logical_or.at(split, g, off)
    return round(float(split.mean()), 3)


def read_part(glb, prim):
    part = {name: glb.read(i) for name, i in prim["attributes"].items()}
    part["indices"] = glb.read(prim["indices"]).astype(np.int64).reshape(-1, 3)
    if prim.get("targets"):  # face shapes (blend shapes): how far each point moves
        part["targets"] = [{name: glb.read(i) for name, i in t.items()} for t in prim["targets"]]
    return part


def reference(cid):
    """The same numbers for a finished Star Rail style hero, from its model and its toon preset."""
    glb = Glb(path_of("assets", "characters", cid, cid + ".glb"))
    text = open(path_of("content", "presentation", "toon", cid + "_toon.tres")).read()
    paths = dict((i, p) for p, i in re.findall(r'\[ext_resource type="Texture2D"[^\]]*?path="res://([^"]+)" id="([^"]+)"', text))
    base = {}
    for block in text.split("[sub_resource")[1:]:
        name = re.search(r'mesh_name = "([^"]+)"', block)
        tex = re.search(r'\nbase = ExtResource\("([^"]+)"\)', block)
        if name and tex:
            base[name.group(1)] = paths.get(tex.group(1))
    parts, used = [], {}
    for node, mesh in glb.mesh_nodes():
        for prim in mesh["primitives"]:
            part = read_part(glb, prim)
            parts.append(part)
            path = base.get(node["name"])
            if path and "TEXCOORD_0" in part and node["name"] != "Weapon":
                used.setdefault(path, {"parts": [], "skin": False})
                used[path]["parts"].append(part)
                used[path]["skin"] |= node["name"].startswith("Face")
    samples = []
    for path, u in used.items():
        rgb = load_image(path_of(path))[..., :3]
        samples.append((rgb, coverage(rgb.shape, u["parts"]), u["skin"]))
    out = texture_numbers(samples)
    skins = [to_lab(rgb)[mask & skin_pixels(rgb)] for rgb, mask, is_skin in samples if is_skin]
    out["skin_lab"] = [round(float(v), 1) for v in np.median(np.concatenate(skins), axis=0)]
    out["split_corner_share"] = split_share(parts)
    return out


# --- main ---------------------------------------------------------------------------------------

def check_same(before_path, after_path, max_move):
    a, b = Glb(before_path), Glb(after_path)
    for key in ("nodes", "skins"):
        if a.g.get(key) != b.g.get(key):
            sys.exit("STOP: %s changed" % key)
    for i, skin in enumerate(a.g.get("skins", [])):
        if not np.array_equal(a.read(skin["inverseBindMatrices"]), b.read(skin["inverseBindMatrices"])):
            sys.exit("STOP: bone positions changed")
    ends = [[], []]
    shapes, worst = 0, 0.0
    for (na, ma), (nb, mb) in zip(a.mesh_nodes(), b.mesh_nodes()):
        for pa, pb in zip(ma["primitives"], mb["primitives"]):
            for name in ("POSITION", "JOINTS_0", "WEIGHTS_0", "TEXCOORD_0"):
                if name in pa["attributes"]:
                    old, new = a.read(pa["attributes"][name]), b.read(pb["attributes"][name])
                    if not np.array_equal(old, new[:len(old)]):
                        sys.exit("STOP: %s of %s changed" % (name, na["name"]))
            ta, tb = pa.get("targets", []), pb.get("targets", [])
            if len(ta) != len(tb):
                sys.exit("STOP: number of face shapes of %s changed" % na["name"])
            for old, new in zip(ta, tb):
                reach = [float(np.linalg.norm(g.read(t["POSITION"]), axis=1).max()) for g, t in ((a, old), (b, new))]
                shapes, worst = shapes + 1, max(worst, abs(reach[0] - reach[1]))
                if abs(reach[0] - reach[1]) > 1e-4:
                    sys.exit("STOP: a face shape of %s changed" % na["name"])
            ends[0].append(a.read(pa["attributes"]["POSITION"])[:, 1])
            ends[1].append(b.read(pb["attributes"]["POSITION"])[:, 1])
    heights = [float(np.concatenate(e).max() - np.concatenate(e).min()) for e in ends]
    if abs(heights[0] - heights[1]) > 1e-5:
        sys.exit("STOP: height changed from %.5f to %.5f" % tuple(heights))
    return round(heights[0], 4), {"face_shapes_checked": shapes, "largest_difference_m": round(worst, 6)}


def main():
    s = json.load(open(path_of(sys.argv[sys.argv.index("--") + 1])))
    cid = s["id"]
    work = path_of(s.get("work", "pipeline/%s/work" % cid))  # the overrides are for trying a model in a scratch folder
    original = path_of(s.get("original", "pipeline/%s/work/%s_rigged.glb" % (cid, cid)))
    styled = path_of(s.get("styled", "pipeline/%s/work/%s_styled.glb" % (cid, cid)))
    glb = Glb(original)

    pieces, left_out = [], []
    for node, mesh in glb.mesh_nodes():
        prims = mesh["primitives"]
        if any(prim.get("mode", 4) != 4 for prim in prims):
            sys.exit("STOP: %s is not made of triangles; not handled" % node["name"])
        images = [glb.image_of(prim["material"]) for prim in prims]
        clear = [glb.g["materials"][prim["material"]].get("alphaMode", "OPAQUE") != "OPAQUE" for prim in prims]
        together = len(set(images)) == 1 and images[0] is not None and not any(clear)
        for index, group in [(-1, prims)] if together else [(i, [prim]) for i, prim in enumerate(prims)]:
            first = 0 if index < 0 else index
            material = glb.g["materials"][group[0]["material"]]["name"]
            if clear[first] or images[first] is None:  # keeps the model's own look
                left_out.append("%s (%s): %s" % (node["name"], material,
                                                 "see-through" if clear[first] else "no colour picture"))
                continue
            parts = [read_part(glb, prim) for prim in group]
            pos = np.concatenate([x["POSITION"] for x in parts])
            pieces.append({"name": node["name"], "node": node, "prims": group, "surface_index": index,
                           "parts": parts, "image": images[first], "material": material,
                           "min": pos.min(0), "max": pos.max(0), "centre": (pos.min(0) + pos.max(0)) / 2})
    classify(pieces, s.get("pieces", {}))
    temp = tempfile.mkdtemp()
    loaded, see_through = {}, {}  # see_through: the pictures' own alpha, for a hero with pieces cut out by it
    for index in {x["image"] for x in pieces}:
        image = glb.g["images"][index]
        name = re.sub(r"[^A-Za-z0-9_]", "_", image["name"])
        source = os.path.join(temp, name + ".png")
        with open(source, "wb") as f:
            f.write(glb.view(image["bufferView"]))
        pixels = load_image(source)
        loaded[index] = (name, pixels[..., :3])
        if s.get("piece_cut"):
            see_through[index] = pixels[..., 3:]
    find_bare_skin(pieces, loaded, s)
    for x in pieces:
        named = any(fnmatch.fnmatchcase(x["name"], p) or fnmatch.fnmatchcase(x["material"], p) for p in s.get("pieces", {}))
        if x["kind"] == "cloth" and not named:  # no telling name: it may hold skin, hair and cloth at once
            kinds = mixed_kinds(x, glb, cid, loaded[x["image"]][1], s)
            if kinds is not None:
                x["kind"], x["tri_kinds"] = "mixed", kinds
    every = [part for x in pieces for part in x["parts"]]
    floor = min(x["min"][1] for x in pieces)
    top = max(x["max"][1] for x in pieces)
    triangles = sum(len(x["indices"]) for x in every)
    before = {"triangles": int(triangles), "split_corner_share": split_share(every)}

    faces = [(x["min"], x["max"]) for x in pieces if x["kind"] == "face"]
    faces += [(x["face_points"].min(0), x["face_points"].max(0)) for x in pieces if len(x.get("face_points", []))]
    if not faces:
        sys.exit("STOP: found no face piece; name it in the manifest style.pieces")
    lo = np.min([f[0] for f in faces], 0)
    hi = np.max([f[1] for f in faces], 0)
    head = (lo + hi) / 2
    head[2] -= (hi[2] - lo[2]) * 0.25  # the middle of the head is behind the face
    eyes = [x for x in pieces if x["kind"] == "eyes"]
    if eyes:  # surer than the face box, which may reach down the neck
        head[1] = float(np.median([x["centre"][1] for x in eyes]))

    max_move = 0.0
    refine = triangles < s["subdivide_below_triangles"]
    blends = {"hair": s["hair_ball_blend"], "face": s["face_ball_blend"]}
    strands = sum(x["kind"] == "hair" for x in pieces) >= s["strand_hair_pieces"]
    if strands:
        blends["hair"] = s["strand_hair_ball_blend"]
    for x in pieces:
        kind = x["kind"]
        if kind == "mixed":  # the same work, point by point
            part = x["parts"][0]
            if refine:
                max_move = max(max_move, subdivide(part, s["subdivide_max_move_m"], s["crease_degrees"], floor, top))
                x["tri_kinds"] = np.tile(x["tri_kinds"], 4)
            sharp, soft = s["crease_degrees"], s["round_crease_degrees"]
            smooth_normals(part, vertex_values(part, x["tri_kinds"], {k: soft if k in ("skin", "hair") else sharp for k in IDS}))
            blend = vertex_values(part, x["tri_kinds"], {k: 0.0 for k in IDS} | {"hair": blends["hair"], "skin": 0.0})
            # the face's ball: skin triangles on the head only (arms keep their own directions)
            near_head = np.linalg.norm(part["POSITION"] - head, axis=1) < 0.2
            skin = vertex_values(part, x["tri_kinds"], {k: float(k == "skin") for k in IDS})
            blend = np.where(near_head, blend + skin * blends["face"], blend)[:, None]
            ball = unit(part["POSITION"] - head)
            part["NORMAL"] = unit(part["NORMAL"] * (1 - blend) + ball * blend).astype(np.float32)
            for target in part.get("targets", []):
                if "NORMAL" in target:
                    target["NORMAL"] = (target["NORMAL"] * (1 - blend)).astype(np.float32)
            continue
        crease = s["round_crease_degrees"] if kind in ROUND_KINDS else s["crease_degrees"]
        for part in x["parts"]:
            if refine and kind not in FLAT_KINDS:
                limit = s["subdivide_hair_max_move_m" if kind == "hair" else "subdivide_max_move_m"]
                max_move = max(max_move, subdivide(part, limit, s["crease_degrees"], floor, top))
            if kind not in FLAT_KINDS:
                smooth_normals(part, crease)
            if kind in blends:
                ball = unit(part["POSITION"] - head)
                part["NORMAL"] = unit(part["NORMAL"] * (1 - blends[kind]) + ball * blends[kind]).astype(np.float32)
                for target in part.get("targets", []):
                    if "NORMAL" in target:  # the shape's own turn of the direction fades with it
                        target["NORMAL"] = (target["NORMAL"] * (1 - blends[kind])).astype(np.float32)

    # textures
    images = {}
    for x in pieces:
        u = images.setdefault(x["image"], {"parts": [], "kinds": {}, "skin_parts": []})
        u["parts"] += x["parts"]
        u["kinds"][x["kind"]] = u["kinds"].get(x["kind"], 0) + sum(len(q["indices"]) for q in x["parts"])
        if x["kind"] in ("skin", "face"):
            u["skin_parts"] += x["parts"]
    refs = {name: reference(name) for name in ("welt", "saber")}
    target = np.mean([r["skin_lab"] for r in refs.values()], axis=0).astype(np.float32)
    chroma = float(np.hypot(*target[1:]))
    target[0] += s["skin_offset"][0]
    target[1:] *= (chroma + s["skin_offset"][1]) / chroma
    folder = s.get("texture_folder", "assets/characters/%s/toon" % cid)
    drawn_shares = {}
    colour_files, data_files = [], []
    samples_before, samples_after = [], []
    skin_before, skin_after = [], []
    for index, u in images.items():
        name, rgb = loaded[index]
        kind = max(u["kinds"], key=u["kinds"].get)
        mask = coverage(rgb.shape, u["parts"])
        has_skin = bool(u["skin_parts"])
        scale = max(rgb.shape[:2]) / 1024.0
        samples_before.append((rgb, mask, has_skin))
        out = rgb
        neutral = False
        drawn = kind not in FLAT_KINDS and flat_share(rgb, mask) >= s["drawn_flat_share"]
        drawn_shares[name] = flat_share(rgb, mask)
        if drawn:  # already flat colours and drawn lines: only calm it a little, keep its colours
            radius = max(1, int(round(s["blur_radius_px"] * scale)))
            soft = calm(rgb, radius, s["blur_edge_threshold"]) - rgb
            out = np.clip(rgb + soft * s["blur_strength"] * s["drawn_blur_scale"], 0, 1).astype(np.float32)
        elif kind not in FLAT_KINDS:
            radius = max(1, int(round(s["blur_radius_px"] * scale)))
            strength = s["face_blur_strength" if kind == "face" else "blur_strength"]
            if kind == "cloth":  # wider and wider passes wash out photographed folds and grain
                for step in (1, 2, 4):
                    out = calm(out, radius, s["cloth_blur_edge_threshold"], step)
                out = rgb + (out - rgb) * s["cloth_blur_strength"]
            else:
                out = rgb + (calm(rgb, radius, s["blur_edge_threshold"]) - rgb) * strength
            skin_mask = coverage(rgb.shape, u["skin_parts"]) if has_skin else np.zeros(mask.shape, bool)
            lab = to_lab(out)
            if kind == "hair":  # one tone instead of light and dark strands
                middle = np.median(lab[mask], axis=0)
                lab = middle + (lab - middle) * (1 - s["hair_flatten"])
            # dark greys and blacks must not turn brown under the warm light
            grey = ramp01(np.hypot(lab[..., 1], lab[..., 2]), s["neutral_chroma"] * 1.5, s["neutral_chroma"] * 0.7) \
                * ramp01(lab[..., 0], 55, 40) * ~skin_mask
            lab[..., 1] -= lab[..., 1] * 0.6 * grey
            lab[..., 2] -= (lab[..., 2] * 0.6 + s["neutral_cool"]) * grey
            rest = mask & ~skin_mask
            neutral = bool(rest.any()) and float(np.median(np.hypot(lab[..., 1], lab[..., 2])[rest])) < s["neutral_chroma"]
            out = to_rgb(lab.astype(np.float32))
            if kind != "metal":
                lum = (out @ LUMA)[..., None]
                out = out + s["dark_lift"] * np.clip(1 - lum / s["dark_knee"], 0, 1) ** 2
            if has_skin:
                skin_before.append(to_lab(rgb)[skin_mask & (skin_weight(to_lab(rgb)) > 0.5)])
                out = one_skin(out, skin_mask, target, int(s["skin_wide_blur_px"] * scale), s["skin_delight"])
                skin_after.append(to_lab(out)[skin_mask & (skin_weight(to_lab(out)) > 0.5)])
            out = np.clip(out, 0, 1).astype(np.float32)
        samples_after.append((out, mask, has_skin))
        alpha = see_through.get(index, np.ones(out.shape[:2] + (1,), np.float32))
        save_png(path_of(folder, name + "_base.png"), np.concatenate([out, alpha], 2))
        colour_files.append("%s/%s_base.png" % (folder, name))
        u.update(name=name, out=out, neutral=neutral, ramps={},
                 lightness=float(np.median(to_lab(out)[mask][:, 0])))

    def strip(group, warmth, colour, gain):
        """One row of shadow colours for one sort of material, from shadow (left) to lit (right)."""
        own = colour / max(float(colour.max()), 1e-3)
        x = np.linspace(0, 1, 256)[:, None]
        shade = np.array(s["shadow_" + (warmth if group == "cloth" else "neutral" if group == "metal" else group)], dtype=float)
        if shade.ndim == 2:
            shade = shade[0 if warmth == "warm" else 1]
        lit = np.array(s["hair_lit_colour"] if group == "hair" else [1.0, 1.0, 1.0])
        if group == "cloth":
            shade = shade + (shade.mean() * own / own.mean() - shade) * s["shadow_own_colour"]
        shade = np.clip(shade, 0, 1)
        t = np.clip((x - 0.86) / 0.12, 0, 1)
        t = t * t * (3 - 2 * t)
        return np.clip((shade * (0.96 + 0.08 * x) * (1 - t) + lit * t) * gain, 0, 1)

    def ramp(u, kind, gain=None):
        """The shadow colour strip for one texture and one sort of material; made once."""
        group = "skin" if kind in ("skin", "face") else "hair" if kind == "hair" else "metal" if kind == "metal" \
            else "neutral" if u["neutral"] else "cloth"
        key = group if gain is None else "%s%d" % (group, round(gain * 100))
        if key in u["ramps"]:
            return u["ramps"][key]
        if gain is None:
            gain = s["metal_gain"] if group == "metal" else 1.0
        colour = u["out"].reshape(-1, 3).mean(0)
        files = u["ramps"][key] = []
        for warmth in ("warm", "cool"):
            rows = 2 if kind == "hair" else 16
            path = "%s/%s_%s_%s.png" % (folder, u["name"], key, warmth)
            save_png(path_of(path), np.repeat(strip(group, warmth, colour, gain)[None], rows, 0))
            data_files.append(path)
            files.append(path)
        return files

    def mixed_surface(x, u):
        """One entry for a piece that mixes kinds: the light map's alpha says which row and shine each pixel uses."""
        triangles = []
        for other in pieces:
            if other["image"] != x["image"]:
                continue
            for part in other["parts"]:
                uv = part["TEXCOORD_0"][part["indices"]].astype(np.float64)
                if other["kind"] == "mixed":
                    kind = other["tri_kinds"]
                else:
                    name = {"face": "skin", "eyes": "flat", "brows": "flat", "mouth": "flat"}.get(other["kind"], other["kind"])
                    kind = np.full(len(uv), IDS.index(name))
                triangles.append((uv, kind))
        ids, shared = id_map(u["out"].shape, triangles)
        rgb = u["out"].reshape(-1, 3)
        rims, shine, rough, rows = [], [], [], {"warm": [], "cool": []}
        for i, sort in enumerate(IDS):
            here = ids.reshape(-1) == i
            colour = rgb[here].mean(0) if here.any() else rgb.mean(0)
            kind = {"neutral": "cloth", "steel": "metal", "flat": "eyes"}.get(sort, sort)
            rim = s["rim_strength"][kind]
            if to_lab(colour)[0] < s["dark_rim_below_lightness"] and kind != "skin":
                rim *= s["dark_rim_scale"]
            rims.append(rim)
            shine.append(s["mixed_armour_shine"] if sort == "metal" else s["metal_shine"] if sort == "steel"
                         else s["hair_shine"] if sort == "hair" else 0.0)
            rough.append(0.3 if kind == "metal" else 0.02)
            group = {"steel": "metal", "metal": "cloth", "flat": "neutral"}.get(sort, sort)
            for warmth in rows:
                row = strip(group, warmth, colour, s["metal_gain"] if group == "metal" else 1.0)
                rows[warmth].append(np.repeat(row[None], 2, 0))
        top = max(rims) or 1.0
        light = np.zeros(ids.shape + (4,), np.float32)
        light[..., 0] = np.array([r / top for r in rims], np.float32)[ids]
        light[..., 1] = np.where(ids == IDS.index("flat"), 1.0, 128 / 255)
        light[..., 2] = 128 / 255
        light[..., 3] = (ids + 0.5) / 8
        files = {"light_map": "%s/%s_light.png" % (folder, u["name"])}
        save_png(path_of(files["light_map"]), light)
        for warmth in rows:
            # ID 0 is the bottom row of the picture; the eighth ID is never used
            stack = rows[warmth] + [rows[warmth][0]]
            files["ramp_" + warmth] = "%s/%s_mixed_%s.png" % (folder, u["name"], warmth)
            save_png(path_of(files["ramp_" + warmth]), np.concatenate(stack[::-1], 0))
        data_files.extend(files.values())
        # the light map's red also scales the shine, so the shine is raised back where red is low
        strength = [round(sh / max(r / top, 0.2), 3) if sh else 0.0 for sh, r in zip(shine, rims)]
        present, count = np.unique(x["tri_kinds"], return_counts=True)
        x["sorts"] = {IDS[i]: int(n) for i, n in zip(present, count)}
        x["shared_pixels"] = shared
        surfaces.append({"mesh_name": godot_name(x), "surface_index": x["surface_index"], "kind": "mixed",
                         "rim": round(top, 3), "outline": s["mixed_outline_width"],
                         "base": "%s/%s_base.png" % (folder, u["name"]), "spec_strength": strength + [0.0],
                         "spec_roughness": rough + [0.02]} | files)

    def godot_name(x):
        return re.sub(r'[.:@/"%]', "_", x["name"])

    # light maps: r = where shine may show, g = shadow (0.5 neutral, 1 never shadowed), b = shine threshold, a = id 0
    for lm, green in (("lightmap", 128), ("lightmap_lit", 255)):
        save_png(path_of(folder, lm + ".png"), np.tile(np.array([255, green, 128, 0], np.float32) / 255, (4, 4, 1)))
        data_files.append("%s/%s.png" % (folder, lm))

    surfaces = []

    def surface(mesh_name, kind, u, lightness, surface_index=-1, gain=None):
        warm, cool = ramp(u, kind, gain)
        rim, line = s["rim_strength"][kind], s["outline_width"][kind]
        if lightness < s["dark_rim_below_lightness"] and kind not in ("skin", "face"):
            rim *= s["dark_rim_scale"]
        if kind == "hair" and strands:
            rim, line = 0.0, 0.0
        rim = s.get("piece_rim", {}).get(mesh_name, rim)  # a hero's manifest may fix one piece's edge light
        cut = s.get("piece_cut", {}).get(mesh_name, 0.0)  # hair tips and lashes painted on strips: cut away where see-through
        surfaces.append({"mesh_name": mesh_name, "surface_index": surface_index, "kind": kind, "rim": round(rim, 3), "outline": line,
                         "cut": cut,
                         "base": "%s/%s_base.png" % (folder, u["name"]),
                         "light_map": "%s/%s.png" % (folder, "lightmap_lit" if kind in FLAT_KINDS else "lightmap"),
                         "ramp_warm": warm, "ramp_cool": cool})

    for x in pieces:
        u = images[x["image"]]
        if x["kind"] == "mixed":
            mixed_surface(x, u)
            continue
        lab = to_lab(texels(x, {x["image"]: (u["name"], u["out"])}))
        surface(godot_name(x), x["kind"], u, float(np.median(lab[:, 0])), x["surface_index"])
    # pieces outside the model file (swords cut into their own meshes) named in the manifest
    for mesh_name, extra in s.get("extra_pieces", {}).items():
        match = [u for u in images.values() if u["name"] == extra["texture"]]
        if not match:
            sys.exit("STOP: extra piece %s: no texture %s" % (mesh_name, extra["texture"]))
        surface(mesh_name, extra["kind"], match[0], match[0]["lightness"], gain=extra.get("gain"))

    # write the model
    for x in pieces:
        for prim, part in zip(x["prims"], x["parts"]):
            resized = len(part["POSITION"]) != glb.g["accessors"][prim["attributes"]["POSITION"]]["count"]
            for target, values in zip(prim.get("targets", []), part.get("targets", [])):
                for name, accessor in list(target.items()):
                    if resized or (name == "NORMAL" and not np.array_equal(values[name], glb.read(accessor))):
                        target[name] = glb.add(values[name], accessor)
            old = dict(prim["attributes"])
            for name, accessor in old.items():
                if name == "NORMAL" or len(part[name]) != glb.g["accessors"][accessor]["count"]:
                    prim["attributes"][name] = glb.add(part[name], accessor)
            if len(part["indices"]) * 3 != glb.g["accessors"][prim["indices"]]["count"]:
                prim["indices"] = glb.add(part["indices"].reshape(-1), prim["indices"], 5125)
    glb.g["asset"]["extras"] = {"styled": True}
    glb.write(styled)
    height, shapes = check_same(original, styled, max_move)

    every = [part for x in pieces for part in x["parts"]]
    after = {"triangles": int(sum(len(x["indices"]) for x in every)), "split_corner_share": split_share(every)}
    before.update(texture_numbers(samples_before))
    after.update(texture_numbers(samples_after))
    for numbers, skin in ((before, skin_before), (after, skin_after)):
        if skin:
            numbers["skin_lab"] = [round(float(v), 1) for v in np.median(np.concatenate(skin), axis=0)]
    report = {"id": cid, "before": before, "after": after, "welt": refs["welt"], "saber": refs["saber"],
              "largest_move_m": round(max_move, 4), "height_m": height,
              "bones_weights_names_height": "unchanged (checked)",
              "face_shapes": shapes, "flat_colour_share": drawn_shares, "left_out": left_out,
              "mixed": [{"piece": x["name"], "triangles": x["sorts"], "pixels_shared_by_two_sorts": x["shared_pixels"]}
                        for x in pieces if x["kind"] == "mixed"],
              "pieces": {x["name"] + ("" if x["surface_index"] < 0 else ":%d" % x["surface_index"]): x["kind"] for x in pieces}}
    json.dump(report, open(os.path.join(work, "style_report.json"), "w"), indent=1)
    json.dump({"surfaces": surfaces, "left_out": left_out, "textures": {"colour": colour_files, "data": data_files}},
              open(os.path.join(work, "style_result.json"), "w"), indent=1)
    print(json.dumps({k: v for k, v in report.items() if k != "pieces"}))


if __name__ == "__main__":
    main()

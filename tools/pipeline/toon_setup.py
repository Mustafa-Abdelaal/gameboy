#!/usr/bin/env python3
"""Give a Honkai: Star Rail character its toon look: textures, import settings and a starter preset.

    python3 -I tools/pipeline/toon_setup.py <id> <export textures folder> [--face-map FILE.png] [--weapon MESH] [--force]

It does four things:
  1. Copies the toon textures (colour, light map, shadow ramps, material tables, face map) byte for byte
     into assets/characters/<id>/ as <id>_<original name>.
  2. Writes their .import settings. Alpha in these pictures is data, so data textures are lossless with no
     mipmaps and no alpha fixing (docs/art/welt-toon-textures.md).
  3. Writes a starter content/presentation/toon/<id>_toon.tres (kept if it already exists; --force overwrites).
     Specular values come from the material tables (scaled 10 / 2 / 2), the face shadow colour from the skin
     row of the body ramp. It does NOT edit the skin: set toon_preset on content/skins/<id>_default.tres.
  4. Runs the Godot import and checks the settings survived.

--face-map: the shared face shadow picture for the body type. The default is the ADULT MALE one; anyone else
needs their own, exported from characters/avatar/00_common/textures/face_maps/ (W_140_Girl, W_160_Maid for a
short woman like Saber at 1.55 m, W_168_Miss, W_170_Lady, M_150_Boy, M_170_Lad).
--weapon: mesh name inside the weapon scene, if the character holds one (adds a surface for it). A weapon
with no ramp textures of its own (Saber's sword) uses the body ramps.

Any other texture set with a *_<Part>_Color and *_<Part>_LightMap (Phainon's Cloak, with its *_Mat_<Part>_D table) gets
a surface using the body ramps: its own surface when a mesh has that name, else the body's second set (UVs above 1).

Needs assets/characters/<id>/<id>.glb (mesh names are read from it). Stdlib only; input files are only read.
"""
import argparse
import json
import os
import re
import shutil
import struct
import subprocess
import sys
import zlib

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
DEFAULT_FACE_MAP = "assets/characters/welt/welt_M_180_Male_FaceMap_00.png"

# name of the part in the export -> "color" (compressed) or "data" (lossless, untouched)
DATA_PARTS = ("LightMap", "Lightmap", "Ramp", "MaterialIDValuesLUT", "FaceMap")

COMMON = {"process/fix_alpha_border": "false", "process/premult_alpha": "false"}
COLOR_PARAMS = {"compress/mode": "2", "mipmaps/generate": "true", "detect_3d/compress_to": "1", **COMMON}
DATA_PARAMS = {"compress/mode": "0", "mipmaps/generate": "false", "detect_3d/compress_to": "0", **COMMON}


def read_png(path):
    """(width, height, pixel(x, y) -> (r, g, b, a)) for an 8-bit RGBA png."""
    b = open(path, "rb").read()
    i, idat = 8, b""
    while i < len(b):
        n = struct.unpack(">I", b[i:i + 4])[0]
        kind, data = b[i + 4:i + 8], b[i + 8:i + 8 + n]
        if kind == b"IHDR":
            w, h, depth, color_type = struct.unpack(">IIBB", data[:10])
            if depth != 8 or color_type != 6:
                sys.exit("toon_setup: %s is not an 8-bit RGBA png" % path)
        if kind == b"IDAT":
            idat += data
        i += 12 + n
    raw = zlib.decompress(idat)
    stride = w * 4
    rows, prev = [], bytearray(stride)
    for y in range(h):
        f = raw[y * (stride + 1)]
        line = bytearray(raw[y * (stride + 1) + 1:(y + 1) * (stride + 1)])
        if f:
            for x in range(stride):
                a = line[x - 4] if x >= 4 else 0
                up = prev[x]
                c = prev[x - 4] if x >= 4 else 0
                if f == 1:
                    add = a
                elif f == 2:
                    add = up
                elif f == 3:
                    add = (a + up) // 2
                else:
                    pa, pb, pc = abs(up - c), abs(a - c), abs(a + up - 2 * c)
                    add = a if pa <= pb and pa <= pc else (up if pb <= pc else c)
                line[x] = (line[x] + add) & 255
        rows.append(line)
        prev = line
    return w, h, lambda x, y: tuple(rows[y][x * 4:x * 4 + 4])


def mesh_info(glb):
    """{mesh name: correlation of vertex x with UV x} (a negative one means mirrored UVs)."""
    d = open(glb, "rb").read()
    n = struct.unpack("<I", d[12:16])[0]
    js, binary = json.loads(d[20:20 + n]), d[28 + n:]

    def floats(index, count):
        a = js["accessors"][index]
        view = js["bufferViews"][a["bufferView"]]
        stride = view.get("byteStride", count * 4)
        start = view.get("byteOffset", 0) + a.get("byteOffset", 0)
        return [struct.unpack_from("<%df" % count, binary, start + k * stride) for k in range(a["count"])]

    out = {}
    for mesh in js["meshes"]:
        at = mesh["primitives"][0]["attributes"]
        xs = [p[0] for p in floats(at["POSITION"], 3)]
        us = [u[0] for u in floats(at["TEXCOORD_0"], 2)]
        mx, mu = sum(xs) / len(xs), sum(us) / len(us)
        sx = sum((x - mx) ** 2 for x in xs) ** 0.5
        su = sum((u - mu) ** 2 for u in us) ** 0.5
        out[mesh["name"]] = sum((x - mx) * (u - mu) for x, u in zip(xs, us)) / (sx * su) if sx and su else 0.0
    return out


def mesh_uv_max(glb):
    """{mesh name: largest UV x}. A body mesh with UVs above 1 holds a second texture set (Body2, a Cloak)."""
    d = open(glb, "rb").read()
    n = struct.unpack("<I", d[12:16])[0]
    js, binary = json.loads(d[20:20 + n]), d[28 + n:]
    out = {}
    for mesh in js["meshes"]:
        a = js["accessors"][mesh["primitives"][0]["attributes"]["TEXCOORD_0"]]
        view = js["bufferViews"][a["bufferView"]]
        stride = view.get("byteStride", 8)
        start = view.get("byteOffset", 0) + a.get("byteOffset", 0)
        out[mesh["name"]] = max(struct.unpack_from("<f", binary, start + k * stride)[0] for k in range(a["count"]))
    return out


# parts of the export that are not an extra texture set of the fighter
KNOWN_PARTS = ("Body", "Body1", "Body2", "Face", "Hair", "Weapon", "Idleshow", "Phone")


def extra_parts(names, meshes):
    """Texture sets nobody asked for (Phainon's Cloak): the part names that have a *_<Part>_Color and a *_<Part>_LightMap."""
    found = []
    for n in names:
        m = re.search(r"_\d+_([A-Za-z0-9]+)_Color(_[A-Z])?\.png$", n)
        if m and m.group(1) not in KNOWN_PARTS and m.group(1) not in found:
            if any(re.search(r"_\d+_%s_Light[Mm]ap(_[A-Z])?\.png$" % m.group(1), x) for x in names):
                found.append(m.group(1))
    return found


def write_import(dest, params):
    path = dest + ".import"
    if os.path.exists(path):
        text = open(path).read()
        for key, value in params.items():
            text = re.sub(r"(?m)^%s=.*$" % re.escape(key), "%s=%s" % (key, value), text)
    else:  # Godot fills in the uid, paths and every other setting on import
        source = "res://" + os.path.relpath(dest, ROOT)
        text = '[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\nsource_file="%s"\n\n[params]\n\n' % source
        text += "".join("%s=%s\n" % kv for kv in params.items())
    with open(path, "w") as f:
        f.write(text)


def floats_text(values):
    return "PackedFloat32Array(%s)" % ", ".join("%g" % v for v in values)


def spec_from_lut(path):
    """Row 1 of the 8x8 material table: shininess, roughness, strength per material ID."""
    _, _, px = read_png(path)
    cols = [px(i, 1) for i in range(8)]
    return ([round(c[0] / 255 * 10, 2) for c in cols], [round(c[1] / 255 * 2, 2) for c in cols],
            [round(c[2] / 255 * 2, 2) for c in cols])


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("id")
    ap.add_argument("textures")
    ap.add_argument("--face-map", default=os.path.join(ROOT, DEFAULT_FACE_MAP))
    ap.add_argument("--weapon")
    ap.add_argument("--force", action="store_true")
    args = ap.parse_args()
    cid = args.id
    if not re.fullmatch(r"[a-z0-9_]+", cid):
        sys.exit("toon_setup: the id is lower case letters, digits and _")
    dest_dir = os.path.join(ROOT, "assets", "characters", cid)
    glb = os.path.join(dest_dir, cid + ".glb")
    if not os.path.isfile(glb):
        sys.exit("toon_setup: no %s. Run the model half of the pipeline first." % glb)
    meshes = mesh_info(glb)

    names = sorted(f for f in os.listdir(args.textures) if f.endswith(".png"))

    def find(pattern):
        hits = [n for n in names if re.search(pattern, n)]
        if len(hits) > 1:
            print("toon_setup: several files match %s, using %s of %s" % (pattern, hits[0], hits))
        return hits[0] if hits else None

    files = {
        "face_color": find(r"_\d+_Face_Color\.png$"),
        "hair_color": find(r"_\d+_Hair_Color\.png$"),
        "hair_light": find(r"_\d+_Hair_Light[Mm]ap\.png$"),
        "hair_warm": find(r"_\d+_Hair_Warm_Ramp\.png$"),
        "hair_cool": find(r"_\d+_Hair_Cool_Ramp\.png$"),
        # Monsters have one ramp pair with no "Body_" in the name (Warm_Ramp, Cool_Ramp).
        "body_warm": find(r"_\d+_(Body_)?Warm_Ramp\.png$"),
        "body_cool": find(r"_\d+_(Body_)?Cool_Ramp\.png$"),
        # One body set (Body or Body_..._L) or two (Body1 + Body2, picked by UV x above 1).
        "body_color": find(r"_\d+_Body1?(_L)?_Color(_[A-Z])?(_L)?\.png$"),
        "body_light": find(r"_\d+_Body1?(_L)?_Light[Mm]ap(_L)?\.png$"),
        "body2_color": find(r"_\d+_Body2(_L)?_Color(_L)?\.png$"),
        "body2_light": find(r"_\d+_Body2(_L)?_Light[Mm]ap(_L)?\.png$"),
        # Flame Reaver's body table is named only "..._Mat_D.png" (no "Body"); "_Mat_S" is a second table, not used.
        "body_lut": find(r"^MaterialIDValuesLUT.*_(Mat_)?Body1?(_Mat)?(_D)?\.png$") or find(r"^MaterialIDValuesLUT(?!.*Weapon).*_Mat_D\.png$"),
        "body2_lut": find(r"^MaterialIDValuesLUT.*_Mat_Body2(_D)?\.png$"),
    }
    optional = {"body2_color", "body2_light", "body2_lut", "weapon_warm", "weapon_cool"}
    # An extra set (a Cloak with its own Color, LightMap and material table): a mesh of that name gets its own
    # surface with the body ramps; otherwise it is the body's second set (UVs above 1), like Welt's Body2.
    extras, uv_max = {}, mesh_uv_max(glb)
    for part in extra_parts(names, meshes):
        lut = find(r"^MaterialIDValuesLUT.*_Mat_%s(_D)?\.png$" % part)
        color = find(r"_\d+_%s_Color(_[A-Z])?\.png$" % part)
        light = find(r"_\d+_%s_Light[Mm]ap(_[A-Z])?\.png$" % part)
        if part in meshes:
            extras[part] = "mesh"
            files.update({"x_%s_color" % part: color, "x_%s_light" % part: light, "x_%s_lut" % part: lut})
            optional |= {"x_%s_lut" % part}
        elif files["body2_color"] is None and uv_max.get("Body", 0.0) > 1.0:
            extras[part] = "body2"
            files.update({"body2_color": color, "body2_light": light, "body2_lut": lut})
        else:
            print("toon_setup: texture set %s matches no mesh and the body has no second UV set: left out" % part)
    if args.weapon:
        files.update({
            "weapon_color": find(r"_\d+_Weapon(_Color(_A)?)?\.png$"),
            "weapon_light": find(r"_\d+_Weapon_Light[Mm]ap\.png$"),
            "weapon_warm": find(r"_\d+_Weapon(_Warm)?_Ramp\.png$"),
            "weapon_cool": find(r"_\d+_(Cool_)?Weapon(_Cool)?_Ramp\.png$"),
            "weapon_lut": find(r"^MaterialIDValuesLUT.*_(Mat_)?Weapon(_Mat)?\.png$"),
        })
    if not any(m.startswith("Face") for m in meshes):  # monsters and other faceless models
        optional |= {"face_color"}
    if not any(m.startswith("Hair") for m in meshes):
        optional |= {"hair_color", "hair_light", "hair_warm", "hair_cool"}
    missing = [k for k, v in files.items() if v is None and k not in optional]
    if missing:
        sys.exit("toon_setup: not found in %s: %s" % (args.textures, ", ".join(missing)))

    # 1 and 2: copy, then import settings
    res, wanted = {}, []
    sources = {k: os.path.join(args.textures, v) for k, v in files.items() if v}
    targets = {k: "%s_%s" % (cid, files[k]) for k in sources}
    if "face_color" in sources:  # a model with no face has no face shadow map
        sources["face_map"] = args.face_map
        targets["face_map"] = "%s_%s" % (cid, re.sub(r"^.*?(?=[MW]_\d)", "", os.path.basename(args.face_map)))
    for key, src in sources.items():
        dest = os.path.join(dest_dir, targets[key])
        if not (os.path.exists(dest) and os.path.samefile(src, dest)):
            shutil.copyfile(src, dest)
        data = any(p in targets[key] for p in DATA_PARTS)
        params = DATA_PARAMS if data else COLOR_PARAMS
        write_import(dest, params)
        wanted.append((dest, params))
        res[key] = "res://" + os.path.relpath(dest, ROOT)
    print("toon_setup: %d textures in %s" % (len(sources), os.path.relpath(dest_dir, ROOT)))

    # 3: the preset
    out = os.path.join(ROOT, "content", "presentation", "toon", cid + "_toon.tres")
    if os.path.exists(out) and not args.force:
        print("toon_setup: kept the existing %s (--force overwrites it)" % os.path.relpath(out, ROOT))
    else:
        # Face shadow colour: the skin row of the body warm ramp. Skin is material ID 0, the ramp's bottom row.
        _, ramp_h, ramp = read_png(sources["body_warm"])
        skin = ramp(64, ramp_h - 1)
        face_shadow = "Color(%.3f, %.3f, %.3f, 1)" % tuple(v / 255 for v in skin[:3])

        def spec(lut_key, suffix=""):
            if lut_key not in sources:
                return ""
            s, r, t = spec_from_lut(sources[lut_key])
            return "spec_shininess%s = %s\nspec_roughness%s = %s\nspec_strength%s = %s\n" % (
                suffix, floats_text(s), suffix, floats_text(r), suffix, floats_text(t))

        ids, ext = {}, ['[ext_resource type="Script" path="res://game/content_types/toon_preset.gd" id="s_preset"]',
                        '[ext_resource type="Script" path="res://game/content_types/toon_surface.gd" id="s_surface"]']
        for n, key in enumerate(k for k in res if not k.endswith("_lut")):
            ids[key] = 'ExtResource("t%d")' % n
            ext.append('[ext_resource type="Texture2D" path="%s" id="t%d"]' % (res[key], n))

        subs, order = [], []

        def surface(mesh, kind, body):
            sid = "s%d" % len(subs)
            order.append('SubResource("%s")' % sid)
            subs.append('[sub_resource type="Resource" id="%s"]\nscript = ExtResource("s_surface")\nmesh_name = "%s"\nkind = %d\n%s'
                        % (sid, mesh, kind, body))

        def textures(prefix, ramp_prefix):
            return "base = %s\nlight_map = %s\nramp_warm = %s\nramp_cool = %s\n" % (
                ids[prefix + "_color"], ids[prefix + "_light"], ids[ramp_prefix + "_warm"], ids[ramp_prefix + "_cool"])

        for mesh, corr in meshes.items():
            if mesh.startswith("Body"):
                body = textures("body", "body")
                if "body2_color" in ids:
                    body += "base_2 = %s\nlight_map_2 = %s\n" % (ids["body2_color"], ids["body2_light"])
                    body += spec("body2_lut", "_2")
                surface(mesh, 0, body + spec("body_lut") + "outline_width = 1.0\noutline_color = Color(0.09, 0.07, 0.1, 1)\n")
            elif mesh.startswith("Hair"):
                # Hair has no material table: the same hand-picked highlight as Welt's.
                surface(mesh, 1, textures("hair", "hair") + "spec_shininess = %s\nspec_roughness = %s\nspec_strength = %s\n"
                        % (floats_text([10] * 8), floats_text([0.02] * 8), floats_text([0.1] * 8))
                        + "outline_width = 0.6\noutline_color = Color(0.1, 0.08, 0.1, 1)\n")
            elif mesh.startswith("Face"):
                body = "base = %s\nramp_warm = %s\nramp_cool = %s\nface_map = %s\n" % (
                    ids["face_color"], ids["body_warm"], ids["body_cool"], ids["face_map"])
                body += "face_shadow_color = %s\nface_shadow_softness = 0.03\nrim_strength = 0.6\n" % face_shadow
                if corr < -0.5:  # this mesh's UVs are mirrored
                    body += "face_map_flip_u = true\n"
                if mesh == "Face":
                    body += "outline_width = 0.3\noutline_color = Color(0.2, 0.1, 0.1, 1)\n"
                surface(mesh, 2, body)
            else:
                print("toon_setup: mesh %s has no rule, add a surface by hand" % mesh)
        for part, how in extras.items():
            if how == "mesh":
                surface(part, 0, "base = %s\nlight_map = %s\nramp_warm = %s\nramp_cool = %s\n" % (
                    ids["x_%s_color" % part], ids["x_%s_light" % part], ids["body_warm"], ids["body_cool"]) + spec("x_%s_lut" % part))
        if args.weapon:
            ramps = "weapon" if "weapon_warm" in ids and "weapon_cool" in ids else "body"
            surface(args.weapon, 0, textures("weapon", ramps) + spec("weapon_lut"))

        text = '[gd_resource type="Resource" script_class="ToonPreset" format=3]\n\n' + "\n".join(ext) + "\n\n"
        text += "\n".join(subs)
        text += ('\n[resource]\nscript = ExtResource("s_preset")\nid = "%s_toon"\nhead_bone = &"Head"\n'
                 'head_forward_axis = Vector3(0, 0, 1)\nhead_right_axis = Vector3(-1, 0, 0)\noutline_enabled = true\n'
                 'surfaces = Array[ExtResource("s_surface")]([%s])\n') % (cid, ", ".join(order))
        with open(out, "w") as f:
            f.write(text)
        print("toon_setup: wrote %s" % os.path.relpath(out, ROOT))

    # 4: import and check
    subprocess.run([os.path.join(ROOT, "tools", "godot.sh"), "headless", "--import"], cwd=ROOT, capture_output=True)
    bad = []
    for dest, params in wanted:
        text = open(dest + ".import").read()
        bad += ["%s: %s is not %s" % (os.path.basename(dest), k, v) for k, v in params.items()
                if "\n%s=%s\n" % (k, v) not in text]
        if 'uid="uid://' not in text:
            bad.append("%s: Godot did not import it" % os.path.basename(dest))
    if bad:
        sys.exit("toon_setup: FAIL\n  " + "\n  ".join(bad))
    print("toon_setup: import settings checked. Now set toon_preset on content/skins/%s_default.tres." % cid)


if __name__ == "__main__":
    main()

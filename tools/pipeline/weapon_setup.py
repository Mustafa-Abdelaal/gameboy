#!/usr/bin/env python3
"""Step 9 of the one-command Star Rail import: the weapon (docs/pipeline/hsr-one-command-design.md).

    python3 -I tools/pipeline/weapon_setup.py list <id>                     the meshes of the hero's *_Model_Others.fbx
    python3 -I tools/pipeline/weapon_setup.py build <id> <mesh>             build assets/weapons/<id>_weapon/, link the skin
    python3 -I tools/pipeline/weapon_setup.py place <id>                    only redo the grip (offset and rotation of the skin)
    python3 -I tools/pipeline/weapon_setup.py socket <id> <weapon.glb> <bone>   a weapon modelled around the hero's own socket

`socket` is for models that carry a weapon bone (Fate/Grand Order Arcade: wrist_r_wp, the shield of Mash): the weapon's
own origin and axes are that bone's, so nothing is measured from the fingers. It drops the weapon file's bones (they do
not move), writes assets/weapons/<id>_weapon/, and puts the scene, offset and rotation in the skin AND in the
manifest's weapons.right (so `wire` keeps them). weapons.right.stand {clip, out, forward, ground_gap, yaw_degrees}
turns it instead so it stands upright on the ground in that clip (for a hero on borrowed moves). Muzzle (where shots start): manifest weapons.right.muzzle, else 0,0,0.

`build` does what Welt's cane took by hand: take the mesh out of the Others file (own origin, metres), give it its
colour picture, write the weapon scene (with a Muzzle at the tip), measure where the fist is in the idle clip
(tools/pipeline/weapon_fist.gd, from the finger bones), turn the weapon's long axis along the fist's axis and put its
grip in the middle of the fist (the skin's weapon_offset and weapon_rotation_degrees, in the hand bone's own space),
then draw two sheets (idle, and the basic strike) in pipeline/<id>/work/sheets/ for the owner to look at.
The tip comes out at the thumb side of the fist, as with any normal hold (Phainon had it at the little finger until
2026-12-25: backwards in every attack). A hero who holds it the other way: hsr.weapon_flip in the manifest.
Numbers (bone names, pose time, grip length) are in content/clip_marks/hsr_guess_limits.tres.
Prints WEAPON_RESULT {json} as its last line. The pure math (axis, rotation, Euler angles) is tested in test_hsr.py.
"""
import glob
import json
import math
import os
import re
import shutil
import struct
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import tres_data  # noqa: E402
import skin_text  # noqa: E402
from glb_compare import read_glb  # noqa: E402

ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))


# ---------------------------------------------------------------- pure math

def vsub(a, b):
    return [a[i] - b[i] for i in range(3)]


def vdot(a, b):
    return sum(a[i] * b[i] for i in range(3))


def vcross(a, b):
    return [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]]


def vnorm(a):
    n = math.sqrt(vdot(a, a))
    return [x / n for x in a] if n > 1e-12 else [0.0, 0.0, 0.0]


def mat_vec(m, v):
    return [sum(m[r][c] * v[c] for c in range(3)) for r in range(3)]


def mat_mul(a, b):
    return [[sum(a[r][k] * b[k][c] for k in range(3)) for c in range(3)] for r in range(3)]


def rotation_between(a, b):
    """The 3x3 rotation matrix (rows) that turns unit vector a onto unit vector b by the shortest way."""
    a, b = vnorm(a), vnorm(b)
    v = vcross(a, b)
    c = vdot(a, b)
    if c < -0.999999:  # opposite: turn half a circle around any axis across a
        axis = vnorm(vcross(a, [1.0, 0.0, 0.0] if abs(a[0]) < 0.9 else [0.0, 1.0, 0.0]))
        x, y, z = axis
        return [[2 * x * x - 1, 2 * x * y, 2 * x * z], [2 * x * y, 2 * y * y - 1, 2 * y * z], [2 * x * z, 2 * y * z, 2 * z * z - 1]]
    k = 1.0 / (1.0 + c)
    vx = [[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]]
    vx2 = mat_mul(vx, vx)
    return [[(1.0 if r == cc else 0.0) + vx[r][cc] + vx2[r][cc] * k for cc in range(3)] for r in range(3)]


def basis_from_euler_yxz(deg):
    """Godot's Basis.from_euler(YXZ): Ry * Rx * Rz, angles in degrees (x, y, z)."""
    x, y, z = [math.radians(d) for d in deg]
    rx = [[1, 0, 0], [0, math.cos(x), -math.sin(x)], [0, math.sin(x), math.cos(x)]]
    ry = [[math.cos(y), 0, math.sin(y)], [0, 1, 0], [-math.sin(y), 0, math.cos(y)]]
    rz = [[math.cos(z), -math.sin(z), 0], [math.sin(z), math.cos(z), 0], [0, 0, 1]]
    return mat_mul(ry, mat_mul(rx, rz))


def euler_yxz_degrees(m):
    """Godot's Basis.get_euler(YXZ) of a rotation matrix (rows), in degrees (x, y, z)."""
    m12 = m[1][2]
    if m12 < 1.0:
        if m12 > -1.0:
            x = math.asin(-m12)
            y = math.atan2(m[0][2], m[2][2])
            z = math.atan2(m[1][0], m[1][1])
        else:
            x, y, z = math.pi / 2, math.atan2(m[0][1], m[0][0]), 0.0
    else:
        x, y, z = -math.pi / 2, -math.atan2(m[0][1], m[0][0]), 0.0
    return [math.degrees(x), math.degrees(y), math.degrees(z)]


def glb_bounds(path):
    """(min, max) corner of every mesh vertex in a .glb (accessor bounds), or None."""
    js, _ = read_glb(path)
    lo, hi = None, None
    for n in js["nodes"]:
        if "mesh" not in n:
            continue
        for prim in js["meshes"][n["mesh"]]["primitives"]:
            acc = js["accessors"][prim["attributes"]["POSITION"]]
            if "min" not in acc:
                continue
            lo = list(acc["min"]) if lo is None else [min(lo[i], acc["min"][i]) for i in range(3)]
            hi = list(acc["max"]) if hi is None else [max(hi[i], acc["max"][i]) for i in range(3)]
    return None if lo is None else (lo, hi)


def shaft_of(lo, hi, grip_from_end_m, end_fraction, flip=False):
    """The weapon's long axis from its bounds, with the origin taken as the grip end when it sits near one end.

    Returns {"dir": unit vector from the grip toward the tip, "length", "tip": point, "grip": point}.
    The tip is the end of the long axis farther from the origin. When the origin is within end_fraction of the length
    of the nearer end (a hilt, a cane hook), the grip is grip_from_end_m along the shaft from the origin; else the grip is
    the origin itself (a weapon modelled around its handle).
    flip: this mesh's origin is at the TIP, not the hilt: the tip and grip ends swap."""
    size = [hi[i] - lo[i] for i in range(3)]
    a = max(range(3), key=lambda i: size[i])
    ends = (lo[a], hi[a])
    far = max(ends, key=abs)
    near = min(ends, key=abs)
    sign = 1.0 if far >= 0 else -1.0
    d = [0.0, 0.0, 0.0]
    d[a] = sign
    length = size[a]
    tip = [0.0, 0.0, 0.0]
    tip[a] = far
    grip = [0.0, 0.0, 0.0]
    if abs(near) <= end_fraction * length:
        grip[a] = sign * grip_from_end_m
    if flip:
        d[a] = -sign
        tip[a] = near
        grip[a] = far - sign * grip_from_end_m
    return {"dir": d, "length": length, "tip": tip, "grip": grip, "axis": a}


def hero_shaft(id_, bounds, lim):
    """shaft_of with the hand settings of pipeline/<id>/manifest.json: hsr.weapon_flip and hsr.weapon_grip_from_end_m."""
    path = os.path.join(ROOT, "pipeline", id_, "manifest.json")
    hsr = json.load(open(path)).get("hsr", {}) if os.path.exists(path) else {}
    return shaft_of(bounds[0], bounds[1], hsr.get("weapon_grip_from_end_m", lim["weapon_grip_from_end_m"]),
                    lim["weapon_end_fraction"], bool(hsr.get("weapon_flip", False)))


def placement(fist_center, across, shaft):
    """The weapon's offset and rotation (degrees, Godot YXZ) in the hand bone's space.

    across: the fist's axis (little finger to index finger) in the hand's space. The tip points along it: out at the thumb.
    Returns {"offset": [x, y, z], "rotation": [x, y, z], "matrix": rows}."""
    r = rotation_between(shaft["dir"], vnorm(across))
    gp = mat_vec(r, shaft["grip"])
    offset = [fist_center[i] - gp[i] for i in range(3)]
    return {"offset": offset, "rotation": euler_yxz_degrees(r), "matrix": r}


def vec_text(v):
    return "Vector3(%s)" % ", ".join(("%.4f" % x).rstrip("0").rstrip(".") if abs(x) > 5e-5 else "0" for x in v)


def scene_text(id_, glb_res, tip):
    """The weapon scene in the form of assets/weapons/saber_sword/saber_sword.tscn."""
    node = "".join(w.capitalize() for w in id_.split("_")) + "Weapon"
    return ('[gd_scene format=3]\n\n[ext_resource type="PackedScene" path="%s" id="1_weapon"]\n\n[node name="%s" type="Node3D"]\n\n'
            '[node name="Weapon" parent="." instance=ExtResource("1_weapon")]\n\n[node name="Muzzle" type="Marker3D" parent="."]\n'
            'transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, %s, %s, %s)\n' % (glb_res, node, _num(tip[0]), _num(tip[1]), _num(tip[2])))


def _num(x):
    return ("%.4f" % x).rstrip("0").rstrip(".") if abs(x) > 5e-5 else "0"


# ---------------------------------------------------------------- files and tools

def others_fbx(id_):
    found = glob.glob(os.path.join("inbox", id_, "hsr_export", "*", "model", "*_Model_Others.fbx"))
    return sorted(found)[0] if found else None


def list_meshes(id_):
    """[(name, vertices, (dx, dy, dz))] of the Others file ([] when there is none or it has no mesh)."""
    fbx = others_fbx(id_)
    if not fbx:
        return []
    p = subprocess.run(["tools/blender/run_blender.sh", "tools/blender/weapon_extract.py", "list", fbx], capture_output=True, text=True, cwd=ROOT)
    out = []
    for line in p.stdout.splitlines():
        if line.startswith("WEAPON_MESH "):
            f = line.split()
            out.append((f[1], int(f[2]), (float(f[3]), float(f[4]), float(f[5]))))
    return out


def run(cmd, log=None):
    p = subprocess.run(cmd, capture_output=True, text=True, errors="replace", cwd=ROOT)
    if log:
        os.makedirs(os.path.dirname(log), exist_ok=True)
        with open(log, "w") as f:
            f.write("$ " + " ".join(cmd) + "\n" + p.stdout + p.stderr)
    return p.returncode, p.stdout + p.stderr


def measure_fist(id_, lim, log):
    res = "res://assets/characters/%s/" % id_
    code, out = run(["tools/godot.sh", "headless", "--script", "res://tools/pipeline/weapon_fist.gd", "--",
                     "--model=%s%s_model.tscn" % (res, id_), "--lib=%s%s_imported.res" % (res, id_),
                     "--clip=imported/" + lim["weapon_pose_clip"], "--time=%s" % lim["weapon_pose_seconds"],
                     "--hand=" + lim["weapon_hand_bone"], "--fingers=" + ",".join(lim["weapon_finger_bones"])], log)
    for line in out.splitlines():
        if line.startswith("WEAPON_FIST "):
            r = json.loads(line[len("WEAPON_FIST "):])
            if r.get("fingers_found", 0) < 2:
                raise SystemExit("weapon: only %s finger bones found in the model (%s)" % (r.get("fingers_found"), log))
            return r
    raise SystemExit("weapon: the fist measure printed no result, see " + log)


def static_glb(src, dst):
    """Copies a skinned .glb as plain meshes: the bones, skins and weights go. Only right for a weapon whose bones all
    rest at the origin (then the vertices already are where the weapon sits); refuses anything else."""
    data = open(src, "rb").read()
    js_len = struct.unpack_from("<I", data, 12)[0]
    js = json.loads(data[20:20 + js_len])
    rest = data[20 + js_len:]
    identity = [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]
    for n in js["nodes"]:
        m = n.get("matrix", identity)
        if any(abs(m[i] - identity[i]) > 1e-4 for i in range(16)) or any(k in n for k in ("translation", "rotation", "scale")):
            raise SystemExit("weapon: bone or node %s of %s is not at the origin, cannot drop the bones" % (n.get("name"), src))
    meshes = [{"name": js["meshes"][n["mesh"]].get("name", "mesh%d" % n["mesh"]), "mesh": n["mesh"]} for n in js["nodes"] if "mesh" in n]
    for mesh in js["meshes"]:
        for prim in mesh["primitives"]:
            for key in ("JOINTS_0", "WEIGHTS_0"):
                prim["attributes"].pop(key, None)
    js.pop("skins", None)
    js["nodes"] = meshes
    js["scenes"] = [{"nodes": list(range(len(meshes)))}]
    js["scene"] = 0
    text = json.dumps(js, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    with open(dst, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 20 + len(text) + len(rest)) + struct.pack("<I4s", len(text), b"JSON") + text + rest)


def inverse3(m):
    a, b, c = m
    cof = [vcross(b, c), vcross(c, a), vcross(a, b)]
    det = vdot(a, cof[0])
    return [[cof[c_][r] / det for c_ in range(3)] for r in range(3)]


def standing_placement(hand, bounds, stand):
    """Offset and rotation that put a tall weapon upright on the ground beside the hero in one pose (Mash's shield).

    hand: {"origin", "matrix"} of the hand bone in the model's space (feet at y 0, she faces +z, her right is -x).
    The weapon's own space: -x is its top, +y its front. stand: out (metres from the hand to her right), forward,
    ground_gap, yaw_degrees (turn of the front, positive toward her right)."""
    yaw = math.radians(-stand.get("yaw_degrees", 0.0))
    front = [math.sin(yaw), 0.0, math.cos(yaw)]
    down = [0.0, -1.0, 0.0]
    third = vcross(down, front)
    world = [[down[r], front[r], third[r]] for r in range(3)]
    at = [hand["origin"][0] - stand.get("out", 0.0),
          bounds[1][0] + stand.get("ground_gap", 0.0),
          hand["origin"][2] + stand.get("forward", 0.0)]
    inv = inverse3(hand["matrix"])
    local = mat_mul(inv, world)
    cols = [vnorm([local[r][c] for r in range(3)]) for c in range(3)]
    rot = [[cols[c][r] for c in range(3)] for r in range(3)]
    return {"offset": mat_vec(inv, vsub(at, hand["origin"])), "rotation": euler_yxz_degrees(rot),
            "grip_distance": math.dist(at, hand["origin"])}


def socket(id_, src, bone):
    wdir = "assets/weapons/%s_weapon" % id_
    glb_rel = "%s/%s_weapon.glb" % (wdir, id_)
    os.makedirs(os.path.join(ROOT, wdir), exist_ok=True)
    static_glb(os.path.join(ROOT, src), os.path.join(ROOT, glb_rel))
    manifest_path = os.path.join(ROOT, "pipeline", id_, "manifest.json")
    manifest = json.load(open(manifest_path))
    right = manifest.setdefault("weapons", {}).setdefault("right", {})
    scene_rel = "%s/%s_weapon.tscn" % (wdir, id_)
    open(os.path.join(ROOT, scene_rel), "w").write(scene_text(id_, "res://" + glb_rel, right.get("muzzle", [0, 0, 0])))
    work = "pipeline/%s/work/logs" % id_
    run(["tools/godot.sh", "headless", "--import"], "%s/weapon_import.log" % work)
    log = "%s/weapon_socket.log" % work
    code, out = run(["tools/godot.sh", "headless", "--script", "res://tools/pipeline/weapon_fist.gd", "--",
                     "--model=res://assets/characters/%s/%s_model.tscn" % (id_, id_), "--hand=RightHand", "--socket=" + bone], log)
    found = [x for x in out.splitlines() if x.startswith("WEAPON_SOCKET ")]
    if not found:
        raise SystemExit("weapon: could not measure the socket %s, see %s" % (bone, log))
    r = json.loads(found[0][len("WEAPON_SOCKET "):])
    offset, rotation = r["offset"], euler_yxz_degrees(r["matrix"])
    stand = right.get("stand")
    if stand:  # the borrowed idle holds the hand differently from the model's own game: stand it up in that pose
        log = "%s/weapon_stand.log" % work
        code, out = run(["tools/godot.sh", "headless", "--script", "res://tools/pipeline/weapon_fist.gd", "--",
                         "--model=res://assets/characters/%s/%s_model.tscn" % (id_, id_), "--hand=RightHand", "--stand",
                         "--lib=res://assets/characters/%s/%s_imported.res" % (id_, id_),
                         "--clip=" + stand["clip"], "--time=%s" % stand.get("time", 0.5)], log)
        found = [x for x in out.splitlines() if x.startswith("WEAPON_STAND ")]
        if not found:
            raise SystemExit("weapon: could not measure the hand in %s, see %s" % (stand["clip"], log))
        hand = json.loads(found[0][len("WEAPON_STAND "):])
        p = standing_placement(hand, glb_bounds(os.path.join(ROOT, glb_rel)), stand)
        offset, rotation = p["offset"], p["rotation"]
        print("weapon: standing, hand at %s, %.2f m from the shield's middle" % ([round(v, 2) for v in hand["origin"]], p["grip_distance"]))
    right.update({"scene": "res://" + scene_rel, "offset": [round(v, 4) for v in offset], "rotation": [round(v, 3) for v in rotation]})
    open(manifest_path, "w").write(json.dumps(manifest, indent=2) + "\n")
    skin = write_skin(id_, "res://" + scene_rel, right["offset"], right["rotation"])
    return {"scene": scene_rel, "skin": skin, "offset": right["offset"], "rotation": right["rotation"]}


def write_skin(id_, scene_res, offset, rotation):
    path = "content/skins/%s_default.tres" % id_
    text = open(os.path.join(ROOT, path)).read()
    text = skin_text.add_ext(text, "PackedScene", scene_res, "w_weapon")
    text = skin_text.set_field(text, "weapon_scene", 'ExtResource("w_weapon")')
    text = skin_text.set_field(text, "weapon_offset", vec_text(offset))
    text = skin_text.set_field(text, "weapon_rotation_degrees", vec_text(rotation))
    open(os.path.join(ROOT, path), "w").write(text)
    return path


def draw_sheets(id_, lim, wofs, wrot):
    """Two sheets of the hero with the weapon: the idle clip, and the basic strike. Returns the file names."""
    outs = []
    res = "res://assets/characters/%s/" % id_
    skin = "res://content/skins/%s_default.tres" % id_
    frames = str(lim["weapon_sheet_frames"])
    sk = open(os.path.join(ROOT, "content/skins/%s_default.tres" % id_)).read()
    strike = (skin_text.get_field(sk, "anim_attack") or '&"imported/Ani_Skill01"').strip().lstrip("&").strip('"')
    for tag, clip in (("idle", "imported/" + lim["weapon_pose_clip"]), ("strike", strike)):
        out = "pipeline/%s/work/sheets/weapon_%s.png" % (id_, tag)
        code, text = run(["tools/anim/sheet.sh", res + id_ + "_model.tscn", res + id_ + "_imported.res", clip, out, frames, "front,side",
                          "--skin=" + skin], "pipeline/%s/work/logs/weapon_sheet_%s.log" % (id_, tag))
        if code == 0 and os.path.exists(os.path.join(ROOT, out)):
            outs.append(out)
    return outs


def build(id_, mesh, lim, say=print):
    fbx = others_fbx(id_)
    if not fbx:
        raise SystemExit("weapon: no *_Model_Others.fbx in inbox/%s" % id_)
    wdir = "assets/weapons/%s_weapon" % id_
    glb_rel = "%s/%s_weapon.glb" % (wdir, id_)
    os.makedirs(os.path.join(ROOT, wdir), exist_ok=True)
    work = "pipeline/%s/work" % id_
    code, out = run(["tools/blender/run_blender.sh", "tools/blender/weapon_extract.py", "save", fbx, mesh, glb_rel], "%s/logs/weapon_extract.log" % work)
    if code != 0 or not os.path.exists(os.path.join(ROOT, glb_rel)):
        raise SystemExit("weapon: Blender could not save %s (see %s/logs/weapon_extract.log)" % (mesh, work))
    textures = os.path.dirname(os.path.dirname(fbx)) + "/textures"
    cmd = ["python3", "-I", "tools/pipeline/apply_textures.py", glb_rel, textures]
    pics = glob.glob(os.path.join(ROOT, textures, "*Weapon_Color*.png"))
    if mesh != "Weapon" and pics:
        cmd += ["--map", "%s=%s" % (mesh, os.path.basename(sorted(pics, key=len)[0]))]
    code, out = run(cmd, "%s/logs/weapon_textures.log" % work)
    if code != 0:
        raise SystemExit("weapon: apply_textures.py failed (see %s/logs/weapon_textures.log): %s" % (work, out.strip()[-300:]))
    bounds = glb_bounds(os.path.join(ROOT, glb_rel))
    if bounds is None:
        raise SystemExit("weapon: the saved weapon has no mesh")
    shaft = hero_shaft(id_, bounds, lim)
    scene_rel = "%s/%s_weapon.tscn" % (wdir, id_)
    open(os.path.join(ROOT, scene_rel), "w").write(scene_text(id_, "res://" + glb_rel, shaft["tip"]))
    code, out = run(["tools/godot.sh", "headless", "--import"], "%s/logs/weapon_import.log" % work)
    fist = measure_fist(id_, lim, "%s/logs/weapon_fist.log" % work)
    p = placement(fist["center"], fist["across"], shaft)
    skin = write_skin(id_, "res://" + scene_rel, p["offset"], p["rotation"])
    sheets = draw_sheets(id_, lim, p["offset"], p["rotation"])
    return {"scene": scene_rel, "glb": glb_rel, "skin": skin, "offset": p["offset"], "rotation": p["rotation"],
            "length_m": round(shaft["length"], 3), "axis": "xyz"[shaft["axis"]],
            "grip": shaft["grip"], "fist_center": fist["center"], "sheets": sheets}


def main(argv):
    if len(argv) == 4 and argv[0] == "socket":
        print("WEAPON_RESULT " + json.dumps(socket(argv[1], argv[2], argv[3])))
        return 0
    if len(argv) < 2 or argv[0] not in ("list", "build", "place"):
        print(__doc__)
        return 2
    lim = tres_data.load_limits()
    id_ = argv[1]
    if argv[0] == "list":
        for name, verts, dims in list_meshes(id_):
            print("%s %d %.4f %.4f %.4f" % ((name, verts) + dims))
        return 0
    if argv[0] == "build":
        if len(argv) != 3:
            print("usage: weapon_setup.py build <id> <mesh>")
            return 2
        r = build(id_, argv[2], lim)
        print("WEAPON_RESULT " + json.dumps(r))
        return 0
    # place: from the saved weapon only
    glb_rel = "assets/weapons/%s_weapon/%s_weapon.glb" % (id_, id_)
    bounds = glb_bounds(os.path.join(ROOT, glb_rel))
    shaft = hero_shaft(id_, bounds, lim)
    fist = measure_fist(id_, lim, "pipeline/%s/work/logs/weapon_fist.log" % id_)
    p = placement(fist["center"], fist["across"], shaft)
    write_skin(id_, "res://assets/weapons/%s_weapon/%s_weapon.tscn" % (id_, id_), p["offset"], p["rotation"])
    print("WEAPON_RESULT " + json.dumps({"offset": p["offset"], "rotation": p["rotation"]}))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))

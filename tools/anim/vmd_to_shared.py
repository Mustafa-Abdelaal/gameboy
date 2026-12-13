#!/usr/bin/env python3
"""Turn a MikuMikuDance motion (.vmd) into a character-neutral "shared clip" JSON.

    python3 -I tools/anim/vmd_to_shared.py <file.vmd> <out.json> [--name Dance_X] [--arm-drop 37] [--credit "..."] [--keep-stage-turns]
    python3 -I tools/anim/vmd_to_shared.py <file.vmd> --info          (only describe the file)

Standard library only. The JSON is then fitted to each character by tools/anim/import_clip.gd
(tools/anim/import_vmd.sh, tools/pipeline.sh shared). Exit codes: 0 ok, 2 bad usage, 4 not usable.

What the file holds (VMD format): a 30-byte header, a 20-byte model name, then bone keys (15-byte
Shift-JIS bone name, frame number at 30 fps, position x y z, rotation quaternion x y z w, 64 bytes of
Bezier curves), then face keys, camera keys, lights, shadows and IK on/off switches.

How it is converted (written for a human, see also docs/pipeline/README.md, "Dances from MikuMikuDance"):
- Every frame from 0 to the last key is worked out. Between two keys the value follows the Bezier
  curve stored on the later key (one curve each for X, Y, Z position and for rotation; real Bezier,
  not straight lines).
- The bones are then put together like the MMD standard skeleton (the table REST below, in MMD units,
  about 8 cm each): parent of all, center, groove, waist, upper and lower body, legs, arms with their
  twist bones, shoulder P/C helper bones, the leg IK bones. That gives each bone's turn in model space
  ("world") and the hips and foot-IK positions.
- MMD axes: +X is the model's left, +Y up, the model faces -Z, and the space is left-handed. Godot
  (our characters): +X left, +Y up, faces +Z, right-handed. Mirroring Z converts one into the other:
  a position (x, y, z) becomes (x, y, -z) and a rotation quaternion (x, y, z, w) becomes (-x, -y, z, w).
  Checked on this dance: the elbow keys then bend forearms forward, not backward.
- The "parent of all" bone is dropped by default. Music-video dances use it to stage each shot: it
  snaps the whole dancer to a new facing at the camera cuts and places a second dancer to the side.
  Without it the dancer stays on the spot and faces the camera; her own body turns stay.
  --keep-stage-turns keeps it (then only its frame-0 place and facing are taken out).
- Saved per frame: each humanoid bone's turn away from the MMD rest pose, in Godot model axes, and
  three positions measured in leg lengths (hip height above the ankle): the hips, and the left and right
  ankle targets (offsets from where the ankle stands at rest). The legs themselves are not saved: dance
  files drive legs by IK, so each character's own leg length is used to bend its knees at fitting time.
- The MMD rest pose has the arms in an A-pose (arm_drop_deg below horizontal). The fitter turns each
  character's arms into that A-pose first, then applies the saved turns.
"""
import json
import math
import os
import struct
import sys

FPS = 30
DEFAULT_ARM_DROP = 37.0

# MMD standard-skeleton rest positions (MMD units, MMD axes: +X left, +Y up, faces -Z) and parents.
# Only the leg and trunk positions matter (rotations are copied as turns, not as positions).
# Mirrored "R" versions are made below.
_REST_CENTER = [
    ("全ての親", None, (0.0, 0.0, 0.0)),
    ("センター", "全ての親", (0.0, 8.0, 0.0)),
    ("グルーブ", "センター", (0.0, 8.2, 0.0)),
    ("腰", "グルーブ", (0.0, 11.6, 0.3)),
    ("上半身", "腰", (0.0, 12.0, 0.2)),
    ("上半身2", "上半身", (0.0, 13.2, 0.2)),
    ("首", "上半身2", (0.0, 16.4, 0.4)),
    ("頭", "首", (0.0, 17.2, 0.2)),
    ("下半身", "腰", (0.0, 12.0, 0.2)),
]
_REST_SIDE = [  # left side; x is mirrored for the right
    ("肩P", "上半身2", (0.3, 15.8, 0.5)),
    ("肩", "肩P", (0.3, 15.8, 0.5)),
    ("肩C", "肩", (1.5, 15.4, 0.6)),
    ("腕", "肩C", (1.5, 15.4, 0.6)),
    ("腕捩", "腕", (2.6, 14.0, 0.6)),
    ("ひじ", "腕捩", (3.6, 12.7, 0.6)),
    ("手捩", "ひじ", (4.5, 11.6, 0.6)),
    ("手首", "手捩", (5.3, 10.6, 0.6)),
    ("親指０", "手首", (5.2, 10.4, 0.2)),
    ("親指１", "親指０", (5.4, 10.1, 0.0)),
    ("親指２", "親指１", (5.6, 9.8, -0.1)),
    ("人指１", "手首", (5.9, 9.9, 0.3)),
    ("人指２", "人指１", (6.1, 9.6, 0.3)),
    ("人指３", "人指２", (6.3, 9.4, 0.3)),
    ("中指１", "手首", (5.9, 9.8, 0.55)),
    ("中指２", "中指１", (6.2, 9.5, 0.55)),
    ("中指３", "中指２", (6.4, 9.2, 0.55)),
    ("薬指１", "手首", (5.8, 9.8, 0.8)),
    ("薬指２", "薬指１", (6.1, 9.5, 0.8)),
    ("薬指３", "薬指２", (6.3, 9.3, 0.8)),
    ("小指１", "手首", (5.7, 9.9, 1.0)),
    ("小指２", "小指１", (5.9, 9.7, 1.0)),
    ("小指３", "小指２", (6.1, 9.5, 1.0)),
    ("腰キャンセル", "下半身", (0.9, 11.5, 0.3)),
    ("足", "腰キャンセル", (0.9, 11.5, 0.3)),
    ("ひざ", "足", (1.0, 6.4, 0.0)),
    ("足首", "ひざ", (1.0, 1.3, 0.6)),
    ("足先EX", "足首", (1.0, 0.4, -0.6)),
    ("足IK親", "全ての親", (1.0, 0.0, 0.6)),
    ("足ＩＫ", "足IK親", (1.0, 1.3, 0.6)),
    ("つま先ＩＫ", "足ＩＫ", (1.0, 0.1, -1.0)),
]
SIDES = {"Left": "左", "Right": "右"}

# MMD bone -> our humanoid bone (side bones get the Left/Right prefix). The turn copied is the world
# turn of the LAST MMD bone in each part (so arm twist bones are folded into the upper and lower arm).
HUMANOID_CENTER = {"Hips": "下半身", "Spine": "上半身", "Chest": "上半身2", "Neck": "首", "Head": "頭"}
HUMANOID_SIDE = {
    "Shoulder": "肩", "UpperArm": "腕捩", "LowerArm": "手捩", "Hand": "手首",
    "Foot": "足ＩＫ",
    "ThumbMetacarpal": "親指０", "ThumbProximal": "親指１", "ThumbDistal": "親指２",
    "IndexProximal": "人指１", "IndexIntermediate": "人指２", "IndexDistal": "人指３",
    "MiddleProximal": "中指１", "MiddleIntermediate": "中指２", "MiddleDistal": "中指３",
    "RingProximal": "薬指１", "RingIntermediate": "薬指２", "RingDistal": "薬指３",
    "LittleProximal": "小指１", "LittleIntermediate": "小指２", "LittleDistal": "小指３",
}


def build_rest():
    rest, parent, order = {}, {}, []
    for n, p, pos in _REST_CENTER:
        rest[n], parent[n] = pos, p
        order.append(n)
    center_names = set(c[0] for c in _REST_CENTER)
    for side, jp in (("Left", "左"), ("Right", "右")):
        sx = 1.0 if side == "Left" else -1.0
        for n, p, pos in _REST_SIDE:
            name = jp + n
            pn = p if p in center_names else jp + p
            rest[name] = (pos[0] * sx, pos[1], pos[2])
            parent[name] = pn
            order.append(name)
    return rest, parent, order


REST, PARENT, ORDER = build_rest()


# ------------------------------------------------------------------ small quaternion maths (x, y, z, w)

def qmul(a, b):
    ax, ay, az, aw = a
    bx, by, bz, bw = b
    return (aw * bx + ax * bw + ay * bz - az * by,
            aw * by - ax * bz + ay * bw + az * bx,
            aw * bz + ax * by - ay * bx + az * bw,
            aw * bw - ax * bx - ay * by - az * bz)


def qinv(q):
    return (-q[0], -q[1], -q[2], q[3])


def qnorm(q):
    n = math.sqrt(sum(c * c for c in q)) or 1.0
    return tuple(c / n for c in q)


def qrot(q, v):
    p = qmul(qmul(q, (v[0], v[1], v[2], 0.0)), qinv(q))
    return (p[0], p[1], p[2])


def slerp(a, b, t):
    d = sum(x * y for x, y in zip(a, b))
    if d < 0.0:
        b, d = tuple(-c for c in b), -d
    if d > 0.9995:
        return qnorm(tuple(x + (y - x) * t for x, y in zip(a, b)))
    th = math.acos(max(-1.0, min(1.0, d)))
    s = math.sin(th)
    wa, wb = math.sin((1 - t) * th) / s, math.sin(t * th) / s
    return tuple(wa * x + wb * y for x, y in zip(a, b))


def vadd(a, b):
    return (a[0] + b[0], a[1] + b[1], a[2] + b[2])


def vsub(a, b):
    return (a[0] - b[0], a[1] - b[1], a[2] - b[2])


# ------------------------------------------------------------------ reading the file

def _name(raw):
    return raw.split(b"\0", 1)[0].decode("shift_jis", "replace")


def read_vmd(path):
    """Returns {"model": str, "bones": {name: [(frame, pos, quat, interp bytes)]}, "morphs": n, "cameras": n,
    "camera_last": frame, "ik": [(frame, {name: on})]}. Raises ValueError with a plain message."""
    with open(path, "rb") as f:
        b = f.read()
    if len(b) < 54 or not b.startswith(b"Vocaloid Motion Data"):
        raise ValueError("this is not a MikuMikuDance motion file (the header 'Vocaloid Motion Data' is missing)")
    name_len = 20 if b[:30].startswith(b"Vocaloid Motion Data 0002") else 10
    o = 30
    model = _name(b[o:o + name_len])
    o += name_len
    out = {"model": model, "bones": {}, "morphs": 0, "cameras": 0, "camera_last": 0, "ik": []}

    def u32():
        nonlocal o
        if o + 4 > len(b):
            return None
        v = struct.unpack_from("<I", b, o)[0]
        o += 4
        return v

    n = u32() or 0
    if o + n * 111 > len(b):
        raise ValueError("the file is cut short (it says %d bone keys but is too small for them)" % n)
    for _ in range(n):
        nm = _name(b[o:o + 15])
        fr, px, py, pz, qx, qy, qz, qw = struct.unpack_from("<I7f", b, o + 15)
        ip = b[o + 47:o + 111]
        o += 111
        out["bones"].setdefault(nm, []).append((fr, (px, py, pz), qnorm((qx, qy, qz, qw)), ip))
    m = u32()
    if m is not None:
        out["morphs"] = m
        o += m * 23
    c = u32()
    if c is not None:
        out["cameras"] = c
        for i in range(c):
            if o + 61 <= len(b):
                out["camera_last"] = max(out["camera_last"], struct.unpack_from("<I", b, o)[0])
            o += 61
    lights = u32()
    if lights is not None:
        o += lights * 28
    shadows = u32()
    if shadows is not None:
        o += shadows * 9
    k = u32()
    if k is not None:
        for _ in range(k):
            if o + 9 > len(b):
                break
            fr, show, cnt = struct.unpack_from("<IBI", b, o)
            o += 9
            items = {}
            for _ in range(cnt):
                items[_name(b[o:o + 20])] = b[o + 20]
                o += 21
            out["ik"].append((fr, items))
    for nm in out["bones"]:
        keys = {}
        for kk in out["bones"][nm]:
            keys[kk[0]] = kk           # same frame twice: the later one wins
        out["bones"][nm] = sorted(keys.values(), key=lambda kk: kk[0])
    return out


# ------------------------------------------------------------------ Bezier curves between keys

def bezier_y(x1, y1, x2, y2, u):
    """MMD curve: control points (0,0), (x1,y1), (x2,y2), (1,1). For time fraction u give the value fraction."""
    if u <= 0.0:
        return 0.0
    if u >= 1.0:
        return 1.0
    lo, hi, t = 0.0, 1.0, u
    for _ in range(40):
        t = (lo + hi) * 0.5
        it = 1 - t
        x = 3 * it * it * t * x1 + 3 * it * t * t * x2 + t * t * t
        if abs(x - u) < 1e-6:
            break
        if x < u:
            lo = t
        else:
            hi = t
    it = 1 - t
    return 3 * it * it * t * y1 + 3 * it * t * t * y2 + t * t * t


def curve(ip, ch):
    """Curve of one channel (0 X, 1 Y, 2 Z, 3 rotation) from the 64 interpolation bytes."""
    return (ip[ch] / 127.0, ip[ch + 4] / 127.0, ip[ch + 8] / 127.0, ip[ch + 12] / 127.0)


def sample(keys, frame):
    """Position and rotation of one bone at a frame (keys sorted by frame)."""
    if not keys:
        return (0.0, 0.0, 0.0), (0.0, 0.0, 0.0, 1.0)
    if frame <= keys[0][0]:
        return keys[0][1], keys[0][2]
    if frame >= keys[-1][0]:
        return keys[-1][1], keys[-1][2]
    lo, hi = 0, len(keys) - 1
    while hi - lo > 1:
        mid = (lo + hi) // 2
        if keys[mid][0] <= frame:
            lo = mid
        else:
            hi = mid
    a, b = keys[lo], keys[hi]
    u = (frame - a[0]) / float(b[0] - a[0])
    ip = b[3]
    pos = tuple(a[1][i] + (b[1][i] - a[1][i]) * bezier_y(*curve(ip, i), u) for i in range(3))
    rot = slerp(a[2], b[2], bezier_y(*curve(ip, 3), u))
    return pos, rot


# ------------------------------------------------------------------ the MMD skeleton, one frame

def pose_frame(bones, frame, keep_root=True):
    """World (model) rotation and position of every bone in ORDER, MMD axes."""
    local = {n: sample(bones.get(n, []), frame) for n in ORDER}
    if not keep_root:
        local["全ての親"] = ((0.0, 0.0, 0.0), (0.0, 0.0, 0.0, 1.0))
    # helper bones that cancel a parent's turn for their children (standard "semi-standard" bones)
    for jp in ("左", "右"):
        local[jp + "肩C"] = ((0.0, 0.0, 0.0), qinv(local[jp + "肩P"][1]))
        local[jp + "腰キャンセル"] = ((0.0, 0.0, 0.0), qinv(local["腰"][1]))
    wr, wp = {}, {}
    for n in ORDER:
        p = PARENT[n]
        pos, rot = local[n]
        if p is None:
            wr[n] = rot
            wp[n] = vadd(REST[n], pos)
        else:
            wr[n] = qnorm(qmul(wr[p], rot))
            wp[n] = vadd(wp[p], qrot(wr[p], vadd(vsub(REST[n], REST[p]), pos)))
    return wr, wp


def to_godot_q(q):
    return (-q[0], -q[1], q[2], q[3])


def to_godot_v(v):
    return (v[0], v[1], -v[2])


def yaw_only(q):
    """The turn about the vertical axis contained in q."""
    fwd = qrot(q, (0.0, 0.0, -1.0))
    ang = math.atan2(-fwd[0], -fwd[2])
    return (0.0, math.sin(ang / 2), 0.0, math.cos(ang / 2))


# ------------------------------------------------------------------ describe / convert

def last_frame(data):
    last = 0
    for nm, keys in data["bones"].items():
        if len(keys) > 1:
            last = max(last, keys[-1][0])
    return last


def describe(path, data):
    bones = data["bones"]
    moving = [n for n, k in bones.items() if len(k) > 1]
    lf = last_frame(data)
    lines = ["%s: model '%s'" % (os.path.basename(path), data["model"]),
             "  bone keys for %d bones (%d of them move), face keys %d, camera keys %d" % (
                 len(bones), len(moving), data["morphs"], data["cameras"])]
    if bones:
        lines.append("  dance length: frames 0..%d = %.2f s at 30 fps" % (lf, lf / FPS))
        ik = [n for n in ("左足ＩＫ", "右足ＩＫ") if len(bones.get(n, [])) > 1]
        lines.append("  legs driven by: %s" % ("foot IK (knees are worked out per character)" if ik else "leg bones (no IK keys)"))
        root = bones.get("全ての親", [])
        if root and any(abs(c) > 2.0 for c in root[0][1]):
            lines.append("  the dancer stands %.1f m to the side at the start (placement of a second dancer); taken out" % (
                math.sqrt(root[0][1][0] ** 2 + root[0][1][2] ** 2) * 0.08))
    if data["cameras"] and not bones:
        lines.append("  this is a CAMERA file only (%d camera keys, %.2f s): no dancer in it, nothing to import" % (
            data["cameras"], data["camera_last"] / FPS))
    return "\n".join(lines)


def convert(data, name, arm_drop, credit, source, keep_stage=False):
    bones = data["bones"]
    lf = last_frame(data)
    if lf < 1:
        raise ValueError("the motion has no moving bones")
    # where the dancer stands at frame 0: taken out (position on the floor and facing)
    wr0, wp0 = pose_frame(bones, 0, keep_stage)
    root_yaw_inv = qinv(yaw_only(wr0["全ての親"]))
    root_xz = (wp0["全ての親"][0], 0.0, wp0["全ての親"][2])
    hip_rest = tuple((REST["左足"][i] + REST["右足"][i]) * 0.5 for i in range(3))
    leg = hip_rest[1] - REST["左足首"][1]
    out_rot = {}
    for h in HUMANOID_CENTER:
        out_rot[h] = []
    for side in SIDES:
        for h in HUMANOID_SIDE:
            out_rot[side + h] = []
        out_rot[side + "Toes"] = []
    hips_pos, foot_pos = [], {"Left": [], "Right": []}

    def place(v):
        return qrot(root_yaw_inv, vsub(v, root_xz))

    def rnd(v, d=4):
        return [round(c, d) for c in v]

    def qout(q, d=4):
        q = to_godot_q(qnorm(qmul(root_yaw_inv, q)))
        if q[3] < 0:
            q = tuple(-c for c in q)
        return [round(c, d) for c in q[:3]]   # w is rebuilt from x, y, z (it is >= 0)

    for f in range(lf + 1):
        wr, wp = pose_frame(bones, f, keep_stage)
        for h, mb in HUMANOID_CENTER.items():
            out_rot[h].append(qout(wr[mb]))
        for side, jp in SIDES.items():
            for h, mb in HUMANOID_SIDE.items():
                out_rot[side + h].append(qout(wr[jp + mb], 4 if "Arm" in h or h in ("Hand", "Foot", "Shoulder") else 3))
            toe_local = sample(bones.get(jp + "足先EX", []), f)[1]
            out_rot[side + "Toes"].append(qout(qmul(wr[jp + "足ＩＫ"], toe_local), 3))
            ik = place(wp[jp + "足ＩＫ"])
            foot_pos[side].append(rnd(to_godot_v(tuple(c / leg for c in vsub(ik, REST[jp + "足ＩＫ"])))))
        mid = tuple((wp["左足"][i] + wp["右足"][i]) * 0.5 for i in range(3))
        hips_pos.append(rnd(to_godot_v(tuple(c / leg for c in vsub(place(mid), hip_rest)))))
    # rest bone directions of the source (Godot axes): arms in an A-pose
    a = math.radians(arm_drop)
    rest_dirs = {
        "LeftUpperArm": [round(math.cos(a), 5), round(-math.sin(a), 5), 0.0],
        "LeftLowerArm": [round(math.cos(a), 5), round(-math.sin(a), 5), 0.0],
        "RightUpperArm": [round(-math.cos(a), 5), round(-math.sin(a), 5), 0.0],
        "RightLowerArm": [round(-math.cos(a), 5), round(-math.sin(a), 5), 0.0],
    }
    return {
        "format": "shared_clip_v1",
        "name": name,
        "about": "Character-neutral dance converted from a MikuMikuDance .vmd by tools/anim/vmd_to_shared.py. "
                 "rot: per bone, per frame, the bone's turn away from the source rest pose in model space "
                 "(Godot axes: +X the character's left, +Y up, +Z the way it faces), quaternion x, y, z (w = sqrt(1 - x2 - y2 - z2)). "
                 "hips_pos and foot_pos: per frame, offsets from the rest pose measured in leg lengths (hip height above the ankle); "
                 "foot_pos is where the ankle should be (the knee is worked out per character). "
                 "rest_dirs: the source's rest direction of these bones (arms in an A-pose).",
        "source": source,
        "credit": credit,
        "fps": FPS,
        "frames": lf + 1,
        "length": round(lf / float(FPS), 4),
        "loop": False,
        "stage_turns_kept": keep_stage,
        "arm_drop_deg": arm_drop,
        "rest_dirs": rest_dirs,
        "hips_pos": hips_pos,
        "foot_pos": foot_pos,
        "rot": out_rot,
    }


def main(argv):
    if len(argv) < 2 or argv[1].startswith("-"):
        print(__doc__.split("\n\n")[1])
        return 2
    src = argv[1]
    keep_stage = "--keep-stage-turns" in argv
    argv = [a for a in argv if a != "--keep-stage-turns"]
    opts = {"--name": None, "--arm-drop": str(DEFAULT_ARM_DROP), "--credit": "", "--source": src}
    rest = argv[2:]
    out = None
    info = False
    i = 0
    while i < len(rest):
        a = rest[i]
        if a == "--info":
            info = True
            i += 1
        elif a in opts:
            if i + 1 >= len(rest):
                print("vmd_to_shared: %s needs a value" % a)
                return 2
            opts[a] = rest[i + 1]
            i += 2
        elif out is None and not a.startswith("-"):
            out = a
            i += 1
        else:
            print("vmd_to_shared: unknown option '%s'" % a)
            return 2
    try:
        data = read_vmd(src)
    except (OSError, ValueError) as e:
        print("vmd_to_shared: cannot read %s: %s" % (src, e))
        return 4
    print(describe(src, data))
    if info:
        return 0
    if not data["bones"]:
        print("Nothing to import: this file moves a camera, not a dancer. (Keep it if you want to rebuild the music video's camera later.)")
        return 4
    if out is None:
        print("vmd_to_shared: give the output .json path")
        return 2
    name = opts["--name"] or os.path.splitext(os.path.basename(out))[0]
    try:
        clip = convert(data, name, float(opts["--arm-drop"]), opts["--credit"], opts["--source"], keep_stage)
    except ValueError as e:
        print("vmd_to_shared: " + str(e))
        return 4
    os.makedirs(os.path.dirname(os.path.abspath(out)), exist_ok=True)
    with open(out, "w", encoding="utf-8") as f:
        json.dump(clip, f, ensure_ascii=False, separators=(",", ":"))
        f.write("\n")
    print("wrote %s: clip '%s', %d frames, %.2f s, %d KB" % (out, name, clip["frames"], clip["length"], os.path.getsize(out) // 1024))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))

#!/usr/bin/env python3
"""Bake a Star Rail camera clip (Unity *_Camera.anim, text YAML) into a CameraTrack resource (.tres).

    python3 -I tools/anim/hsr_camera_bake.py <Camera.anim> <out.tres|-> [--id NAME] [--sensor-height MM] [--cut-metres M]
                                             [--cut-degrees D] [--body BODY.anim] [--body-path Main] [--report]

What it reads: the camera object's own curves (path ""): a rotation quaternion, a position and the
physical camera's focal length (m_FocalLength, millimetres). Keys are evaluated as Unity does
(cubic Hermite from the in and out slopes; an infinite slope is a step) and sampled at the clip's
own rate (60 frames per second).

Space: the camera clip is in the hero's own space at the start of the ultimate (Unity: +Z in front
of the hero, +Y up, left handed). Our models were converted with the same mirror on x as the body
clips (tools/anim/unity_anim_to_glb.py: position (x, y, z) -> (-x, y, z)), so a hero model in Godot
also faces +Z in its own space. The track stores, per frame, the camera position and a unit look
direction in that model space, the roll in degrees (BattleCamera.transform_for's sign) and the
vertical field of view in degrees (Unity's FocalLengthToFieldOfView: 2 atan(sensor height / 2f),
sensor 24 mm unless --sensor-height says otherwise).

Cuts: Star Rail marks a cut with two keys about 0.00001 s apart; the first frame after them starts a new
shot. As a backup, a one-frame jump of more than --cut-metres (default 0.35) or --cut-degrees (default 12)
that is over 4 times the steps on either side is also a cut (so a fast fly-through is not). The frame number goes into
`cuts`, and CameraTrack.sample never blends across it, so a cut stays a cut.

Body: --body names the hero's own clip for the same move (*_Ani_Skill03.anim). Its top bone (--body-path, default
Main) moves or hides the whole body in Star Rail, and our imported clips drop that bone, so its position per frame
goes into `body_offsets` (left out when it never moves) and the battle moves the model by it.

Untrusted data: the file is only read, never run. --report prints one line per 0.25 s and the cuts.
"""
import math
import os
import re
import sys

NUM = r"[-+]?(?:\d+\.?\d*(?:[eE][-+]?\d+)?|Infinity|inf|\u221e)"  # some exports write infinity as the sign itself


def fnum(s):
    s = s.strip()
    if s in ("Infinity", "inf", "+Infinity", "\u221e", "+\u221e"):
        return math.inf
    if s in ("-Infinity", "-inf", "-\u221e"):
        return -math.inf
    return float(s)


def parse_vec(s):
    """'{x: 1, y: 2, z: 3, w: 4}' -> [1, 2, 3, 4]"""
    return [fnum(v) for v in re.findall(r"[xyzw]:\s*(" + NUM + ")", s)]


def parse(path, target=""):
    """Returns {"rotation": keys, "position": keys, "focal": keys} of the object at `target` ("" = the clip's own
    object, the camera); keys = [{"time", "value", "in", "out"}]."""
    curves = {}
    section = None
    cur = None
    key = None
    attribute_lines = []
    with open(path, encoding="utf-8", errors="replace") as f:
        for raw in f:
            line = raw.rstrip("\n")
            m = re.match(r"^  (m_\w+):", line)
            if m:
                section = m.group(1)
                continue
            s = line.strip()
            if s.startswith("- curve:"):
                cur = {"keys": [], "path": None, "attribute": None, "section": section}
                attribute_lines.append(cur)
                key = None
                continue
            if cur is None:
                continue
            if s.startswith("time:"):
                key = {"time": fnum(s[5:])}
                cur["keys"].append(key)
            elif s.startswith("value:") and key is not None:
                v = s[6:].strip()
                key["value"] = parse_vec(v) if v.startswith("{") else [fnum(v)]
            elif s.startswith("inSlope:") and key is not None:
                v = s[8:].strip()
                key["in"] = parse_vec(v) if v.startswith("{") else [fnum(v)]
            elif s.startswith("outSlope:") and key is not None:
                v = s[9:].strip()
                key["out"] = parse_vec(v) if v.startswith("{") else [fnum(v)]
            elif s.startswith("attribute:"):
                cur["attribute"] = s[10:].strip()
            elif s.startswith("path:"):
                cur["path"] = s[5:].strip()
    for c in attribute_lines:
        if (c["path"] or "") != target:
            continue  # only the object asked for (the camera itself by default)
        if c["section"] == "m_RotationCurves":
            curves["rotation"] = c["keys"]
        elif c["section"] == "m_PositionCurves":
            curves["position"] = c["keys"]
        elif c["section"] == "m_FloatCurves" and c["attribute"] == "m_FocalLength":
            curves["focal"] = c["keys"]
        elif c["section"] == "m_FloatCurves" and c["attribute"] in ("field of view", "m_FieldOfView"):
            curves["fov"] = c["keys"]
    return curves


def evaluate(keys, t):
    """Unity curve value at time t (component list)."""
    if t <= keys[0]["time"]:
        return list(keys[0]["value"])
    if t >= keys[-1]["time"]:
        return list(keys[-1]["value"])
    lo, hi = 0, len(keys) - 1
    while hi - lo > 1:
        mid = (lo + hi) // 2
        if keys[mid]["time"] <= t:
            lo = mid
        else:
            hi = mid
    a, b = keys[lo], keys[hi]
    dt = b["time"] - a["time"]
    if dt <= 0:
        return list(b["value"])
    u = (t - a["time"]) / dt
    out = []
    for i in range(len(a["value"])):
        p0, p1 = a["value"][i], b["value"][i]
        m0 = a.get("out", [0] * len(a["value"]))[i]
        m1 = b.get("in", [0] * len(b["value"]))[i]
        if math.isinf(m0) or math.isinf(m1):
            out.append(p0)  # a stepped key holds until the next one
            continue
        u2, u3 = u * u, u * u * u
        out.append((2 * u3 - 3 * u2 + 1) * p0 + (u3 - 2 * u2 + u) * dt * m0 + (-2 * u3 + 3 * u2) * p1 + (u3 - u2) * dt * m1)
    return out


def qrot(q, v):
    x, y, z, w = q
    n = math.sqrt(x * x + y * y + z * z + w * w) or 1.0
    x, y, z, w = x / n, y / n, z / n, w / n
    # v' = v + 2w (q x v) + 2 q x (q x v)
    cx = y * v[2] - z * v[1]
    cy = z * v[0] - x * v[2]
    cz = x * v[1] - y * v[0]
    ccx = y * cz - z * cy
    ccy = z * cx - x * cz
    ccz = x * cy - y * cx
    return [v[0] + 2 * (w * cx + ccx), v[1] + 2 * (w * cy + ccy), v[2] + 2 * (w * cz + ccz)]


def cross(a, b):
    return [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]]


def dot(a, b):
    return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]


def norm(a):
    n = math.sqrt(dot(a, a)) or 1.0
    return [a[0] / n, a[1] / n, a[2] / n]


def roll_degrees(fwd, up):
    """The roll BattleCamera.transform_for needs so that a camera looking along `fwd` has `up` as its up."""
    z = [-fwd[0], -fwd[1], -fwd[2]]
    x = cross([0.0, 1.0, 0.0], z)
    if dot(x, x) < 1e-8:
        return 0.0
    x = norm(x)
    y0 = cross(z, x)
    theta = math.atan2(dot(cross(y0, up), z), dot(y0, up))
    return -math.degrees(theta)


def bake(path, sensor_height, cut_metres, cut_degrees, body=None, body_path="Main"):
    curves = parse(path)
    body_keys = parse(body, body_path).get("position") if body else None
    for need in ("rotation", "position"):
        if not curves.get(need):
            raise SystemExit("FAIL: %s has no %s curve on the camera object" % (path, need))
    end = max(curves["rotation"][-1]["time"], curves["position"][-1]["time"])
    fps = 60
    frames = int(round(end * fps)) + 1
    positions, looks, rolls, fovs, cuts = [], [], [], [], []
    for i in range(frames):
        t = min(i / fps, end)
        p = evaluate(curves["position"], t)
        q = evaluate(curves["rotation"], t)
        fwd = qrot(q, [0.0, 0.0, 1.0])
        up = qrot(q, [0.0, 1.0, 0.0])
        # Unity (left handed) to our model space: mirror x, the same as the body clips.
        p = [-p[0], p[1], p[2]]
        fwd = norm([-fwd[0], fwd[1], fwd[2]])
        up = norm([-up[0], up[1], up[2]])
        if curves.get("focal"):
            f = evaluate(curves["focal"], t)[0]
            fov = math.degrees(2.0 * math.atan(sensor_height / (2.0 * max(f, 0.01))))
        elif curves.get("fov"):
            fov = evaluate(curves["fov"], t)[0]
        else:
            fov = 45.0
        positions.append(p)
        looks.append(fwd)
        rolls.append(roll_degrees(fwd, up))
        fovs.append(fov)
    # Star Rail marks a cut as two keys a hair apart (about 0.00001 s): the camera is in one place up
    # to that time and somewhere else right after. The first frame at or after that time starts the new shot.
    for name in ("position", "rotation", "focal", "fov"):
        keys = curves.get(name) or []
        for k in range(1, len(keys)):
            if keys[k]["time"] - keys[k - 1]["time"] < 0.002:
                frame = int(math.ceil(keys[k]["time"] * fps - 1e-6))
                if 0 < frame < frames:
                    cuts.append(frame)
    # A backup for files without those marks: a one-frame jump far bigger than the frames on either side.
    def step(i):
        return math.dist(positions[i], positions[i - 1]), math.degrees(math.acos(max(-1.0, min(1.0, dot(looks[i], looks[i - 1])))))
    for i in range(1, frames):
        d, a = step(i)
        before = step(i - 1) if i > 1 else (0.0, 0.0)
        after = step(i + 1) if i + 1 < frames else (0.0, 0.0)
        if (d > cut_metres and d > 4.0 * max(before[0], after[0])) or (a > cut_degrees and a > 4.0 * max(before[1], after[1])):
            cuts.append(i)
    cuts = sorted(set(cuts))
    # The body clip's top bone (Main) moves or hides the whole body in Star Rail; our clips drop that bone,
    # so its travel goes with the camera track and the battle moves the model by it.
    offsets = []
    if body_keys:
        for i in range(frames):
            v = evaluate(body_keys, min(i / fps, end))
            offsets.append([-v[0], v[1], v[2]])
        if max(math.dist(o, offsets[0]) for o in offsets) < 0.01 and math.dist(offsets[0], [0, 0, 0]) < 0.01:
            offsets = []  # it never moves: leave it out
    return {"fps": fps, "positions": positions, "looks": looks, "rolls": rolls, "fovs": fovs, "cuts": cuts, "length": end,
            "body": offsets}


def fmt(x):
    s = "%.5f" % x
    s = s.rstrip("0").rstrip(".")
    return "0" if s in ("-0", "") else s


def write_tres(track, out, track_id, source):
    v3 = lambda arr: ", ".join("%s, %s, %s" % (fmt(a[0]), fmt(a[1]), fmt(a[2])) for a in arr)
    fl = lambda arr: ", ".join(fmt(a) for a in arr)
    text = """[gd_resource type="Resource" script_class="CameraTrack" format=3]

[ext_resource type="Script" path="res://game/content_types/camera_track.gd" id="1"]

[resource]
script = ExtResource("1")
id = &"%s"
source = "%s"
fps = %d
positions = PackedVector3Array(%s)
looks = PackedVector3Array(%s)
rolls = PackedFloat32Array(%s)
fovs = PackedFloat32Array(%s)
cuts = PackedInt32Array(%s)
""" % (track_id, source, track["fps"], v3(track["positions"]), v3(track["looks"]), fl(track["rolls"]), fl(track["fovs"]),
       ", ".join(str(c) for c in track["cuts"]))
    if track.get("body"):
        text += "body_offsets = PackedVector3Array(%s)\n" % v3(track["body"])
    os.makedirs(os.path.dirname(os.path.abspath(out)), exist_ok=True)
    with open(out, "w") as f:
        f.write(text)


def main(argv):
    if len(argv) < 2:
        print(__doc__)
        return 2
    src, out = argv[0], argv[1]
    opts = {"--id": None, "--sensor-height": "24", "--cut-metres": "0.35", "--cut-degrees": "12", "--body": None, "--body-path": "Main"}
    report = False
    i = 2
    while i < len(argv):
        if argv[i] == "--report":
            report = True
            i += 1
        elif argv[i] in opts and i + 1 < len(argv):
            opts[argv[i]] = argv[i + 1]
            i += 2
        else:
            print("unknown option " + argv[i])
            return 2
    track = bake(src, float(opts["--sensor-height"]), float(opts["--cut-metres"]), float(opts["--cut-degrees"]), opts["--body"], opts["--body-path"])
    track_id = opts["--id"] or os.path.splitext(os.path.basename(out))[0]
    if report:
        fps = track["fps"]
        for i in range(0, len(track["positions"]), fps // 4):
            p, l = track["positions"][i], track["looks"][i]
            print("%5.2fs pos %6.2f %6.2f %6.2f  look %5.2f %5.2f %5.2f  roll %6.1f  fov %5.1f" % (
                i / fps, p[0], p[1], p[2], l[0], l[1], l[2], track["rolls"][i], track["fovs"][i]))
        print("cuts at seconds: " + ", ".join("%.3f" % (c / fps) for c in track["cuts"]))
        if track.get("body"):
            moved = [i for i in range(1, len(track["body"])) if math.dist(track["body"][i], track["body"][i - 1]) > 0.05]
            print("body moves at seconds: " + ", ".join("%.3f" % (i / fps) for i in moved[:20]))
    if out != "-":
        write_tres(track, out, track_id, os.path.relpath(os.path.abspath(src)))
    print("%s: %.3f s, %d frames, %d cuts -> %s" % (os.path.basename(src), track["length"], len(track["positions"]), len(track["cuts"]), out))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))

"""Works out the four blows of Madara's Susanoo (his heavy attack) and writes them to four_blades.json, beside this file:
    python3 assets/props/madara_susanoo/make_four_blades.py [--preview <folder>]
make_susanoo_props.gd then turns that file into the clip "four_blades" and the light trails behind the blades.
Plain Python, no Blender. The table to change is KEYS: frames are the ones of docs/plans/madara-moves.md (60 a second, 0 = the
first blade lands). While a blow freezes the fight the clip stands still too, so those frames are taken out (FREEZES).
Axes: x to his left, y up, z towards the enemy, metres, zero at the giant's waist on the ground line of its skeleton.
Look numbers only."""
import json
import math
import os
import struct
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
FPS = 60
START, END = -72, 160
# three camera cuts hide a jump of the pose: at CUT_X the blades are crossed before the chest, at CUT_FALL the front pair is already
# up over the head, and the last (on Madara, the giant upright behind him) at CUT_END
CUT_X, CUT_FALL, CUT_END = 44, 70, 121
# plan frame of a blow: how many frames everything stands still
FREEZES = {0: 4, 32: 8, 84: 16}
KEEPS = 0.4             # the share of its own pace it goes on at in a freeze (the `amount` of the hitstop cues)
CATCH_UP = 4            # plan frames after a freeze in which the blade drives on through
# where the enemy stands: straight ahead, this far from the giant's waist; the floor is LIFT below its zero
ENEMY = 16.1
FLOOR = -1.3
# the blade's own line, as in susanoo_blade.gdshader
TIP, POMMEL, CURVE, SWAY = 9.2, 1.4, 2.6, 0.15
WRIST = 50.0            # the most the hand bends away from the forearm, degrees
BEFORE = 0.985          # an arm is never stretched further than this share of its length

# how far each fist is turned against its arm in the pose it is held in: turns are counted from here
TWIST = {"BackL": 1.6, "BackR": 1.3, "FrontL": 1.6, "FrontR": 1.3}
ARMS = ("BackL", "BackR", "FrontL", "FrontR")


# ------------------------------------------------------------------ small maths

def add(a, b): return tuple(x + y for x, y in zip(a, b))
def sub(a, b): return tuple(x - y for x, y in zip(a, b))
def mul(a, k): return tuple(x * k for x in a)
def dot(a, b): return sum(x * y for x, y in zip(a, b))
def cross(a, b): return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])
def size(a): return math.sqrt(dot(a, a))
def unit(a): return mul(a, 1.0 / max(size(a), 1e-9))
def across(a, line): return unit(sub(a, mul(line, dot(a, line))))


def qmul(a, b):
    ax, ay, az, aw = a
    bx, by, bz, bw = b
    return (aw * bx + ax * bw + ay * bz - az * by, aw * by - ax * bz + ay * bw + az * bx,
            aw * bz + ax * by - ay * bx + az * bw, aw * bw - ax * bx - ay * by - az * bz)


def qinv(q): return (-q[0], -q[1], -q[2], q[3])


def turn(q, v):
    u = q[:3]
    t = mul(cross(u, v), 2.0)
    return add(add(v, mul(t, q[3])), cross(u, t))


def spin(axis, angle):
    s = math.sin(angle / 2)
    return (axis[0] * s, axis[1] * s, axis[2] * s, math.cos(angle / 2))


def arc(a, b):
    """The shortest turn that takes direction a to direction b."""
    c = cross(a, b)
    q = (c[0], c[1], c[2], 1.0 + dot(a, b))
    return unit(q) if size(q) > 1e-6 else spin(across((1, 0, 0) if abs(a[0]) < 0.9 else (0, 1, 0), a), math.pi)


def frame(x, y, z):
    """The turn whose axes are x, y and z."""
    m = ((x[0], y[0], z[0]), (x[1], y[1], z[1]), (x[2], y[2], z[2]))
    w = m[0][0] + m[1][1] + m[2][2]
    if w > 0:
        s = math.sqrt(w + 1.0) * 2
        return ((m[2][1] - m[1][2]) / s, (m[0][2] - m[2][0]) / s, (m[1][0] - m[0][1]) / s, s / 4)
    i = max(range(3), key=lambda k: m[k][k])
    j, k = (i + 1) % 3, (i + 2) % 3
    s = math.sqrt(1.0 + m[i][i] - m[j][j] - m[k][k]) * 2
    q = [0.0] * 4
    q[i], q[j], q[k], q[3] = s / 4, (m[j][i] + m[i][j]) / s, (m[k][i] + m[i][k]) / s, (m[k][j] - m[j][k]) / s
    return tuple(q)


def slerp(a, b, t):
    c = sum(x * y for x, y in zip(a, b))
    if c < 0:
        b, c = tuple(-x for x in b), -c
    if c > 0.9999:
        return unit(tuple(x + (y - x) * t for x, y in zip(a, b)))
    w = math.acos(c)
    return tuple((x * math.sin((1 - t) * w) + y * math.sin(t * w)) / math.sin(w) for x, y in zip(a, b))


def slerp_way(a, b, t):
    """From one direction to another round the shoulder, not through it."""
    w = math.acos(max(-1.0, min(1.0, dot(a, b))))
    if w < 1e-4:
        return a
    return unit(add(mul(a, math.sin((1 - t) * w)), mul(b, math.sin(t * w))))


# ------------------------------------------------------------------ the table

EASE = {
    "line": lambda t: t,
    "slow": lambda t: t * t * (3 - 2 * t),          # starts and ends softly
    "fall": lambda t: t ** 2.2,                      # hangs, then drops: fastest at the end
    "stop": lambda t: 1 - (1 - t) ** 2.4,            # fast at once, then settles
}

# An arm's key: plan frame, ease from the key before, fist seen from the shoulder (direction), how stretched the arm is,
# the blade's direction, where the blade's tip bends to (its sharp edge is the other side), where the elbow points.
# Left arms; mirrored for the right ones where a table says so.
AIMED_UP = ((0.86, 0.42, 0.10), 0.84, (0.50, 0.72, 0.48), (-0.7, 0.3, 0.2), (0.4, -1.0, -0.3))
# under the crossed pair: the fists meet before the belly and the blades run out to the lower corners of the picture
CROSSED_LOW = ((-0.42, -0.15, 0.895), 0.90, (0.86, -0.50, 0.06), (0.2, 0.9, 0.0), (0.9, -0.45, 0.0))
AIMED_LOW = ((0.78, -0.34, 0.52), 0.90, (0.62, 0.05, 0.78), (-0.6, 0.7, 0.2), (0.7, -0.5, -0.6))


def mirrored(pose):
    return tuple((-p[0], p[1], p[2]) if isinstance(p, tuple) else p for p in pose)


def lands(x, height, along, fist, elbow, bends=(0.0, 1.0, 0.2), stretch=0.97):
    """A key's pose whose blade goes through the enemy: `along` metres from the fist it is at (x, height, ENEMY)."""
    return (fist, stretch, ("at", (x, height, ENEMY), along), bends, elbow)


KEYS = {
    "BackL": [
        (-72, "line", *AIMED_UP),
        (-28, "slow", *AIMED_UP),
        # lifted back over the shoulder, slowly, and it hangs there a moment
        (-10, "slow", (0.34, 0.86, -0.36), 0.90, (0.10, 0.66, -0.74), (0.0, -0.80, -0.60), (0.9, 0.0, -0.4)),
        (-6, "line", (0.30, 0.87, -0.42), 0.92, (0.08, 0.54, -0.84), (0.0, -0.84, -0.54), (0.9, 0.0, -0.4)),
        (0, "fall", *lands(0.0, 0.25, 6.6, (-0.10, -0.12, 0.98), (0.9, 0.3, 0.0))),
        # through him and into the ground
        (9, "stop", *lands(-0.25, -1.0, 6.6, (-0.10, -0.24, 0.96), (0.9, 0.3, 0.0))),
        (20, "line", *lands(-0.3, -1.2, 6.6, (-0.10, -0.27, 0.95), (0.9, 0.3, 0.0))),
        (CUT_X - 1, "line", *lands(-0.3, -1.2, 6.6, (-0.10, -0.27, 0.95), (0.9, 0.3, 0.0))),
        (CUT_X, "line", *CROSSED_LOW),
        (CUT_FALL - 1, "line", *CROSSED_LOW),
        (CUT_FALL, "line", (0.88, 0.40, -0.10), 0.88, (0.62, 0.74, 0.10), (-0.7, 0.4, 0.0), (0.4, -1.0, -0.3)),
        (74, "slow", (0.88, 0.40, -0.10), 0.88, (0.62, 0.74, 0.10), (-0.7, 0.4, 0.0), (0.4, -1.0, -0.3)),
        (END, "slow", (0.88, 0.34, 0.04), 0.88, (0.66, 0.70, 0.22), (-0.7, 0.4, 0.0), (0.4, -1.0, -0.3)),
    ],
    "BackR": [
        (-72, "line", *mirrored(AIMED_UP)),
        (4, "slow", *mirrored(AIMED_UP)),
        # lifted out to his right, so that it comes down slanting
        (23, "slow", (-0.62, 0.72, -0.34), 0.92, (-0.55, 0.56, -0.62), (0.50, -0.70, -0.70), (-0.9, -0.2, -0.4)),
        (26, "line", (-0.58, 0.74, -0.40), 0.93, (-0.52, 0.46, -0.72), (0.46, -0.74, -0.66), (-0.9, -0.2, -0.4)),
        (32, "fall", *lands(0.0, 0.0, 6.4, (0.02, -0.10, 0.98), (-0.8, 0.5, 0.0), (-0.75, 0.75, 0.1))),
        (CUT_X - 1, "stop", *lands(0.9, -0.95, 6.4, (0.16, -0.22, 0.95), (-0.8, 0.5, 0.0), (-0.75, 0.75, 0.1))),
        (CUT_X, "line", *mirrored(CROSSED_LOW)),
        (CUT_FALL - 1, "line", *mirrored(CROSSED_LOW)),
        (CUT_FALL, "line", (-0.88, 0.40, -0.10), 0.88, (-0.62, 0.74, 0.10), (0.7, 0.4, 0.0), (-0.4, -1.0, -0.3)),
        (END, "slow", (-0.88, 0.34, 0.04), 0.88, (-0.66, 0.70, 0.22), (0.7, 0.4, 0.0), (-0.4, -1.0, -0.3)),
    ],
    "FrontL": [
        (-72, "line", *AIMED_LOW),
        (-16, "slow", *AIMED_LOW),
        # drawn back past the hip, out of the picture of the first two blades
        (-3, "slow", (0.70, -0.34, -0.50), 0.72, (0.46, 0.08, -0.88), (0.0, -0.9, 0.2), (0.7, -0.5, -0.6)),
        (36, "slow", (0.70, -0.34, -0.50), 0.72, (0.46, 0.08, -0.88), (0.0, -0.9, 0.2), (0.7, -0.5, -0.6)),
        (CUT_X - 1, "line", (0.70, -0.34, -0.50), 0.72, (0.46, 0.08, -0.88), (0.0, -0.9, 0.2), (0.7, -0.5, -0.6)),
        # the X before the chest, as wide as the picture, slammed shut and held
        (CUT_X, "line", (0.62, -0.02, 0.78), 0.84, (-0.70, 0.62, 0.30), (0.35, 0.85, 0.0), (0.95, -0.35, 0.0)),
        (50, "stop", (0.18, -0.10, 0.98), 0.75, (-0.94, 0.33, 0.04), (0.35, 0.85, 0.0), (0.95, -0.35, 0.0)),
        (CUT_FALL - 1, "line", (0.14, -0.10, 0.98), 0.74, (-0.945, 0.32, 0.04), (0.35, 0.85, 0.0), (0.95, -0.35, 0.0)),
        # up over the head, with one last pull back
        (CUT_FALL, "line", (0.10, 0.90, 0.42), 0.91, (-0.77, 0.49, 0.40), (0.40, 0.75, 0.0), (0.9, 0.0, 0.3)),
        (74, "line", (0.10, 0.92, 0.38), 0.92, (-0.76, 0.52, 0.38), (0.40, 0.75, 0.0), (0.9, 0.0, 0.3)),
        (78, "slow", (-0.08, 0.97, 0.20), 0.92, (-0.52, 0.70, -0.46), (0.25, -0.4, -0.8), (0.9, 0.0, 0.4)),
        (84, "fall", *lands(0.0, 0.1, 6.0, (0.20, -0.20, 0.96), (0.9, 0.3, 0.0))),
        (99, "stop", *lands(-0.2, -1.05, 6.0, (0.20, -0.32, 0.93), (0.9, 0.3, 0.0))),
        (CUT_END - 1, "line", *lands(-0.25, -1.3, 6.0, (0.20, -0.36, 0.91), (0.9, 0.3, 0.0))),
        # lowered and out to the sides while it burns away
        (CUT_END, "line", (0.80, -0.42, 0.32), 0.90, (0.82, -0.28, 0.36), (-0.3, 0.8, 0.2), (0.7, -0.3, -0.6)),
        (END, "slow", (0.80, -0.50, 0.26), 0.90, (0.80, -0.36, 0.30), (-0.3, 0.8, 0.2), (0.7, -0.3, -0.6)),
    ],
}
KEYS["FrontR"] = []
for key in KEYS["FrontL"]:
    frame_no, ease, fist, stretch, blade, bends, elbow = key
    blade = ("at", (-blade[1][0], blade[1][1], blade[1][2]), blade[2]) if blade[0] == "at" else mirrored((blade,))[0]
    KEYS["FrontR"].append((frame_no, ease, *mirrored((fist, stretch)), blade, *mirrored((bends, elbow))))

# plan frame, ease, lean forward, turn to his left, tilt to his left (degrees, shared by waist, spine and chest), nod of the head,
# and how far the whole giant glides forward, metres
BODY = [
    (-72, "line", -3, 0, 0, 2, 0.0),
    (-34, "slow", 2, 0, 0, 12, 0.0),
    (-26, "slow", 3, 0, 0, 14, 0.0),
    (-10, "slow", -9, 18, -3, 13, -0.3),
    (-6, "line", -12, 20, -4, 13, -0.4),
    (0, "fall", 31, -24, 4, 12, 1.5),
    (9, "stop", 35, -27, 5, 10, 1.8),
    (15, "line", 33, -24, 4, 12, 1.7),
    (23, "slow", -5, -20, 3, 14, 0.5),
    (26, "line", -9, -22, 4, 14, 0.3),
    (32, "fall", 34, 25, -4, 12, 1.8),
    (43, "stop", 39, 29, -6, 9, 2.1),
    (CUT_X, "line", 10, 0, 0, 12, 0.8),
    (52, "stop", -3, 0, 0, 13, 0.6),
    (74, "line", -8, 0, 0, 14, 0.4),
    (79, "slow", -14, 0, 0, 17, 0.0),
    (84, "fall", 40, 0, 0, 8, 2.4),
    (103, "stop", 46, 0, 0, 3, 2.8),
    (CUT_END - 1, "line", 48, 0, 0, 1, 2.9),
    (CUT_END, "line", 1, 0, 0, 12, -2.5),
    (END, "slow", -3, 0, 0, 8, -2.5),
]
BODY_SHARE = {"Hips": 0.15, "Spine": 0.40, "Chest": 0.45}
BREATH = 1.8            # degrees the chest rises and falls while it only stands there
# An arm that waits is never still: its fist rides up and down and in and out this many degrees, the blade a little after it.
# Not in its own blow (the frames before and after it in which this fades), and only a share of it once the blade is in the ground.
FLOAT, FLOAT_LATE = 3.2, 0.7
FLOAT_OUT, FLOAT_BACK, STUCK = 12, 22, 0.3

# the sliders of susanoo_prop.gd: plan frame and value
KNOBS = {
    "build": [(-72, 0.0), (-52, 0.84), (-36, 1.0), (END, 1.0)],
    "dissolve": [(START, 0.0), (CUT_END + 4, 0.0), (END - 4, 0.84), (END, 1.0)],
    "blades": [(START, 1.0), (END, 1.0)],
    "flames": [(START, 0.50), (END, 0.40)],
}
# the light trails: arm, plan frames the blade is followed, from here to the tip (metres along the blade)
TRAILS = [("BackL", -7, 9, 2.6), ("BackR", 25, 43, 2.6), ("FrontL", 77, 104, 2.6), ("FrontR", 77, 104, 2.6)]
TRAIL_STEPS = 16        # points of a trail per frame of the clip
TRAIL_ACROSS = 10
# points before and after over which a trail is rounded: the clip has 30 poses a second, and a fast cut would show corners
TRAIL_ROUND = 10


def clip_seconds(plan_frame):
    lost = sum(min(max(plan_frame - at, 0), frames) for at, frames in FREEZES.items()) * (1 - KEEPS)
    return (plan_frame - START - lost) / FPS


def plan_frame(seconds):
    """The plan frame whose pose is shown. In a freeze it creeps on, right after it the blade catches up."""
    left = seconds * FPS + START
    for at in sorted(FREEZES):
        if left <= at:
            break
        crept = FREEZES[at] * KEEPS
        if left <= at + crept:
            return left
        left += FREEZES[at] - crept
        since = left - at - FREEZES[at]
        if since < CATCH_UP:
            return at + crept + (FREEZES[at] - crept + CATCH_UP) * since / CATCH_UP
    return left


# ------------------------------------------------------------------ the skeleton

def read_glb():
    data = open(os.path.join(HERE, "madara_susanoo.glb"), "rb").read()
    length = struct.unpack("<I", data[12:16])[0]
    tree, body = json.loads(data[20:20 + length]), data[20 + length + 8:]

    def values(i):
        a = tree["accessors"][i]
        view = tree["bufferViews"][a["bufferView"]]
        wide = {"SCALAR": 1, "VEC3": 3, "VEC4": 4}[a["type"]]
        found = struct.unpack_from("<%df" % (wide * a["count"]), body, view.get("byteOffset", 0) + a.get("byteOffset", 0))
        return [found[k:k + wide] for k in range(0, len(found), wide)]

    names = [n.get("name") for n in tree["nodes"]]
    parent, offset, rest = {}, {}, {}
    for i, node in enumerate(tree["nodes"]):
        offset[names[i]] = tuple(node.get("translation", (0, 0, 0)))
        rest[names[i]] = unit(tuple(node.get("rotation", (0, 0, 0, 1))))
        for child in node.get("children", []):
            parent[names[child]] = names[i]
    hover = next(a for a in tree["animations"] if a["name"] == "hover")
    held = dict(rest)
    for channel in hover["channels"]:
        if channel["target"]["path"] == "rotation":
            held[names[channel["target"]["node"]]] = unit(values(hover["samplers"][channel["sampler"]]["output"])[0])
    return parent, offset, rest, held


PARENT, OFFSET, REST, HELD = read_glb()


def place(pose, bone, cache):
    """Where a bone is and how it is turned."""
    if bone not in cache:
        if bone not in pose:
            cache[bone] = ((0.0, 0.0, 0.0), (0.0, 0.0, 0.0, 1.0))
        else:
            at, turned = place(pose, PARENT.get(bone, ""), cache)
            cache[bone] = (add(at, turn(turned, OFFSET[bone])), qmul(turned, pose[bone]))
    return cache[bone]


def between(keys, f):
    """The two keys round plan frame f and how far it is from the first to the second, eased."""
    for a, b in zip(keys, keys[1:]):
        if f <= b[0]:
            return a, b, EASE[b[1]](max(0.0, min(1.0, (f - a[0]) / (b[0] - a[0]))))
    return keys[-1], keys[-1], 0.0


def middle(y):
    t = max(0.0, min(1.1, (y + POMMEL) / (TIP + POMMEL)))
    return (0.0, y, CURVE * t ** 2.1 - SWAY * math.sin(math.pi * min(t, 1.0)))


def blade_frame(key, shoulder, reach, gone):
    """The turn of the blade's bone for a key: +Y along the blade, +Z where its tip bends to."""
    fist, stretch, way, bends = key[2:6]
    if way[0] != "at":
        y = unit(way)
        z = across(bends, y)
        return frame(cross(y, z), y, z)
    root = add(shoulder, mul(unit(fist), reach * stretch))
    _, goal, along = way
    goal = sub(goal, (0.0, 0.0, gone))
    aim = goal
    for _ in range(12):
        y = unit(sub(aim, root))
        z = across(bends, y)
        q = frame(cross(y, z), y, z)
        aim = add(aim, sub(goal, add(root, turn(q, middle(along)))))
    return q


def pose_at(f, seconds, before=None):
    """Everything at one plan frame. `before` is the pose just before it, so that a wrist never flips round."""
    pose = dict(HELD)
    a, b, t = between(BODY, f)
    lean, left, tilt, nod, gone = (x + (y - x) * t for x, y in zip(a[2:], b[2:]))
    breath = BREATH * math.sin(seconds * 2.6)
    for bone, share in BODY_SHARE.items():
        q = qmul(spin((0, 1, 0), math.radians(left * share)), spin((1, 0, 0), math.radians(lean * share + (breath if bone == "Chest" else 0))))
        pose[bone] = qmul(REST[bone], qmul(q, spin((0, 0, 1), math.radians(-tilt * share))))
    # the head keeps looking at the enemy, however far the body leans
    pose["Head"] = qmul(REST["Head"], qmul(spin((0, 1, 0), math.radians(-left * 0.8)), spin((1, 0, 0), math.radians(nod - lean * 0.55))))
    cache = {}
    for arm in ARMS:
        upper, fore, hand, blade = (arm + part for part in ("_UpperArm", "_ForeArm", "_Hand", "_Blade"))
        shoulder, above = place(pose, arm + "_Shoulder", cache)
        shoulder = add(shoulder, turn(above, OFFSET[upper]))
        one, two = size(OFFSET[fore]), size(OFFSET[hand])
        a, b, t = between(KEYS[arm], f)
        blade_q = slerp(blade_frame(a, shoulder, one + two, gone), blade_frame(b, shoulder, one + two, gone), t)
        way = slerp_way(unit(a[2]), unit(b[2]), t)
        way = turn(floating(arm, f, seconds, 0.0), way)
        blade_q = qmul(floating(arm, f, seconds, FLOAT_LATE), blade_q)
        far = (a[3] + (b[3] - a[3]) * t) * (one + two)
        elbow_way = across(tuple(x + (y - x) * t for x, y in zip(a[6], b[6])), way)
        far = min(far, (one + two) * BEFORE)
        side = (one * one + far * far - two * two) / (2 * far)
        elbow = add(shoulder, add(mul(way, side), mul(elbow_way, math.sqrt(max(one * one - side * side, 0.0)))))
        fist = add(shoulder, mul(way, far))
        turned = above
        for bone, to in ((upper, unit(sub(elbow, shoulder))), (fore, unit(sub(fist, elbow)))):
            now = qmul(turned, REST[bone])
            now = qmul(arc(turn(now, (0, 1, 0)), to), now)
            pose[bone] = qmul(qinv(turned), now)
            turned = now
        fore_way = turn(turned, (0, 1, 0))
        # the fist: knuckles to the sharp edge, blade out at the thumb, the wrist bent no further than WRIST
        along, edge = turn(blade_q, (0, 1, 0)), turn(blade_q, (0, 0, -1))
        bent = math.acos(max(-1.0, min(1.0, dot(edge, fore_way))))
        knuckles = slerp_way(edge, fore_way, max(0.0, bent - math.radians(WRIST)) / max(bent, 1e-6))
        thumb = turn(REST[blade], (0, 1, 0))
        want = across(along, knuckles)
        base = across(thumb, (0, 1, 0))
        hand_q = frame(cross(knuckles, want), knuckles, want)
        hand_q = qmul(hand_q, qinv(frame(cross((0, 1, 0), base), (0, 1, 0), base)))
        # half of the twist goes into the forearm
        rolled = qmul(qinv(turned), hand_q)
        twist = 2 * math.atan2(rolled[1], rolled[3])
        near = math.radians(before[arm + "_twist"]) if before else TWIST[arm]
        twist = (twist - near + math.pi) % math.tau - math.pi + near
        half = spin((0, 1, 0), twist * 0.5)
        pose[fore] = qmul(pose[fore], half)
        turned = qmul(turned, half)
        pose[hand] = qmul(qinv(turned), hand_q)
        pose[blade] = qmul(qinv(hand_q), blade_q)
        for bone in (upper, fore, hand, blade):
            cache.pop(bone, None)
        pose[arm + "_twist"] = math.degrees(twist)
    pose["glide"] = gone
    return pose, cache


def floating(arm, f, seconds, late):
    """The turn, in the giant's own axes, that keeps a waiting arm moving."""
    blow, cut = {"BackL": (0, CUT_X), "BackR": (32, CUT_X)}.get(arm, (84, CUT_END))
    share = 1.0
    if blow - FLOAT_OUT < f < cut:
        share = 1 - EASE["slow"](min(1.0, (f - blow + FLOAT_OUT) / (FLOAT_OUT - 4))) if f < blow else \
            STUCK * EASE["slow"](min(1.0, (f - blow) / FLOAT_BACK))
    side = 1 if arm.endswith("L") else -1
    at = seconds * 2.7 - late + (1.3 if arm.startswith("Front") else 0.0) + (0.0 if side > 0 else 0.5)
    return qmul(spin((1, 0, 0), math.radians(FLOAT * share * math.sin(at))), spin((0, 0, 1), math.radians(side * 0.7 * FLOAT * share * math.cos(at * 0.8))))


def blade_point(pose, cache, arm, y):
    at, turned = place(pose, arm + "_Blade", cache)
    return add(add(at, turn(turned, middle(y))), (0.0, 0.0, pose["glide"]))


def rounded(rows):
    """The same trail without corners. Its two ends stay where the blade is."""
    made = []
    for i, (t, _) in enumerate(rows):
        reach = min(TRAIL_ROUND, i, len(rows) - 1 - i)
        near = [(1 + math.cos(math.pi * j / (reach + 1)), rows[i + j][1]) for j in range(-reach, reach + 1)]
        whole = sum(w for w, _ in near)
        made.append([t, [[round(sum(w * row[k][x] for w, row in near) / whole, 3) for x in range(3)] for k in range(TRAIL_ACROSS + 1)]])
    return made


def main():
    count = round(clip_seconds(END) * FPS)
    poses = []
    for i in range(count + 1):
        poses.append(pose_at(plan_frame(i / FPS), i / FPS, poses[-1][0] if poses else None))
    bones = {}
    moving = list(BODY_SHARE) + ["Head"] + [arm + part for arm in ARMS for part in ("_UpperArm", "_ForeArm", "_Hand", "_Blade")]
    for bone in moving:
        keys, last = [], None
        for pose, _ in poses:
            q = pose[bone]
            if last and sum(x * y for x, y in zip(q, last)) < 0:
                q = tuple(-x for x in q)
            last = q
            keys.append([round(x, 5) for x in q])
        bones[bone] = keys
    trails = []
    for arm, begin, stop, root in TRAILS:
        rows = []
        first, final = clip_seconds(begin), clip_seconds(stop)
        steps = round((final - first) * FPS * TRAIL_STEPS)
        for i in range(steps + 1):
            t = first + (final - first) * i / steps
            pose, cache = pose_at(plan_frame(t), t)
            rows.append([round(t, 4), [[round(x, 3) for x in blade_point(pose, cache, arm, root + (TIP - root) * k / TRAIL_ACROSS)] for k in range(TRAIL_ACROSS + 1)]])
        trails.append(rounded(rows))
    blows = [round(clip_seconds(at), 4) for at in FREEZES]
    out = {"fps": FPS, "length": count / FPS, "blows": blows, "glide": [round(p["glide"], 4) for p, _ in poses], "bones": bones, "trails": trails,
           "held": {b: [round(x, 5) for x in q] for b, q in HELD.items() if any(b.startswith(a) for a in ARMS) and b not in moving},
           "knobs": {k: [[round(clip_seconds(f), 4), v] for f, v in keys] for k, keys in KNOBS.items()}}
    with open(os.path.join(HERE, "four_blades.json"), "w") as f:
        json.dump(out, f, separators=(",", ":"))
    print("clip %.3f s, blows at %s" % (count / FPS, blows))
    worst = {arm: 0.0 for arm in ARMS}
    for (p, c), (q, d) in zip(poses, poses[1:]):
        for arm in ARMS:
            worst[arm] = max(worst[arm], abs(p[arm + "_twist"] - q[arm + "_twist"]))
    print("biggest wrist twist from one frame to the next, degrees:", {k: round(v) for k, v in worst.items()})
    for f in (-34, -4, 0, 9, 26, 32, 41, 54, 74, 78, 84, 99):
        pose, cache = pose_at(f, clip_seconds(f))
        line = []
        for arm in ARMS:
            near = min((abs(p[2] - ENEMY), p, y) for y in [k * 0.1 for k in range(93)] for p in [blade_point(pose, cache, arm, y)])
            tip = blade_point(pose, cache, arm, TIP)
            line.append("%s tip(%5.1f %5.1f %5.1f) at enemy(%4.1f %4.1f)@%.1f tw%4d" % (arm, *tip, near[1][0], near[1][1], near[2], pose[arm + "_twist"]))
        print("%4d " % f + " | ".join(line))
    if "--preview" in sys.argv:
        preview(sys.argv[sys.argv.index("--preview") + 1])


def preview(folder):
    """Stick figures from the side and from the front, to check the swings without the game."""
    from PIL import Image, ImageDraw
    os.makedirs(folder, exist_ok=True)
    frames = [-34, -18, -10, -4, -2, 0, 9, 20, 26, 29, 32, 41, 48, 54, 74, 78, 81, 84, 99, 120]
    w, h, k = 460, 330, 13.0
    sheet = Image.new("RGB", (w * 5, h * 8), (18, 20, 28))
    draw = ImageDraw.Draw(sheet)
    tint = {"BackL": (90, 220, 255), "BackR": (255, 170, 90), "FrontL": (120, 255, 140), "FrontR": (255, 120, 200)}
    for n, f in enumerate(frames):
        pose, cache = pose_at(f, clip_seconds(f))
        for view in range(2):
            ox, oy = (n % 5) * w, (n // 5) * h * 2 + view * h
            def at(p):
                return (ox + (110 + p[2] * k if view == 0 else w / 2 - p[0] * k), oy + 265 - p[1] * k)
            draw.rectangle((ox, oy, ox + w - 2, oy + h - 2), outline=(60, 60, 80))
            draw.line((at((-20, FLOOR, -8)), at((20, FLOOR, 26))), fill=(90, 80, 60))
            draw.line((at((0, FLOOR, ENEMY)), at((0, FLOOR + 1.9, ENEMY))), fill=(255, 60, 60), width=5)
            draw.line((at((0, FLOOR, 4.6)), at((0, FLOOR + 1.8, 4.6))), fill=(255, 255, 255), width=4)
            gone = (0.0, 0.0, pose["glide"])
            joints = [place(pose, b, cache)[0] for b in ("Hips", "Spine", "Chest", "Neck", "Head")]
            draw.line([at(add(p, gone)) for p in joints], fill=(200, 200, 200), width=5)
            draw.ellipse((*sub(at(add(add(joints[-1], (0, 1, 0)), gone)), (14, 14)), *add(at(add(add(joints[-1], (0, 1, 0)), gone)), (14, 14))), outline=(200, 200, 200))
            for arm in ARMS:
                line = [place(pose, arm + b, cache)[0] for b in ("_Shoulder", "_UpperArm", "_ForeArm", "_Hand")]
                draw.line([at(add(p, gone)) for p in [joints[2]] + line], fill=tint[arm], width=3)
                draw.line([at(blade_point(pose, cache, arm, y * 0.5 - 1)) for y in range(21)], fill=tint[arm], width=6 if view else 4)
            draw.text((ox + 6, oy + 4), "%d %s" % (f, ("side", "front")[view]), fill=(255, 255, 255))
    sheet.save(os.path.join(folder, "four_blades_sticks.png"))


if __name__ == "__main__":
    main()

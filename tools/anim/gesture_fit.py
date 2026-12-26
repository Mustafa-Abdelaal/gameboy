"""Fits the hand gestures to one hero's own body, and warns when a hand hides the face (used by plan_move.py, gesture_chain.py).

The poses in move_limits.json are turns, so on longer or shorter arms the hand ends somewhere else. Where a hand touches
something ("fit" of a gesture) the arm is bent again so that the hand gets there: the hand keeps its direction, the elbow keeps
its side. The body: tools/anim/bodies/<id>.json, measured by measure_reach.gd (`move.sh <id> reindex`); without that file the
poses stay as they are. All lengths are hip heights, places are counted from the neck joint, for a right arm.
"""
import json
import math
import os

import find_clip as fc
import gesture_chain
import move_look
import plan_move as pm

FIT = fc.LIMITS["gestures"]["fit_rule"]
DROP = math.radians(FIT["arm_drop_deg"])
PALM = [math.sin(DROP), -math.cos(DROP), 0]    # the way the palm of an unturned right hand faces
CENTRE = ("Hips", "Spine", "Chest")


def add(*vs):
    return [sum(c) for c in zip(*vs)]


def scaled(v, by):
    return [c * by for c in v]


def dot(a, b):
    return sum(x * y for x, y in zip(a, b))


def cross(a, b):
    return [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]]


def unit(v):
    size = math.hypot(*v) or 1.0
    return [c / size for c in v]


def on(m, v):
    return [dot(row, v) for row in m]


def without(v, axis):
    """The part of v that is square to axis, one long"""
    return unit(add(v, scaled(axis, -dot(v, axis))))


def frame(a, b):
    """The turn matrix whose first two columns are a and the part of b square to it"""
    a, b = unit(a), without(b, unit(a))
    return pm.back([a, b, cross(a, b)])


class Body:
    def __init__(self, data):
        self.data = data
        self.way = {k: v[1:] for k, v in data["joints"].items()}
        self.up = {k: v[0] for k, v in data["joints"].items()}
        self.way.setdefault("UpperChest", [0, 0, 0])    # not every rig has one (Madara)
        self.order = []    # parents before children
        while len(self.order) < len(self.up):
            self.order += [k for k in self.up if k not in self.order and (self.up[k] in self.order or self.up[k] not in self.up)]

    def shoulder(self, chest, turned):
        """The shoulder joint, counted from the neck"""
        return on(chest, add(self.way["R_Shoulder"], scaled(self.way["Neck"], -1), on(turned, self.way["R_UpperArm"])))

    def reach(self, line, y):
        """How far the trunk reaches at a height: "front" or "side" """
        return min(self.data[line], key=lambda row: abs(row[0] - y))[1]

    def part(self, name):
        """A place on the hand, counted from the wrist"""
        if name == "palm":
            return add(scaled(self.way["R_Knuckle"], FIT["palm_share"]), scaled(PALM, FIT["palm_thick"]))
        return {"tips": scaled(self.way["R_Tip"], FIT["tip_share"]), "knuckles": self.way["R_Knuckle"], "wrist": [0, 0, 0]}[name]


def load(cid):
    path = os.path.join(fc.ROOT, "tools/anim/bodies", "%s.json" % cid)
    if not cid or not os.path.isfile(path):
        return None
    with open(path, encoding="utf-8") as f:
        return Body(json.load(f))


def lifted(body, g, level):
    """A gesture that can be made at any height goes to the one its row names: how far up, the same for all its poses"""
    if level not in FIT["level_y"]:
        return 0
    at, up = FIT["level_y"][level]
    up += {"neck": 0, "hips": -sum(body.way[k][1] for k in ("Neck", "UpperChest", "Chest", "Spine"))}[at]
    turned = pm.turn(0, 0, 5)
    first = pm.times(turned, pm.turn(*g["follow"][0]))
    off = up - wrist_of(body, body.shoulder(pm.turn(0, 0, 0), turned), first, [pm.turn(*v) for v in g["follow"][1:]])[1]
    return off if abs(off) > FIT["level_near"] else 0


def spot(body, at, off, keys, t, steady):
    """Where a named place of the body is at a second, `off` further. steady: the turn that arms which do not hang on the chest go by"""
    turns = {k: pm.turn(*pm.at_time(keys[k], t)) for k in CENTRE}
    hips = turns["Hips"]
    spine = pm.times(hips, turns["Spine"])
    chest = pm.times(spine, turns["Chest"])
    if at == "middle":    # in front of the breastbone, at a height below the neck
        return on(steady, [off[0], off[1], body.reach("front", off[1]) + off[2]])
    if at == "hip":    # beside the hip bone
        down = scaled(add(on(chest, add(body.way["Neck"], body.way["UpperChest"])), on(spine, body.way["Chest"]), on(hips, body.way["Spine"])), -1)
        rest = -sum(body.way[k][1] for k in ("Neck", "UpperChest", "Chest", "Spine"))
        return add(down, on(hips, [off[0] - body.reach("side", rest + off[1]), off[1], off[2]]))
    if at == "arm":    # the other upper arm, from its shoulder joint
        x, y, z = add(body.way["R_Shoulder"], scaled(body.way["Neck"], -1), body.way["R_UpperArm"])
        return on(chest, add([-x, y, z], off))
    neck = pm.times(chest, pm.turn(*pm.at_time(keys["Neck"], t)))
    head = pm.times(neck, pm.turn(*pm.at_time(keys["Head"], t)))
    if at == "crown":
        return add(on(neck, body.way["Head"]), on(steady, off))
    place = body.data[at]
    return add(on(neck, body.way["Head"]), on(head, add(place, off)))


def bent(body, shoulder, first, pose, wrist):
    """The arm (turn of the upper arm in the world, turns of [lower arm, hand]) bent again so that the wrist gets to its place."""
    upper, fore = body.way["R_LowerArm"], body.way["R_Hand"]
    lower = pm.times(first, pose[0])
    hand = pm.times(lower, pose[1])
    up, low = on(first, upper), on(lower, fore)
    old = add(up, low)
    a, b = math.hypot(*upper), math.hypot(*fore)
    way = add(wrist, scaled(shoulder, -1))
    most, least = (a + b) * FIT["straight"], math.sqrt(a * a + b * b + 2 * a * b * math.cos(math.radians(FIT["elbow_most"])))
    far = min(max(math.hypot(*way), least), most)
    way = unit(way)
    out = without(add(up, scaled(unit(old), -dot(up, unit(old)))), way)    # the side the elbow is on
    x = (a * a + far * far - b * b) / (2 * far)
    new_up = add(scaled(way, x), scaled(out, math.sqrt(max(a * a - x * x, 0))))
    new_low = add(scaled(way, far), scaled(new_up, -1))
    one = pm.times(frame(new_up, new_low), pm.back(frame(up, low)), first)
    two = pm.times(frame(new_low, new_up), pm.back(frame(low, up)), lower)
    return one, pm.times(pm.back(one), two), pm.times(pm.back(two), hand)


def wrist_of(body, shoulder, first, pose):
    return add(shoulder, on(first, body.way["R_LowerArm"]), on(pm.times(first, pose[0]), body.way["R_Hand"]))


def fitted(body, fit, keys, t, first, pose, steady):
    """first: the turn of the upper arm in the world, pose: the turns of [lower arm, hand]. fit: [part of the hand, place, [x, y, z]] -> (first, lower arm, hand) as turns,
    or None when the hand is there already."""
    if fit[1] in ("chin", "brow") and fit[1] not in body.data:    # a head without a face
        return None
    chest = pm.chest_at(keys, t)
    shoulder = body.shoulder(chest, pm.turn(*pm.at_time(keys["R_Shoulder"], t)))
    hand = pm.times(first, *pose)
    now = wrist_of(body, shoulder, first, pose)
    want = add(now, on(steady, fit[2])) if fit[1] == "itself" else add(spot(body, fit[1], fit[2], keys, t, steady), scaled(on(hand, body.part(fit[0])), -1))
    if math.dist(now, want) <= FIT["near"]:
        return None
    return bent(body, shoulder, first, pose, want)


def pose(body, fit, keys, t, triples):
    """The same for an arm that hangs on the shoulder as it is: [upper arm, lower arm, hand] in degrees -> the fitted one"""
    here = pm.chest_at(keys, t, True)
    to = fitted(body, fit, keys, t, pm.times(here, pm.turn(*triples[0])), [pm.turn(*v) for v in triples[1:]], pm.chest_at(keys, t))
    return [gesture_chain.closest(m, v) for m, v in zip((pm.times(pm.back(here), to[0]), to[1], to[2]), triples)] if to else triples


# --- does a hand hide the face? ---

SIDES = {"Right": "R_", "Left": "L_"}


def pose_of_stance(name):
    with open(os.path.join(fc.ROOT, "tools/anim/stances", name + ".json"), encoding="utf-8") as f:
        return json.load(f)["pose"]


def motion(body, recipe):
    """The upper body of a recipe, 60 pictures a second, as move_look.py wants it (the hips are 1 high)."""
    keys, n = recipe["keys"], round(recipe["length"] * pm.F) + 1
    stance = pose_of_stance(recipe["base"])
    names = ["Hips", "Neck", "Head"] + [s + b for s in SIDES for b in pm.ARM]
    out = {"fps": 60, "hip": 1.0, "bones": {k: {"pos": []} for k in names}, "tips": {s: [] for s in SIDES}}

    def value(name, t):
        return pm.at_time(keys[name], t) if name in keys else stance.get(name, [0, 0, 0])
    for i in range(n):
        t = i / pm.F
        turns, at = {"Hips": pm.turn(*value("Hips", t))}, {"Hips": add([0, 1, 0], scaled(value("Hips_pos", t), 1 / pm.BODY["recipe_hip_m"]))}
        for k in body.order:
            at[k] = add(at[body.up[k]], on(turns[body.up[k]], body.way[k]))
            turns[k] = pm.times(turns[body.up[k]], pm.turn(*value(k, t)))
        for side, s in SIDES.items():
            shape = next((k[1] for k in reversed(keys.get(s + "hand_shape", [[0, "relaxed"]])) if k[0] <= t + 0.001), "relaxed")
            size = FIT["tip_share"] * (1 if shape in FIT["long_shapes"] else FIT["curled"])
            out["tips"][side].append(add(at[s + "Hand"], on(turns[s + "Hand"], scaled(body.way[s + "Tip"], size))))
            for b in pm.ARM:
                out["bones"][side + b]["pos"].append(at[s + b])
        for k in ("Hips", "Neck", "Head"):
            out["bones"][k]["pos"].append(at[k])
    return out


def hidden(body, recipe):
    """-> (seconds in a row, second in the middle, "Right" or "Left", view) of the longest time a hand or arm hides the face"""
    t, i, side, view = move_look.face_covered(motion(body, recipe))
    return t, i / pm.F, side, view

"""Writes StarPlatinum_TheWorld.json: the stand's own clip in Jotaro's ultimate. One table of card frames (60 a second, 0 = the last blow).
Run: python3 -I pipeline/star_platinum/recipes/make_the_world.py   then tools/anim/move.sh star_platinum try StarPlatinum_TheWorld --moment ultimate"""
import json
import math
import pathlib

START = -192            # the clip's own zero: he is out of the air and has his arms folded
LENGTH = 4.4


def t(card):
    return round((card - START) / 60, 3)


keys = {}


def key(channel, card, *values):
    keys.setdefault(channel, []).append([t(card), *values])




def out_at(turn, height, reach):
    """A fist straight ahead of him, although the chest it is measured from is turned by `turn` degrees."""
    a = math.radians(turn)
    return round(-reach * math.sin(a), 3), height, round(reach * math.cos(a), 3)


FIRST_OUT, LAST_OUT = out_at(46, 0.04, 0.69), out_at(54, 0.04, 0.71)
GUARD_R, GUARD_L = (-0.17, -0.08, 0.16), (0.17, -0.06, 0.2)
BACK_R = (-0.34, -0.12, -0.1)                                    # the fist that waits


def body(card, turn, lean, sink, forward, ease):
    """turn: chest to his own left (+) or right (-), in degrees, shared by hips, spine and chest."""
    key("Hips_pos", card, 0, -sink, forward, ease)
    key("Hips", card, lean * 0.3, turn * 0.45, 0, ease)
    key("Spine", card, lean * 0.4, turn * 0.25, 0, ease)
    key("Chest", card, lean * 0.3, turn * 0.3, 0, ease)
    key("Head", card, -lean * 0.6, -turn * 0.8, 0, ease)


# 3: the arms open out of the fold, the right hand goes up, and stands
body(-192, 0, 0, 0, 0, "linear")
key("R_HandPos", -192, "chest", 0.1, -0.1, 0.2)
key("L_HandPos", -192, "chest", -0.1, -0.05, 0.22)
body(-186, 0, 0, 0, 0, "linear")
key("R_HandPos", -184, "chest", 0.06, -0.12, 0.22, "inout")
key("R_HandPos", -151, "head", -0.22, 0.2, 0.3, "inout")
key("L_HandPos", -184, "chest", -0.06, -0.08, 0.24, "inout")
key("L_HandPos", -160, "hip_l", 0.1, -0.1, 0.02, "inout")
body(-151, 14, -4, 0, 0, "inout")
# the picture cuts at -130; the body runs two frames behind the camera, so the new pose is there at -132
key("R_HandPos", -133, "head", -0.22, 0.2, 0.3, "linear")
key("L_HandPos", -133, "hip_l", 0.1, -0.1, 0.02, "linear")
body(-133, 14, -4, 0, 0, "linear")
# 4: one step, the fist goes back, waits (-100 to -80), hits at -76
key("R_HandPos", -132, "chest", *GUARD_R, "linear")
key("L_HandPos", -132, "chest", *GUARD_L, "linear")
body(-132, 0, 6, 0.04, -0.05, "linear")
key("R_HandPos", -102, "chest", *BACK_R, "inout")
key("L_HandPos", -102, "chest", 0.06, 0.02, 0.4, "inout")
body(-102, -48, 2, 0.12, -0.1, "inout")
key("R_HandPos", -81, "chest", BACK_R[0], BACK_R[1], BACK_R[2] - 0.03, "linear")
key("L_HandPos", -81, "chest", 0.06, 0.02, 0.4, "linear")
body(-81, -52, 2, 0.13, -0.11, "linear")
key("R_HandPos", -76, "chest", *FIRST_OUT, "in")
key("L_HandPos", -76, "chest", *GUARD_L, "in")
body(-76, 46, 12, 0.15, 0.14, "in")
key("R_HandPos", -68, "chest", *FIRST_OUT, "linear")
key("L_HandPos", -68, "chest", *GUARD_L, "linear")
body(-68, 46, 12, 0.15, 0.14, "linear")
# 5: seven punches, left first, dead stop at -30
key("R_HandPos", -62, "chest", *GUARD_R, "inout")
key("L_HandPos", -61, "chest", 0.2, -0.06, 0.05, "inout")
body(-61, 26, 8, 0.14, 0.06, "inout")
heights = (0.12, -0.04, 0.05, 0.14, -0.06, 0.08, 0.03)
for n, height in enumerate(heights):
    card = -56 + 4 * n
    out, back = ("L", "R") if n % 2 == 0 else ("R", "L")
    sign = 1 if out == "L" else -1
    key(out + "_HandPos", card, "chest", *out_at(-30 * sign, height, 0.62), "in")
    key(back + "_HandPos", card, "chest", -0.2 * sign, -0.06, 0.08, "in")
    body(card, -30 * sign, 12, 0.15, 0.12, "inout")
key("L_HandPos", -20, "chest", *out_at(-30, heights[-1], 0.62), "linear")
key("R_HandPos", -20, "chest", -0.2, -0.06, 0.08, "linear")
body(-20, -30, 12, 0.15, 0.12, "linear")
# 6: the right fist goes back slowly and waits; the blow; the arm stays out
key("L_HandPos", -6, "chest", 0.05, 0.03, 0.42, "inout")
key("R_HandPos", -6, "chest", *BACK_R, "inout")
body(-6, -58, 2, 0.17, -0.14, "inout")
key("L_HandPos", -4, "chest", 0.05, 0.03, 0.42, "linear")
key("R_HandPos", -4, "chest", BACK_R[0], BACK_R[1], BACK_R[2] - 0.02, "linear")
body(-4, -60, 2, 0.17, -0.15, "linear")
key("R_HandPos", 0, "chest", *LAST_OUT, "in")
key("L_HandPos", 0, "chest", *GUARD_L, "in")
body(0, 54, 16, 0.18, 0.2, "in")
key("R_HandPos", 40, "chest", *LAST_OUT, "linear")
key("L_HandPos", 40, "chest", *GUARD_L, "linear")
body(40, 54, 15, 0.17, 0.19, "linear")
# 7: he draws back and stands while he fades
key("R_HandPos", 62, "chest", 0.06, -0.12, 0.22, "inout")
key("L_HandPos", 62, "chest", -0.06, -0.08, 0.24, "inout")
body(62, 0, 0, 0, 0, "inout")

for side, x, z in (("L", 0.05, 0.3), ("R", -0.05, -0.28)):
    foot = side + "_FootPos"
    for card, k, ease in ((-192, 0, "linear"), (-133, 0, "linear"), (-132, 0.3, "linear"), (-104, 1, "inout"), (42, 1, "linear"), (62, 0, "inout")):
        key(foot, card, round(x * k, 3), 0, round(z * k, 3), ease)
for side in ("L", "R"):
    shapes = [[0, "fist"]]
    if side == "R":
        shapes += [[t(-175), "open"], [t(-134), "open"], [t(-132), "fist"]]
    keys[side + "_hand_shape"] = shapes + [[t(50), "fist"]]
for side in ("L", "R"):
    keys[side + "_HandPos"].append([LENGTH, "free", "inout"])       # the builder adds the way back of every other part

recipe = {
    "name": "StarPlatinum_TheWorld",
    "about": "Star Platinum in THE WORLD: one hand up until time stops, then one waiting punch, seven quick ones, a dead stop, and the last blow with the arm left out. Written by make_the_world.py; change that, not this.",
    "length": LENGTH, "loop": False, "hold_end": False, "interp": "eased", "side": "right", "base": "stance_relaxed", "keys": keys}
out = pathlib.Path(__file__).with_name("StarPlatinum_TheWorld.json")
out.write_text(json.dumps(recipe, indent=1).replace("\n    ", " ").replace("\n   ]", "]").replace("\n   ", "\n   ") + "\n")
print(out, len(keys), "channels")

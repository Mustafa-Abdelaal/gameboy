#!/usr/bin/env python3
"""Check an animation recipe (JSON) for faults a script can see, before building it.

Usage:  python3 tools/anim/lint_recipe.py <recipe.json> --moment <moment> [--part]
--part: the recipe is a part of a joined move and not its last one, so it need not end standing.

A recipe is the small file that lists key poses (one pose at one time) for each body part;
see docs/pipeline/authoring-animations.md. Prints PASS / WARN / FAIL lines with a fix (NOTE lines need no fix).
Exit code: 0 = no FAIL, 1 = at least one FAIL, 2 = wrong command.

The thresholds come from docs/research/animation/first-pass/our-clips-measured.md (185 Star Rail
clips, 60 frames per second) unless marked "guess". A frame is 1/60 of a second.
It reads key angles, not the built model, so it cannot see bodies passing through each other.
"""
import argparse
import json
import math
import os
import sys

FPS = 60.0

# Attack swing: the "burst" is the frames where the fastest limb stays above a quarter of its top speed.
BURST_SHARE = 0.25
BURST_WARN_FRAMES = 12          # measured medians: basic 8, light 4, heavy 3
BURST_FAIL_FRAMES = 16          # longest basic swing measured
BURST_MIN_FRAMES = 2            # shorter than this with a big turn reads as a skip
BIG_TURN_DEG = 60.0             # "big turn" for the line above (guess)
STRIKE_FAIL_DEG = 10.0          # lowest upper-arm top turn per frame measured in basic attacks
STRIKE_WARN_DEG = 20.0          # median is 32 to 39
STRIKE_FAIL_FOOT_M = 0.03       # kick: foot metres per frame (guess)
STRIKE_WARN_FOOT_M = 0.05       # (guess)

# One-frame turns, any body part (the hands may turn further).
POP_WARN_DEG = 80.0             # most an upper arm turned in one frame in a basic attack
POP_FAIL_DEG = 108.0            # most a forearm turned in one frame in a light attack
HAND_POP_FAIL_DEG = 175.0       # most a hand turned in one frame
POP_FAIL_FOOT_M = 0.5           # median hand travel of an attack in one frame, used for feet (guess)

# Wind-up (the pull-back before the swing).
WINDUP_MIN_DEG = 15.0           # guess
WINDUP_MIN_FOOT_M = 0.05        # guess
WINDUP_MIN_FRAMES = 8           # earliest basic-attack swing measured

# Holds (nearly still).
STILL_DEG = 1.0                 # about "slower than 0.25 m/s" at the hand
STILL_FOOT_M = 0.004
HOLD_FAIL_FRAMES = 2            # measured hold after a basic swing: 1 to 41, median 19
HOLD_WARN_FRAMES = 6
VICTORY_END_HOLD_FRAMES = 30    # measured victory clips are still; guess for the length

# Hit reactions.
HIT_START_WARN_FRAMES = 4       # measured: frame 0 (stun start: 4 at the latest)
HIT_START_FAIL_FRAMES = 10      # guess
HIT_SETTLE_MIN_FRAMES = 10      # shortest median settle measured

# Calm moments: the most any arm may turn in one frame.
STILL_MOMENT_WARN_DEG = 1.5     # measured idle and stun loop: 0 to 1
STILL_MOMENT_FAIL_DEG = 4.0     # guess
SLOW_MOMENT_WARN_DEG = 12.0     # measured get-ups: 2 to 8 upper arm / forearm

LOOP_ROT_TOL_DEG = 1.0          # same as tools/anim/qa_library.gd
LOOP_POS_TOL_M = 0.01
RETURN_ROT_TOL_DEG = 5.0        # a small left-over pose blends away (guess)
RETURN_POS_TOL_M = 0.1          # measured: attacks end with the hips within 0.1 m of the start
EVEN_GAP_TOL = 0.1              # key gaps within 10 percent of each other = "all even" (guess)
SAME_INSTANT_CHANNELS = 4       # this many parts keyed at identical times = warned (guess)
TURN_180 = 180.0
SWING_ADVICE = ("strike too slow", "no wind-up", "no held pose after", "wind-up pose is never held", "to see the wind-up", "the return is faster than")

# Joint limits, degrees (docs/research/animation/first-pass/posing-and-moves.md).
# The back (Spine + Chest + UpperChest) and the neck (Neck + Head) are added up.
BACK_LIMITS = {"lean forward": 60, "lean back": 25, "side bend": 25, "twist": 35}
NECK_LIMITS = {"lean forward": 40, "lean back": 35, "side bend": 30, "twist": 75}
LIMIT_SLACK = 5.0               # over by less than this = WARN, more = FAIL (guess)
ELBOW_MAX_BEND = 145.0
ELBOW_WRONG_WARN = 12.0         # positive x bends the elbow backwards (shipped recipes use up to 12)
ELBOW_WRONG_FAIL = 20.0
WRIST_BEND_MAX = 60.0
WRIST_FAIL = 80.0
SHOULDER_MAX = 40.0             # guess
ARM_BEHIND_WARN = 55.0          # degrees the upper arm points behind the body (natural: 50 to 60)
ARM_BEHIND_FAIL = 70.0
ARM_REST_DROP = 37.4            # arms rest this far below level (pose_lib.gd)
FOOT_REACH_M = 1.0              # guess
FOOT_UNDER_FLOOR_M = -0.02
HIPS_LOW_WARN_M = -0.6          # guess
HIPS_FAR_WARN_M = 1.0           # guess

ATTACKS = ("basic", "light", "heavy", "ultimate")
HITS = ("light_hit", "heavy_hit", "stagger_start")
STILL_MOMENTS = ("idle", "stagger_loop", "ready_loop")
SLOW_MOMENTS = ("stagger_recover", "revive", "entrance", "ready")
MOMENTS = ATTACKS + HITS + STILL_MOMENTS + SLOW_MOMENTS + ("defeat", "victory")
ALIASES = {"hit_light": "light_hit", "hit_heavy": "heavy_hit"}

EASES = ("linear", "in", "out", "inout", "snap", "over", "hold")
INTERPS = ("cubic", "linear", "smooth", "eased")
CENTER = ("Hips", "Spine", "Chest", "UpperChest", "Neck", "Head")
SIDE = ("Shoulder", "UpperArm", "LowerArm", "Hand", "Foot", "Toes", "curl", "FootPos")
CHANNELS = ("Hips_pos",) + CENTER + tuple(s + b for s in ("L_", "R_") for b in SIDE)
FINGERS = ("Thumb", "Index", "Middle", "Ring", "Little")
FINGER_CURLS = tuple("%s_%s_curl" % (s, f) for s in "LR" for f in FINGERS)    # a finger without keys follows its hand's curl
SHAPE_KEYS = ("R_hand_shape", "L_hand_shape")    # [time, "flick", ease?]: a named hand, short for all five fingers
with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "move_limits.json"), encoding="utf-8") as _f:
    HANDS = {k: v for k, v in json.load(_f)["hands"].items() if isinstance(v, dict)}
HAND_POS = ("R_HandPos", "L_HandPos")       # [time, anchor?, x, y, z, ease?]
BLADE = ("R_Blade", "L_Blade")              # [time, x, y, z, ease?]
HAND_CHANNELS = HAND_POS + BLADE
ANCHORS = ("chest", "head", "hip_l", "hip_r", "front", "over_r_shoulder", "over_l_shoulder", "low_front")
HAND_FAR_M = 0.9                # offset from the anchor longer than an arm (guess)
HAND_POP_M = 0.25               # hand metres per frame between two keys at one anchor (guess)
BLADE_FLIP_DEG = 150.0          # past this the blade may turn either way round
STANCES = os.path.join(os.path.dirname(os.path.abspath(__file__)), "stances")


class Report:
    def __init__(self):
        self.lines = []
        self.fails = 0
        self.warns = 0

    def add(self, level, what, fix=""):
        self.fails += level == "FAIL"
        self.warns += level == "WARN"
        self.lines.append("%s  %s%s" % (level, what, ("  Fix: " + fix) if fix else ""))


def is_pos(ch):
    return ch.endswith("_pos") or ch.endswith("Pos")


def frames(seconds):
    return int(round(seconds * FPS))


# ---------------------------------------------------------------- the same maths as pose_lib.gd

def quat(v):
    """[x, y, z] degrees -> quaternion (w, x, y, z), applied Z first, then Y, then X."""
    out = (1.0, 0.0, 0.0, 0.0)
    for axis in range(3):
        half = math.radians(v[axis]) / 2.0
        q = [math.cos(half), 0.0, 0.0, 0.0]
        q[axis + 1] = math.sin(half)
        a, b = out, q
        out = (a[0] * b[0] - a[1] * b[1] - a[2] * b[2] - a[3] * b[3],
               a[0] * b[1] + a[1] * b[0] + a[2] * b[3] - a[3] * b[2],
               a[0] * b[2] - a[1] * b[3] + a[2] * b[0] + a[3] * b[1],
               a[0] * b[3] + a[1] * b[2] - a[2] * b[1] + a[3] * b[0])
    return out


def turn(a, b):
    """Degrees between two [x, y, z] poses."""
    dot = abs(sum(p * q for p, q in zip(quat(a), quat(b))))
    return math.degrees(2.0 * math.acos(min(dot, 1.0)))


def change(ch, a, b):
    """How different two values of one channel are: metres, curl or degrees."""
    if is_pos(ch):
        return math.dist(a, b)
    if ch.endswith("curl"):
        return abs(a[0] - b[0])
    return turn(a, b)


def ease_amount(name, u):
    if name == "linear":
        return u
    if name == "in":
        return u ** 3
    if name == "out":
        return 1 - (1 - u) ** 3
    if name == "snap":
        return 1 - (1 - u) ** 6
    if name == "over":
        v = u - 1
        return 1 + 2.70158 * v ** 3 + 1.70158 * v ** 2
    if name == "hold":
        return 0.0 if u < 1 else 1.0
    return u * u * (3 - 2 * u)


def asks_motion(r):
    """True when the recipe asks for the code-made in-betweens (tools/anim/motion.gd): "motion": true or a {...}."""
    return r.get("motion") is True or isinstance(r.get("motion"), dict)


def words_of(r):
    """The words a key of this recipe may carry: the ease names, and motion.json's feel words when it asks for motion."""
    if not asks_motion(r):
        return EASES
    return EASES + tuple(w for w in motion_data()["feels"] if w not in EASES)


def motion_data():
    with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "motion.json"), encoding="utf-8") as f:
        return json.load(f)


def timing_part(r):
    """(the part that keeps the typed times, the parts it may name) for a recipe that asks for motion."""
    data = motion_data()
    own = r["motion"] if isinstance(r["motion"], dict) else {}
    return own.get("on_time", data["on_time"]), list(dict(data["order_frames"], **own.get("order_frames", {})))


def evaluate(keys, t, interp):
    """keys: [[time, [x, y, z], ease or None], ...] covering 0..length."""
    if len(keys) == 1 or t <= keys[0][0]:
        return keys[0][1]
    if t >= keys[-1][0]:
        return keys[-1][1]
    i = 0
    while i < len(keys) - 2 and t >= keys[i + 1][0]:
        i += 1
    t0, p0 = keys[i][0], keys[i][1]
    t1, p1 = keys[i + 1][0], keys[i + 1][1]
    u = (t - t0) / (t1 - t0)
    if interp in ("eased", "linear", "smooth"):
        name = {"linear": "linear", "smooth": "inout"}.get(interp, keys[i + 1][2] or "inout")
        a = ease_amount(name, u)
        return [p + (q - p) * a for p, q in zip(p0, p1)]
    span = t1 - t0
    m0 = [(q - p) / (t1 - keys[i - 1][0]) for q, p in zip(p1, keys[i - 1][1])] if i > 0 else [0] * 3
    m1 = [(q - p) / (keys[i + 2][0] - t0) for q, p in zip(keys[i + 2][1], p0)] if i + 2 < len(keys) else [0] * 3
    u2, u3 = u * u, u * u * u
    return [(2 * u3 - 3 * u2 + 1) * p0[c] + (u3 - 2 * u2 + u) * span * m0[c]
            + (-2 * u3 + 3 * u2) * p1[c] + (u3 - u2) * span * m1[c] for c in range(3)]


# ---------------------------------------------------------------- reading the file

def load_stance(name):
    pose = {ch: [0.0, 0.0, 0.0] for ch in CHANNELS}
    if name in ("", "none"):
        return pose
    with open(os.path.join(STANCES, name + ".json")) as f:
        for ch, v in json.load(f)["pose"].items():
            pose[ch] = list(v) if isinstance(v, list) else [v, 0.0, 0.0]
    return pose


def is_number(x):
    return isinstance(x, (int, float)) and not isinstance(x, bool) and math.isfinite(x)


def expand_hands(r, rep):
    """The recipe with each named hand written out as five finger channels, as pose_lib.gd does."""
    keys = r.get("keys") if isinstance(r, dict) else None
    if not isinstance(keys, dict) or not set(SHAPE_KEYS) & set(keys):
        return r
    keys = dict(keys)
    for name in SHAPE_KEYS:
        lst = keys.pop(name, [])
        if not isinstance(lst, list) or any(not isinstance(k, list) or len(k) < 2 or k[1] not in HANDS for k in lst):
            rep.add("FAIL", "%s: a key is [time, \"hand\", ease?]." % name, "use one of these hands: %s." % ", ".join(HANDS))
            continue
        for f in FINGERS if lst else ():
            keys.setdefault("%s_%s_curl" % (name[0], f), [[k[0], HANDS[k[1]][f]] + k[2:] for k in lst])
    return dict(r, keys=keys)


def check_format(r, rep):
    """Returns True when the recipe is well-formed enough to check further."""
    before = rep.fails
    if not isinstance(r, dict):
        rep.add("FAIL", "the file is not a JSON object { ... }.", "copy a template again.")
        return False
    length = r.get("length")
    if not is_number(length) or length <= 0:
        rep.add("FAIL", "'length' (seconds, above 0) is missing.", "add \"length\": 1.0")
        return False
    if not r.get("name"):
        rep.add("FAIL", "'name' is missing.", "add \"name\" with the same text as the file name.")
    if r.get("interp", "cubic") not in INTERPS:
        rep.add("FAIL", "unknown 'interp' %r." % r.get("interp"), "use one of %s." % ", ".join(INTERPS))
    keys = r.get("keys")
    if not isinstance(keys, dict) or not keys:
        rep.add("FAIL", "'keys' is missing or empty.", "copy a template again.")
        return False
    before_hands = rep.fails
    check_hands(r, rep)
    if rep.fails != before_hands:
        return False
    for ch, lst in keys.items():
        if ch in HAND_CHANNELS:
            continue
        if ch not in CHANNELS + FINGER_CURLS:
            rep.add("FAIL", "unknown body part %r." % ch, "legs use L_FootPos / R_FootPos, one finger R_Index_curl, a named hand R_hand_shape; see posing.md.")
            continue
        want = 2 if ch.endswith("curl") else 4
        if not isinstance(lst, list) or not lst:
            rep.add("FAIL", "%s has no list of keys." % ch, "write [[time, ...]].")
            continue
        last = -1.0
        for k in lst:
            if not isinstance(k, list) or len(k) not in (want, want + 1) or not all(is_number(x) for x in k[:want]):
                rep.add("FAIL", "%s: a key needs %d numbers plus an optional ease word, got %r." % (ch, want, k),
                        "curl keys are [time, value]; all others [time, x, y, z].")
                break
            if len(k) > want and k[want] not in words_of(r):
                rep.add("FAIL", "%s: unknown ease %r." % (ch, k[want]), "use one of %s." % ", ".join(words_of(r)))
                break
            if k[0] < 0 or k[0] > length + 0.0001 or k[0] <= last:
                rep.add("FAIL", "%s: key time %s is out of order or outside 0..%s." % (ch, k[0], length),
                        "times must rise and stay within the length.")
                break
            last = k[0]
    return rep.fails == before


def parse_hand_key(ch, k):
    """-> (time, anchor or "free", [x, y, z] or None, ease or None), or None when malformed."""
    if not isinstance(k, list) or len(k) < 2 or not is_number(k[0]):
        return None
    ease = k[-1] if len(k) > 2 and isinstance(k[-1], str) and k[-1] != "free" else None
    body = k[1:-1] if ease else k[1:]
    if ease and ease not in EASES:
        return None
    if body == ["free"]:
        return k[0], "free", None, ease
    anchor = ""
    if ch in HAND_POS and len(body) == 4 and isinstance(body[0], str):
        anchor, body = body[0], body[1:]
        if anchor not in ANCHORS:
            return None
    if len(body) != 3 or not all(is_number(x) for x in body) or (ch in BLADE and not any(body)):
        return None
    return k[0], anchor, list(body), ease


def check_hands(r, rep):
    """The hand-position and blade channels (see "Placing the hands" in the authoring doc)."""
    length = r["length"]
    for block in ("anchors", "elbows"):
        for ch, v in r.get(block, {}).items():
            if ch not in HAND_POS:
                rep.add("FAIL", "'%s' names %r." % (block, ch), "only R_HandPos and L_HandPos go there.")
            elif block == "anchors" and v not in ANCHORS:
                rep.add("FAIL", "unknown anchor %r." % v, "use one of %s." % ", ".join(ANCHORS))
    for ch, lst in r["keys"].items():
        if ch not in HAND_CHANNELS:
            continue
        if not isinstance(lst, list) or not lst:
            rep.add("FAIL", "%s has no list of keys." % ch, "write [[time, ...]].")
            continue
        last = None
        for k in lst:
            if isinstance(k, list) and len(k) > 2 and k[-1] != "free" and k[-1] in words_of(r) and k[-1] not in EASES:
                rep.add("FAIL", "%s: %r does nothing on a hand placed by position or on a blade." % (ch, k[-1]),
                        "use one of %s there; %r works on turns, feet and hips." % (", ".join(EASES), k[-1]))
                continue
            p = parse_hand_key(ch, k)
            if p is None:
                rep.add("FAIL", "%s: bad key %r." % (ch, k),
                        ("write [time, anchor, x, y, z, ease?]; anchors: %s." % ", ".join(ANCHORS)) if ch in HAND_POS
                        else "write [time, x, y, z, ease?], not all zero.")
                if ch in HAND_POS:
                    rep.lines[-1] += (' Or [time, "free"]: stop placing this hand, so the arm goes back to what its '
                                      'UpperArm / LowerArm lines say (normally hanging at the side).')
                break
            t, anchor, v, ease = p
            anchor = anchor or r.get("anchors", {}).get(ch, "chest")
            if t < 0 or t > length + 0.0001 or (last and t <= last[0]):
                rep.add("FAIL", "%s: key time %s is out of order or outside 0..%s." % (ch, t, length),
                        "times must rise and stay within the length.")
                break
            if v and ch in HAND_POS:
                if math.hypot(*v) > HAND_FAR_M:
                    rep.add("WARN", "%s at %.2fs is %.2f m from its anchor." % (ch, t, math.hypot(*v)),
                            "an arm is about 0.55 m; use a nearer anchor.")
                if last and last[2] and last[1] == anchor and ease != "hold":
                    speed = math.dist(v, last[2]) / max((t - last[0]) * FPS, 1.0)
                    if speed > HAND_POP_M:
                        rep.add("WARN", "%s jumps %.2f m a frame near %.2fs." % (ch, speed, t), "give the move more time.")
            if v and ch in BLADE and last and last[2]:
                dot = sum(a * b for a, b in zip(v, last[2])) / (math.hypot(*v) * math.hypot(*last[2]))
                angle = math.degrees(math.acos(max(-1.0, min(1.0, dot))))
                if angle > BLADE_FLIP_DEG:
                    rep.add("WARN", "%s turns %.0f degrees before %.2fs and may go round either way." % (ch, angle, t),
                            "add a key in the middle.")
            last = (t, anchor, v)


def channels_of(r, base):
    """Every channel as the builder sees it: keys plus the hidden start and end keys."""
    length, hold = float(r["length"]), bool(r.get("hold_end", False))
    out = {}
    for ch, base_v in base.items():
        lst = []
        for k in r["keys"].get(ch, []):
            want = 2 if ch.endswith("curl") else 4
            v = [float(k[1]), 0.0, 0.0] if want == 2 else [float(x) for x in k[1:4]]
            lst.append([float(k[0]), v, k[want] if len(k) > want else None])
        if not lst:
            lst = [[0.0, base_v, None]]
        if lst[0][0] > 0:
            lst.insert(0, [0.0, base_v, None])
        if lst[-1][0] < length - 0.00001:
            lst.append([length, lst[-1][1] if hold else base_v, None])
        out[ch] = lst
    return out


# ---------------------------------------------------------------- the checks

def check_timing_shape(r, moment, rep):
    length = float(r["length"])
    keys = r["keys"]
    eased = asks_motion(r) or any(isinstance(k[-1], str) and k[-1] in EASES for lst in keys.values() for k in lst)
    if moment not in STILL_MOMENTS:
        times = sorted({0.0, length} | {round(float(k[0]), 4) for lst in keys.values() for k in lst})
        gaps = [b - a for a, b in zip(times, times[1:])]
        even = len(gaps) >= 3 and max(gaps) - min(gaps) <= EVEN_GAP_TOL * max(gaps)
        if not eased and r.get("interp") == "linear":
            rep.add("FAIL", "linear movement with no ease words: everything moves like a machine.",
                    "remove \"interp\": \"linear\" and add ease words (in = strike, out = settle).")
        elif not eased and even:
            rep.add("WARN", "keys are evenly spaced and have no ease words, so the rhythm is flat.",
                    "make the strike gap short and the gaps around it long; add ease words.")
        elif not eased and moment in ATTACKS + HITS:
            rep.add("WARN", "no ease words, so holds drift and the strike has no snap.",
                    "add \"out\" into the wind-up, \"in\" or \"snap\" on the strike, \"out\" on the settle.")
        sets = [tuple(round(float(k[0]), 4) for k in lst if 0 < float(k[0]) < length)
                for ch, lst in keys.items() if not ch.endswith("curl") and ch not in HAND_CHANNELS]
        sets = [s for s in sets if s]
        if len(sets) >= SAME_INSTANT_CHANNELS and len(sets[0]) > 1 and len(set(sets)) == 1:
            # Only a note: the measured clips show no steady order between hips and hand.
            rep.add("NOTE", "every body part is keyed at the same instants; fine unless the strip looks like a doll.")


def check_loop_and_end(r, moment, base, chans, rep, part=False):
    loop, hold = bool(r.get("loop", False)), bool(r.get("hold_end", False))
    if part:    # the next part takes over from wherever this one ends
        return
    if moment in STILL_MOMENTS and not loop:
        rep.add("FAIL", "a %s clip has to repeat." % moment, "set \"loop\": true.")
    if moment in ATTACKS + HITS and hold:
        rep.add("FAIL", "hold_end is true, so the character never comes back after this %s." % moment,
                "set \"hold_end\": false.")
    if moment == "defeat" and not hold:
        rep.add("WARN", "the character stands back up after being defeated.", "set \"hold_end\": true.")
    bad = []
    for ch, lst in chans.items():
        a, b = lst[0][1], lst[-1][1]
        d = change(ch, a, b)
        tol = LOOP_POS_TOL_M if is_pos(ch) else LOOP_ROT_TOL_DEG
        if ch.endswith("curl"):
            tol = 0.02
        if loop and d > tol:
            bad.append(ch)
        elif not loop and not hold and change(ch, base[ch], b) > (RETURN_POS_TOL_M if is_pos(ch) else
                                                                  0.2 if ch.endswith("curl") else RETURN_ROT_TOL_DEG):
            bad.append(ch)
    if bad and loop:
        rep.add("FAIL", "the loop jumps at the seam: %s end differently from how they start." % ", ".join(bad),
                "make the key at the last second equal to the key at 0.")
    elif bad:
        rep.add("FAIL", "%s do not return to the standing pose: their last key differs from the 'base' stance "
                "(it is not compared with your first key)." % ", ".join(bad),
                "delete those parts' key at the last second (the builder adds the return). If this is meant to "
                "stay there (defeat), set \"hold_end\": true; if another part follows, join them in a .move.json.")


def check_angles(r, chans, rep):
    worst = {}

    def note(level, what, value, fix):
        if what not in worst or value > worst[what][1]:
            worst[what] = (level, value, fix)

    for ch, lst in chans.items():
        if ch.endswith("curl"):
            for _, v, _e in lst:
                if not 0 <= v[0] <= 1:
                    note("FAIL", "%s finger curl outside 0..1" % ch, abs(v[0]), "0 is open, 1 is a fist.")
            continue
        for a, b in zip(lst, lst[1:]):
            if not is_pos(ch):
                d = max(abs(p - q) for p, q in zip(a[1], b[1]))
                if d >= TURN_180:
                    note("FAIL", "%s turns %d degrees or more between two keys (may spin the wrong way)" % (ch, TURN_180),
                         d, "add a key halfway between them.")
    for t_ch, lst in chans.items():
        for t, v, _e in lst:
            x, y, z = v
            if t_ch.endswith("LowerArm"):
                if x > ELBOW_WRONG_WARN:
                    note("FAIL" if x > ELBOW_WRONG_FAIL else "WARN", "%s bends backwards (x %.0f)" % (t_ch, x), x,
                         "bending an elbow is a negative x.")
                if -x > ELBOW_MAX_BEND:
                    note("FAIL", "%s bends past %d degrees" % (t_ch, ELBOW_MAX_BEND), -x, "keep x above -145.")
            elif t_ch.endswith("Hand"):
                big = max(abs(x), abs(y), abs(z))
                if big > WRIST_BEND_MAX:
                    note("FAIL" if big > WRIST_FAIL else "WARN", "%s wrist angle over %d" % (t_ch, WRIST_BEND_MAX),
                         big, "keep each Hand number within 60.")
            elif t_ch.endswith("Shoulder"):
                big = max(abs(x), abs(y), abs(z))
                if big > SHOULDER_MAX:
                    note("WARN", "%s turns over %d degrees" % (t_ch, SHOULDER_MAX), big, "move the UpperArm instead.")
            elif t_ch.endswith("UpperArm"):
                side = 1.0 if t_ch.startswith("L_") else -1.0
                drop = math.radians(ARM_REST_DROP)
                d = (side * math.cos(drop), -math.sin(drop), 0.0)
                w, qx, qy, qz = quat(v)
                # z (forward) part of the rotated arm direction
                fwd = 2 * (qx * qz - w * qy) * d[0] + 2 * (qy * qz + w * qx) * d[1]
                behind = math.degrees(math.asin(max(-1.0, min(1.0, -fwd))))
                if behind > ARM_BEHIND_WARN:
                    note("FAIL" if behind > ARM_BEHIND_FAIL else "WARN",
                         "%s points too far behind the back" % t_ch, behind,
                         "lower the backward swing to 50 and turn the Hips and Spine instead.")
            elif t_ch.endswith("FootPos"):
                if y < FOOT_UNDER_FLOOR_M:
                    note("FAIL", "%s goes under the floor" % t_ch, -y, "keep y at 0 or above.")
                if math.hypot(x, z) > FOOT_REACH_M:
                    note("WARN", "%s is over %.0f m from its spot" % (t_ch, FOOT_REACH_M), math.hypot(x, z),
                         "shorten the step.")
            elif t_ch == "Hips_pos":
                if y < HIPS_LOW_WARN_M:
                    note("WARN", "hips drop very low", -y, "fine only for a fall.")
                if math.hypot(x, z) > HIPS_FAR_WARN_M:
                    note("WARN", "hips travel very far", math.hypot(x, z), "the game moves the body; keep it small.")

    for parts, limits, label in ((("Spine", "Chest", "UpperChest"), BACK_LIMITS, "back"),
                                 (("Neck", "Head"), NECK_LIMITS, "neck")):
        for t in sorted({k[0] for p in parts for k in chans[p]}):
            x, y, z = (sum(evaluate(chans[p], t, "linear")[i] for p in parts) for i in range(3))
            for what, value, lim in (("lean forward", x, limits["lean forward"]), ("lean back", -x, limits["lean back"]),
                                     ("side bend", abs(z), limits["side bend"]), ("twist", abs(y), limits["twist"])):
                if value > lim:
                    note("FAIL" if value > lim + LIMIT_SLACK else "WARN",
                         "%s %s over %d degrees (%s added up)" % (label, what, lim, " + ".join(parts)), value,
                         "lower those numbers; put big turns in Hips.")
    for what, (level, value, fix) in worst.items():
        rep.add(level, "%s (got %s)." % (what, round(value, 2)), fix)


def burst_around(speed, peak_i):
    lim = speed[peak_i] * BURST_SHARE
    a = b = peak_i
    while a > 0 and speed[a - 1] > lim:
        a -= 1
    while b < len(speed) - 1 and speed[b + 1] > lim:
        b += 1
    return a, b


def longest_run(flags):
    best = run = 0
    for f in flags:
        run = run + 1 if f else 0
        best = max(best, run)
    return best


def spread_fix(keys, at, over):
    """The exact cure for a pop: how far apart the two keys around `at` have to be."""
    for a, b in zip(keys, keys[1:]):
        if a[0] < at <= b[0] + 1.0 / FPS:
            return ("the keys at %.2fs and %.2fs are too close; put them at least %.2f s apart (or use \"inout\" "
                    "instead of \"snap\" / \"hold\")." % (a[0], b[0], math.ceil(max((b[0] - a[0]) * over, 3 / FPS) * 100 + 0.5) / 100))    # real strikes take 3 to 5 frames
    return "give that move more time."


def check_motion(r, moment, chans, rep):
    if asks_motion(r):
        rep.add("WARN", "this recipe asks for \"motion\", which makes its own in-betweens: the speed, sudden-jump, wind-up "
                "and hold checks do not apply and were not run.", "look at the strip.")
        on_time, parts = timing_part(r)
        if on_time not in parts:
            rep.add("FAIL", "\"motion\": unknown on_time %r." % on_time,
                    "use one of %s (no R_ or L_ in front)." % ", ".join(parts))
        elif moment in ATTACKS and on_time == "Chest":
            rep.add("WARN", "the chest keeps the typed times, so a fist or blade arrives a few frames late.",
                    "for a blow write \"motion\": {\"on_time\": \"LowerArm\"}.")
        return
    length = float(r["length"])
    eased = any(k[2] for lst in chans.values() for k in lst)
    interp = "eased" if eased else r.get("interp", "cubic")
    n = max(frames(length), 1)
    moving = [c for c in chans if not c.endswith("curl")]
    poses = {c: [evaluate(chans[c], min(i / FPS, length), interp) for i in range(n + 1)] for c in moving}
    speed = {c: [change(c, a, b) for a, b in zip(poses[c], poses[c][1:])] for c in moving}

    # one-frame jumps
    for c in moving:
        top = max(speed[c])
        at = (speed[c].index(top) + 1) / FPS
        if c == "Hips_pos":
            continue
        if is_pos(c):
            if top > POP_FAIL_FOOT_M:
                rep.add("FAIL", "%s jumps %.2f m in one frame at %.2fs." % (c, top, at), "put the two keys further apart.")
            continue
        fail = HAND_POP_FAIL_DEG if c.endswith("Hand") else POP_FAIL_DEG
        if top > fail:
            rep.add("FAIL", "%s turns %.0f degrees in one frame at %.2fs (a pop)." % (c, top, at),
                    spread_fix(chans[c], at, top / fail))
        elif top > POP_WARN_DEG and not c.endswith("Hand"):
            rep.add("WARN", "%s turns %.0f degrees in one frame at %.2fs." % (c, top, at), "look at that moment in the strip.")

    arms = [s + b for s in ("L_", "R_") for b in ("UpperArm", "LowerArm")]
    arm_top = max(max(speed[c]) for c in arms)
    if moment in STILL_MOMENTS:
        if arm_top > STILL_MOMENT_WARN_DEG:
            rep.add("FAIL" if arm_top > STILL_MOMENT_FAIL_DEG else "WARN",
                    "arms turn %.1f degrees a frame; standing still should be 1 or less." % arm_top,
                    "make the breathing changes 1 to 3 degrees.")
        return
    if moment in SLOW_MOMENTS:
        if arm_top > SLOW_MOMENT_WARN_DEG:
            rep.add("WARN", "arms turn %.0f degrees a frame; %s is slow in the real games (under 10)." % (arm_top, moment),
                    "move the keys further apart.")
        return

    if any(ch in HAND_POS for ch in r["keys"]):
        rep.add("NOTE", "hands are placed by position, so strike speed, wind-up and holds are not checked; look at the strip.")
        return

    # the striking limb
    arm = max(arms, key=lambda c: max(speed[c]))
    foot = max(("L_FootPos", "R_FootPos"), key=lambda c: max(speed[c]))
    kick = max(speed[foot]) / STRIKE_WARN_FOOT_M > max(speed[arm]) / STRIKE_WARN_DEG
    limb = foot if kick else arm
    group = [limb] if kick else [limb[:2] + "UpperArm", limb[:2] + "LowerArm"]
    peak = max(speed[limb])
    if peak <= 0:
        rep.add("FAIL", "no arm or foot moves at all.", "start again from a template.")
        return
    peak_i = speed[limb].index(peak)
    start, end = burst_around(speed[limb], peak_i)
    burst = end - start + 1
    still = [all(speed[c][i] <= (STILL_FOOT_M if is_pos(c) else STILL_DEG) for c in group) for i in range(n)]

    if moment == "victory":
        tail = 0
        while tail < n and still[n - 1 - tail]:
            tail += 1
        if tail < VICTORY_END_HOLD_FRAMES:
            rep.add("WARN", "the victory pose is held for %d frames at the end." % tail,
                    "reach the pose earlier and repeat the same key at the last second.")
        return

    if moment in HITS:
        if start > HIT_START_WARN_FRAMES:
            rep.add("FAIL" if start > HIT_START_FAIL_FRAMES else "WARN",
                    "the reaction starts %d frames late; a hit moves you at once." % start,
                    "put the first pose key at 0.07 and use \"out\" or \"snap\" on it.")
        if n - end - 1 < HIT_SETTLE_MIN_FRAMES:
            rep.add("WARN", "only %d frames to settle after the hit." % (n - end - 1), "make the clip longer.")

    if moment in ATTACKS:
        low, warn, unit = (STRIKE_FAIL_FOOT_M, STRIKE_WARN_FOOT_M, "m") if kick else (STRIKE_FAIL_DEG, STRIKE_WARN_DEG, "degrees")
        fix = "bring the two strike keys closer in time (0.05 to 0.08 s apart) and use \"in\" or \"snap\"."
        if peak < warn:
            rep.add("FAIL" if peak < low else "WARN",
                    "strike too slow: %s top speed is %.2f %s a frame." % (limb, peak, unit), fix)
        if burst > BURST_WARN_FRAMES:
            rep.add("FAIL" if burst > BURST_FAIL_FRAMES else "WARN",
                    "strike too slow: the fast part lasts %d frames (real games: 3 to 8)." % burst, fix)
        total = sum(speed[limb][start:end + 1])
        if burst < BURST_MIN_FRAMES and not kick and total > BIG_TURN_DEG:
            rep.add("WARN", "strike too fast: the whole swing happens in one frame.",
                    "give the strike 0.05 s and use \"in\" instead of \"hold\".")
        moved = change(limb, poses[limb][0], poses[limb][start])
        if moved < (WINDUP_MIN_FOOT_M if kick else WINDUP_MIN_DEG):
            rep.add("FAIL", "no wind-up: %s starts its fast swing from the standing pose." % limb,
                    "add a key before the strike that pulls the limb the opposite way, eased \"out\".")
        elif start < WINDUP_MIN_FRAMES:
            rep.add("WARN", "the strike starts at frame %d, too early to see the wind-up." % start,
                    "move every key after the start about 0.15 s later.")
        if peak_i > 0.75 * n:
            rep.add("WARN", "the fastest movement is near the end: the return is faster than the strike.",
                    "give the way back more time.")

    after = longest_run(still[end + 1:])
    before = longest_run(still[:start])
    if moment in ATTACKS + HITS or moment == "defeat":
        if after < HOLD_WARN_FRAMES:
            rep.add("FAIL" if after < HOLD_FAIL_FRAMES and moment in ATTACKS else "WARN",
                    "no held pose after the fast movement (%d still frames)." % after,
                    "repeat the same numbers in a second key 0.15 s after the pose, in a recipe with ease words.")
    if moment in ATTACKS and before < HOLD_FAIL_FRAMES:
        rep.add("WARN", "the wind-up pose is never held.",
                "repeat the wind-up key 0.08 s later with the same numbers.")


def lint(recipe, moment, file_name="", folder="", part=False):
    rep = Report()
    recipe = expand_hands(recipe, rep)
    if rep.fails or not check_format(recipe, rep):
        return rep
    template = str(recipe.get("name", "")).startswith("Tpl") and folder == "templates"
    if file_name and recipe.get("name") != file_name and not template:
        rep.add("WARN", "name %r differs from the file name %r." % (recipe.get("name"), file_name), "make them the same.")
    try:
        base = load_stance(str(recipe.get("base", "stance_relaxed")))
    except OSError:
        rep.add("FAIL", "stance %r does not exist." % recipe.get("base"), "use \"base\": \"stance_relaxed\".")
        return rep
    base.update({ch: base[ch[:2] + "curl"] for ch in FINGER_CURLS if ch in recipe["keys"]})
    chans = channels_of(recipe, base)
    check_timing_shape(recipe, moment, rep)
    check_loop_and_end(recipe, moment, base, chans, rep, part)
    check_angles(recipe, chans, rep)
    first = len(rep.lines)
    check_motion(recipe, moment, chans, rep)
    if part:    # a part may be only the wind-up or a stance: strike shape is advice there, pops still fail
        for i in range(first, len(rep.lines)):
            if rep.lines[i].startswith("FAIL") and "(a pop)" not in rep.lines[i] and " jumps " not in rep.lines[i]:
                rep.lines[i] = "WARN" + rep.lines[i][4:]
                rep.fails -= 1
                rep.warns += 1
    if recipe.get("gesture"):    # written by `plan` as a small hand gesture: it is not a swing, so the swing advice would spoil it
        for i, line in enumerate(rep.lines):
            level = line.split(" ")[0]
            if level in ("FAIL", "WARN") and any(x in line for x in SWING_ADVICE):
                rep.lines[i] = "NOTE" + line[4:]
                rep.fails -= level == "FAIL"
                rep.warns -= level == "WARN"
    return rep


def main(argv=None):
    p = argparse.ArgumentParser(description="Check an animation recipe for faults.")
    p.add_argument("recipe")
    p.add_argument("--moment", required=True, help=", ".join(MOMENTS))
    p.add_argument("--part", action="store_true", help="a part of a joined move that is not the last one")
    a = p.parse_args(argv)
    moment = ALIASES.get(a.moment, a.moment)
    if moment not in MOMENTS:
        p.error("unknown moment %r; use one of %s" % (a.moment, ", ".join(MOMENTS)))
    try:
        with open(a.recipe) as f:
            recipe = json.load(f)
    except (OSError, ValueError) as e:
        print("FAIL  cannot read the recipe: %s  Fix: check commas and brackets." % e)
        return 1
    rep = lint(recipe, moment, os.path.splitext(os.path.basename(a.recipe))[0],
               os.path.basename(os.path.dirname(os.path.abspath(a.recipe))), a.part)
    for line in rep.lines:
        print(line)
    print("%s  %s: %d FAIL, %d WARN" % ("FAIL" if rep.fails else "PASS", os.path.basename(a.recipe), rep.fails, rep.warns))
    return 1 if rep.fails else 0


if __name__ == "__main__":
    sys.exit(main())

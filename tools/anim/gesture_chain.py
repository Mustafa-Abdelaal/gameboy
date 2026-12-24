"""Writes one recipe for several gestures in a row, each hand with its own part (used by plan_move.py for every form that
is more than one finger or hand hit). The gestures, their poses and all numbers: `gestures` and `body` in move_limits.json.

How it flows: the hips leave for the next pose a few frames before the hand does, the hand arrives at the end of the beat
and floats on in the next one, and a held pose keeps swaying. No part of the body waits for another to finish.
"""
import math

import find_clip as fc
import gesture_fit as gf
import gesture_words as gw
import plan_move as pm

F, LIB, BODY = pm.F, fc.LIMITS["gestures"], fc.LIMITS["body"]
C, TIMES = LIB["chain"], BODY["times"]
FLIPS = ("side", "hips_turn", "hips_tilt", "chest_turn", "chest_tilt")
LEFT_ALONE = ("flick", "flick_beside", "snap", "boop", "palm", "point")    # one hit by one of these is written by plan_move.hand_recipe


def known(name):
    return gw.KNOWN.get(name) if name and name != "rest" else None


def strikes(name):
    g = known(name)
    return bool(g) and g["role"] == "strike"


def needed(g, all_acts):
    """Is this group more than plan_move's one hand gesture (or one cast)?"""
    beats = list(zip(g["beats"], all_acts))
    done = [(b, side, name) for b, a in beats for side, name in a.items() if known(name)]
    if not done:
        return False
    if g["main"]["verb"] == "cast":
        return any(name != "cast" for _, _, name in done)
    first = g["beats"][1] if g["beats"][0]["verb"] == "gather" and len(g["beats"]) > 1 else g["beats"][0]
    hits = [b for b in g["beats"] if b["verb"] in ("strike", "toss")]
    lead = gw.leads(hits[0]) if hits else ""
    plain = all((b in hits and name in LEFT_ALONE and side == lead) or (name == "shade" and side == lead) for b, side, name in done)
    return not (plain and len(hits) == 1 and hits[0] is not first)


# --- turns ---

def spin(m):
    """Turn matrix -> (axis, degrees)"""
    deg = math.degrees(math.acos(max(-1, min(1, (m[0][0] + m[1][1] + m[2][2] - 1) / 2))))
    v = [m[2][1] - m[1][2], m[0][2] - m[2][0], m[1][0] - m[0][1]]
    size = math.sqrt(sum(x * x for x in v))
    return ([x / size for x in v] if size > 1e-6 else [1, 0, 0]), deg


def around(axis, deg):
    c, s, (x, y, z) = math.cos(math.radians(deg)), math.sin(math.radians(deg)), axis
    k = 1 - c
    return [[c + x * x * k, x * y * k - z * s, x * z * k + y * s], [y * x * k + z * s, c + y * y * k, y * z * k - x * s], [z * x * k - y * s, z * y * k + x * s, c + z * z * k]]


def closest(m, near):
    """Turn matrix -> the [x, y, z] nearest to `near`: the same turn can be written in two ways."""
    x, y, z = pm.degrees(m, near)
    other = [round(v + 360 * round((n - v) / 360), 1) for v, n in zip((x + 180, 180 - y, z + 180), near)]
    return min([x, y, z], other, key=lambda v: sum((a - b) ** 2 for a, b in zip(v, near)))


def straight(line):
    """Where the numbers between two keys would swing the arm around a corner, keys on the straight way are added."""
    out = [line[0]]
    for a, b in zip(line, line[1:]):
        one, two = pm.turn(*a[1:4]), pm.turn(*b[1:4])
        axis, deg = spin(pm.times(pm.back(one), two))
        half = pm.times(one, around(axis, deg / 2))
        off = spin(pm.times(pm.back(half), pm.turn(*[(p + q) / 2 for p, q in zip(a[1:4], b[1:4])])))[1]
        n = round((b[0] - a[0]) * F / 2)
        if off > C["bend_deg"] and n > 1:
            for i in range(1, n):
                near = out[-1][1:4]
                m = pm.times(one, around(axis, deg * pm.ease(b[4] if len(b) > 4 else "inout", i / n)))
                out.append([round(a[0] + (b[0] - a[0]) * i / n, 3)] + closest(m, near) + ["linear"])
            out.append([b[0]] + closest(two, out[-1][1:4]) + ["linear"])
        else:
            out.append([b[0]] + closest(two, out[-1][1:4]) + b[4:])
    return out


# --- the arms ---

class Arm:
    """The key poses of one arm: (second, [upper arm, lower arm, hand], ease, how it hangs on the body, where the hand touches, frames the wrist comes later)."""
    def __init__(self, end, side="R", body=None, heights=None, lower=None):
        self.end, self.side, self.body, self.heights, self.lower = end, side, body, heights or {}, lower or {}
        self.steps, self.shapes, self.names = [], [], []

    def add(self, t, pose, how, hang, fit=None, whip=0):
        t = round(min(max(t, 0), self.end), 3)
        if self.steps and t <= self.steps[-1][0] + 0.5 / F:
            t = self.steps.pop()[0]
        self.steps.append((t, pose, how if t else None, hang, fit, whip))

    def wait_until(self, t):
        if self.steps and t > self.steps[-1][0] + 0.5 / F:
            _, pose, _, hang, fit, _ = self.steps[-1]
            self.add(t, pose, "inout", hang, fit)

    def reach(self, t, name, moment, how="inout"):
        g = known(name)
        fit = touch(g, moment, self.side)
        if self.body and not fit and not touches(g, moment):
            up = (gf.lifted(self.body, g, self.heights.get(name)) if g.get("any_height") else 0) - self.lower.get((self.side, name), 0)
            fit = ["wrist", "itself", [0, round(up, 3), 0]] if up else None
        self.add(t, pose_in(g, moment, self.side), how, "chest" if touches(g, moment) else ("hit" if moment != "wait" else "wait"), fit, g.get("whip", 0) if moment != "wait" else 0)
        self.names.append((self.steps[-1][0], name, moment))
        shapes = g.get("other_hands", g["hands"]) if self.side == "L" else g["hands"]
        self.shapes.append((self.steps[-1][0], shapes[0 if moment == "wait" else 1]))

    @property
    def pose(self):
        return self.steps[-1][1]

    def touching(self):
        """[[from, to]] in seconds: while the hand is at a place on the body (build_library.gd leaves the arm alone there)"""
        out, before = [], False
        for t, _, _, _, fit, _ in self.steps if self.body else []:
            now = bool(fit) and fit[1] != "itself"
            if now and before:
                out[-1][1] = t
            elif now:
                out.append([t, t])
            before = now
        return out


def touches(g, moment):
    """Is the hand on the body in this pose? `attached` is true for all poses, or a list of them."""
    at = g.get("attached", False)
    return moment in at if isinstance(at, list) else at


def pose_in(g, moment, side="R"):
    """`other` is the left arm where the two arms differ."""
    return side == "L" and moment != "wait" and g.get("other") or g.get(moment) or g["follow"]


def touch(g, moment, side):
    """Where the hand touches in this pose (`fit`), or None"""
    fit = g.get("fit", {})
    other = fit.get("other")
    at = side == "L" and (other.get(moment) if isinstance(other, dict) else other) or fit.get(moment)
    return fit[at] if isinstance(at, str) else at


def reps_of(b):
    return next((n for word, n in (("twice", 2), ("two times", 2), ("three times", 3)) if word in b["pose"].lower()), 1)


def named_heights(beats, own, side):
    """{gesture: the height its beat names for the leading hand}: the same words the check of the finished clip looks for"""
    out = {}
    for b, name in zip(beats, own):
        if known(name) and (gw.leads(b) or side) == side:
            out[name] = out.get(name) or fc.height(b["pose"])
    return out


def arm(side, beats, all_acts, sec, end, size, after_cast, body=None, lower=None):
    own = [a[side] for a in all_acts]
    out = Arm(end, side, body, named_heights(beats, own, side), lower)
    other = [a["L" if side == "R" else "R"] for a in all_acts]
    first = next((i for i, n in enumerate(own) if known(n)), None)
    hold, late = pm.free_pose("hold", size), TIMES["arm_late"] / F
    arrive = TIMES["arrive"] / F
    free, floats = True, None    # floats: the gesture whose last pose has not been reached yet
    if first is not None and strikes(own[first]) and all(b["verb"] in ("gather", "wait") for b in beats[:first] if sec(b["b"]) > 0):
        out.reach(0, own[first], "wait")
        free = False
    elif first == 0 and touches(known(own[0]), "follow") and side not in gw.leads(beats[0]) and beats[0]["verb"] != "gesture":
        out.reach(0, own[0], "follow")    # the hand that only rests (on the hip) is there from the first picture
        free = False
    elif after_cast:
        out.add(0, LIB["cast"]["follow"], None, "hit")
    else:
        lead_in = any(strikes(n) and b["verb"] in gw.BLOWS for b, n in zip(beats, other))
        out.add(0, pm.free_pose("wind", size) if lead_in else hold, None, "free")
        out.shapes.append((0, "relaxed"))
    for i, b in enumerate(beats):
        a, z = max(sec(b["a"]), 0), min(sec(b["b"]), end)
        name = own[i]
        if z <= 0:
            continue
        if strikes(name) and b["verb"] in ("strike", "toss"):
            if out.pose != pose_in(known(name), "wait", side):
                out.wait_until(a)
                out.reach(a + C["rush"] * (z - a), name, "wait")
            out.wait_until(max(a, z - TIMES["blow_most"] / F))    # a long beat waits longer; the blow itself stays quick
            out.reach(z, name, "hit", "in")
            free, floats = False, name
        elif strikes(name):
            part = (z - a) / reps_of(b)
            for n in range(reps_of(b)):
                begin = a + n * part
                out.wait_until(begin)
                if out.pose != pose_in(known(name), "wait", side):
                    out.reach(begin + C["wait"] * part, name, "wait")
                out.reach(begin + C["hit"] * part, name, "hit", "in")
                out.reach(begin + C["follow"] * part, name, "follow", "out")
            free, floats = False, None
        elif known(name):
            out.wait_until(a)
            g = known(name)
            there = min(max(C["arrive"] * (z - a), C["arrive_least"] / F), C["arrive_most"] / F)
            out.reach(a + there, name, "follow")
            t, n = a + there + C["swing_frames"] / F, 0
            while "swing" in g and t <= max(z, a + there + 2 * C["swing_frames"] / F + 0.01) and t <= end:
                n += 1
                out.reach(t, name, "swing" if n % 2 else "follow")
                t += C["swing_frames"] / F
            free, floats = False, None
        elif name == "rest" and not free and not (b["verb"] in ("gather", "wait") and any(known(x) for x in own[i + 1:i + 2])):
            down = max(arrive, C["slow_arrive"] * (z - a)) if "slow" in b["pose"].lower() else arrive
            out.wait_until(a)
            out.add(a + down, hold, "inout", "free")
            out.shapes.append((a + down, "relaxed"))
            free, floats = True, None
        elif b["verb"] in ("gather", "wait") and any(strikes(n) for n in own[i + 1:i + 3]):
            following = next(n for n in own[i + 1:] if known(n))
            if out.pose != pose_in(known(following), "wait", side):
                out.wait_until(a)
                out.reach(z if b["verb"] == "gather" else min(z, a + arrive), following, "wait")
            free, floats = False, None
        elif floats and floats in [n for n in own[:i] if n]:
            out.reach(z if b["verb"] == "follow" else min(z, a + arrive), floats, "follow", "out")
            floats = None
        elif b["verb"] in ("strike", "toss") and strikes(other[i]) and (free or after_cast):
            go = max(a - TIMES["hips_early"] / F, 0)
            out.wait_until(go + late)
            if after_cast:    # it lets go after the strike and sinks to the side
                out.wait_until(z)
                out.add(z + 2 * arrive, hold, "inout", "free")
                after_cast, free = False, True
                continue
            out.add(z + late, pm.free_pose("through", size), "inout", "free")
            out.add(z + 2 * late + arrive, hold, "inout", "free")
    out.wait_until(end)
    return out


def on_the_body(keys, line, side, body=None):
    """The arm keys of a right arm. The turn of the body is taken out of the upper arm, so the hand goes where the pose was
    made to go; an arm that touches the body ("chest") goes along with it. With a measured body the hand also gets to the
    place it touches, however long the arm is (gesture_fit.py)."""
    bones, near = [[], [], []], [[-4, 0, 54], [-16, 0, 0], [0, 0, 0]]
    for n, (t, pose, how, hang, fit, whip) in enumerate(line):
        first, low, hand = [pm.turn(*v) for v in pose]
        if hang != "free":
            shoulder = pm.turn(*pm.at_time(keys["R_Shoulder"], t))
            if hang == "chest":
                first, steady = pm.times(pm.back(shoulder), pm.turn(0, 0, 5), first), pm.chest_at(keys, t)
            else:
                lean, aim = pm.at_time(keys["Spine"], t)[0], BODY["arm_turn"][hang]
                was = pm.times(pm.turn(lean, aim / 2, 0), pm.turn(lean, aim / 2, 0), pm.turn(0, 0, 5))
                first, steady = pm.times(pm.back(pm.chest_at(keys, t, True)), was, first), pm.turn(lean, 0, 0)
            if fit and body:
                here = pm.chest_at(keys, t, True)
                to = gf.fitted(body, fit, keys, t, pm.times(here, first), (low, hand), steady)
                if to:
                    first, low = pm.times(pm.back(here), to[0]), to[1]
                    most = gf.FIT["wrist_most"]    # an arm that is moved far would ask too much of the wrist
                    hand = pm.turn(*[max(-most, min(most, v)) for v in closest(to[2], near[2])])
        for i, m in enumerate((first, low, hand)):
            near[i] = closest(m, near[i])
            # the wrist comes last where the gesture whips, but never after the next pose of the arm
            at = min(round(t + whip / F, 3), line[n + 1][0] if n + 1 < len(line) else t) if i == 2 else t
            if bones[i] and at <= bones[i][-1][0] + 0.5 / F:
                bones[i].pop()
            bones[i].append([at] + near[i] + ([how] if how else []))
    return {side + "_" + bone: straight(k) for bone, k in zip(pm.ARM, bones)}


# --- the body ---

def flipped(pose):
    out = {k: -v if k in FLIPS else v for k, v in pose.items()}
    out["shoulder"], out["shoulder_l"] = pose["shoulder_l"], pose["shoulder"]
    return out


def body(name, sides, size, b, amount=1.0):
    """A named body pose for the hand (or hands) that act."""
    share = BODY["poses"][name]
    out = pm.pose_of(name, size, "none" if share.get("keeps_lean") else b["lean"], pm.asked(b["pose"]))
    out = {k: v * amount if k != "lean" else v for k, v in out.items()}
    out["shoulder_l"] = out["shoulder"] if len(sides) == 2 else 0.0
    return flipped(out) if sides == "L" else out


def body_marks(beats, all_acts, sec, end, size):
    """-> marks for plan_move.body_keys"""
    early, arrive, over = TIMES["hips_early"] / F, TIMES["arrive"] / F, TIMES["over_frames"] / F
    who = []    # (sides, gesture) that lead each beat, or None
    for b, a in zip(beats, all_acts):
        sides = [s for s in (gw.leads(b) or "RL") if known(a[s])]
        same = len(sides) == 2 and a["R"] == a["L"]
        who.append(("RL" if same else sides[0], a[sides[0]]) if sides and (gw.leads(b) or b["verb"] in gw.BLOWS + ("gesture", "hold")) else None)

    def name_of(gesture, moment):
        names = known(gesture).get("body") or ({"cast": ["in", "open", "open"], "shade": ["back"]}.get(gesture, ["wind", "through", "hold"]))
        return names[{"wait": 0, "hit": 1, "follow": 2}[moment]] if len(names) == 3 else names[0]
    first = next((w for w in who if w), ("R", None))
    if strikes(first[1]):
        start = name_of(first[1], "wait")
    else:    # a pose that is only reached and held starts from the other hip, else nothing but the arm would move
        start = "back" if known(first[1]) and BODY["poses"][name_of(first[1], "follow")]["side"] > 0 else "hold"
    now = body(start, first[0], size, beats[0])
    marks, clock, last = [(0, 0, now, None)], 0, first
    for i, b in enumerate(beats):
        a, z = max(sec(b["a"]), clock), min(sec(b["b"]), end)
        if z <= clock:
            continue
        after = next((w for w in who[i + 1:] if w), None)
        blow_next = i + 1 < len(beats) and who[i + 1] and strikes(who[i + 1][1])
        leave = max(z - early, a) if blow_next else z
        lead = who[i]
        if lead and strikes(lead[1]) and b["verb"] in ("strike", "toss"):
            hit = body(name_of(lead[1], "hit"), lead[0], size, b)
            top = min(z + over, end)
            marks += [(clock, z, hit, "inout"), (z, top, pm.moved(hit, TIMES["over"]), "out")]
            clock, last = top, lead
        elif lead and strikes(lead[1]):
            part = (z - clock) / reps_of(b)
            amount = min(1.0, part * F / C["full_body_frames"])
            for _ in range(reps_of(b)):
                spots = [(C["wait"], "wait"), (C["hit"], "hit"), (1.0, "follow")]
                for share_from, (share, moment) in zip((0, C["wait"], C["hit"]), spots):
                    marks.append((clock + part * share_from, clock + part * share, body(name_of(lead[1], moment), lead[0], size, b, amount), "inout"))
                clock += part
            last = lead
        elif b["verb"] in ("gather", "wait") and after and strikes(after[1]):
            pose = body(name_of(after[1], "wait"), after[0], size, b)
            there = z if marks[-1][2] != now or b["verb"] == "gather" else leave
            marks.append((clock, max(min(there, leave), clock), pm.moved(pose, TIMES["wait_more"]), "inout"))
            clock = max(min(there, leave), clock)
        else:
            if lead:
                last = lead
            pose = body(name_of(last[1], "follow") if known(last[1]) else "hold", last[0], size, b)
            there = min(leave, a + max(arrive, (z - a) * C["arrive"] if lead else 0))
            if there > clock + 0.5 / F:
                marks.append((clock, there, pose, "inout"))
                pm.held(marks, pose, there, leave)
                clock = leave
    return marks


def finger_shapes(rows, col, start, end, hits, own):
    """The H rows as keys; without them the shapes that belong to the gestures."""
    keys = []
    spans = [(int(r[0].split(">")[0]), r[col]) for r in rows["H"]]
    if spans:
        now = next((s for f, s in reversed(spans) if f <= start), spans[0][1])
        keys = [[0, now]]
        for f, s in spans:
            hit = next((z for a, z in hits if a <= f < z), None)
            t = max(round((f - start) / F, 3), 0)
            there, how = (round((hit - start) / F, 3), "in") if hit else (round(min(t + 4 / F, end), 3), "inout")
            if f <= start or t >= end or s == now:
                continue
            if t > keys[-1][0]:
                keys.append([t, now])
            if there > keys[-1][0]:
                keys.append([there, s, how])
            now = s
    else:
        for t, s in own or [(0, "relaxed")]:
            if not keys:
                keys.append([0, s])
            elif t > keys[-1][0]:
                keys.append([t, s, "inout"])
        now = keys[-1][1]
    if keys[-1][0] < end:
        keys.append([end, now])
    return keys


def recipe(name, g, all_acts, rows, length, after_cast, head, body=None):
    """-> the recipe dict. body: the measured hero (gesture_fit.load), or None. A hand that would hide the face for too long
    is held lower, step by step, unless it touches something."""
    lower, most = {}, fc.LIMITS["look"]["face_s"]
    out, arms = written(name, g, all_acts, rows, length, after_cast, head, body, lower)
    while body:
        seconds, t, side, _ = gf.hidden(body, out)
        if seconds <= most:
            break
        names = arms[side[0]].names
        if not names:
            break
        _, who, moment = next((x for x in names if x[0] >= t), names[-1])
        down = lower.get((side[0], who), 0) + C["dodge"]
        if down > C["dodge_most"] + 0.001 or touch(known(who), moment, side[0]) or touches(known(who), moment):
            break
        lower[(side[0], who)] = down
        out, arms = written(name, g, all_acts, rows, length, after_cast, head, body, lower)
    return out


def written(name, g, all_acts, rows, length, after_cast, head, body, lower):
    """-> (the recipe dict, the arms). lower: {(side, gesture): how much lower its hand is held}"""
    beats, end = g["beats"], round(length, 3)
    start = beats[-1]["b"] - round(length * F)

    def sec(f):
        return round((f - start) / F, 3)
    size = pm.strength(head, all(b["feet"] == "planted" for b in beats))[1]
    keys = pm.body_keys(body_marks(beats, all_acts, sec, end, size), end)
    pm.head_keys(keys, beats, rows, sec, end)
    arms = {s: arm(s, beats, all_acts, sec, end, size, after_cast, body, lower) for s in "RL"}
    keys.update(on_the_body(keys, arms["R"].steps, "R", body))
    # the left arm is worked out as the right arm of the mirror image
    mirror = {k: pm.mirrored({k: keys[k]})[k] for k in ("Hips", "Spine", "Chest", "Neck", "Head")}
    mirror["R_Shoulder"] = pm.mirrored({"R_Shoulder": keys["L_Shoulder"]})["L_Shoulder"]
    keys.update(pm.mirrored(on_the_body(mirror, arms["L"].steps, "R", body)))
    for col, side in ((1, "R"), (2, "L")):
        hits = [(b["a"], b["b"]) for b, a in zip(beats, all_acts) if strikes(a[side]) and b["verb"] in ("strike", "toss")]
        keys[side + "_hand_shape"] = finger_shapes(rows, col, start, end, hits, arms[side].shapes)
    names = [n for a in all_acts for n in (a["R"], a["L"]) if known(n)]
    lead = next((gw.leads(b) for b, a in zip(beats, all_acts) if any(known(n) for n in a.values())), "R")
    out = {"name": name, "gesture": " ".join(dict.fromkeys(names)), "length": end, "loop": False, "hold_end": True, "interp": "eased",
           "side": "left" if lead == "L" else "right", "base": "stance_relaxed", "keys": keys}
    spans = {s: a.touching() for s, a in arms.items() if a.touching()}
    return dict(out, touch=spans) if spans else out, arms


def peaks(g, all_acts):
    """[(form frame, text)]: when a gesture beat (it has no strike row) reaches its hit."""
    out = []
    for b, a in zip(g["beats"], all_acts):
        names = dict.fromkeys(n for n in a.values() if strikes(n))
        if names and b["verb"] not in ("strike", "toss"):
            part = b["n"] / reps_of(b)
            out += [(round(b["a"] + part * (i + C["hit"])), "%s in %s" % (" and ".join(names), b["label"])) for i in range(reps_of(b))]
    return out

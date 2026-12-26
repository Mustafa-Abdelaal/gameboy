"""The checks `move.sh try` runs on a move: first on the join file (before anything is built), then on the built motion.
Every limit is in move_limits.json ("check", "words"). No numpy, so it runs anywhere.

motion = {"fps": 60, "hip": standing hip height, "bones": {"RightHand": {"pos": [[x,y,z]...], "rot": [[x,y,z,w]...]}}}
pos is in the character's own space (x = its left, y = up, z = forward), rot is the bone's own turn. One entry per frame.
"""
import math

import find_clip as fc
import gesture_words as gw

C = fc.LIMITS["check"]
W = fc.LIMITS["words"]
J = fc.LIMITS["join"]
F = 60.0
MAIN = ["Hips", "Spine", "Chest", "UpperChest", "Neck", "Head"] + [s + b for s in ("Left", "Right") for b in (
    "Shoulder", "UpperArm", "LowerArm", "Hand", "UpperLeg", "LowerLeg", "Foot", "Toes")]
LIMBS = {"R_hand": ["RightHand"], "L_hand": ["LeftHand"], "both_hands": ["RightHand", "LeftHand"], "blade": ["RightHand", "LeftHand"],
         "R_foot": ["RightFoot"], "L_foot": ["LeftFoot"]}
ENDS = ("RightHand", "LeftHand", "RightFoot", "LeftFoot")


class Where:
    """Turns a second of the finished clip into words: the beat of the form and the part of the join file."""

    def __init__(self, spans, form_beats=None):
        self.spans, self.beats = spans, form_beats or []    # spans: [(start, end of the part, end of the change after it, real, clip)]
        self.first = self.beats[0]["a"] if self.beats else 0

    def beat(self, t):
        f = self.first + t * F
        return next((b for b in self.beats if b["a"] <= f < b["b"]), self.beats[-1] if self.beats and f >= self.beats[-1]["b"] else None)

    def sec(self, frame):
        return (frame - self.first) / F

    def part(self, t):
        """-> (part index, True when t is in the change after that part)"""
        for i, (_, b, c, _, _) in enumerate(self.spans):
            if t <= b + 0.002:
                return i, False
            if t < c - 0.002:
                return i, True
        return max(len(self.spans) - 1, 0), False

    def says(self, t):
        b = self.beat(t)
        i, change = self.part(t)
        text = "the change from part %d to part %d" % (i + 1, i + 2) if change else "part %d (%s)" % (i + 1, self.spans[i][4]) if self.spans else "the clip"
        return ("beat %s, %s" % (b["label"], text)) if b else text

    def own_work(self, t):
        """True where this tool or a recipe made the motion (a change between parts, or a part that is not a game clip)."""
        if not self.spans:
            return False
        i, change = self.part(t)
        return change or not self.spans[i][3]


def rough_spans(parts, lengths, blend=0.15):
    """The spans before anything is built. lengths: {clip: seconds} where known; None where a part's end is not known."""
    out, at = [], 0.0
    for i, p in enumerate(parts):
        end = p.get("to", lengths.get(p["clip"]))
        if end is None:
            return None
        stop = at + (float(end) - float(p.get("from", 0))) / max(1e-4, float(p.get("speed", 1))) + float(p.get("hold", 0))
        nxt = stop + (max(float(p.get("blend", blend)), 1 / F) if i < len(parts) - 1 else 0)
        out.append((at, stop, nxt, not p["clip"] in lengths, p["clip"]))
        at = nxt
    return out


def same_length(p, speed, i):
    """The change to another speed that keeps the part as long as it is."""
    if "to" not in p:
        return "\"speed\": %.2f on part %d, and the last part's \"to\" changed so the move stays as long" % (speed, i + 1)
    a = float(p.get("from", 0))
    return "\"speed\": %.2f and \"to\": %.3f on part %d" % (speed, a + (float(p["to"]) - a) * speed / max(1e-4, float(p.get("speed", 1))), i + 1)


def join_checks(move, where):
    """Faults that can be read from the join file alone. -> [(level, text with its fix)]"""
    out, parts = [], move["parts"]

    def label(i):
        if where and where.beats:
            a, b = where.spans[i][0], where.spans[i][1]
            return "beat %s: part %d (%s)" % (where.beat((a + b) / 2)["label"], i + 1, parts[i]["clip"])
        return "part %d (%s)" % (i + 1, parts[i]["clip"])

    def slow(i):
        """The part plays a wait or hold row, for a tenth of a second at least: a longer blend moves it a little, never off the row."""
        if not (where and where.beats):
            return float(parts[i].get("hold", 0)) > 0
        a, z = where.spans[i][0], where.spans[i][1]
        return any(b["verb"] in fc.SLOW and min(z, where.sec(b["b"])) - max(a, where.sec(b["a"])) > 0.099 for b in where.beats)
    for i, p in enumerate(parts):
        speed, recorded = float(p.get("speed", 1)), p["clip"].split("/")[-1].startswith(fc.RECORDED)
        high = J["speed_high"]
        slow_beat = slow(i) or speed >= float(p.get("planned_speed", 9)) - .001
        # a speed line only when it fails; its fix changes the piece of the clip too, so the beat stays as long as it is
        top = C["recorded_speed_high"] if recorded else C["speed_high_fail"]
        if speed < C["speed_low_fail"] - .001 and not slow_beat:
            out.append(("FAIL", "%s plays at speed %.2f and looks like slow motion.  Fix: %s." % (label(i), speed, same_length(p, C["speed_low_fail"], i))))
        elif speed > top + .001:
            out.append(("FAIL", "%s plays at speed %.2f, faster than the body can look real.  Fix: %s." % (label(i), speed, same_length(p, top if recorded else high, i))))
        hold = float(p.get("hold", 0))
        if hold > C["hold_dead_s"] and not p.get("drift"):
            out.append(("WARN", "%s stands dead still for %.2f s (\"hold\").  Fix: add \"drift\": true to part %d, so the pose keeps moving slowly." % (label(i), hold, i + 1)))
        if i + 1 < len(parts) and parts[i + 1]["clip"] == p["clip"] and "to" in p:
            q = parts[i + 1]
            blend = float(p.get("blend", move.get("blend", .15)))
            if abs(float(q.get("from", 0)) - float(p["to"])) <= .05 and blend > C["same_clip_blend_s"]:
                level = "WARN" if hold > 0 or speed < J["speed_low"] or float(q.get("speed", 1)) < J["speed_low"] else "FAIL"
                out.append((level, "%s goes on in the same clip, but the change of %.2f s between them freezes the body.  Fix: \"blend\": 0 on part %d and "
                            "\"from\": %.3f on part %d." % (label(i), blend, i + 1, float(p["to"]) + float(q.get("speed", 1)) / F, i + 2)))
    return out


# ---------------------------------------------------------------- small maths

def angle(a, b):
    d = abs(sum(x * y for x, y in zip(a, b)))
    return math.degrees(2 * math.acos(min(d, 1.0)))


def turn_vector(a, b):
    """The turn from a to b as axis times degrees."""
    ax, ay, az, aw = -a[0], -a[1], -a[2], a[3]
    bx, by, bz, bw = b
    x, y = bw * ax + bx * aw + by * az - bz * ay, bw * ay - bx * az + by * aw + bz * ax
    z, w = bw * az + bx * ay - by * ax + bz * aw, bw * aw - bx * ax - by * ay - bz * az
    if w < 0:
        x, y, z, w = -x, -y, -z, -w
    s = math.sqrt(x * x + y * y + z * z)
    if s < 1e-9:
        return (0.0, 0.0, 0.0)
    k = math.degrees(2 * math.atan2(s, w)) / s
    return (x * k, y * k, z * k)


def turned(q, v):
    x, y, z, w = q
    tx, ty, tz = 2 * (y * v[2] - z * v[1]), 2 * (z * v[0] - x * v[2]), 2 * (x * v[1] - y * v[0])
    return (v[0] + w * tx + y * tz - z * ty, v[1] + w * ty + z * tx - x * tz, v[2] + w * tz + x * ty - y * tx)


def runs(flags):
    out, a = [], None
    for i, f in enumerate(list(flags) + [False]):
        if f and a is None:
            a = i
        if not f and a is not None:
            out.append((a, i - 1))
            a = None
    return out


# ---------------------------------------------------------------- jumps, shaking, repeated pictures (E04 rules R1, R2, R4, R5, R14)

def jump_problems(motion, moment, where, steps):
    """-> [(level, text)]. A jump is one body part leaving the smooth path of its own turn, not a fast turn."""
    out, quiet, n = [], moment in C["quiet_moments"], len(next(iter(steps.values()))) if steps else 0
    order = list(steps)
    top = [sorted(((steps[b][i], b) for b in order), reverse=True)[:2] for i in range(n)]

    def calm(bone, i):
        """The fastest turn of any OTHER body part around frame i."""
        near = top[max(0, i - C["calm_window"]):i + C["calm_window"] + 1]
        return max(pair[1][0] if pair[0][1] == bone else pair[0][0] for pair in near)
    found = {}
    for bone in order:
        s, q = steps[bone], motion["bones"][bone]["rot"]
        for i in range(1, n):
            both = s[i - 1] + s[i]
            if both > C["spike_sum_deg"] and both / max(angle(q[i - 1], q[i + 1]), 1.0) > C["spike_ratio"]:
                keep(found, where, i / F, s[i - 1], bone, calm(bone, i), "leaves its path by %.0f degrees for one picture" % s[i - 1])
        for i in range(1, n - 1):
            if s[i] > C["snap_deg"] and s[i] / max(s[i - 1], s[i + 1], 1.0) > C["snap_ratio"]:
                keep(found, where, (i + 1) / F, s[i], bone, calm(bone, i), "jumps %.0f degrees in one frame" % s[i])
    for (place, _), (deg, t, bone, near, text) in sorted(found.items(), key=lambda x: x[1][1]):
        i, change = where.part(t) if where.spans else (0, False)
        sure = (near < max(C["calm_deg"], C["calm_share"] * deg) or quiet) and (where.own_work(t) or not where.spans)
        if change:
            wide = where.spans[i][2] - where.spans[i][1]
            fix = "\"blend\": %.2f on part %d; if it stays, end part %d 0.1 s earlier (\"to\") so the two poses are closer." % (wide + .1, i + 1, i + 1)
        elif where.spans and where.spans[i][3]:
            fix = "it is inside the real clip as made; only if the picture looks wrong, cut it out with 'from'/'to' on part %d." % (i + 1)
        else:
            fix = "put the %s keys around %.2f s of that recipe further apart." % (bone, t - (where.spans[i][0] if where.spans else 0))
        out.append(("FAIL" if sure else "WARN", "pop: %s %s at %.2f s, in %s.  Fix: %s" % (bone, text, t, where.says(t), fix)))
    return out


def keep(found, where, t, deg, bone, near, text):
    """One line per place: the worst jump there."""
    key = (where.part(t) if where.spans else 0, "pop")
    if key not in found or deg > found[key][0]:
        found[key] = (deg, t, bone, near, text)


def shake_problems(motion, moment, where, steps):
    back = count = 0
    worst = (0, "")
    for bone in steps:
        q, mine, all_mine = motion["bones"][bone]["rot"], 0, 0
        v = [turn_vector(a, b) for a, b in zip(q, q[1:])]
        for (a, b), sa, sb in zip(zip(v, v[1:]), steps[bone], steps[bone][1:]):
            if sa > .1 and sb > .1:
                all_mine += 1
                mine += sum(x * y for x, y in zip(a, b)) < 0
        back, count = back + mine, count + all_mine
        worst = max(worst, (mine, bone))
    share = back / count if count else 0
    limit = C["shake_share_quiet"] if moment in C["quiet_moments"] else C["shake_share"]
    if share <= limit:
        return []
    ours = not where.spans or any(not s[3] for s in where.spans)
    return [("FAIL" if ours else "WARN", "the whole move shakes: %.0f%% of the turns go back and forth between two frames (limit %.0f%%), %s most.  Fix: remove keys that "
             "are closer than 0.05 s and change direction; in a real clip, take another clip." % (share * 100, limit * 100, worst[1]))]


def frozen_share(steps):
    """Share of moving frames whose picture is the same as the one before. A pause of 4 frames or more is a held pose, not a repeat."""
    top = [max(x) for x in zip(*steps.values())]
    near = [sum(top[max(0, i - 3):i + 4]) / 7 > C["frozen_near_deg"] for i in range(len(top))]
    same = [False] * len(top)
    for a, b in runs([x < C["frozen_turn_deg"] for x in top]):
        if b - a < 3:
            for i in range(a, b + 1):
                same[i] = near[i]
    return sum(same) / max(1, sum(near)), same


def frozen_problems(where, steps):
    share, same = frozen_share(steps)
    if share <= C["frozen_share"]:
        return []
    t = (same.index(True) + 1) / F
    return [("FAIL" if where.own_work(t) or not where.spans else "WARN", "the picture stands still again and again while the body moves (%.0f%% of the frames), first at %.2f s in %s.  Fix: \"blend\": 0 "
             "between two parts of the same clip; no part shorter than 0.05 s." % (share * 100, t, where.says(t)))]


# ---------------------------------------------------------------- feet

def slides(motion, a=0, b=None):
    """-> [(metres, foot, first second)] a foot travelled while it was flat on the floor, between frames a and b."""
    out = []
    dt = 1 / motion["fps"]
    scale = motion["hip"]
    for side in ("Left", "Right"):
        ankle, toe = motion["bones"][side + "Foot"]["pos"], motion["bones"].get(side + "Toes", motion["bones"][side + "Foot"])["pos"]
        low_a, low_t = min(p[1] for p in ankle), min(p[1] for p in toe)
        far = 0.0
        since = None
        for i in range(max(a, 0), min(len(toe) - 1, b if b is not None else len(toe) - 1)):
            down = all(p[k][1] - low < C["foot_down_m"] * scale for p, low in ((ankle, low_a), (toe, low_t)) for k in (i, i + 1))
            step = math.hypot(toe[i + 1][0] - toe[i][0], toe[i + 1][2] - toe[i][2]) / scale
            if down and step / dt > C["foot_slide_ms"]:
                far += step
                since = i if since is None else since
        out.append((far, side.lower(), (since or 0) * dt))
    return out


def foot_problems(motion, moment, where):
    out = []
    pieces = [(b["label"], round(where.sec(b["a"]) * F), round(where.sec(b["b"]) * F)) for b in where.beats if b["feet"] == "planted"]
    if not where.beats and moment in C["quiet_moments"]:
        pieces = [("the whole clip", 0, None)]
    for label, a, b in pieces:
        far, side, t = max(slides(motion, a, b))
        if far > C["foot_slide_m"]:
            i, change = where.part(t) if where.spans else (0, False)
            recipe = where.spans and not where.spans[i][3] and not change
            fix = ("give %s_FootPos the same numbers in both keys." % side[0].upper() if recipe else "\"blend\" 0.1 shorter on part %d, so the feet cross over faster." % (i + 1) if change
                   else "take a piece of the clip where the feet stand ('from'/'to' of part %d), or the next clip from find." % (i + 1))
            out.append(("FAIL" if recipe or moment in C["quiet_moments"] else "WARN", "beat %s: the form says the feet are planted, but the %s foot slides %.2f m from %.2f s, in %s.  Fix: %s"
                        % (label, side, far, t, where.says(t), fix)))
    return out


# ---------------------------------------------------------------- the strike

def limb_speeds(motion):
    """{end bone: speed against the hips for every frame step, in hip heights a second}"""
    hips, out = motion["bones"]["Hips"]["pos"], {}
    for bone in ENDS:
        p = [[a - b for a, b in zip(x, h)] for x, h in zip(motion["bones"][bone]["pos"], hips)]
        out[bone] = [math.dist(a, b) * F / motion["hip"] for a, b in zip(p, p[1:])]
    return out


def strike_problems(motion, where, contacts, parts):
    out, speeds, others = [], limb_speeds(motion), None
    for b in where.beats:
        if b["verb"] not in ("strike", "toss") or b["lead"] not in LIMBS or gw.gentle(b):
            continue
        a, z = max(0, round(where.sec(b["a"]) * F) - 4), round(where.sec(b["b"]) * F) + 4
        window = {k: s[a:z] for k, s in speeds.items()}
        lead = max(LIMBS[b["lead"]], key=lambda k: max(window[k], default=0))
        best, others = max(window[lead], default=0), {k: max(v, default=0) for k, v in window.items() if k not in LIMBS[b["lead"]]}
        i, _ = where.part(where.sec((b["a"] + b["b"]) / 2))
        clip, real = where.spans[i][4], where.spans[i][3]
        speed = float(parts[i].get("speed", 1)) if i < len(parts) else 1.0
        if best < C["strike_low"]:
            fix = (same_length(parts[i] if i < len(parts) else {}, speed + (.5 if clip.split("/")[-1].startswith(fc.RECORDED) else .2), i) + "." if real
                   else "bring the two strike keys of %s closer in time (3 to 5 frames) or further apart in degrees." % clip)
            out.append(("FAIL", "beat %s: strike too slow: the %s reaches %.1f hip heights a second, the slowest real strikes %.1f.  Fix: %s" % (b["label"], b["lead"], best, C["strike_low"], fix)))
        elif others and best < max(others.values()) * C["wrong_limb_share"]:
            wrong = max(others, key=others.get)
            out.append(("FAIL", "beat %s: the form strikes with %s, but in %s the %s does the fast swing (%.1f against %.1f).  Fix: take the next clip from find for this beat."
                        % (b["label"], b["lead"], clip, wrong, others[wrong], best)))
        hit = next((c for c in contacts if b["a"] <= c <= b["b"] + 1), None)
        if hit is None or best < C["strike_low"]:
            continue
        s = speeds[lead]
        peak = a + window[lead].index(best)
        end = peak
        while end < len(s) - 1 and s[end] > .35 * best:
            end += 1
        want = where.sec(hit) * F
        off = 0 if peak - 1 <= want <= end + 1 else (want - end if want > end else want - peak)
        if abs(off) > C["contact_off_frames"]:
            move = -off / F * speed
            out.append(("FAIL" if abs(off) > C["contact_off_fail_frames"] else "WARN", "beat %s: the blow lands about %d frames too %s for the hit at frame %d.  Fix: 'from' of part %d %.2f s %s."
                        % (b["label"], round(abs(off)), "early" if off > 0 else "late", hit, i + 1, abs(move), "earlier" if move < 0 else "later")))
    return out


# ---------------------------------------------------------------- what the pose looks like, in words (E01)

def pose_at(motion, i):
    """Plain numbers of one frame, in hip heights and degrees."""
    B, hip = motion["bones"], motion["hip"]
    n = len(B["Hips"]["pos"])
    i = max(0, min(i, n - 1))

    def at(bone):
        return B[bone]["pos"][i]
    hips, head, neck = at("Hips"), at("Head"), at("Neck")
    side = [a - b for a, b in zip(at("LeftUpperLeg"), at("RightUpperLeg"))]
    size = math.hypot(side[0], side[2]) or 1.0
    front, left = (-side[2] / size, side[0] / size), (side[0] / size, side[2] / size)    # the way the hips face, on the floor
    up = [a - b for a, b in zip(neck, hips)]
    ankle = min(p[1] for s in ("Left", "Right") for p in B[s + "Foot"]["pos"])
    out = {"lean": math.degrees(math.asin(max(-1, min(1, (up[0] * front[0] + up[2] * front[1]) / (math.hypot(*up) or 1))))),
           "drop": 1 - (hips[1] - max(ankle, 0)) / (hip - max(ankle, 0)), "air": min(at("LeftToes")[1], at("RightToes")[1]) / hip - motion.get("toe", 0) / hip}
    for s, name in (("Right", "R"), ("Left", "L")):
        hand, arm, chest = at(s + "Hand"), at(s + "UpperArm"), at("Chest")
        rel = (hand[0] - chest[0], hand[2] - chest[2])
        y = hand[1]
        out[name] = {"level": "overhead" if y > head[1] + .08 * hip else "head" if y > neck[1] - .05 * hip else "chest" if y > hips[1] + W["hand_chest"] * hip else "waist" if y > .75 * hips[1]
                     else "knee" if y > .35 * hip else "floor",
                     "front": (rel[0] * front[0] + rel[1] * front[1]) / hip, "side": (rel[0] * left[0] + rel[1] * left[1]) / hip, "elbow": elbow(arm, at(s + "LowerArm"), hand)}
    return out


def elbow(a, b, c):
    u, v = [x - y for x, y in zip(a, b)], [x - y for x, y in zip(c, b)]
    d = sum(x * y for x, y in zip(u, v)) / ((math.hypot(*u) * math.hypot(*v)) or 1)
    return math.degrees(math.acos(max(-1, min(1, d))))


def lean_word(d):
    return "leans back" if d < W["lean_back"] else "upright" if d < W["lean_slight"] else "slight lean" if d < W["lean_lean"] else "leans forward" if d < W["lean_deep"] else "deep lean" if d < W["lean_flat"] else "body flat"


def drop_word(d):
    return "legs straight" if d < W["drop_bent"] else "knees bent" if d < W["drop_deep"] else "deep crouch" if d < W["drop_kneel"] else "kneel-low"


def hand_words(h):
    front = "in front" if h["front"] > W["hand_front"] else "behind" if h["front"] < -W["hand_front"] else "beside the body"
    arm = "arm folded" if h["elbow"] < W["elbow_tight"] else "arm straight" if h["elbow"] > W["elbow_straight"] else "arm bent"
    return "%s high, %s, %s" % (h["level"], front, arm)


LEVELS = ("floor", "knee", "waist", "chest", "head", "overhead")
LEAN_RANGE = {"back": (None, "lean_back"), "none": ("lean_back", "lean_lean"), "slight": (2, "lean_lean"), "lean": ("lean_slight", "lean_deep"), "deep": ("lean_lean", "lean_flat"), "flat": ("lean_deep", None)}


def readback(motion, where):
    """-> (one line per beat, [(WARN, difference from the form)]). A pose is read at the END of its beat (a strike: where it lands)."""
    lines, out = [], []
    for b in where.beats:
        t = where.sec(b["b"])
        p = pose_at(motion, round(t * F))
        lines.append("%-16s %5.2f s  %s, %s; right hand %s; left hand %s" % (b["label"], t, "in the air" if p["air"] > .07 else drop_word(p["drop"]), lean_word(p["lean"]), hand_words(p["R"]), hand_words(p["L"])))
        if b["verb"] in ("ready", "settle", "home", "vanish", "run"):
            continue
        low, high = [W[x] if isinstance(x, str) else x for x in LEAN_RANGE.get(b["lean"], (None, None))]
        if (low is not None and p["lean"] < low - W["slack_lean"]) or (high is not None and p["lean"] > high + W["slack_lean"]):
            out.append(("WARN", "beat %s: the form says lean \"%s\", the body %s (%.0f degrees).  Fix: only if the picture agrees, a piece of the clip where the body does."
                        % (b["label"], b["lean"], lean_word(p["lean"]), p["lean"])))
        if b["stance"] in ("deep", "kneel") and p["drop"] < W["drop_bent"] - W["slack"] + .1:
            out.append(("WARN", "beat %s: the form says \"%s\", but the %s.  Fix: a piece of the clip where the hips are low." % (b["label"], b["stance"], drop_word(p["drop"]))))
        if b["stance"] == "upright" and p["drop"] > W["drop_deep"] + W["slack"]:
            out.append(("WARN", "beat %s: the form says \"upright\", but the body is in a %s.  Fix: a piece of the clip where the body stands." % (b["label"], drop_word(p["drop"]))))
        if b["stance"] == "air" and p["air"] < .02 and b["verb"] not in ("fall", "land"):
            out.append(("WARN", "beat %s: the form says \"air\", but a foot is on the floor.  Fix: 'to' of that part earlier, or another clip." % b["label"]))
        if b["lead"] in ("R_hand", "L_hand"):
            want = next((name for name, words in fc.HIGH if fc.re.search(words, b["pose"])), None)
            got = p[b["lead"][0]]["level"]
            if want and abs(LEVELS.index(want) - LEVELS.index(got)) > 1:
                out.append(("WARN", "beat %s: the form puts the %s %s high, here it is %s high.  Fix: another 'to' for that part." % (b["label"], b["lead"], want, got)))
    return lines, out


# ---------------------------------------------------------------- all of it

def turns(motion):
    return {b: [angle(x, y) for x, y in zip(motion["bones"][b]["rot"], motion["bones"][b]["rot"][1:])] for b in MAIN if b in motion["bones"]}


TRUNK = ("Hips", "Chest", "Neck", "Head", "LeftUpperArm", "RightUpperArm", "LeftUpperLeg", "RightUpperLeg", "LeftLowerLeg", "RightLowerLeg")


def body_change(motion):
    """-> (how far the body without arms and hands gets from one picture to the most different one, in hip heights; the two frames).
    Hips, chest, head, shoulder and hip joints and knees, seen from the middle between the feet; walking does not count."""
    B, hip = motion["bones"], motion["hip"]
    names = [b for b in TRUNK if b in B]
    L, R = B["LeftFoot"]["pos"], B["RightFoot"]["pos"]
    shots = []
    for i in range(0, len(L), 3):
        mid = ((L[i][0] + R[i][0]) / 2, 0, (L[i][2] + R[i][2]) / 2)
        shots.append((i, [[(B[b]["pos"][i][k] - mid[k]) / hip for k in range(3)] for b in names]))
    return max(((sum(math.dist(x, y) for x, y in zip(p, q)) / len(names), i, j) for n, (i, p) in enumerate(shots) for j, q in shots[n + 1:]), default=(0.0, 0, 0))


def body_problems(motion, moment, where):
    if moment not in C["strike_moments"] or motion.get("companion_strikes"):    # his companion does the hitting: he may stand still
        return []
    most, i, j = body_change(motion)
    if most >= C["body_change_warn"]:
        return []
    fail = most < C["body_change_fail"]
    return [("FAIL" if fail else "WARN", "%s: hips, chest and head get only %.3f hip heights away from one pose to another (most between %.2f s and %.2f s); the stillest real Star Rail attack does %.2f.  "
             "Fix: a gesture: run plan again, it writes the body. Own keys: shift Hips_pos, turn Hips and Chest."
             % ("only the arm moves" if fail else "the body moves little", most, i / F, j / F, C["body_change_real"]))]


def motion_checks(motion, moment, where, contacts=(), parts=()):
    """-> ([(level, text)], readback lines)"""
    steps = turns(motion)
    out = jump_problems(motion, moment, where, steps) + shake_problems(motion, moment, where, steps) + frozen_problems(where, steps)
    if moment in C["quiet_moments"]:
        deg, bone, i = max((max(s), b, s.index(max(s))) for b, s in steps.items())
        if deg > C["quiet_warn_deg"]:
            out.append(("FAIL" if deg > C["quiet_fail_deg"] else "WARN", "%s turns %.1f degrees in one frame at %.2f s; a calm moment stays under %.1f.  Fix: smaller changes, or keys further apart."
                        % (bone, deg, (i + 1) / F, C["quiet_warn_deg"])))
    out += body_problems(motion, moment, where) + foot_problems(motion, moment, where) + strike_problems(motion, where, contacts, parts)
    lines, more = readback(motion, where)
    return out + more, lines

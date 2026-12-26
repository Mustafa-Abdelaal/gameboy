"""The look questions of the animate-moves skill, measured on the built motion (same `motion` as move_checks.py).
`answers` gives one ANSWER line per question. A "no" that fails the run says FIX and what to change; any other is a NOTE.
Limits: move_limits.json ("look"), calibrated on real Star Rail attacks with tools/anim/_test/calibrate_move_checks.py.
"""
import math

import find_clip as fc
import gesture_words as gw
import move_checks as mc

L = fc.LIMITS["look"]
F = 60.0
TORSO = ("Hips", "Spine", "Chest", "Neck")


def sub(a, b):
    return [x - y for x, y in zip(a, b)]


def along(a, b, u):
    return [x + (y - x) * u for x, y in zip(a, b)]


def mid_feet(motion, i):
    a, b = motion["bones"]["LeftFoot"]["pos"][i], motion["bones"]["RightFoot"]["pos"][i]
    return [(a[0] + b[0]) / 2, 0.0, (a[2] + b[2]) / 2]


def frames(motion):
    return len(motion["bones"]["Hips"]["pos"])


# ---------------------------------------------------------------- 1 starts and ends like the idle

def ends_apart(motion):
    """How far the last picture is from the first one, in hip heights: mean over the bones, seen from between the feet."""
    n, B = frames(motion), motion["bones"]
    a, b = mid_feet(motion, 0), mid_feet(motion, n - 1)
    return sum(math.dist(sub(B[k]["pos"][0], a), sub(B[k]["pos"][n - 1], b)) for k in B) / len(B) / motion["hip"]


# ---------------------------------------------------------------- 2 pulls back before the strike

def chest_yaw(motion, i):
    d = sub(motion["bones"]["LeftUpperArm"]["pos"][i], motion["bones"]["RightUpperArm"]["pos"][i])
    return math.degrees(math.atan2(-d[2], d[0]))


def pull_back(motion, hit):
    """How much further from the pose at the hit the body gets before it than it was at the start.
    -> {"hand": m, "hips": m, "chest": degrees} (metres of a hero whose hips are 1 m up)"""
    B, scale = motion["bones"], 1 / motion["hip"]
    hit = max(1, min(int(hit), frames(motion) - 1))

    def excess(signal, gap):
        end = signal(hit)
        return max(gap(signal(i), end) for i in range(hit + 1)) - gap(signal(0), end)

    def turn(a, b):
        return abs((a - b + 180) % 360 - 180)
    hand = max(excess(lambda i, h=h: sub(B[h]["pos"][i], B["Hips"]["pos"][i]), math.dist) for h in ("RightHand", "LeftHand"))
    return {"hand": hand * scale, "hips": excess(lambda i: sub(B["Hips"]["pos"][i], mid_feet(motion, i)), math.dist) * scale,
            "chest": excess(lambda i: chest_yaw(motion, i), turn)}


def pulled(back):
    return [k for k in ("hips", "chest", "hand") if back[k] >= L["back_" + k]]


# ---------------------------------------------------------------- 4 face clear, 6 arms outside the body

def face_centre(motion, i):
    head, neck = motion["bones"]["Head"]["pos"][i], motion["bones"]["Neck"]["pos"][i]
    return along(neck, head, 1 + L["face_up"])


def arm_points(motion, side, i):
    """Spots along one arm, the fingers included. The last four are the hand."""
    B = motion["bones"]
    arm, low, hand = (B[side + x]["pos"][i] for x in ("UpperArm", "LowerArm", "Hand"))
    size = math.dist(low, hand) or 1.0
    if side in motion.get("tips", {}):
        tip = motion["tips"][side][i]
    else:    # no finger bones: straight on from the forearm
        tip = [h + (h - e) / size * L["fingers"] * motion["hip"] for h, e in zip(hand, low)]
    return [along(a, b, u / 4) for a, b in ((arm, low), (low, hand), (hand, tip)) for u in range(1, 5)]


def covers_face(motion, i, view, cameras=None):
    """-> "Right", "Left" or None: the arm that stands between the camera and the face in picture i.
    cameras: where the battle's camera stands in every picture (sheet.gd --cam-out); without them the view is a fixed one."""
    d = L["views"][view]
    size = math.hypot(*d)
    d = [x / size for x in d]
    face, r = face_centre(motion, i), L["face_radius"] * motion["hip"]
    # the camera of the pictures (sheet.gd): it looks at half the character's height from 2.9 heights away
    height = motion["bones"]["Head"]["pos"][0][1] * 1.1
    cam = [x * height * 2.9 for x in d]
    cam[1] += height * 0.5
    if cameras and view == "battle":
        cam = cameras[min(i, len(cameras) - 1)]
    way = sub(cam, face)
    far = math.hypot(*way)
    way = [x / far for x in way]
    for side in ("Right", "Left"):
        for k, p in enumerate(arm_points(motion, side, i)):
            wide = r + (L["hand_half"] * motion["hip"] if k >= 8 else 0.0)    # a spread hand is wider than an arm
            v = sub(p, face)
            near = sum(x * y for x, y in zip(v, way))    # how far in front of the face
            if 0 < near < far and math.hypot(*[x - near * y for x, y in zip(v, way)]) * far / (far - near) < wide:
                return side
    return None


def to_line(p, a, b):
    ab, ap = sub(b, a), sub(p, a)
    u = max(0.0, min(1.0, sum(x * y for x, y in zip(ap, ab)) / (sum(x * x for x in ab) or 1.0)))
    return math.dist(p, along(a, b, u))


def in_body(motion, i):
    """-> "Right", "Left" or None: the hand or forearm that is inside the trunk in picture i."""
    B, r = motion["bones"], L["torso_radius"] * motion["hip"]
    spine = [B[k]["pos"][i] for k in TORSO]
    for side in ("Right", "Left"):
        low, hand = B[side + "LowerArm"]["pos"][i], B[side + "Hand"]["pos"][i]
        if any(to_line(along(low, hand, u), a, b) < r for u in (0.5, 0.75, 1.0) for a, b in zip(spine, spine[1:])):
            return side
    return None


def longest(found):
    """found: one value or None per picture -> (longest time in a row in seconds, its middle picture, the value there)"""
    spans = mc.runs([x is not None for x in found])
    if not spans:
        return 0.0, 0, None
    a, b = max(spans, key=lambda s: s[1] - s[0])
    m = (a + b) // 2
    return (b - a + 1) / F, m, found[m]


def face_covered(motion, cameras=None):
    """-> (seconds, picture, arm, view) of the longest time the face is hidden, over both views"""
    out = (0.0, 0, None, "front")
    for view in L["views"]:
        t, i, side = longest([covers_face(motion, i, view, cameras) for i in range(frames(motion))])
        if t > out[0]:
            out = (t, i, side, view)
    return out


# ---------------------------------------------------------------- 5 feet on the floor

def planted_pieces(where, kicking):
    """[(first picture, end, kicking foot)] of the planted rows. The change out of a row where the feet are up (a run, a leap)
    into a planted one, and into such a row again, is not counted."""
    out, grace = [], L["floor_change_frames"]
    for i, b in enumerate(where.beats):
        if b["feet"] != "planted":
            continue
        a, z = round(where.sec(b["a"]) * F), round(where.sec(b["b"]) * F)
        if i and where.beats[i - 1]["feet"] != "planted":
            part, change = where.part(where.sec(b["a"])) if where.spans else (0, False)
            a = max(a + grace, round(where.spans[part][2] * F) if change else 0)
        if i + 1 < len(where.beats) and where.beats[i + 1]["feet"] != "planted":
            z -= grace
        out.append((a, z, kicking.get(b.get("lead"))))
    return out


def off_floor(motion, pieces):
    """pieces: [(first picture, end)] or [(first, end, kicking foot "Left"|"Right"|None)] where the feet are planted. -> (metres up or minus metres down, foot, picture):
    the worst a whole foot (heel and toe) leaves the floor it stood on in picture 0."""
    worst, scale = (0.0, "Right", 0), 1 / motion["hip"]
    for side in ("Left", "Right"):
        ankle = motion["bones"][side + "Foot"]["pos"]
        toe = motion["bones"].get(side + "Toes", motion["bones"][side + "Foot"])["pos"]
        for a, b, *kicks in pieces:
            if side in kicks:
                continue    # the foot that kicks is in the air on purpose: only the other one must stand
            for i in range(max(a, 0), min(len(toe), b)):
                up, down = min(ankle[i][1] - ankle[0][1], toe[i][1] - toe[0][1]), toe[i][1] - toe[0][1]
                far = up if up > -down else min(down, 0.0)
                if abs(far * scale) > abs(worst[0]):
                    worst = (far * scale, side, i)
    return worst


# ---------------------------------------------------------------- what to change

class Files:
    """Where a picture of the finished clip comes from, to name the file and key to change."""

    def __init__(self, move, move_file, recipes, where):
        self.parts, self.move_file, self.recipes, self.where = move["parts"], move_file, recipes, where    # recipes: {name: (path, dict)}

    def part(self, t):
        """-> (part index, recipe (path, dict) or None, seconds into that part)"""
        i, _ = self.where.part(t) if self.where.spans else (0, False)
        start = self.where.spans[i][0] if self.where.spans else 0.0
        end = self.where.spans[i][1] if self.where.spans else t
        return i, self.recipes.get(self.parts[i]["clip"]), min(t, end) - start

    def arm(self, t, side, axis, by):
        """The fix for one arm at a second: the recipe keys around it, or the cut of the clip."""
        i, recipe, local = self.part(t)
        bone = "%s_UpperArm" % side[0]
        times = [k[0] for k in recipe[1]["keys"].get(bone, [])] if recipe else []
        if times:
            before = max([x for x in times if x <= local], default=times[0])
            after = [x for x in times if x >= local] or [times[-1]]
            picked = sorted({before, *after})
            return "in %s, %s %d on %s of %s on the keys at %s s." % (recipe[0], "add" if by > 0 else "subtract", abs(by), axis, bone,
                                                                     " and ".join("%g" % x for x in picked))
        return self.cut(i, "to", -0.1)

    def cut(self, i, key, by):
        p = self.parts[i]
        old = p.get(key, 0.0 if key == "from" else None)
        if old is None:
            return "in %s, add \"to\" to part %d, 0.1 s before the end of its clip." % (self.move_file, i + 1)
        return "in %s, \"%s\": %.2f on part %d (now %.2f)." % (self.move_file, key, max(old + by, 0.0), i + 1, old)


def say(out, n, question, ok, why):
    out.append("ANSWER %d %s: %s (%s)" % (n, question, ok, why))


def level(check):
    return "FAIL" if check in L["fail"] else "WARN"


def settle(out, check, fix):
    """A "no": a fault that fails the run says what to change; any other is told as a note, never as a task."""
    if level(check) == "FAIL":
        out[-1] += " FIX: " + fix
    else:
        out[-1] = "NOTE (nothing to do): " + out[-1]


def answers(motion, moment, files, idle, weapon="none", cameras=None):
    """-> ([ANSWER lines], [(level, text)]). idle: the skin's idle clip as imported/<name>, or None.
    cameras: where the battle's camera stands, 60 times a second (see covers_face)."""
    out, problems, where = [], [], files.where
    attack = moment in mc.C["strike_moments"]

    apart = ends_apart(motion) * 100
    wrong = [i for i in (0, len(files.parts) - 1) if idle and len(files.parts) > 1 and files.parts[i]["clip"] != idle]
    ok = not wrong and (moment in L["ends_elsewhere"] or apart <= L["ends_apart"] * 100)
    say(out, 1, "starts and ends like the idle", "yes" if ok else "no", "part %d is not the idle" % (wrong[0] + 1) if wrong
        else "the last picture is %.0f cm from the first, up to %.0f is fine" % (apart, L["ends_apart"] * 100))
    if wrong:
        problems.append((level("idle"), "the move does not start and end in the idle.  Fix: in %s, \"clip\": \"%s\" on part %d." % (files.move_file, idle, wrong[0] + 1)))
    elif not ok:
        problems.append((level("idle"), "the last picture is not the first one again.  Fix: in %s, \"blend\": %.2f on part %d."
                         % (files.move_file, float(files.parts[-2].get("blend", 0.15)) + 0.1 if len(files.parts) > 1 else 0.3, max(len(files.parts) - 1, 1))))
    if not ok:
        settle(out, "idle", problems[-1][1].partition("Fix: ")[2])

    strikes = [b for b in where.beats if b["verb"] in ("strike", "toss")]
    if not (attack and strikes) or gw.gentle(strikes[0]):
        say(out, 2, "pulls back before the strike", "not asked", "the hand only lets something go" if attack and strikes else "no strike in this move")
    else:
        hit = round(where.sec(strikes[0]["b"]) * F)
        back = pull_back(motion, hit)
        got = pulled(back)
        words = {"hips": "hips %.0f cm" % (back["hips"] * 100), "chest": "chest %.0f degrees" % back["chest"], "hand": "hand %.0f cm" % (back["hand"] * 100)}
        say(out, 2, "pulls back before the strike", "yes" if got else "no", " and ".join(words[k] for k in got) + " away from the hit" if got
            else "%s, %s, %s away from the hit" % (words["hips"], words["chest"], words["hand"]))
        if not got:
            i, recipe, _ = files.part(where.sec(strikes[0]["a"]) - 1 / F)
            keys = recipe[1]["keys"].get("Hips_pos", []) if recipe else []
            fix = ("in %s, subtract 0.04 from the third number (z) of Hips_pos on the keys at %s s." % (recipe[0], " and ".join("%g" % k[0] for k in keys[:2])) if keys
                   else files.cut(i, "from", -0.1))
            problems.append((level("back"), "nothing pulls back before the strike.  Fix: " + fix))
            settle(out, "back", fix)

    if not attack or motion.get("companion_strikes"):
        say(out, 3, "hips and chest show wind-up, hit and hold", "not asked", "his companion strikes, he may stand still" if attack else "no strike in this move")
    else:
        most = mc.body_change(motion)[0]
        ok = "no" if most < mc.C["body_change_fail"] else "yes"
        say(out, 3, "hips and chest show wind-up, hit and hold", ok, "%s%.0f cm between the two most different poses, needs %.0f"
            % ("only a little: " if ok == "yes" and most < mc.C["body_change_warn"] else "", most * 100, mc.C["body_change_fail"] * 100))
        if ok == "no":    # the FIX line for this one comes from move_checks.body_problems too
            out[-1] += " FIX: a gesture: run plan again, it writes the body. Own keys: shift Hips_pos, turn Hips and Chest."

    t, i, side, view = face_covered(motion, cameras)
    ok = t <= L["face_s"]
    name = {"front": "the front", "battle": "the battle's view"}[view]
    say(out, 4, "face clear of arms%s" % ("" if weapon == "none" else " (weapon not measured)"), "yes" if ok else "no",
        "never hidden" if not t else "the %s arm hides it for %.2f s at %.2f s from %s, up to %.2f is fine" % (side.lower(), t, i / F, name, L["face_s"]))
    if not ok:
        problems.append((level("face"), "the %s arm is in front of the face at %.2f s.  Fix: %s" % (side.lower(), i / F, files.arm(i / F, side, "x", L["face_fix_deg"]))))
        settle(out, "face", problems[-1][1].partition("Fix: ")[2])

    kicking = {"L_foot": "Left", "R_foot": "Right"}
    pieces = planted_pieces(where, kicking)
    if not pieces:
        say(out, 5, "feet on the floor when planted", "not asked", "no planted beat")
    else:
        far, foot, i = off_floor(motion, pieces)
        ok = abs(far) <= L["floor_m"]
        say(out, 5, "feet on the floor when planted", "yes" if ok else "no", "they never leave it" if abs(far) < 0.005
            else "the %s foot is %.0f cm %s at %.2f s, up to %.0f is fine" % (foot.lower(), abs(far) * 100, "up" if far >= 0 else "under the floor", i / F, L["floor_m"] * 100))
        if not ok:
            n, recipe, _ = files.part(i / F)
            keys = recipe[1]["keys"] if recipe else {}
            if recipe and "legs" not in files.parts[n] and idle:
                fix = "in %s, add \"legs\": \"%s\" to part %d." % (files.move_file, idle, n + 1)
            elif "%s_FootPos" % foot[0] in keys:
                fix = "in %s, set the second number (y) of %s_FootPos to 0 on every key." % (recipe[0], foot[0])
            else:
                fix = files.cut(n, "to", -0.1)
            row = where.beat(i / F)
            problems.append((level("floor"), "%sthe %s foot leaves the floor or goes under it at %.2f s.  Fix: %s" % ("beat %s: " % row["label"] if row else "", foot.lower(), i / F, fix)))
            settle(out, "floor", fix)

    t, i, side = longest([in_body(motion, i) for i in range(frames(motion))])
    ok = t <= L["inside_s"]
    say(out, 6, "arms outside the body%s" % ("" if weapon == "none" else " (weapon not measured)"), "yes" if ok else "no",
        "never inside" if not t else "the %s arm is inside for %.2f s at %.2f s, up to %.2f is fine" % (side.lower(), t, i / F, L["inside_s"]))
    if not ok:
        by = -L["inside_fix_deg"] if side == "Right" else L["inside_fix_deg"]
        problems.append((level("inside"), "the %s hand or forearm is inside the body at %.2f s.  Fix: %s" % (side.lower(), i / F, files.arm(i / F, side, "z", by))))
        settle(out, "inside", problems[-1][1].partition("Fix: ")[2])
    return out, problems

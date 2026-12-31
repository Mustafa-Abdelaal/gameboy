#!/usr/bin/env python3
"""tools/anim/move.sh <id> watch <form>: the move in the real battle, seen by the camera the player gets.

  move.sh <id> watch pipeline/<id>/forms/<Name>.form.md [--out picture.png]
  move.sh <id> watch basic|light|heavy                  the same for a move without a form
  ... --enemy <enemy id>                                against that enemy of content/enemies instead of the dummy

Plays the wired move in an invisible battle (game/battle/move_watch_probe.gd), writes one picture of about 16
moments (each with its frame, 60 a second and 0 = the hit, and the beat it is in) and prints ANSWER lines measured
from where the camera, the hero and the enemy were on every frame. Limits: move_limits.json ("watch").
A form is judged on what its M rows ask for: a view over the shoulder is not failed for a hidden face. A value nobody
asked for is printed as "not asked". A hero who hits with a blade, a fist or a foot is also asked whether he reaches
and touches the enemy, stays in the picture, keeps planted feet still and comes home; what could not be measured is
printed as "CANNOT SAY" and is never a PASS. Every "no" names its M row and one suggestion for the person who wrote the form;
the form itself is never changed here. A move without a form is judged on everything but the framing.
Exit code: 0 no answer is no, 1 at least one no, 2 could not run.
"""
import argparse
import json
import math
import os
import re
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import camera_pick  # noqa: E402
import check_form  # noqa: E402
import corrections  # noqa: E402
import find_clip as fc  # noqa: E402
import hit_clock  # noqa: E402
import move  # noqa: E402
import travel  # noqa: E402
import wire_move  # noqa: E402

L = fc.LIMITS["watch"]
ROOT = move.ROOT
HIGH = 1080.0
KINDS = ("basic", "light", "heavy")
CHAINS = (("torso_radius", ("Hips", "Spine", "Chest", "Neck")), ("head_radius", ("Neck", "Head")),
          ("arm_radius", ("LeftUpperArm", "LeftLowerArm", "LeftHand")), ("arm_radius", ("RightUpperArm", "RightLowerArm", "RightHand")),
          ("leg_radius", ("LeftUpperLeg", "LeftLowerLeg", "LeftFoot")), ("leg_radius", ("RightUpperLeg", "RightLowerLeg", "RightFoot")))


# ---------------------------------------------------------------- geometry

def sub(a, b):
    return [x - y for x, y in zip(a, b)]


def dot(a, b):
    return sum(x * y for x, y in zip(a, b))


def degrees_between(a, b):
    n = math.hypot(*a) * math.hypot(*b)
    return math.degrees(math.acos(max(-1.0, min(1.0, dot(a, b) / n)))) if n else 0.0


def on_screen(camera, point, aspect):
    """-> (x, y, pixels per metre there). x and y run from -1 to 1 inside the picture; None behind the camera."""
    d = sub(point, camera["at"])
    depth = -dot(d, camera["back"])
    if depth <= 0.05:
        return None
    half = depth * math.tan(math.radians(camera["fov"]) / 2)
    return dot(d, camera["right"]) / (half * aspect), dot(d, camera["up"]) / half, HIGH / 2 / half


def inside(spot):
    return spot is not None and abs(spot[0]) <= L["edge"] and abs(spot[1]) <= L["edge"]


def gap(p, q, a, b):
    """Shortest distance between the line pieces p-q and a-b."""
    u, v, w = sub(q, p), sub(b, a), sub(p, a)
    uu, uv, vv, uw, vw = dot(u, u), dot(u, v), dot(v, v), dot(u, w), dot(v, w)
    den = uu * vv - uv * uv
    s = max(0.0, min(1.0, (uv * vw - vv * uw) / den)) if den > 1e-9 else 0.0
    t = max(0.0, min(1.0, (uv * s + vw) / vv)) if vv > 1e-9 else 0.0
    s = max(0.0, min(1.0, (uv * t - uw) / uu)) if uu > 1e-9 else 0.0
    return math.dist([p[i] + u[i] * s for i in range(3)], [a[i] + v[i] * t for i in range(3)])


def blocked(eye, point, bones, scale, skip=()):
    """Does this body stand between the eye and the point?"""
    for radius, chain in CHAINS:
        if chain[-1] in skip:
            continue
        here = [bones[b] for b in chain if b in bones]
        if any(gap(eye, point, a, b) < L[radius] * scale for a, b in zip(here, here[1:])):
            return True
    return False


def head_of(body, height):
    b = body["bones"].get("Head")
    return [b[0], b[1] + L["head_m"] / 2 * height / L["tall"], b[2]] if b else [body["feet"][0], body["feet"][1] + height * 0.92, body["feet"][2]]


def hero_angle(row, facing):
    """Degrees between where the hero looks at the enemy and where the camera is: 0 = the front, 180 = behind."""
    d = sub(row["camera"]["at"], row["hero"]["feet"])
    return degrees_between([d[0], 0, d[2]], [facing[0], 0, facing[2]])


def side_word(angle):
    return "front" if angle <= L["front_deg"] else "side" if angle <= L["behind_deg"] else "behind"


# ---------------------------------------------------------------- what the camera shows

def hand_at(row, data, name):
    """-> (pixels, why it cannot be seen or "")"""
    scale, bones = data["hero_height"] / L["tall"], row["hero"]["bones"]
    if name not in bones:
        return 0, "the body has no bone %s" % name
    eye, at = row["camera"]["at"], bones[name]
    spot = on_screen(row["camera"], at, data["aspect"])
    size = spot[2] * L["hand_m"] * scale if spot else 0
    if not inside(spot):
        return size, "it is outside the picture"
    back = math.dist(eye, at)
    near = [a + (b - a) * min(1.0, L["own_hand"] * scale / back) for a, b in zip(at, eye)]    # the forearm behind the hand hides nothing
    if blocked(eye, near, bones, scale, (name,)):
        return size, "the body is in front of it"
    return size, "" if size >= L["hand_px"] else "it is too small"


COVERED = "the hat, the hair or an arm covers the eyes"


def face_at(row, data):
    head = head_of(row["hero"], data["hero_height"])
    spot = on_screen(row["camera"], head, data["aspect"])
    size = spot[2] * L["head_m"] * data["hero_height"] / L["tall"] if spot else 0
    turned = degrees_between(row["hero"]["face"], sub(row["camera"]["at"], head))
    why = "" if inside(spot) else "outside the picture"
    if not why and turned > L["face_deg"]:
        why = "turned away"
    if not why and row.get("head", {}).get("eyes", 1.0) < L["seen_part"]:
        why = COVERED
    if not why and size < L["head_px"]:
        why = "too small"
    return size, turned, why


def enemy_at(row, data):
    """-> (pixels tall, inside the picture, share of it the hero covers)"""
    feet, tall = row["enemy"]["feet"], data["enemy_height"]
    middle = [feet[0], feet[1] + tall / 2, feet[2]]
    spot = on_screen(row["camera"], middle, data["aspect"])
    if spot is None:
        return 0, False, 0.0
    seen = all(inside(on_screen(row["camera"], [feet[0], feet[1] + tall * h, feet[2]], data["aspect"])) for h in (0.4, 0.95))
    right, hits, n = row["camera"]["right"], 0, 0
    for h in (0.15, 0.35, 0.55, 0.75, 0.92):
        for w in (-0.12, 0.0, 0.12):
            p = [feet[0] + right[0] * w * tall, feet[1] + tall * h, feet[2] + right[2] * w * tall]
            n += 1
            hits += blocked(row["camera"]["at"], p, row["hero"]["bones"], data["hero_height"] / L["tall"]) and not row["hero"]["hidden"]
    return spot[2] * tall, seen, hits / n


def steadiness(rows, cuts=()):
    """-> dict of the worst (value, frame) of one game frame (1/30 s) to the next. cuts: timeline frames of the cuts the form asks for."""
    worst = {"speed_ms": (0, 0), "turn_deg": (0, 0), "fov_deg": (0, 0), "roll_deg": (0, 0)}
    for i, row in enumerate(rows):
        c = row["camera"]
        now = {"roll_deg": abs(math.degrees(math.asin(max(-1.0, min(1.0, c["right"][1])))))}
        if i and not any(c - 0.01 <= row["frame"] <= c + CUT_SHOWS for c in cuts):
            b = rows[i - 1]["camera"]
            now.update(speed_ms=math.dist(c["at"], b["at"]) * 30, turn_deg=degrees_between(c["back"], b["back"]), fov_deg=abs(c["fov"] - b["fov"]))
        for k, v in now.items():
            if v > worst[k][0]:
                worst[k] = (v, row["frame"])
    return worst


def nearest(rows, frame):
    return next((r for r in rows if r["frame"] >= frame - 0.01), rows[-1])


def acting_hand(rows, name, hit):
    """The hand the form names, else the one further toward the enemy at that moment."""
    if name:
        return name
    row, facing = nearest(rows, hit), None
    facing = sub(row["enemy"]["feet"], row["hero"]["feet"])
    bones = row["hero"]["bones"]
    return max((h for h in ("RightHand", "LeftHand") if h in bones), key=lambda h: dot(sub(bones[h], row["hero"]["feet"]), facing), default="RightHand")


def hand_middle(bones, name):
    """The middle of the open hand: past the wrist, the way the forearm points."""
    arm = bones.get(name.replace("Hand", "LowerArm"))
    if not arm:
        return bones[name]
    n = math.dist(arm, bones[name]) or 1.0
    return [w + (w - e) / n * L["hand_m"] / 2 for w, e in zip(bones[name], arm)]


def before_mouth(row, data, name):
    """What stands between the camera and the mouth: "the hand", "the prop" or "". The game measures her own body on
    the real mesh (`mouth`); a ball for the hand is only the stand-in for a body it cannot measure."""
    scale, eye = data["hero_height"] / L["tall"], row["camera"]["at"]
    head = row["hero"]["bones"].get("Head")
    if not head:
        return ""
    mouth = [h + f * L["mouth_out"] * scale for h, f in zip(head, row["hero"]["face"])]
    mouth[1] += L["mouth_up"] * scale
    measured = row.get("head", {}).get("mouth")
    if measured is not None and measured < L["seen_part"]:
        return "the hand, the hat or the hair"
    balls = [("the hand", hand_middle(row["hero"]["bones"], name), L["hand_m"] / 2 * scale)] if measured is None and name in row["hero"]["bones"] else []
    if row.get("thing") and row.get("thing_m"):
        balls.append(("the prop", row["thing"], row["thing_m"] / 2))
    for what, at, radius in balls:
        if math.dist(eye, at) < math.dist(eye, mouth) and gap(eye, mouth, at, at) < radius + L["mouth_m"] / 2 * scale:
            return what
    return ""


def cut_at(row, who, data):
    """The edges of the picture that cut this body (hair, hat and cloth counted), as words; "" = whole."""
    points = row[who].get("all") or list(row[who]["bones"].values())
    if not points:
        points = [[row[who]["feet"][0], row[who]["feet"][1] + data[who + "_height"] * h, row[who]["feet"][2]] for h in (0, 0.5, 1)]
    out = set()
    for p in points:
        p = [p[0], max(p[1], 0.0), p[2]]    # the floor hides what hangs below it: that is not cut by the edge
        spot = on_screen(row["camera"], p, data["aspect"])
        if spot is None:
            return "is behind the camera"
        pad = L["skin_m"] * spot[2] / (HIGH / 2)    # the bones run inside the body
        x, y = abs(spot[0]) + pad / data["aspect"], abs(spot[1]) + pad
        if x > L["body_edge"]:
            out.add("left" if spot[0] < 0 else "right")
        if y > L["body_edge"]:
            out.add("bottom" if spot[1] < 0 else "top")
    return "is cut at the " + " and ".join(sorted(out)) if out else ""


def head_cut(row, data):
    """How far the head with its hat and hair reaches: 1 = the edge of the picture. 0 = not measured."""
    spots = [on_screen(row["camera"], p, data["aspect"]) for p in row.get("head", {}).get("reach", [])]
    return max((9.0 if s is None else max(abs(s[0]), abs(s[1])) for s in spots), default=0.0)


def meant_cuts(camera, own, gone=()):
    """The frames where the picture jumps on purpose: a `cut` row, the way back after a shot of its own or while the hero is not seen
    (gone: his `vanish` rows as (from, to)), and a shot whose move says "cuts"."""
    return [int(m[0].split(">")[0]) for m, before in zip(camera, [None] + camera)
            if m[2] == "cut" or m[2] == "return" and (before in own or any(a <= int(m[0].split(">")[0]) <= b for a, b in gone)) or m in own and re.search(r"\bcuts?\b", m[3])]


def asked(form_rows):
    """What a form's M rows ask of the camera -> {answer: the M row it comes from}, plus "angle" (from, to) and "head_px"."""
    text = lambda m: "M | " + " | ".join(m)
    moving = [m for m in form_rows["M"] if m[2] in camera_pick.MOVING]
    home = next((m for m in form_rows["M"] if m[2] == "return"), None)
    out = {"home": text(home) if home else "no M row `neutral return`"}
    if not moving:
        return dict(out, **{k: "no M row that moves the camera" for k in ("jump", "enemy", "covered", "enemy_cut")})
    first = moving[0]
    words, wants = " ".join(first[3:]).lower(), L["asks"][first[1]]
    out.update({k: text(first) for k in wants["see"]}, jump=text(first))
    if any(re.search(r"\b%s\b" % w, words) for w in L["face_words"]):
        out.update({k: text(first) for k in ("side", "face", "mouth")})
    if "face" in out and wants.get("head_px"):
        out.update(size=text(first), head_cut=text(first), head_px=wants["head_px"])
    if "three-quarter" in words or "three quarter" in words:
        out.update(view=text(first), angle=L["three_quarter"])
    showing = [m for m in form_rows["M"] if m[2] in camera_pick.MOVING or m[2] == "cut"]
    at_hit = [m for m in showing if camera_pick.start(m) <= 0][-1:] or [first]
    out.update({k: text(at_hit[0]) for k in ("enemy", "covered", "middle", "enemy_cut", "flight", "opens")})
    if at_hit[0][1] == "wide" and at_hit[0][2] == "cut":      # it shows the arena, not the enemy
        out["enemy_px"] = L["enemy_px_wide"]
    if at_hit[0][1] in ("wide", "low_wide", "neutral") or "both" in " ".join(at_hit[0][3:]).lower():
        out["hero_cut"] = text(at_hit[0])
    return out


def form_frames(data):
    """-> what turns a timeline frame into the frame the form counts (60 a second, 0 = the main hit)."""
    return data.get("form") or (lambda f: round((f - data["contact"]) * 60 / data["fps"]))


CUT_SHOWS = 2.01     # timeline frames after its cue a cut is on the screen


TURN_FACE = ("in the F row that runs then write `camera` as the place to look at; does it say `camera` already, the clip turns the body away: "
             "take other seconds or another clip in the A row that runs then, or film from the side the body turns to (M row `low_wide | cut | still | from his right side`)")


def reactions(data, shots):
    """The shots of her or his face that the form adds: is there really a face to read? shots: [dict(row, a, b, faces)], a to b the
    timeline frames the camera stands there, faces = the words of the F rows shown in it; front: the row says `from the front`; thing: the
    prop the row names; hand: (bone, timeline frame) of a release inside the shot. -> answers like those of answers()"""
    out, form = [], form_frames(data)
    for s in shots:
        rows = [r for r in data["rows"] if s["a"] + CUT_SHOWS <= r["frame"] <= s["b"] - 0.01]
        where = "face shot %d to %d" % (form(s["a"]), form(s["b"]))

        def add(key, question, ok, why, fix):
            out.append(dict(key=key, question="%s: %s" % (where, question), ok=bool(ok), why=why, fix=fix, row=s["row"]))
        if not rows:
            add("shot", "it is on the screen", False, "no frame of it was seen", "give the M row 30 frames or more")
            continue
        found = [face_at(r, data) for r in rows]
        bad = [(form(r["frame"]), f[2]) for r, f in zip(rows, found) if f[2]]
        add("shot_eyes", "the eyes can be seen", len(bad) <= len(rows) * (1 - L["shot_share"]),
            "%s, frames %d to %d" % (bad[0][1], bad[0][0], bad[-1][0]) if bad else "on all its frames",
            TURN_FACE + "; is an arm in front, write `beside the waist` in the A row that runs then")
        hidden = [(form(r["frame"]), before_mouth(r, data, "")) for r in rows]
        hidden = [h for h in hidden if h[1]]
        add("shot_mouth", "nothing is in front of the mouth", len(hidden) <= len(rows) * (1 - L["shot_share"]),
            "%s, frames %d to %d" % (hidden[0][1], hidden[0][0], hidden[-1][0]) if hidden else "free on all its frames", "write `beside the waist` for that hand in the A row that runs then")
        if s.get("front"):
            turned = sorted(f[1] for f in found)[len(found) // 2]
            add("shot_front", "the face looks to the camera", turned <= L["front_face_deg"], "turned %.0f degrees away, at most %d" % (turned, L["front_face_deg"]), TURN_FACE)
        if s.get("thing"):
            held = [r for r in rows if r.get("thing") and r.get("verb") not in (None, "fly", "fade", "burst")]
            shown = sum(inside(on_screen(r["camera"], r["thing"], data["aspect"])) for r in held) / max(1, len(held))
            add("shot_thing", "the %s is in the picture with the face" % s["thing"], shown >= L["shot_share"], "on %.0f%% of its %d frames" % (shown * 100, len(held)),
                "is it larger than 0.5 m, write `the %s beside her` in the M row; else let the P row hold it at the hand that is nearer to the camera" % s["thing"])
        if s.get("hand"):
            size, hidden_by = hand_at(nearest(data["rows"], s["hand"][1]), data, s["hand"][0])
            add("shot_hand", "the hand that lets go can be seen", not hidden_by, "%s, %.0f pixels%s" % (s["hand"][0], size, ", " + hidden_by if hidden_by else ""),
                "write `waist to hat` in the M row instead of `close-up`; still a no: write `beside the waist` in the A row of the release")
        least = min(f[0] for f in found)
        add("shot_size", "the face is large enough", least >= L["asks"]["face"]["head_px"], "%.0f pixels tall, at least %d" % (least, L["asks"]["face"]["head_px"]), "write `close-up` in the M row")
        white = [r["burnt"] for r in rows if "burnt" in r]
        add("shot_light", "the face is not burnt out", white and max(white) <= L["burnt_share"], "%.0f%% of it plain white, at most %.0f%%" % (max(white) * 100, L["burnt_share"] * 100) if white else "no picture of it was taken",
            "end the light effect earlier, or start the shot later")
        for word in s["faces"]:
            id_ = data.get("words", {}).get(word, word)
            seen = sum(r.get("expression") == id_ and not f[2] for r, f in zip(rows, found)) * 60 / data["fps"]
            add("shot_face", "'%s' can be read" % word, seen >= L["read_face"], "shown for %d frames of 60 a second, at least %d" % (seen, L["read_face"]), "let the F row and the M row overlap longer")
    return out


def turned_from(row):
    """Degrees his chest is turned away from the camera, seen from above (0 = frontal, 180 = his back), or None: no shoulders measured."""
    bones = row["hero"]["bones"]
    if not {"LeftUpperArm", "RightUpperArm", "Chest"} <= set(bones):
        return None
    across, eye = sub(bones["LeftUpperArm"], bones["RightUpperArm"]), sub(row["camera"]["at"], bones["Chest"])
    return degrees_between([-across[2], 0, across[0]], [eye[0], 0, eye[2]])


def fills(row, data):
    """The share of the picture's height the part of him that is in the picture takes."""
    spots = [on_screen(row["camera"], p, data["aspect"]) for p in row["hero"].get("all") or row["hero"]["bones"].values()]
    ys = [max(-1.0, min(1.0, s[1])) for s in spots if s]
    return (max(ys) - min(ys)) / 2 if ys else 0.0


def pose_rows(M, blow):
    """The M rows that show the hero himself before the blow sets off, so his pose must be read -> [(row, from, to)] in form frames.
    Not a shot of his face (reactions asks those), of the enemy, from the back, or one that runs along with him (hero_in and run_in ask those)."""
    out, camera = [], [m for m in M if m[2] not in ("shake", "still")]
    for m, after in zip(camera, camera[1:] + [None]):
        a = camera_pick.start(m)
        end = min(blow, camera_pick.start(after)) if after else blow
        if m[1] in L["pose_shots"] and m[2] in ("cut", "push", "pull") and not re.search(r"\bbehind (him|her)\b|from behind|from the back", " ".join(m[3:]).lower()):
            a = a if m[2] == "cut" else a + L["pose_there"] if m is camera[0] else int(m[0].split(">")[1])
            out += [(m, a, end)] if a < end else []
    return out


def poses(data, shots):
    """The shots of his whole pose before the blow: is it seen? shots: [dict(row, a, b)], a to b in timeline frames. -> like reactions()"""
    out, form = [], form_frames(data)
    for s in shots:
        rows = [r for r in data["rows"] if s["a"] + CUT_SHOWS <= r["frame"] <= s["b"] - 0.01 and not r["hero"]["hidden"]]
        if not rows:
            continue
        where = "pose shot %d to %d" % (form(s["a"]), form(s["b"]))

        def add(key, question, bad, fix):
            """bad: [(form frame, what is wrong)]"""
            out.append(dict(key=key, question="%s: %s" % (where, question), ok=len(bad) <= len(rows) * (1 - L["shot_share"]), fix=fix, row=s["row"],
                            why="%s, frames %d to %d" % (bad[len(bad) // 2][1], bad[0][0], bad[-1][0]) if bad else "on all its frames"))
        bad = []
        for r in rows:
            chest = turned_from(r)
            if chest is None or chest > L["behind_deg"]:
                bad.append((form(r["frame"]), "his chest could not be measured" if chest is None else "his chest is turned %.0f degrees away, at most %d" % (chest, L["behind_deg"])))
        add("shot_turned", "his body is seen from the front or the side", bad, "the clip turns him away from this camera: film him from the side he turns to, M row "
            "`low_wide | cut | still | from his right side` (every camera at the hero stands on his right); still a no: take other seconds or another clip in the A row that runs then")
        bad = []
        for r in rows:
            bones, share, cut, head = r["hero"]["bones"], fills(r, data), cut_at(r, "hero", data), face_at(r, data)[0]
            lost = [n for n in ("Head", "Chest", "Hips", "RightHand", "LeftHand") if n in bones and not inside(on_screen(r["camera"], bones[n], data["aspect"]))]
            least = L["pose_head_px"]
            why = "the %s is outside the picture" % " and the ".join(lost) if lost else "he %s and still fills only %.0f%% of its height, at least %.0f%%" % (cut, share * 100, L["pose_share"] * 100) if cut and share < L["pose_share"] \
                else "his head is %.0f pixels tall, at least %d" % (head, least) if head < least else ""
            bad += [(form(r["frame"]), why)] if why else []
        add("shot_pose", "head, chest, hips and hands are in the picture, large enough", bad,
            "write the M row as `low_wide | cut | still | from his right side`: that camera follows his hips, the others aim where he stood upright")
    return out


CARRY = ("hand", "face", "size", "mouth", "enemy", "covered", "middle", "flight", "opens",
         "reach", "touch", "in_front", "hero_in", "run_in", "slide", "glide", "back")    # with every answer about a face shot: a no here and the idea is not seen, so no PASS
FREE = ("side", "hand", "face", "enemy", "covered", "flight", "jump", "home")    # what a move without a form is judged on


def answers(data, start=0.0, release=None, hand=None, ask=None, there=None, until=None, cuts=(), away=(), thing="thrown thing"):
    """thing: what the form calls the prop. data: the probe's file. start, release: timeline frames (0 = the move's start). ask: asked(rows), None = no form.
    there: the frame the opening shot is complete; until: the frame another shot takes over; cuts: the frames of the cuts; away: (from, to) of the shots of her face, which show nothing that flies. -> [dict: key, question, ok (None = not asked), why, fix, row]"""
    rows, contact = data["rows"], data["contact"]
    ask = dict.fromkeys(FREE, "") if ask is None else ask
    main = data.get("main", contact)    # the hit the form counts from; contact is the first one
    act = main if release is None else release
    form = form_frames(data)
    span = [r for r in rows if start - 0.01 <= r["frame"] <= act + 0.01 and not r["hero"]["hidden"]] or [nearest(rows, act)]
    shot = [r for r in span if r["frame"] >= min(act, start if there is None else there) - 0.01] or span[-1:]
    shot = [r for r in shot if until is None or r["frame"] < until] or shot[:1]
    at, hit = nearest(rows, act), nearest(rows, main)
    if any(abs(c - main) < CUT_SHOWS for c in cuts):    # the shot that shows the hit begins with it
        hit = nearest(rows, main + CUT_SHOWS)
    moment = "release" if release is not None else "hit"
    out = []

    def add(key, question, ok, why, fix):
        out.append(dict(key=key, question=question, ok=bool(ok) if key in ask else None, why=why, fix=fix, row=ask.get(key, "")))

    angles = [hero_angle(r, data["facing"]) for r in span]
    seen = sum(a <= L["behind_deg"] for a in angles) / len(angles)
    add("side", "the camera sees the hero from the front or the side while he or she acts", seen >= L["seen_share"],
        "%s: %.0f degrees from the front at the %s, not behind on %.0f%% of the frames" % (side_word(angles[-1]), angles[-1], moment, seen * 100),
        "open with a shot from the front (`hand push`, `face push` or `low_wide push`), or start that row earlier")
    if "angle" in ask:
        low, high = ask["angle"]
        view = [hero_angle(r, data["facing"]) for r in shot]
        first = next((r["frame"] for r, a in zip(span, angles) if low <= a <= high), None)
        add("view", "it is a three-quarter front view from the end of the opening shot to the %s" % moment, all(low <= round(a) <= high for a in view),
            "%.0f to %.0f degrees from the front, asked %d to %d%s" % (min(view), max(view), low, high, "" if first is None else ", reached at frame %d" % form(first)),
            "give the opening row an earlier start, or more frames between the release and the hit")
    name = acting_hand(rows, hand, act)
    size, why = hand_at(at, data, name)
    add("hand", "the hand that acts can be seen at the %s" % moment, not why, "%s, %.0f pixels%s" % (name, size, ", " + why if why else ""),
        "write `out from the body` for that hand in the A row of the %s" % moment)
    faces = [face_at(r, data) for r in span]
    good = sum(not f[2] for f in faces) / len(faces)
    bad = next((f[2] for f in reversed(faces) if f[2]), "")
    under = [form(r["frame"]) for r in shot if face_at(r, data)[2] == COVERED]
    add("face", "the face can be seen while he or she acts", good >= L["face_share"] and not under,
        "%s, frames %d to %d" % (COVERED, under[0], under[-1]) if under else "on %.0f%% of the frames%s" % (good * 100, ", else " + bad if bad else ""),
        "write `chest height` in the first M row, and no `from above`" if under else "write the first M row as `face | cut | still | from the front, waist to hat, her face`")
    out_ = [form(r["frame"]) for r in shot if head_cut(r, data) > L["body_edge"]]
    add("head_cut", "the whole head, hat and hair included, is in the picture until the %s" % moment, not out_,
        "cut by the edge, frames %d to %d" % (out_[0], out_[-1]) if out_ else "whole on all %d frames" % len(shot),
        "ask for a less close opening row (`hand push` instead of `face push`)")
    heads = [face_at(r, data)[0] for r in shot]
    add("size", "the head is large enough to read the face", min(heads) >= ask.get("head_px", L["head_px"]),
        "%.0f to %.0f pixels tall, %.0f at the %s, at least %d" % (min(heads), max(heads), heads[-1], moment, ask.get("head_px", L["head_px"])),
        "write the first M row as `face | cut | still | from the front, waist to hat, her face`")
    hidden = [(form(r["frame"]), before_mouth(r, data, name)) for r in shot]
    hidden = [h for h in hidden if h[1]]
    add("mouth", "nothing is in front of the mouth until the %s" % moment, len(hidden) <= L["mouth_frames"],
        "%s, frames %d to %d" % (hidden[0][1], hidden[0][0], hidden[-1][0]) if hidden else "free on all %d frames" % len(shot),
        "write `beside the waist` for that hand in the A row that runs then")
    tall, inside_, covered = enemy_at(hit, data)
    flying = [form(r["frame"]) for r in rows if r.get("verb") == "fly"]
    follow_row = "write the last M row before the hit as `%d>%d | target | follow | cuts behind the %s, goes with it | the %s, then the whole enemy`, without `from behind` or `from above`" % (
        *((flying[0] + 4, flying[-1] + 2) if len(flying) > 4 else (-30, 0)), thing, thing)
    if data.get("own_hit"):    # nothing flies: he hits by himself
        follow_row = GO_ALONG
    add("enemy", "the enemy is in the picture and large enough at the hit", inside_ and tall >= ask.get("enemy_px", L["enemy_px"]),
        "%.0f pixels tall%s, at least %d" % (tall, "" if inside_ else ", partly outside", ask.get("enemy_px", L["enemy_px"])),
        follow_row)
    spot = on_screen(hit["camera"], [hit["enemy"]["feet"][0], hit["enemy"]["feet"][1] + data["enemy_height"] / 2, hit["enemy"]["feet"][2]], data["aspect"])
    add("middle", "the hit is near the middle of the picture", spot and abs(spot[0]) <= L["middle"], "%.0f%% of the way to the edge, at most %d%%" % (abs(spot[0]) * 100 if spot else 100, L["middle"] * 100), follow_row)
    add("covered", "the hero does not cover the enemy at the hit", covered <= L["cover_share"], "%.0f%% covered" % (covered * 100),
        follow_row)
    for who in ("hero", "enemy"):
        why = "" if hit[who]["hidden"] else cut_at(hit, who, data)
        add(who + "_cut", "the %s is not cut by the edge of the picture at the hit" % who, not why, why or "whole, hair and cloth counted",
            "ask for a wider shot at the hit (`wide follow`)")
    flight = [r for r in rows if r.get("verb") == "fly" and not any(a - 0.01 <= r["frame"] < b + CUT_SHOWS for a, b in away)]
    if flight:
        shown = sum(inside(on_screen(r["camera"], r["thing"], data["aspect"])) for r in flight) / len(flight)
        add("flight", "the thing in flight stays in the picture", shown >= L["flight_share"], "on %.0f%% of its %d frames" % (shown * 100, len(flight)), follow_row)
    opens = [r for r in rows if r.get("verb") in ("open", "hover", "lock", "grow") and r.get("thing") and math.dist(r["thing"], r["enemy"]["feet"]) < math.dist(r["thing"], r["hero"]["feet"])
             and r["frame"] < contact and not any(a - 0.01 <= r["frame"] < b + CUT_SHOWS for a, b in away)]
    if opens:
        both = sum(inside(on_screen(r["camera"], r["thing"], data["aspect"])) and enemy_at(r, data)[1] for r in opens) / len(opens)
        add("opens", "what opens over the enemy is in the picture, and the enemy with it", both >= L["flight_share"], "both on %.0f%% of its %d frames" % (both * 100, len(opens)), follow_row)
    worst = steadiness(rows, cuts)
    over = [k for k, v in worst.items() if v[0] > L[k]]
    units = {"speed_ms": "%.0f metres a second", "turn_deg": "turns %.0f degrees in one picture", "fov_deg": "zoom %.1f degrees in one picture", "roll_deg": "tilts %.0f degrees"}
    add("jump", "the camera moves without a jump", not over,
        ", ".join(units[k] % v[0] + (" at frame %d, too much" % form(v[1]) if k in over else "") for k, v in worst.items()),
        "the camera has too little time: start the first M row earlier, or leave more frames between release and hit")
    end, home = rows[-1]["camera"], data["home"]
    off, turn = math.dist(end["at"], home["at"]), degrees_between(end["back"], home["back"])
    add("home", "the camera is back at the battle view at the end", off <= L["home_m"] and turn <= L["home_deg"], "%.2f m and %.0f degrees off" % (off, turn),
        "add an M row `neutral return` that ends before the last frame")
    return out


def rows_near(rows, frame):
    """The rows of the hit and of the picture before and after it: a blade can pass the body between two pictures."""
    return [r for r in rows if abs(r["frame"] - frame) <= 1.01]


def to_body(row, data, p, q):
    """Metres from the line p-q to the skin of the enemy, 0 = it touches; None = the enemy has no bones to measure to."""
    bones, scale, found = row["enemy"]["bones"], data["enemy_height"] / L["tall"], []
    for radius, chain in CHAINS:
        here = [bones[b] for b in chain if b in bones]
        found += [gap(p, q, a, b) - L[radius] * scale for a, b in zip(here, here[1:])]
    found = found or [gap(p, q, a, a) for a in row["enemy"].get("all", [])]
    return max(0.0, min(found)) if found else None


def weapon_lines(row, lead):
    """What the C row hits with, as lines [(from, to)]; [] = it is not on this hero."""
    holds, bones = row["hero"].get("holds", {}), row["hero"]["bones"]
    side = [s for s, word in (("Right", "R_"), ("Left", "L_")) if lead.startswith(word)] or ["Right", "Left"]
    if lead == "blade":
        return [(h["grip"], h["tip"]) for h in holds.values() if not h["bare"]]
    if lead in ("body", "head"):
        a, b = ("Hips", "Chest") if lead == "body" else ("Neck", "Head")
        return [(bones[a], bones[b])] if a in bones and b in bones else []
    if lead == "none":
        return []
    found = [holds[s + ("Foot" if "foot" in lead else "Hand")] for s in side if s + ("Foot" if "foot" in lead else "Hand") in holds]
    return [(h["grip"], h["tip"] if h["bare"] else h["grip"]) for h in found]


def apart(row, facing):
    """Metres over the floor from the hero to the enemy; below 0 = he stands behind it."""
    d = sub(row["enemy"]["feet"], row["hero"]["feet"])
    return math.copysign(math.hypot(d[0], d[2]), d[0] * facing[0] + d[2] * facing[2])


def slide(rows, scale):
    """The longest way one foot slides while it is flat on the floor in these rows. None = no feet to measure."""
    out = []
    for foot in ("LeftFoot", "RightFoot"):
        at = [r["hero"]["bones"].get(foot) for r in rows]
        if None in at:
            return None
        low, far = min(p[1] for p in at), 0.0
        for p, q in zip(at, at[1:]):
            step = math.hypot(q[0] - p[0], q[2] - p[2]) / scale
            if max(p[1], q[1]) - low < L["foot_down_m"] * scale and step * 30 > L["foot_slide_ms"]:
                far += step
        out.append(far)
    return max(out)


def feet_went(rows, scale):
    """{"L"/"R": (metres from its first to its last place, how high it was on the way)} while the hero stands still; {} when he moves himself."""
    if len(rows) < 2 or math.dist(rows[0]["hero"]["feet"], rows[-1]["hero"]["feet"]) > 0.05:
        return {}
    out = {}
    for side, foot in (("L", "LeftFoot"), ("R", "RightFoot")):
        at = [r["hero"]["bones"].get(foot) for r in rows]
        if None in at:
            return {}
        out[side] = (math.hypot(at[-1][0] - at[0][0], at[-1][2] - at[0][2]) / scale, (max(p[1] for p in at) - max(at[0][1], at[-1][1])) / scale)
    return out


def glide(rows, scale, low):
    """The way he goes over the floor while both feet are down and moving: nobody walks like that. low: {foot: its height on the floor}"""
    far = 0.0
    for a, b in zip(rows, rows[1:]):
        p, q = a["hero"]["bones"], b["hero"]["bones"]
        if b["frame"] - a["frame"] < 1.01 and all(max(p[f][1], q[f][1]) - low[f] < L["glide_low_m"] * scale and math.hypot(q[f][0] - p[f][0], q[f][2] - p[f][2]) / scale * 30 > L["glide_ms"] for f in low):
            far += math.dist(a["hero"]["feet"], b["hero"]["feet"]) / scale
    return far


def swing(rows, at, data, lead):
    """How many form frames (60 a second) after the hit the blade or limb is nearest the enemy: below 0 = it was there before.
    The way between two pictures is filled in as a turn around the hero. -> (frames, metres then) or None when it was not filmed.
    Pictures in which the body stands still at the hit (the freeze) count as one."""
    around = [r for r in rows if abs(r["frame"] - at) <= 8 and not r["hero"]["hidden"] and weapon_lines(r, lead)]
    path = []
    for r in around:
        line, feet = weapon_lines(r, lead)[0], r["hero"]["feet"]
        here = [(math.hypot(p[0] - feet[0], p[2] - feet[2]), math.atan2(p[0] - feet[0], p[2] - feet[2]), p[1]) for p in line]
        if not path or max(math.dist(a, b) for a, b in zip(here, path[-1][1])) > 1e-3:
            path.append(([], here))
        path[-1][0].append(r["frame"])
    if not path:
        return None
    hit = min(range(len(path)), key=lambda i: min(abs(f - at) for f in path[i][0]))
    target, feet, best = nearest(rows, at), nearest(rows, at)["hero"]["feet"], None
    for i, ((_, a), (_, b)) in enumerate(zip(path, path[1:])):
        for part in (0.0, 0.5, 1.0):
            line = []
            for (r0, w0, y0), (r1, w1, y1) in zip(a, b):
                turn = (w1 - w0 + math.pi) % math.tau - math.pi
                r, w = r0 + (r1 - r0) * part, w0 + turn * part
                line.append((feet[0] + r * math.sin(w), y0 + (y1 - y0) * part, feet[2] + r * math.cos(w)))
            far, frames = to_body(target, data, *line), round((i + part - hit) * 2)
            if far is not None and (best is None or (round(far, 2), abs(frames)) < (round(best[1], 2), abs(best[0]))):
                best = (frames, far)
    return best


def floor_frames(rows, at, lead, near_m):
    """Pictures (30 a second) after the hit (below 0: before it) of the one nearest to it in which the blade or limb is on the floor. 0 = none."""
    y = rows[0]["enemy"]["feet"][1]
    down = [round(r["frame"] - at) for r in rows if abs(r["frame"] - at) <= 16 and not r["hero"]["hidden"]
            and any(min(p[1], q[1]) - y <= near_m for p, q in weapon_lines(r, lead))]
    return min(down, key=abs) if down else 0


def sooner(rows, at, frames, length=lambda clip: None):
    """In words: which clip seconds the A rows need so that the blow lands `frames` form frames earlier in the move. "" = the row names none, or
    the clip has no such seconds. length: clip word -> its seconds."""
    return said(corrections.shift(rows, at, frames, "", length), rows, at)


def said(changes, rows, at):
    """Corrections of the form in words, the strike row first."""
    if any(not c["row"].startswith("A ") for c in changes):
        return corrections.words(changes)
    where = lambda c: int(c["row"].split()[1].split(">")[0])
    verb = {"A %s" % a[0]: a[1] for a in rows["A"]} if rows else {}
    strike = next((c for c in changes if where(c) <= at <= int(c["row"].split(">")[1]) and verb[c["row"]] in ("strike", "toss", "cast")), None)
    if not strike or any(c["cell"] != strike["cell"] for c in changes):
        return corrections.words(changes)
    first = where(strike)
    return ", ".join(["in the row A | %s | %s write `%s`" % (strike["row"][2:], verb[strike["row"]], strike["new"])] + [
        "in the row %s it %s `%s`" % ("before" if where(c) < first else "after", verb[c["row"]], c["new"])
        for c in sorted((c for c in changes if c is not strike), key=lambda c: (where(c) > first, abs(where(c) - first)))])


def blows(rows, on):
    """The hits a form gives with a limb or a blade. planned: metres to the enemy then, from the G rows (None = no G rows)."""
    marks = [[g[0], g[2]] for g in rows["G"]]
    out = []
    spans = [(*map(int, a[0].split(">")), a[1]) for a in rows.get("A", [])]
    for c in rows["C"]:
        if c[3] == "hit" and c[1] in check_form.LIST["lead"]:
            f = until = int(c[0])
            for a, b, verb in spans:    # how long he stays in the pose he landed in
                until = b if verb == "hold" and a - 2 <= until < b else until
            out.append(dict(until=on(until), row="C | " + " | ".join(c[:4]), frame=f, at=on(f), lead=c[1], target=c[2],
                            planned=travel.x_at({"G": marks}, f) - travel.x_at(rows, f) if marks else None))
    return out


GO_ALONG = ("write the M row that runs at the hit as `target | follow | goes in with him, stops with him | both fighters`; does he stand behind the enemy then, "
            "as `target | cut | still | he stands in front, facing us; the enemy beyond him`")


def moved(rows, a, b, lead):
    """Form frames (60 a second) the body plays between two timeline frames: pictures in which it stands still (the freeze at the hit) do not count."""
    lines = [weapon_lines(r, lead) for r in rows if min(a, b) - 0.01 <= r["frame"] <= max(a, b) + 0.01]
    n = 2 * sum(max((math.dist(p, q) for x, y in zip(one, two) for p, q in zip(x, y)), default=0) > 1e-3 for one, two in zip(lines, lines[1:]))
    return n if b >= a else -n


def in_front(rows, hit, facing):
    """A blow into the floor: how far in front of him the point is at the hit, and on which share of the hold after it that point lies on the
    floor in front of him. -> (metres, share) or None"""
    floor, metres, good, at_hit = rows[0]["enemy"]["feet"][1], [], [], []
    for r in rows:
        if hit["at"] - 1.01 <= r["frame"] <= hit["until"] + 0.01 and not r["hero"]["hidden"]:
            tips = [min(line, key=lambda p: p[1]) for line in weapon_lines(r, hit["lead"])]
            if not tips:
                continue
            tip = min(tips, key=lambda p: p[1])
            ahead = dot(sub(tip, r["hero"]["feet"]), facing) / math.hypot(*facing)    # facing: from his place to the enemy's, metres
            if abs(r["frame"] - hit["at"]) <= 1.01:
                at_hit.append((tip[1], ahead))
            if r["frame"] >= hit["at"]:
                good.append(ahead >= L["front_m"] and (tip[1] - floor <= L["touch_m"] or hit["lead"] != "blade"))
    return (min(at_hit)[1], sum(good) / max(1, len(good))) if at_hit else None


def changes_clip(form, name):
    """Does the row after the A row with this name ("-68>-38 | gesture") play another clip? A row without a clip: not known, so no."""
    beats = (form or {}).get("A", [])
    clip = lambda a: a[9].split()[0] if len(a) > 9 and a[9].split() else ""
    return any("%s | %s" % (a[0], a[1]) == name and clip(a) and clip(b) and clip(a) != clip(b) for a, b in zip(beats, beats[1:]))


def fight(data, hits, planted=(), cuts=(), away=(), on_foot=(), form=None, accepts=None, length=lambda clip: None, kind="basic"):
    """What a hero who hits by himself must show. hits: blows(). planted: [(name, from, to)] of the A rows with planted feet, timeline
    frames. accepts: corrections -> True when the tools take the form with them; length: clip word -> its seconds.
    An answer with `auto` is a sum: `build` makes these corrections by itself. `late`: form frames the blow comes after the hit. away: (from, to) of the shots of his face. on_foot: like planted, the A rows step, walk and run. form: the form's rows. -> answers like those of answers(); a question that has no answer has `skip`:
    "NOT ASKED" = the form does not mean it, "CANNOT SAY" = it could not be measured, and that is never a PASS."""
    out, rows, facing = [], data["rows"], data["facing"]

    def add(key, question, ok, why, fix="", row="", skip=None, **more):
        out.append(dict(key=key, question=question, ok=None if skip else bool(ok), why=why, fix=fix, row=row, skip=skip, **more))

    def takes(changes):
        return bool(changes) and (accepts is None or accepts(changes))

    def whole(h, why):
        """-> (fix, corrections) for a hero who is not whole in the picture at this hit"""
        if not form or not form.get("M"):
            return GO_ALONG, []
        ways = corrections.camera(form, h["frame"], kind, False, (h["planned"] or 0) < 0, "at frame %d the hero %s" % (h["frame"], why))
        way = next((x for x in ways if takes(x)), [])
        return corrections.words(way) or "stop and report this line: no other camera for this row shows him, so the camera's own data must change", way
    if not hits:
        return out
    filmed = [h for h in hits if rows_near(rows, h["at"])]
    lost = [h for h in hits if h not in filmed]
    cut_off = "the film has no picture of the hit at frame %d" % lost[0]["frame"] if lost else ""

    question = "the hero reaches the enemy"
    known = [(h, apart(nearest(rows, h["at"]), facing)) for h in filmed if h["planned"] is not None]
    wrong = [(h, d) for h, d in known if abs(d - h["planned"]) > L["reach_off_m"]]
    words = lambda d: "%.1f m %s" % (abs(d), "before the enemy" if d >= 0 else "behind the enemy")
    if wrong:
        h, d = wrong[0]
        add("reach", question, False, "at the hit at frame %d he stands %s, the G rows say %s" % (h["frame"], words(d), words(h["planned"])),
            "run wire again; still a no: let the first G row say hero 0.0 and enemy %.1f" % travel.battle_gap(), h["row"])
    elif lost or len(known) < len(filmed):
        add("reach", question, None, cut_off or "the form has no G rows, so nobody knows where he should stand", "write G rows with the place of the hero and of the enemy", skip="CANNOT SAY")
    else:
        add("reach", question, True, ", ".join("frame %d: %s" % (h["frame"], words(d)) for h, d in known))

    for h in hits:
        what = {"blade": "the blade", "R_hand": "the right hand", "L_hand": "the left hand", "R_foot": "the right foot", "L_foot": "the left foot"}.get(h["lead"], "the " + h["lead"].replace("_", " "))
        floor = h["target"] == "floor"
        question = "%s touches the %s at the hit at frame %d" % (what, "floor" if floor else "enemy", h["frame"])
        if h["planned"] is not None and h["planned"] < 0 and not floor:
            add("touch", question, None, "the form lets him stand behind the enemy then, so the cut is an effect", row=h["row"], skip="NOT ASKED")
            continue
        near = rows_near(rows, h["at"])
        far, hidden = [], [r for r in near if r["hero"]["hidden"]]
        for r in near:
            for p, q in weapon_lines(r, h["lead"]):
                far.append(max(0.0, min(p[1], q[1]) - rows[0]["enemy"]["feet"][1]) if floor else to_body(r, data, p, q))
        if near and len(hidden) == len(near):
            add("touch", question, False, "the hero is hidden then", "end the `vanish` row before the hit", h["row"])
        elif not far or None in far:
            add("touch", question, None, cut_off if not near else "this hero has no %s that can be measured" % h["lead"] if not far else "this enemy has no bones that can be measured",
                "look at the picture of the hit; is there no blade in his hand, name the hand or foot he hits with in the C row" if near and not far else "look at the picture of the hit", h["row"], "CANNOT SAY")
        else:
            fix, auto = "let the hero stand %.1f m closer in the G row of the hit (and in the G rows beside it with the same place)" % min(far), []
            best = None if floor or min(far) <= L["touch_m"] else swing(rows, h["at"], data, h["lead"])
            why = "%.2f m away, at most %.1f" % (min(far), L["touch_m"])
            if floor and min(far) > L["touch_m"]:               # a height over the floor: where he stands changes nothing
                fix, down = "in the strike row write other clip seconds from `find`: the clip's blow must be on the hit", floor_frames(rows, h["at"], h["lead"], L["touch_m"])
                if down:
                    best = (moved(rows, h["at"], h["at"] + down, h["lead"]) or down * 2, 0.0)
            if best and best[0] and best[1] <= L["touch_m"]:    # the way is long enough, only the moment is wrong
                why += "; %s gets there %d frames %s" % (what, abs(best[0]), "later" if best[0] > 0 else "earlier")
                auto = corrections.shift(form, h["frame"], best[0], "%s was on its target %d frames %s the hit" % (what, abs(best[0]), "after" if best[0] > 0 else "before"), length) if form else []
                auto = auto if takes(auto) else []
                fix = "the place is right, the moment is wrong: " + (said(auto, form, h["frame"]) or "the strike must play a piece of its clip in which the blow comes %.2f s %s. `find` prints the seconds; is there none, take another clip" % (abs(best[0]) / 60, "sooner" if best[0] > 0 else "later"))
            elif form and not floor and min(far) > L["touch_m"]:
                near_by = math.ceil(((best[1] if best and best[1] < min(far) else min(far)) - L["touch_m"] / 2) * 10) / 10
                auto = corrections.closer(form, h["frame"], near_by, "%s ended %.2f m before the enemy" % (what, min(far)))
                auto = auto if takes(auto) else []
                fix = corrections.words(auto) or "he cannot stand that much closer: take a clip for the strike row that reaches farther (`find`, `--pick`)"
            add("touch", question, min(far) <= L["touch_m"], why, fix, h["row"], auto=auto, late=best[0] if best and best[1] <= L["touch_m"] else 0)
        seen = in_front(rows, h, facing) if floor and (h["planned"] is None or h["planned"] >= 0) else None
        if seen:
            ahead, share = seen
            add("in_front", "%s strikes the floor in front of him and stays there" % what, ahead >= L["front_m"] and share >= L["front_share"],
                "at the hit it is %.2f m %s him, at least %.1f in front; on %.0f%% of the hold it lies there, at least %.0f%%" % (abs(ahead), "in front of" if ahead >= 0 else "behind", L["front_m"], share * 100, L["front_share"] * 100),
                "take another piece of the clip, or another clip, for the strike row and the hold row: one in which it comes down before his feet (tools/anim/sheet.sh shows a clip as pictures)", h["row"])

    question = "the whole hero is in the picture at the hit"
    bad, asked_ = [], 0
    for h in filmed:
        t = h["at"] + (CUT_SHOWS if any(abs(c - h["at"]) < CUT_SHOWS for c in cuts) else 0)
        if any(a - 0.01 <= h["at"] < b for a, b in away):
            continue
        r = nearest(rows, t)
        why = "is hidden" if r["hero"]["hidden"] else cut_at(r, "hero", data)
        asked_ += 1
        bad += [(h, why)] if why else []
    if bad:
        fix, auto = whole(*bad[0])
        add("hero_in", question, False, "at frame %d he %s" % (bad[0][0]["frame"], bad[0][1]), fix, bad[0][0]["row"], auto=auto)
    elif lost:
        add("hero_in", question, None, cut_off, "look at the picture of the hit", skip="CANNOT SAY")
    elif not asked_:
        add("hero_in", question, None, "the form shows only his face then", skip="NOT ASKED")
    else:
        add("hero_in", question, True, "at %s" % ("all %d hits" % asked_ if asked_ > 1 else "the hit"))

    flat = lambda a, b: math.hypot(b["hero"]["feet"][0] - a["hero"]["feet"][0], b["hero"]["feet"][2] - a["hero"]["feet"][2])
    run = [b for a, b in zip(rows, rows[1:]) if b["frame"] < hits[0]["at"] and not a["hero"]["hidden"] and not b["hero"]["hidden"]
           and flat(a, b) * 30 > L["run_ms"] and not any(x - 0.01 <= b["frame"] < y + CUT_SHOWS for x, y in away)]
    question = "the whole hero is in the picture while he goes to the enemy"
    way = sum(flat(a, b) for a, b in zip(rows, rows[1:]) if any(b is r for r in run))
    if way >= L["run_m"]:
        whys = [cut_at(r, "hero", data) for r in run]
        good = whys.count("") / len(run)
        fix, auto = (GO_ALONG, []) if good >= L["run_share"] else whole(hits[0], "on his way " + next(w for w in whys if w))
        add("run_in", question, good >= L["run_share"], "on %.0f%% of the %d frames, at least %.0f%%%s" % (good * 100, len(run), L["run_share"] * 100, "" if good == 1 else ", else he " + next(w for w in whys if w)), fix, auto=auto)
    else:
        add("run_in", question, None, "he runs only %.1f m in view; a slow walk is not counted" % way, skip="NOT ASKED")

    question = "planted feet stand still"
    found = []
    unseen = 0
    for name, a, b in planted:    # picture b is the first one of the next row, which may drop into another stance
        end = b - 0.01 - (1 if changes_clip(form, name) and b - a > 4 else 0)    # another clip comes next: the picture before b shows the start of that change already
        full = [r for r in rows if a + 1 <= r["frame"] < end and not r["hero"]["hidden"]]
        span = [r for r in full if not any(x - 0.01 <= r["frame"] < y + CUT_SHOWS for x, y in away)]    # a face shot does not show his feet
        unseen += len(full) > 1 >= len(span)
        if len(span) > 1:
            found.append((slide(span, data["hero_height"] / L["tall"]), name))
    if not planted or not found and unseen:
        add("slide", question, None, "only a face shot shows him then" if planted else "no A row has planted feet", skip="NOT ASKED")
    elif not found or any(f is None for f, _ in found):
        add("slide", question, None, "his feet could not be measured" if found else "the film has no picture of a row with planted feet", "look at his feet in the picture", skip="CANNOT SAY")
    else:
        far, name = max(found)
        auto = []
        for f, n in found if form else ():
            a, b = next((a, b) for m, a, b in planted if m == n)
            word = corrections.step_word(form, n, feet_went([r for r in rows if a - 0.01 <= r["frame"] < b - 0.01 and not r["hero"]["hidden"]], data["hero_height"] / L["tall"]),
                                         "the clip takes a step there, the foot goes %.2f m" % f) if f > L["slide_m"] else []
            auto += word if takes(word) else []
        add("slide", question, far <= L["slide_m"], "a foot slides %.2f m, at most %.1f" % (far, L["slide_m"]),
            "does that foot really take a step in the picture (he turns, or drops into another stance)? Then write `step_R` or `step_L` as the feet of the row, "
            "else keep the hero's place the same in the G rows of that A row, or take a clip that goes on in the same stance"
            + ("".join(". Also too far, do these at once: %s (%.2f m)" % (n, f) if i == 0 else ", %s (%.2f m)" % (n, f)
                       for i, (f, n) in enumerate(x for x in sorted(found, reverse=True) if x[1] != name and x[0] > L["slide_m"]))) if not auto else said(auto, form, hits[0]["frame"]), "A | " + name, auto=auto)

    question = "he goes on his feet and does not glide"
    seen = [r for r in rows if not r["hero"]["hidden"] and all(f in r["hero"]["bones"] for f in ("LeftFoot", "RightFoot"))]
    low = {f: min(r["hero"]["bones"][f][1] for r in seen) for f in ("LeftFoot", "RightFoot")} if seen else {}
    found = [(glide([r for r in seen if a - 0.01 <= r["frame"] <= b + 1.01], data["hero_height"] / L["tall"], low), name) for name, a, b in on_foot]
    if not found:
        add("glide", question, None, "no A row walks, runs or steps", skip="NOT ASKED")
    elif not seen:
        add("glide", question, None, "his feet could not be measured", "look at his feet in the picture", skip="CANNOT SAY")
    else:
        far, name = max(found)
        add("glide", question, far <= L["glide_m"], "%.2f m on two flat feet, at most %.2f" % (far, L["glide_m"]),
            "let the run row go on until 0.6 m before his place at the hit (its G row), then one `step` row of 10 to 12 frames for those 0.6 m; as its clip write the clip of the row after it, with the seconds just before that row's", "A | " + name)

    question, end = "the hero is home and in his idle at the end", data.get("end")
    if not end:
        add("back", question, None, "the film did not write how he stands at the end", "run watch again", skip="CANNOT SAY")
    else:
        faults = ["he is %.2f m from his place" % end["off"]] if end["off"] > L["end_off_m"] else []
        faults += ["he is still hidden"] if end["hidden"] else []
        faults += ["the clip `%s` plays, not his idle or his ready stance" % end["clip"]] if not end["idle"] else []
        missing = [] if form and form.get("G") and float(form["G"][-1][1]) == 0 else ["let the last G row say hero 0.0"]
        missing += [] if form and form["A"][-1][1] == "ready" else ["let the last A row be `ready`"]
        add("back", question, not faults, " and ".join(faults) or "at his place, idle plays",
            ", and ".join(missing) or "stop and report this line: the form's last G and A rows are right already, so the fault is not in the form")
    return out


# ---------------------------------------------------------------- running it

def capture(cid, kind, data, strip=None, frames=(), beats=(), faces_until=0, zero=0, enemy=None):
    for path in (data, strip):
        if path and os.path.exists(path):
            os.remove(path)
    args = ["--watch=" + data, "--scene=res://game/battle/battle.tscn", "--rehearse=" + cid, "--watch-move=" + kind, "--watch-faces=%g" % faces_until]
    if zero:
        args.append("--watch-zero=%d" % zero)
    if enemy:
        args.append("--rehearse-enemy=" + enemy)
    if strip:
        args += ["--watch-strip=" + strip, "--watch-frames=" + ",".join("%.2f" % f for f in frames), "--watch-beats=" + "|".join("%d:%d:%s" % b for b in beats)]
    script = 'source tools/lib_capture.sh; capture_run "$(tools/capture_mirror.sh)" "--fixed-fps 30" -- "$@"'
    p = subprocess.run(["bash", "-c", script, "_"] + args, cwd=ROOT, capture_output=True, text=True, errors="replace", timeout=600,
                       env=dict(os.environ, CAPTURE_RES=os.environ.get("CAPTURE_RES", "640x360"), ALLOW_SOFTWARE_FILM="1"))  # tools/heavy.sh sends `build` to the processor
    if not os.path.exists(data) or (strip and not os.path.exists(strip)):
        raise move.Stop("the battle did not run: %s" % " | ".join(x for x in (p.stdout + p.stderr).splitlines() if re.search("watch:|ERROR", x))[:600])
    found = move.read_json(data)
    if not found.get("rows") or any("frame" not in r for r in found["rows"]):
        raise move.Stop("the battle ran but measured nothing: %s" % " | ".join(x for x in (p.stdout + p.stderr).splitlines() if "ERROR" in x)[:600])
    return found


def cells(first, last, must, n):
    """n evenly spread frames, with the nearest ones moved onto the moments that must be there."""
    out = [first + (last - first) * i / (n - 1) for i in range(n)]
    for m in must:
        out[min(range(n), key=lambda i: abs(out[i] - m))] = m
    return out


def say(found, form=True):
    """Prints the answers that are asked, then a FIX line for every no that hides the idea of the move and a NOTE (nothing to do) for every other no.
    form: there is a form, so there is an idea to judge. -> how many answers forbid a PASS"""
    stops = 0
    for x in found:
        if x.get("skip"):
            must = form and x["skip"] == "CANNOT SAY"
            stops += must
            print("%s  %s: %s.%s" % (x["skip"], x["question"], x["why"], " That is no PASS. Do this: %s." % x["fix"] if must else ""))
    found = [x for x in found if x["ok"] is not None]
    for n, x in enumerate(found, 1):
        print("ANSWER %d %s: %s (%s)" % (n, x["question"], "yes" if x["ok"] else "no", x["why"]))
    for n, x in enumerate(found, 1):
        if x["ok"]:
            continue
        must = form and (x["key"] in CARRY or x["key"].startswith("shot"))
        stops += must
        row = ", " + x["row"] if x["row"] else ""
        print("  FIX   answer %d%s: measured %s. Do this: %s." % (n, row, x["why"], x["fix"]) if must else "  NOTE (nothing to do): answer %d%s: measured %s." % (n, row, x["why"]))
    return stops


LAST = []    # the answers of the last film, for `build`


def watch(cid, what, out=None, picks=None, enemy=None):
    """picks: the clips `build` chose per beat; a FIX is tried with them before it is printed."""
    LAST.clear()
    start, release, hand, beats, name, ask, there = 0.0, None, None, [], "%s_%s" % (cid, what), None, None
    until, cuts, shots, stands, thing = None, [], [], [], "thrown thing"
    kind, clock, form_rows = what, None, None
    if what not in KINDS:
        head, rows, lines = move.load_form(cid, what)
        if not head:
            print("\n".join(x for x in lines if x.startswith("FAIL")))
            print("STOP  the form has a FAIL line, so there is no film. Next: report the FAIL lines; the form's writer fixes the form.")
            return 1
        name, kind = head["MOVE"], "light" if head["KIND"] == "followup" else head["KIND"]
        if wire_move.is_repeat(head):
            raise move.Stop("%s is a repeat look, and the film shows a move's first use. It cannot be filmed yet." % name)
        if kind not in KINDS:
            raise move.Stop("watch is for basic, light, heavy and followup; an ultimate has its own camera, and the game cannot play a buff on an ally yet.")
        code, wired = wire_move.wire(cid, what if what.endswith(".md") else "pipeline/%s/forms/%s.form.md" % (cid, what), dry=True)
        stale = lambda x: x.startswith(("STOP  NOT WRITTEN", "NOTE  DRY RUN")) or x.startswith("DRY RUN, would change") and re.search("presentation/timelines|clip_marks", x)
        if code or any(stale(x) for x in wired):
            raise move.Stop("the game does not play this form yet. Next: run wire first.")
        old = next((x for x in wired if x.startswith("WARN  the game still plays")), None)
        if old:    # the film would show another body than the form's: every answer about blade and feet would mislead
            raise move.Stop(old[6:])
        beats = [(*map(int, a[0].split(">")), a[1]) for a in rows["A"]]
        beats += [(int(c[0]),) * 2 + ("RELEASE" if c[3] == "release" else "HIT",) for c in rows["C"]]
        beats += [(*map(int, p[0].split(">")), p[1] + " " + p[2]) for p in rows["P"]]
        leads = [a[2] for a in rows["A"] if a[1] in ("strike", "toss", "cast")] or [""]
        hand = {"R": "RightHand", "L": "LeftHand"}.get(leads[-1].split("_")[0]) if leads[-1][-4:] in ("hand", "nger") else None
        release = next((int(c[0]) for c in rows["C"] if c[3] == "release"), None)
        start = next((b[0] for b in beats if b[2] not in ("ready", "stand")), beats[0][0])
        thing = next((p[1] for p in rows["P"] if p[2] == "fly"), thing)
        ask, form_rows, clock = asked(rows), rows, hit_clock.Clock(rows, check_form.LIST["lead"])
        thrown = not any(c[1] in check_form.LIST["lead"] for c in rows["C"] if c[3] in ("hit", "give"))
        camera = [m for m in rows["M"] if m[2] not in ("shake", "still")]
        own = [rows["M"][s["row"]] for s in camera_pick.pick(kind, thrown, rows)["shots"]]
        cuts = meant_cuts(camera, own, [b[:2] for b in beats if b[2] == "vanish"])
        until = next((int(m[0].split(">")[0]) for m in camera[1:]), None)
        for m in own:
            if m[1] == "face":
                a, b = (int(x) for x in m[0].split(">"))
                end = next((int(n[0].split(">")[0]) for n in camera if int(n[0].split(">")[0]) > a), max(b, beats[-1][1]))
                spans = [(max(a, int(f[0].split(">")[0])), min(end, int(f[0].split(">")[1])), f[1]) for f in rows["F"]]
                shots.append(dict(row="M | " + " | ".join(m), a=a if m[2] == "cut" else b, b=end, faces=[w for x, y, w in spans if y - x >= L["read_face"] and w not in ("neutral", "blink")],
                                  front="from the front" in " ".join(m[3:]), thing=next((p[1] for p in rows["P"] if re.search(r"\b%s\b" % re.escape(p[1]), " ".join(m[3:])) and int(p[0].split(">")[0]) < end and int(p[0].split(">")[1]) > a), None),
                                  hand=release if release is not None and hand and a <= release < end else None))
        if any(s["hand"] is not None for s in shots):    # that shot of the face answers it
            ask.pop("hand", None)
        there = next((int(m[0].split(">")[-1]) for m in rows["M"] if m[2] in camera_pick.MOVING), None)
    timeline = wire_move.dict_get(wire_move.read("content/skins/%s_default.tres" % cid), "timelines", "%s_%s" % (cid, kind))
    path = "content/presentation/timelines/%s_%s.tres" % (cid, kind)
    if not timeline or not os.path.exists(os.path.join(ROOT, path)):
        raise move.Stop("%s_%s has no timeline of its own." % (cid, kind))
    contact = int((re.search(r"^contact_frame = (\d+)", wire_move.read(path), re.M) or [0, 0])[1])
    # the timeline's contact is the first hit; what comes after a freeze of the body waits for it, as in the game
    first_hit = clock.first if clock else 0
    on = lambda f: (f - first_hit) / 2 + contact + (clock.body_late(hit_clock.half(f - first_hit)) if clock else 0)
    first, last = (on(beats[0][0]), on(max(b[1] for b in beats))) if beats else (0.0, contact + L["after"])
    must = ([on(release)] if release is not None else []) + [contact]
    shots = [dict(s, a=on(s["a"]), b=on(s["b"]), hand=None if s["hand"] is None else (hand, on(s["hand"]))) for s in shots]
    if form_rows:    # up to the blow: the start of the last strike, the release or the first hit
        ends = [x for x in (camera_pick.strike_start(form_rows), release, min((int(c[0]) for c in form_rows["C"]), default=None)) if x is not None]
        stands = [dict(row="M | " + " | ".join(m), a=on(a), b=on(b)) for m, a, b in pose_rows(form_rows["M"], min(ends, default=0))]
    must += [on(int(f[0].split(">")[0]) + L["read_face"]) for f in (rows["F"] if shots else []) if any(s["a"] <= on(int(f[0].split(">")[0])) < s["b"] for s in shots)]
    move.check_memory()
    work = os.path.join(ROOT, "pipeline", cid, "work", "watch")
    os.makedirs(work, exist_ok=True)
    film = name + "_vs_" + enemy if enemy else name    # another enemy: its own files, the usual strip stays
    strip = os.path.abspath(out) if out else os.path.join(work, film + ".png")
    data = capture(cid, kind, os.path.join(work, film + ".json"), strip, cells(max(0.0, first), last, must, L["cells"] + 2 * len(shots)), beats, max((s["b"] for s in shots), default=0), first_hit, enemy)
    fights = blows(form_rows, on) if form_rows else []
    data["own_hit"] = bool(fights)
    if first_hit or clock and clock.by_body:
        data.update(main=on(0), form=lambda t: min(range(beats[0][0] - 240, beats[-1][1] + 480), key=lambda f: abs(on(f) - t)))
    away = [(s["a"], s["b"]) for s in shots]
    spans = lambda want: [("%s | %s" % (a[0], a[1]), *(on(int(x)) for x in a[0].split(">"))) for a in form_rows["A"] if want(a)] if fights else []
    planted, on_foot = spans(lambda a: a[6] == "planted"), spans(lambda a: a[1] in travel.ON_FOOT)
    if fights:    # whether his hand or blade is where it should be, `fight` measures; these come first, a hero who hits air makes the rest worthless
        ask.pop("hand", None)
    tried = {}

    def accepts(changes):
        key = str([(c["row"], c["cell"], c["new"]) for c in changes])
        if key not in tried:
            tried[key] = not corrections.refused(cid, name, corrections.block(cid, what), changes, picks, corrections.form_path(cid, what))
        return tried[key]
    LAST.extend(fight(data, fights, planted, [on(c) for c in cuts], away, on_foot, form_rows, accepts, lambda clip: corrections.clip_length(cid, clip), kind))
    stops = say(LAST + answers(data, max(0.0, on(start)) if beats else 0.0, on(release) if release is not None else None, hand,
                     ask, None if there is None else on(there), None if until is None else on(until), [on(c) for c in cuts], away, thing) + poses(data, stands) + reactions(data, shots), ask is not None)
    print("PICTURE %s  (look: is the gesture, the face, the flight and the hit clear, as one calm move?)" % strip)
    if stops:
        print("FAIL  NOT PASSED %s: %d answers say the idea of the move is not seen. Do the first FIX line above: change only the row it names. For an M or F row then run form, wire, watch; for any other row form, plan, try, keep, wire, watch. A NOTE is no reason to change anything." % (name, stops))
        return 1
    print("PASS  %s in the battle. Next: open the picture above; no line here asks for a change" % name if ask is not None else "WATCHED  %s: it has no form, so nobody can say what must be seen" % name)
    return 0


def main(argv=None):
    p = argparse.ArgumentParser(prog="tools/anim/move.sh", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("id")
    p.add_argument("command", choices=("watch",))
    p.add_argument("what", help="the form, or basic, light, heavy")
    p.add_argument("--out", help="where the picture goes")
    p.add_argument("--enemy", help="an enemy of content/enemies to film against instead of the training dummy")
    a = p.parse_args(argv)
    try:
        if not re.fullmatch(r"[a-z0-9_]+", a.id):
            raise move.Stop("id is lower case letters, numbers, _.")
        if a.enemy and not re.fullmatch(r"[a-z0-9_]+", a.enemy):
            raise move.Stop("--enemy is an enemy id: lower case letters, numbers, _.")
        return watch(a.id, a.what, a.out, enemy=a.enemy)
    except (move.Stop, wire_move.Stop, subprocess.TimeoutExpired, OSError) as e:
        print(move.stop_line("watch", e))
        return 3 if isinstance(e, move.WaitMemory) else 2


if __name__ == "__main__":
    sys.exit(main())

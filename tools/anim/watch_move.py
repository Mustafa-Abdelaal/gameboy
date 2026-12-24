#!/usr/bin/env python3
"""tools/anim/move.sh <id> watch <form>: the move in the real battle, seen by the camera the player gets.

  move.sh <id> watch pipeline/<id>/forms/<Name>.form.md [--out picture.png]
  move.sh <id> watch basic|light|heavy                  the same for a move without a form

Plays the wired move in an invisible battle (game/battle/move_watch_probe.gd), writes one picture of about 16
moments (each with its frame, 60 a second and 0 = the hit, and the beat it is in) and prints ANSWER lines measured
from where the camera, the hero and the enemy were on every frame. Limits: move_limits.json ("watch").
A form is judged on what its M rows ask for: a view over the shoulder is not failed for a hidden face. A value nobody
asked for is printed as "not asked". Every "no" names its M row and one suggestion for the person who wrote the form;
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
import find_clip as fc  # noqa: E402
import move  # noqa: E402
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


def meant_cuts(camera, own):
    """The frames where the picture jumps on purpose: a `cut` row, the way back after a shot of its own, and a shot whose move says "cuts"."""
    return [int(m[0].split(">")[0]) for m, before in zip(camera, [None] + camera)
            if m[2] == "cut" or m[2] == "return" and before in own or m in own and re.search(r"\bcuts?\b", m[3])]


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


CUT_SHOWS = 2.01     # timeline frames after its cue a cut is on the screen


def reactions(data, shots):
    """The shots of her or his face that the form adds: is there really a face to read? shots: [dict(row, a, b, faces)], a to b the
    timeline frames the camera stands there, faces = the words of the F rows shown in it; front: the row says `from the front`; thing: the
    prop the row names; hand: (bone, timeline frame) of a release inside the shot. -> answers like those of answers()"""
    out, form = [], lambda f: round((f - data["contact"]) * 60 / data["fps"])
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
            "%s, frames %d to %d" % (bad[0][1], bad[0][0], bad[-1][0]) if bad else "on all its frames", "in the F row that runs then write `camera` as the place she looks at; is an arm in front, write `beside the waist` in the A row that runs then")
        hidden = [(form(r["frame"]), before_mouth(r, data, "")) for r in rows]
        hidden = [h for h in hidden if h[1]]
        add("shot_mouth", "nothing is in front of the mouth", len(hidden) <= len(rows) * (1 - L["shot_share"]),
            "%s, frames %d to %d" % (hidden[0][1], hidden[0][0], hidden[-1][0]) if hidden else "free on all its frames", "write `beside the waist` for that hand in the A row that runs then")
        if s.get("front"):
            turned = sorted(f[1] for f in found)[len(found) // 2]
            add("shot_front", "the face looks to the camera", turned <= L["front_face_deg"], "turned %.0f degrees away, at most %d" % (turned, L["front_face_deg"]), "in the F row that runs then write `camera` as the place she looks at")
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


CARRY = ("hand", "face", "size", "mouth", "enemy", "covered", "middle", "flight", "opens")    # with every answer about a face shot: a no here and the idea is not seen, so no PASS
FREE = ("side", "hand", "face", "enemy", "covered", "flight", "jump", "home")    # what a move without a form is judged on


def answers(data, start=0.0, release=None, hand=None, ask=None, there=None, until=None, cuts=(), away=(), thing="thrown thing"):
    """thing: what the form calls the prop. data: the probe's file. start, release: timeline frames (0 = the move's start). ask: asked(rows), None = no form.
    there: the frame the opening shot is complete; until: the frame another shot takes over; cuts: the frames of the cuts; away: (from, to) of the shots of her face, which show nothing that flies. -> [dict: key, question, ok (None = not asked), why, fix, row]"""
    rows, contact = data["rows"], data["contact"]
    ask = dict.fromkeys(FREE, "") if ask is None else ask
    act = contact if release is None else release
    form = lambda f: round((f - contact) * 60 / data["fps"])
    span = [r for r in rows if start - 0.01 <= r["frame"] <= act + 0.01 and not r["hero"]["hidden"]] or [nearest(rows, act)]
    shot = [r for r in span if r["frame"] >= min(act, start if there is None else there) - 0.01] or span[-1:]
    shot = [r for r in shot if until is None or r["frame"] < until] or shot[:1]
    at, hit = nearest(rows, act), nearest(rows, contact)
    if any(abs(c - contact) < CUT_SHOWS for c in cuts):    # the shot that shows the hit begins with it
        hit = nearest(rows, contact + CUT_SHOWS)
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


# ---------------------------------------------------------------- running it

def capture(cid, kind, data, strip=None, frames=(), beats=(), faces_until=0):
    for path in (data, strip):
        if path and os.path.exists(path):
            os.remove(path)
    args = ["--watch=" + data, "--scene=res://game/battle/battle.tscn", "--rehearse=" + cid, "--watch-move=" + kind, "--watch-faces=%g" % faces_until]
    if strip:
        args += ["--watch-strip=" + strip, "--watch-frames=" + ",".join("%.2f" % f for f in frames), "--watch-beats=" + "|".join("%d:%d:%s" % b for b in beats)]
    script = 'source tools/lib_capture.sh; capture_run "$(tools/capture_mirror.sh)" "--fixed-fps 30" -- "$@"'
    p = subprocess.run(["bash", "-c", script, "_"] + args, cwd=ROOT, capture_output=True, text=True, errors="replace", timeout=600,
                       env=dict(os.environ, CAPTURE_RES=os.environ.get("CAPTURE_RES", "640x360")))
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
    """Prints the answers that are asked, then a FIX line for every no that hides the idea of the move and a NOTE for every other no.
    form: there is a form, so there is an idea to judge. -> how many answers forbid a PASS"""
    found, stops = [x for x in found if x["ok"] is not None], 0
    for n, x in enumerate(found, 1):
        print("ANSWER %d %s: %s (%s)" % (n, x["question"], "yes" if x["ok"] else "no", x["why"]))
    for n, x in enumerate(found, 1):
        if x["ok"]:
            continue
        must = form and (x["key"] in CARRY or x["key"].startswith("shot"))
        stops += must
        print("  %s  answer %d%s: measured %s. %s: %s." % ("FIX " if must else "NOTE", n, ", " + x["row"] if x["row"] else "", x["why"], "Do this" if must else "Suggestion", x["fix"]))
    return stops


def watch(cid, what, out=None):
    start, release, hand, beats, name, ask, there = 0.0, None, None, [], "%s_%s" % (cid, what), None, None
    until, cuts, shots, thing = None, [], [], "thrown thing"
    kind = what
    if what not in KINDS:
        head, rows, lines = move.load_form(cid, what)
        if not head:
            print("\n".join(x for x in lines if x.startswith("FAIL")))
            return 1
        name, kind = head["MOVE"], "light" if head["KIND"] == "followup" else head["KIND"]
        if kind not in KINDS:
            raise move.Stop("watch is for basic, light, heavy and followup; an ultimate has its own camera, and the game cannot play a buff on an ally yet.")
        code, wired = wire_move.wire(cid, what if what.endswith(".md") else "pipeline/%s/forms/%s.form.md" % (cid, what), dry=True)
        stale = lambda x: x.startswith("NOT WRITTEN") or x.startswith("DRY RUN, would change") and re.search("presentation/timelines|clip_marks", x)
        if code or any(stale(x) for x in wired):
            raise move.Stop("the game does not play this form yet. Run wire first.")
        beats = [(*map(int, a[0].split(">")), a[1]) for a in rows["A"]]
        beats += [(int(c[0]),) * 2 + ("RELEASE" if c[3] == "release" else "HIT",) for c in rows["C"]]
        beats += [(*map(int, p[0].split(">")), p[1] + " " + p[2]) for p in rows["P"]]
        leads = [a[2] for a in rows["A"] if a[1] in ("strike", "toss", "cast")] or [""]
        hand = {"R": "RightHand", "L": "LeftHand"}.get(leads[-1].split("_")[0]) if leads[-1][-4:] in ("hand", "nger") else None
        release = next((int(c[0]) for c in rows["C"] if c[3] == "release"), None)
        start = next((b[0] for b in beats if b[2] not in ("ready", "stand")), beats[0][0])
        thing = next((p[1] for p in rows["P"] if p[2] == "fly"), thing)
        ask = asked(rows)
        camera = [m for m in rows["M"] if m[2] not in ("shake", "still")]
        own = [rows["M"][s["row"]] for s in camera_pick.pick(kind, True, rows)["shots"]]
        cuts = meant_cuts(camera, own)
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
    on = lambda f: f / 2 + contact
    first, last = (on(beats[0][0]), on(max(b[1] for b in beats))) if beats else (0.0, contact + L["after"])
    must = ([on(release)] if release is not None else []) + [contact]
    shots = [dict(s, a=on(s["a"]), b=on(s["b"]), hand=None if s["hand"] is None else (hand, on(s["hand"]))) for s in shots]
    must += [on(int(f[0].split(">")[0]) + L["read_face"]) for f in (rows["F"] if shots else []) if any(s["a"] <= on(int(f[0].split(">")[0])) < s["b"] for s in shots)]
    move.check_memory()
    work = os.path.join(ROOT, "pipeline", cid, "work", "watch")
    os.makedirs(work, exist_ok=True)
    strip = os.path.abspath(out) if out else os.path.join(work, name + ".png")
    data = capture(cid, kind, os.path.join(work, name + ".json"), strip, cells(max(0.0, first), last, must, L["cells"] + 2 * len(shots)), beats, max((s["b"] for s in shots), default=0))
    stops = say(answers(data, max(0.0, on(start)) if beats else 0.0, on(release) if release is not None else None, hand,
                     ask, None if there is None else on(there), None if until is None else on(until), [on(c) for c in cuts], [(s["a"], s["b"]) for s in shots], thing) + reactions(data, shots), ask is not None)
    print("PICTURE %s  (look: is the gesture, the face, the flight and the hit clear, as one calm move?)" % strip)
    if stops:
        print("NOT PASSED  %s: %d answers say the idea of the move is not seen. Do the FIX lines above in the form, then form, plan, try, keep, wire and watch again. A NOTE is no reason to change anything." % (name, stops))
        return 1
    print("PASS  %s in the battle" % name if ask is not None else "WATCHED  %s: it has no form, so nobody can say what must be seen" % name)
    return 0


def main(argv=None):
    p = argparse.ArgumentParser(prog="tools/anim/move.sh", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("id")
    p.add_argument("command", choices=("watch",))
    p.add_argument("what", help="the form, or basic, light, heavy")
    p.add_argument("--out", help="where the picture goes")
    a = p.parse_args(argv)
    try:
        if not re.fullmatch(r"[a-z0-9_]+", a.id):
            raise move.Stop("id is lower case letters, numbers, _.")
        return watch(a.id, a.what, a.out)
    except (move.Stop, wire_move.Stop, subprocess.TimeoutExpired, OSError) as e:
        print("FAIL  watch: %s" % e)
        return 2


if __name__ == "__main__":
    sys.exit(main())

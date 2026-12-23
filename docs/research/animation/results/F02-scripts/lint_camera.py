#!/usr/bin/env python3
"""F02 camera checker: holds an ultimate camera (a baked CameraTrack or a hand-made CameraMove .tres)
against the F02 rules measured from Star Rail's own ultimate cameras.

    python3 -I lint_camera.py FILE.tres [...] [--hero-height 1.7]

Reads the .tres text only; runs nothing from it. Frame numbers are printed at 60 per second whatever the
file's own rate. Checks (rule ids are the F02 report's):
  C1  every shot lasts at least 30 frames (Star Rail's shortest: 34; shortest it shows of a hero: 53)
  C2  field of view between 9.5 and 78 degrees (Star Rail: 9.8 to 77.3)
  C3  roll at most 17 degrees either way (Star Rail: 17.2)
  C4  every cut changes the picture enough: the view turns 30 degrees or more, OR the shot size changes
      1.7 times or more (field of view or distance), OR the camera jumps 5 m or more to a new subject
  C5  no cut crosses the hero-to-target line (camera from one side to the other); a shot ON the line is fine
  C6  a close-up (hero fills more than 2 screen heights) opens on a long lens: field of view 20 or less
      (tracks: checked on each shot's first frame, since a zoom out of a close-up is fine)
For a CameraMove the distance is the key's own offset (back, side, height) from its anchor, and the side of
the line is the sign of `side` when two keys share anchor and look_at; other cuts are reported as
"check by eye". A CameraMove key on the same frame as the one before is a cut (camera_move.gd).
"""
import math
import re
import sys

LIMITS = dict(min_shot=30, fov_lo=9.5, fov_hi=78.0, roll=17.0, cut_turn=30.0, cut_size=1.7, cut_jump=5.0, cu_share=2.0, cu_fov=20.0)


def arr(text, key):
    m = re.search(r"^%s = Packed\w+\((.*)\)$" % key, text, re.M)
    return [float(v) for v in m.group(1).split(",")] if m and m.group(1).strip() else []


def v3(flat):
    return [tuple(flat[i:i + 3]) for i in range(0, len(flat), 3)]


def sub(a, b):
    return tuple(x - y for x, y in zip(a, b))


def ln(a):
    return math.sqrt(sum(x * x for x in a))


def ang(a, b):
    la, lb = ln(a) or 1, ln(b) or 1
    return math.degrees(math.acos(max(-1, min(1, sum(x * y for x, y in zip(a, b)) / la / lb))))


def share(dist, fov, hero_h):
    return hero_h / (2 * max(dist, 0.01) * math.tan(math.radians(fov) / 2))


def lint_track(text, hero_h):
    out = []
    pos, look, fov, roll = v3(arr(text, "positions")), v3(arr(text, "looks")), arr(text, "fovs"), arr(text, "rolls")
    body = v3(arr(text, "body_offsets")) or [(0, 0, 0)] * len(pos)
    fps = int((re.search(r"^fps = (\d+)", text, re.M) or [0, "60"])[1])
    k = 60.0 / fps
    end = re.search(r"^end_frame = (\d+)", text, re.M)
    last = min(int(end.group(1)), len(pos) - 1) if end and int(end.group(1)) > 0 else len(pos) - 1
    cuts = [int(c) for c in arr(text, "cuts") if int(c) <= last]
    edges = [0] + cuts + [last + 1]
    chest = lambda f: (body[f][0], body[f][1] + 1.2, body[f][2])
    for s in range(len(edges) - 1):
        a, b = edges[s], edges[s + 1]
        n = round((b - a) * k)
        if n < LIMITS["min_shot"] and b <= last:
            out.append(("C1", "shot %d (f%d-%d) lasts %d frames" % (s + 1, a * k, (b - 1) * k, n)))
    for f in range(last + 1):
        if not LIMITS["fov_lo"] <= fov[f] <= LIMITS["fov_hi"]:
            out.append(("C2", "f%d field of view %.1f" % (f * k, fov[f]))); break
    worst = max(range(last + 1), key=lambda f: abs(roll[f]))
    if abs(roll[worst]) > LIMITS["roll"]:
        out.append(("C3", "f%d roll %.1f" % (worst * k, roll[worst])))
    for c in cuts:
        a, b = c - 1, c
        turn = ang(look[a], look[b])
        da, db = ln(sub(pos[a], chest(a))), ln(sub(pos[b], chest(b)))
        size = max(fov[b] / fov[a], fov[a] / fov[b], db / da, da / db)
        jump = ln(sub(pos[b], pos[a]))
        if turn < LIMITS["cut_turn"] and size < LIMITS["cut_size"] and jump < LIMITS["cut_jump"]:
            out.append(("C4", "cut f%d: turn %.0f deg, size x%.2f, jump %.1f m" % (c * k, turn, size, jump)))
        sa = 0 if abs(pos[a][0]) < 0.15 * max(abs(pos[a][2]), 0.3) else (1 if pos[a][0] > 0 else -1)
        sb = 0 if abs(pos[b][0]) < 0.15 * max(abs(pos[b][2]), 0.3) else (1 if pos[b][0] > 0 else -1)
        if sa * sb < 0:
            out.append(("C5", "cut f%d crosses the line" % (c * k)))
    for f in edges[:-1]:  # a close-up must OPEN on a long lens; a zoom out of it is fine
        d = ln(sub(pos[f], chest(f)))
        aimed = ang(look[f], sub(chest(f), pos[f])) < 30
        if aimed and share(d, fov[f], hero_h) > LIMITS["cu_share"] and fov[f] > LIMITS["cu_fov"]:
            out.append(("C6", "f%d close-up (hero %.1f screens) at field of view %.1f" % (f * k, share(d, fov[f], hero_h), fov[f]))); break
    return out, "track, %d frames at 60/s, %d cuts" % (round((last + 1) * k), len(cuts))


def lint_move(text, hero_h):
    out = []
    fps = int((re.search(r"^fps = (\d+)", text, re.M) or [0, "30"])[1])
    k = 60.0 / fps
    keys = []
    for blk in re.split(r"\n\[sub_resource", text):
        if "frame = " not in blk or "anchor" not in blk and "back" not in blk:
            continue
        g = lambda name, d=0.0: float((re.search(r"^%s = (-?[\d.]+)" % name, blk, re.M) or [0, d])[1])
        keys.append(dict(frame=g("frame"), anchor=g("anchor"), look_at=g("look_at"), back=g("back"), side=g("side"), height=g("height"),
                         fov=g("fov"), roll=g("roll_degrees")))
    if not keys:
        return [("--", "no keys found")], "move"
    cuts = [i for i in range(1, len(keys)) if keys[i]["frame"] == keys[i - 1]["frame"]]
    starts = [0] + cuts
    ends = cuts + [len(keys)]
    for s, (a, b) in enumerate(zip(starts, ends)):
        f0, f1 = keys[a]["frame"], keys[b - 1]["frame"]
        n = round((f1 - f0) * k)
        if b < len(keys) and n < LIMITS["min_shot"]:
            out.append(("C1", "shot %d (keys %d-%d) lasts %d frames" % (s + 1, a, b - 1, n)))
    for i, key in enumerate(keys):
        if not LIMITS["fov_lo"] <= key["fov"] <= LIMITS["fov_hi"]:
            out.append(("C2", "key %d field of view %.1f" % (i, key["fov"])))
        if abs(key["roll"]) > LIMITS["roll"]:
            out.append(("C3", "key %d roll %.1f" % (i, key["roll"])))
        d = ln((key["back"], key["side"], key["height"]))
        if share(d, key["fov"], hero_h) > LIMITS["cu_share"] and key["fov"] > LIMITS["cu_fov"]:
            out.append(("C6", "key %d close-up (%.1f screens) at field of view %.1f" % (i, share(d, key["fov"], hero_h), key["fov"])))
    for c in cuts:
        p, q = keys[c - 1], keys[c]
        same = p["anchor"] == q["anchor"] and p["look_at"] == q["look_at"]
        dp, dq = ln((p["back"], p["side"], p["height"])), ln((q["back"], q["side"], q["height"]))
        size = max(p["fov"] / q["fov"], q["fov"] / p["fov"], dp / max(dq, .01), dq / max(dp, .01))
        turn = ang((p["side"], p["height"], p["back"]), (q["side"], q["height"], q["back"])) if same else None
        if same and turn < LIMITS["cut_turn"] and size < LIMITS["cut_size"]:
            out.append(("C4", "cut at key %d: angle %.0f deg, size x%.2f" % (c, turn, size)))
        if not same:
            out.append(("eye", "cut at key %d changes anchor; check C4 and C5 by eye" % c))
        elif p["side"] * q["side"] < 0 and min(abs(p["side"]), abs(q["side"])) > 0.15 * max(abs(p["back"]), abs(q["back"]), 0.3):
            out.append(("C5", "cut at key %d: side %.2f -> %.2f crosses the line" % (c, p["side"], q["side"])))
    return out, "move, %d keys, %d frames at 60/s, %d cuts" % (len(keys), round(keys[-1]["frame"] * k), len(cuts))


def main():
    args = sys.argv[1:]
    hero_h = 1.7
    if "--hero-height" in args:
        i = args.index("--hero-height"); hero_h = float(args[i + 1]); del args[i:i + 2]
    total = 0
    for path in args:
        text = open(path).read()
        fn = lint_track if "positions = " in text else lint_move
        found, what = fn(text, hero_h)
        total += sum(1 for r, _ in found if r.startswith("C"))
        print("%s (%s): %s" % (path.split("/")[-1], what, "ok" if not found else ""))
        for r, msg in found:
            print("   %s  %s" % (r, msg))
    sys.exit(1 if total else 0)


if __name__ == "__main__":
    main()

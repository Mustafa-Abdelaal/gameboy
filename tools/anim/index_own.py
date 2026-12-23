"""Describes a hero's kept clips for the search index: the same numbers and sentence as index_clips.py, without numpy.
Used by `move.sh <id> reindex`. Reads the motion that move_clip.gd --mode=probe writes."""
import math

import index_clips as ic
import move_checks as mc

F = 60
LIMB = ic.LIMB


def level(y, i, P, hip):
    if y > P["Head"][i][1] + .08 * hip:
        return "overhead"
    if y > P["Neck"][i][1] - .05 * hip:
        return "head"
    if y > P["Hips"][i][1] + .12 * hip:
        return "chest"
    if y > .75 * P["Hips"][i][1]:
        return "waist"
    return "knee" if y > .35 * hip else "floor"


def facing(P, left, right, i):
    x, z = P[left][i][0] - P[right][i][0], P[left][i][2] - P[right][i][2]
    size = max(math.hypot(x, z), 1e-6)
    return -z / size, x / size


def minus(a, b):
    return [x - y for x, y in zip(a, b)]


def flat(a, b):
    return math.hypot(a[0] - b[0], a[2] - b[2])


def runs(mask, least):
    return [(a, b) for a, b in mc.runs(mask) if b - a + 1 >= least]


def describe(cid, motion, ref=None):
    """-> (index entry, hands and feet on the first frame). ref: the same of the idle clip."""
    P, hip = {k: v["pos"] for k, v in motion["bones"].items()}, motion["hip"]
    hips, n, r = P["Hips"], len(P["Hips"]), ic.r
    ankle = min(p[1] for k in ("LeftFoot", "RightFoot") for p in P[k])
    rel = {k: [minus(p, h) for p, h in zip(P[b], hips)] for k, b in LIMB.items()}
    speed = {k: [0.0] + [math.dist(a, b) * F / hip for a, b in zip(v, v[1:])] for k, v in rel.items()}
    top = [max(x) for x in zip(*speed.values())]
    limit, blows = max(4.0, .45 * max(top)), []
    for a, b in runs([t > limit for t in top], 1):
        i = max(range(a, b + 1), key=lambda k: top[k])
        limb = max(speed, key=lambda k: speed[k][i])
        c = i
        while c < n - 1 and speed[limb][c] > .35 * speed[limb][i]:
            c += 1
        if blows and i - blows[-1]["f"] < 10:
            if top[i] <= blows[-1]["v"]:
                continue
            blows.pop()
        blows.append(dict(f=i, c=c, v=top[i], limb=limb))
    lean, tilt, yaw, feet, drop = [], [], [], [], []
    for i in range(n):
        front = facing(P, "LeftUpperLeg", "RightUpperLeg", i)
        up = minus(P["Neck"][i], hips[i])
        size = math.hypot(*up)
        lean.append(math.degrees(math.asin(max(-1, min(1, (up[0] * front[0] + up[2] * front[1]) / size)))))
        tilt.append(math.degrees(math.acos(max(-1, min(1, up[1] / size)))))
        y = math.degrees(math.atan2(front[0], front[1]))
        yaw.append(y if not yaw else yaw[-1] + (y - yaw[-1] + 180) % 360 - 180)
        feet.append(flat(P["LeftFoot"][i], P["RightFoot"][i]) / hip)
        drop.append(1 - (hips[i][1] - max(ankle, 0)) / (hip - max(ankle, 0)))
    air = runs([(min(a[1], b[1]) - motion["toe"]) / hip > .07 for a, b in zip(P["LeftToes"], P["RightToes"])], 4)
    still = runs([t < .35 for t in top], 8)

    def state(i):
        d = drop[i]
        height = ("lying" if tilt[i] > 60 and d > .55 else "in the air" if any(a <= i <= b for a, b in air) else "tumbling" if tilt[i] > 75 else "kneel-low" if d > .42
                  else "deep crouch" if d > .25 else "bent knees" if d > .10 else "upright")
        chest = facing(P, "LeftUpperArm", "RightUpperArm", i)
        return dict(height=height, drop=r(d), lean=r(lean[i], 0), feet=r(feet[i]), chest_yaw=r(math.degrees(math.atan2(*chest)), 0),
                    R_hand=level(P["RightHand"][i][1], i, P, hip), L_hand=level(P["LeftHand"][i][1], i, P, hip))
    hits = []
    for b in blows:
        bone, path, s, c, lo = LIMB[b["limb"]], rel[b["limb"]], max(0, b["f"] - 6), b["c"], max(0, b["f"] - 8)
        peak = max(range(lo, c + 1), key=lambda k: path[k][1])
        high, d = level(P[bone][peak][1], peak, P, hip), minus(path[c], path[s])
        big = max(max(abs(x) for x in d), 1e-6)
        way = [w for w, k, sign in (("up", 1, 1), ("down", 1, -1), ("to its left", 0, 1), ("to its right", 0, -1), ("forward", 2, 1), ("back", 2, -1)) if d[k] * sign > .5 * big]
        hold = next((y - x + 1 for x, y in runs([t < .12 * b["v"] for t in top], 3) if c - 1 <= x < c + 12), 0)
        hits.append(dict(kind="arm swing" if "hand" in b["limb"] else "step" if high == "floor" else "kick", limb=b["limb"], way=way, highest=high, ends=level(P[bone][c][1], c, P, hip),
                         fast=r(b["f"] / F), contact=r(c / F), speed=r(b["v"], 1), reach=r(math.hypot(path[c][0], path[c][2]) / hip), hold=r(hold / F), pose=state(c)))

    def gap(i):
        return r(max(math.dist(rel[k][i], ref[k]) / hip for k in LIMB)) if ref else None
    low = max(range(n), key=lambda k: drop[k])
    e = dict(id=cid, length=r(n / F), blows=hits, start=state(0), end=state(n - 1), start_gap=gap(0), end_gap=gap(n - 1), lowest=dict(t=r(low / F), **state(low)),
             air=[dict(t0=r(a / F), t1=r(b / F), rise=r((max(h[1] for h in hips[a:b + 1]) - hips[max(a - 1, 0)][1]) / hip)) for a, b in air],
             turn=r(max(yaw) - min(yaw), 0), tilt=r(max(tilt), 0), travel=r(max(flat(h, hips[0]) for h in hips) / hip), forward=r((hips[-1][2] - hips[0][2]) / hip),
             still_share=r(sum(t < .35 for t in top) / n), still=[[r(a / F), r(b / F)] for a, b in still], lean_max=r(max(lean), 0), lean_min=r(min(lean), 0), peak=r(max(top), 1))
    e["words"] = ic.words(e)
    return e, {k: rel[k][0] for k in LIMB}


def entries(cid, motions):
    """motions: {clip: motion} of the hero's kept clips -> index entries, the idle first so the others are measured against it."""
    out, ref = [], None
    for clip in sorted(motions, key=lambda c: ("idle" not in c.lower(), c)):
        if "RESET" in clip or len(motions[clip]["bones"]["Hips"]["pos"]) < 8:
            continue
        e, first = describe("%s/custom/%s" % (cid, clip), motions[clip], ref)
        out.append(e)
        ref = ref or (first if "idle" in clip.lower() else None)
    return out

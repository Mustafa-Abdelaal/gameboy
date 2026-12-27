#!/usr/bin/env python3
"""Reads what tools/anim/fluid_probe.sh recorded and shows where a move is not fluid.

  python3 tools/anim/fluid_probe.py <now.json> [<before.json>] [--every=3] [--no-table]

The table has one line per few pictures (60 pictures a second). The summary under it counts the faults, and with a
second file it prints both next to each other. What each word means: docs/animation/fluidity.md.
"""
import json
import math
import sys

STILL = {"body": 6.0, "weapon": 10.0, "camera": 0.03, "cloth": 0.04}  # slower than this looks like standing still
KINK = {"body": 150.0, "weapon": 500.0, "camera": 0.8}                # speed change in ONE picture that the eye sees


def turn(a, b, fps):
    """How fast and around which axis a rotation goes from a to b, in degrees a second."""
    ax, ay, az, aw = a
    bx, by, bz, bw = b
    x = bw * -ax + bx * aw + by * -az - bz * -ay
    y = bw * -ay - bx * -az + by * aw + bz * -ax
    z = bw * -az + bx * -ay - by * -ax + bz * aw
    w = bw * aw - bx * -ax - by * -ay - bz * -az
    if w < 0:
        x, y, z, w = -x, -y, -z, -w
    s = math.sqrt(x * x + y * y + z * z)
    if s < 1e-6:
        return (0.0, 0.0, 0.0)
    k = math.degrees(2 * math.atan2(s, w)) * fps / s
    return (x * k, y * k, z * k)


def size(v):
    return math.sqrt(sum(c * c for c in v))


def minus(a, b):
    return [p - q for p, q in zip(a, b)]


def read(path):
    data = json.load(open(path))
    fps, rows, out = data["fps"], data["rows"], []
    for i in range(1, len(rows)):
        a, b = rows[i - 1], rows[i]
        line = {"t": (i - data["start"]) / fps, "clip": b["clip"].split("/")[-1], "pace": b["pace"], "at": b["at"]}
        body = {p: turn(a["parts"][p][3:7], v[3:7], fps) for p, v in b["parts"].items() if not p.startswith("~") and p in a["parts"]}
        line["body_v"] = body
        line["body"] = sum(size(v) for v in body.values()) / max(len(body), 1)
        hips = minus(b["parts"]["Hips"][:3], a["parts"]["Hips"][:3])
        ends = {p: size(minus(minus(v, a["parts"][p]), hips)) * fps for p, v in b["parts"].items() if p.startswith("~") and p in a["parts"]}
        line["ends"] = ends
        line["cloth"] = sum(ends.values()) / max(len(ends), 1)
        if "weapon" in a and "weapon" in b:
            line["weapon_v"] = turn(a["weapon"][3:7], b["weapon"][3:7], fps)
            line["weapon"] = size(line["weapon_v"])
        if "camera" in a and "camera" in b:
            line["camera_v"] = [c * fps for c in minus(b["camera"][:3], a["camera"][:3])]
            line["camera"] = size(line["camera_v"])
            line["cut"] = line["camera"] > 40.0 or size(turn(a["camera"][3:7], b["camera"][3:7], fps)) > 900.0
        out.append(line)
    waiting, left = out[0]["clip"], False
    for i, line in enumerate(out):  # the move ends when the hero is back in the clip he waits in
        left = left or (line["t"] > 0 and line["clip"] != waiting)
        if left and line["clip"] == waiting:
            return data, out[:i]
    return data, out


def kinks(lines):
    found = []
    for a, b in zip(lines, lines[1:]):
        if a["t"] < 0:
            continue
        for what in ("weapon", "camera"):
            if what + "_v" in a and what + "_v" in b:
                if what == "camera" and (a["cut"] or b["cut"]):
                    continue
                jump = size(minus(b[what + "_v"], a[what + "_v"]))
                if jump > KINK[what]:
                    found.append((b["t"], what, jump))
        jump = sum(size(minus(b["body_v"][p], a["body_v"][p])) for p in b["body_v"] if p in a["body_v"]) / max(len(b["body_v"]), 1)
        if jump > KINK["body"]:
            found.append((b["t"], "body", jump))
    return found


def stops(lines, what):
    """Stretches of three pictures or more in which this part stands still while the move runs."""
    out, start = [], None
    for l in lines + [{"t": 1e9, what: 1e9}]:
        still = l["t"] >= 0 and l.get(what, 1e9) < STILL[what]
        if still and start is None:
            start = l["t"]
        elif not still and start is not None:
            if last - start > 0.04:
                out.append((start, last))
            start = None
        last = l["t"]
    return out


def summary(data, lines):
    move = [l for l in lines if l["t"] >= 0]
    k = kinks(lines)
    out = {"pictures": len(move)}
    for what in ("body", "weapon", "camera"):
        mine = [x for x in k if x[1] == what]
        out[what + " jerks"] = "%d, worst %.3g" % (len(mine), max([x[2] for x in mine], default=0))
    for what in ("body", "weapon", "camera", "cloth"):
        s = stops(lines, what)
        out[what + " stands still"] = "%.2f s in %d stretches" % (sum(b - a for a, b in s), len(s))
    out["everything still at once"] = "%d pictures" % sum(1 for l in move if all(l.get(w, 0) < STILL[w] for w in STILL))
    out["cloth ends that ever move"] = "%d of %d" % (len({p for l in move for p, v in l["ends"].items() if v > 0.1}), len(move[-1]["ends"]))
    return out, k


def main():
    files = [a for a in sys.argv[1:] if not a.startswith("--")]
    every = next((int(a[8:]) for a in sys.argv if a.startswith("--every=")), 3)
    if not files:
        sys.exit(__doc__)
    data, lines = read(files[0])
    if "--no-table" not in sys.argv:
        print("%s %s\n  time  frame  clip second  pace   body  weapon  camera  cloth  (deg/s, deg/s, m/s, m/s)" % (data["hero"], data["move"]))
        for l in lines[::every]:
            if l["t"] >= -0.05:
                print("%6.2f %6.1f  %-14s %5.2f %5.2f %6.0f %7.0f %7.2f %6.2f%s" % (l["t"], l["t"] * 30, l["clip"][-14:], l["at"], l["pace"], l["body"], l.get("weapon", 0), l.get("camera", 0), l["cloth"], "  CUT" if l.get("cut") else ""))
    now, k = summary(data, lines)
    old = summary(*read(files[1]))[0] if len(files) > 1 else {}
    print("\n%-28s %-26s %s" % (data["hero"] + " " + data["move"], "now", "before" if old else ""))
    for key, value in now.items():
        print("%-28s %-26s %s" % (key, value, old.get(key, "")))
    print("jerks at (seconds, part, size): " + ", ".join("%.2f %s %.3g" % x for x in k[:60]))
    for what in ("body", "weapon", "camera"):
        print(what + " still: " + ", ".join("%.2f-%.2f" % s for s in stops(lines, what)))


main()

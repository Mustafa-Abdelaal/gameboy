"""How a hero covers ground (numbers: move_limits.json, "travel"). `form` uses it to say which way of moving a row needs, `find` to look
for the right clip, `plan` to make its steps fit the path so that no foot slides."""
import json
import math
import os
import re

HERE = os.path.dirname(os.path.abspath(__file__))
BATTLE = os.path.join(os.path.dirname(os.path.dirname(HERE)), "content", "presentation", "battle_presentation.tres")
LIMITS = json.load(open(os.path.join(HERE, "move_limits.json"), encoding="utf-8"))["travel"]
F = 60.0
CYCLES = ("walk", "run", "dash")      # one step after the other; the clip is a loop
ON_FOOT = ("step", "walk", "run")      # the verbs that carry a hero over the floor


def x_at(rows, frame):
    """The hero's place on the floor at a form frame: straight lines between the G rows, as the game moves him."""
    marks = [(int(g[0]), float(g[1])) for g in rows["G"]]
    if not marks:
        return 0.0
    if frame <= marks[0][0]:
        return marks[0][1]
    for (a, x), (b, y) in zip(marks, marks[1:]):
        if frame <= b:
            return x + (y - x) * (frame - a) / max(1, b - a)
    return marks[-1][1]


def battle_gap(path=BATTLE):
    """Metres over the floor between the middle of the heroes and the middle of the enemies in the battle."""
    with open(path, encoding="utf-8") as f:
        text = f.read()
    a, b = ([float(x) for x in re.search(r"^%s = Vector3\(([^)]*)\)" % name, text, re.M)[1].split(",")] for name in ("party_center", "enemy_center"))
    return math.hypot(a[0] - b[0], a[2] - b[2])


def gap_problems(rows, limbs):
    """[(FAIL, text)]: a hero who goes to the enemy and touches it himself must plan the way he has in the battle.
    A thing that is thrown finds the enemy by itself, and a gift for a friend has another distance."""
    hits = [c for c in rows["C"] if c[3] == "hit"]
    if not rows["G"] or not any(c[1] in limbs for c in hits):
        return []
    first = rows["G"][0]
    planned, real = float(first[2]) - float(first[1]), round(battle_gap(), 1)
    if abs(planned - real) <= LIMITS["gap_off_m"]:
        return []
    at_hit = x_at(rows, min(int(c[0]) for c in hits if c[1] in limbs)) - float(first[1]) + real - planned
    return [("FAIL", "G %s: the enemy stands %.1f m away, in the battle it is %.1f m. Fix: add %.1f to the enemy's place in every G row, and let the hero run to about %.1f, "
                     "so that he stands as close at the hit as now." % (first[0], planned, real, real - planned, at_hit))]


def metres(rows, a, b):
    return abs(x_at(rows, b) - x_at(rows, a))


def way(m, frames):
    """-> step, walk, run, dash, leap (off the floor) or None when no way of moving fits this distance in this time."""
    if m <= LIMITS["step"]["most_m"] and LIMITS["step"]["frames"][0] <= frames <= LIMITS["step"]["frames"][1]:
        return "step"
    speed = m / frames * F
    for name in CYCLES:
        if LIMITS[name]["speed"][0] <= speed <= LIMITS[name]["speed"][2] and m >= LIMITS[name]["step_m"] * 0.9:
            return name
    return "leap" if speed > LIMITS["dash"]["speed"][2] and m / frames <= LIMITS["off_floor_m"] else None


def frames_for(name, m):
    """Fewest and most frames for a distance in one way of moving."""
    low, _, high = LIMITS[name]["speed"]
    return -int(-m / high * F // 1), int(m / low * F)


def choices(m):
    """What to write in the row instead, in words."""
    if m <= LIMITS["step"]["most_m"]:
        return "`step` in %d to %d frames" % tuple(LIMITS["step"]["frames"])
    out = [] if m > LIMITS["walk"]["most_m"] else ["`walk` in %d to %d frames" % frames_for("walk", m)]
    out += ["`run` in %d to %d frames" % (frames_for("dash", m)[0], frames_for("run", m)[1])]
    return ", or ".join(out + ["a leap (`pounce`, off_floor) in %d frames or more" % -int(-m / LIMITS["off_floor_m"] // 1), "`vanish`"])


def problems(rows, beats):
    """[(FAIL or WARN, text)]: rows on foot whose distance and time ask for another way of moving. beats: [(first, last, verb, feet)]"""
    out = []
    for a, b, verb, feet in beats:
        if verb not in ON_FOOT:
            continue
        m = metres(rows, a, b)
        tag = "A %d>%d %s: %.1f m in %d frames" % (a, b, verb, m, b - a)
        if m < LIMITS["least_m"]:
            if verb != "step":
                out.append(("FAIL", "%s. The G rows do not move him, so he would run on the spot. Fix: give the distance in G." % tag))
            continue
        name = way(m, b - a)
        if name == "walk" and m > LIMITS["walk"]["most_m"] + 0.05:
            out.append(("WARN", "%s. A walk is %g m at most, or the player waits. Fix: `vanish` first and walk the last metre, or %s." % (tag, LIMITS["walk"]["most_m"], choices(m))))
        if name == verb or (verb == "run" and name == "dash"):
            continue
        speed = m / (b - a) * F
        why = {"step": "that is one step", "walk": "that is a walk", "run": "that is a run", "dash": "that is a dash (a fast run)", "leap": "that is as fast as a leap: his feet would slide",
               None: "%.1f m a second fits no way of moving" % speed}[name]
        out.append(("FAIL", "%s, %s. Fix: %s." % (tag, why, choices(m))))
    return out


def cycle_pieces(entry, m, frames, hip):
    """A loop played so that its steps cover m metres in this time and end on the foot that ends the loop.
    -> (speed of the clip, [(from, to)], steps). hip: how high this hero's hips stand, in metres."""
    c = entry["cycle"]
    own = c["speed"] * hip                                      # metres a second at normal speed
    speed = m / (frames / F) / own
    left, length, out = frames / F * speed, entry["length"], []
    while left > 1e-6:
        size = min(left, length)
        out.insert(0, (length - size, length))
        left -= size
    if len(out) > 1 and out[0][1] - out[0][0] < 2 / F:        # a first piece of a frame or two only makes a jerk
        out.pop(0)
        out[0] = (out[0][0], out[0][1])
    return speed, out, m / (c["step"] * hip)

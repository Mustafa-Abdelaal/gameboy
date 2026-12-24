"""Picks the battle's camera move for a form from its M rows, with the table camera_moves.json. Used by plan, wire and try."""
import json
import os

import travel

HERE = os.path.dirname(os.path.abspath(__file__))
TABLE = os.path.join(HERE, "camera_moves.json")
MOVING = ("push", "pull", "follow", "whip", "orbit")


def start(row):
    return int(row[0].split(">")[0])


def half(frame):
    """A form frame (60 a second) on the timeline (30 a second), rounded toward 0."""
    return int(frame / 2)


def strike_start(rows):
    """The frame a blow without a thrown thing sets off: the start of the last strike before the hit, else None."""
    found = [start(a) for a in rows["A"] if a[1] == "strike" and start(a) < 0]
    return found[-1] if found else None


def run(rows):
    """Metres the hero covers before the first hit; 0 when he ends up behind the enemy (no camera runs along past him)."""
    G = rows.get("G", [])
    if not G:
        return 0.0
    hit = min((int(c[0]) for c in rows["C"] if c[3] == "hit"), default=0)
    if past(rows, hit) > 0:
        return 0.0
    return travel.x_at(rows, hit) - float(G[0][1])


def past(rows, frame):
    """Metres the hero stands behind the enemy at a form frame; below 0 in front of him."""
    G = rows.get("G", [])
    return travel.x_at(rows, frame) - float(G[0][2]) if G else 0.0


def foe_up(rows):
    """The highest the G rows lift the enemy, in metres: a launched enemy needs a picture that holds him and the hero below him."""
    return max((float(g[3]) for g in rows.get("G", []) if len(g) > 3), default=0.0)


def own_shot(i, row, table, shots, at=half, rows=None):
    """Adds the camera shot row i asks for to `shots`. -> None, or why there is none."""
    shot, words = "%s %s" % (row[1], row[2]), " ".join(row[3:]).lower()
    a, b = (int(x) for x in row[0].split(">"))
    found = next((s for s in table if shot in s["opens"] and not any(w in words for w in s["never"])
                  and ("needs" not in s or any(w in words for w in s["needs"]))
                  and ("past_m" not in s or past(rows or {}, min(b, max(a, 0))) >= s["past_m"])), None)
    if not found:
        return "no camera shot shows '%s' (there are: %s)" % (shot, ", ".join(sorted({o for s in table for o in s["opens"]})))
    shots.append(dict(row=i, name=found["name"], frame=at(a), times=["there %d" % (0 if row[2] == "cut" else max(half(b - a), 1))]))
    return None


def pick(kind, thrown, rows, path=TABLE, at=half):
    """-> dict: name (None when nothing fits), frame (timeline frame of the cue), times (the cue's lines),
    shots [dict(row, name, frame, times)]: later rows that get a camera shot of their own (a cut, a face after the hit),
    at: form frame -> timeline frame; wire gives the game's own clock (hit_clock.Clock.at).
    rows {M row number: None when the move or a shot shows it, else why not}. Rows that never need a move (return, shake, still) are left out."""
    out = dict(name=None, frame=None, times=[], shots=[], rows={})
    moving = [(i, m) for i, m in enumerate(rows["M"]) if m[2] in MOVING or m[2] == "cut"]
    if not moving:
        return out
    with open(path, encoding="utf-8") as f:
        table = json.load(f)
    moves = table["moves"]
    if moving[0][1][2] == "cut":      # nothing leads up to it: every row is a shot of its own
        for i, m in moving:
            out["rows"][i] = own_shot(i, m, table["shots"], out["shots"], at, rows)
        return out
    opening = moving[0][1]
    shot, words = "%s %s" % (opening[1], opening[2]), " ".join(opening[3:]).lower()
    fits = [m for m in moves if m["thrown"] == thrown and kind in m.get("kinds", [kind]) and shot in m["opens"] and run(rows) >= m.get("run_m", 0)
            and foe_up(rows) >= m.get("foe_up_m", 0)]
    move = next((m for m in fits if not any(w in words for w in m["never"])), None)
    if move is None:
        why = "no camera move opens with '%s' for a %s" % (shot, "thrown move" if thrown else "melee move")
        if fits:
            why = "%s does not show '%s'" % (fits[0]["name"], next(w for w in fits[0]["never"] if w in words))
        out["rows"] = {i: why if n == 0 else "the opening shot has no camera move" for n, (i, _) in enumerate(moving)}
        return out
    out["name"], out["frame"] = move["name"], at(start(opening))
    for n, (i, m) in enumerate(moving):
        inside = n == 0 or "%s %s" % (m[1], m[2]) in move["also"]
        if n and (not inside or out["shots"] or m[2] == "cut" or m[1] == "face" and start(m) > 0):
            out["rows"][i] = own_shot(i, m, table["shots"], out["shots"], at, rows)
            if out["rows"][i] and not out["shots"]:
                out["rows"][i] = "%s has no '%s %s', and no shot of its own shows it" % (move["name"], m[1], m[2])
        else:
            out["rows"][i] = None
    leaves = next((int(c[0]) for c in rows["C"] if c[3] == "release"), None) if thrown else strike_start(rows)
    home = next((start(m) for m in rows["M"] if m[2] == "return"), None)
    last = 0
    first = at(min((int(c[0]) for c in rows["C"] if c[3] == "hit"), default=0)) - out["frame"]
    if move.get("there") and first > 1:      # beside him before the first blow, however short the run is
        last = min(move["there"], first // 2)
        out["times"].append("there %d" % last)
    for mark, frame in (("release", leaves), ("hit", 0), ("home", home)):
        if frame is not None and at(frame) - out["frame"] > last:
            last = at(frame) - out["frame"]
            out["times"].append("%s %d" % (mark, last))
    return out

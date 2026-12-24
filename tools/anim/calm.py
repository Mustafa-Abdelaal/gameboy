"""Calm body: how many separate things do the arms do, and does one of them rest? A relaxed hero who keeps moving his arms
looks nervous. Used by check_form.py (the form) and plan_move.py (the finished recipe).
Numbers and where they come from: move_limits.json, "calm". Frames are 60 a second, frame 0 is the main hit."""
import json
import math
import os
import re

import find_clip as fc
import gesture_chain as gc
import gesture_words as gw
import reading

C = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "move_limits.json"), encoding="utf-8"))["calm"]
SIDE = {"R": "right hand", "L": "left hand", "RL": "both hands"}
HOME = ("ready", "settle", "home")
AIR = "stays in the air"
HOLDS = re.compile(r"\bon (?:the|his|her) (grip|hilt|sheath|scabbard|sword|staff|book|cane)\b", re.I)


def temper(head):
    """-> (name, limits). The hero's own temper wins over FEEL; a heavy may do a little more.
    His own is "temper" in pipeline/<id>/hero.json, else "heroes" in move_limits.json."""
    hero = (head.get("HERO") or " ").split()[0].lower()
    feel = head.get("FEEL", "")
    path = os.path.join(fc.ROOT, "pipeline", hero, "hero.json")
    own = None
    if os.path.isfile(path):
        with open(path, encoding="utf-8") as f:
            own = json.load(f).get("temper")
    name = own or C["heroes"].get(hero) or next((k for k, words in C["words"].items() if re.search(r"\b(%s)" % words, feel, re.I)), C["else"])
    more = C["heavy_more"] if head.get("KIND") == "heavy" else {}
    return name, {k: v if v is None else v + more.get(k, 0) for k, v in C["tempers"][name].items()}


def hands_of(b):
    return ("RL" if gw.BOTH.search(b["pose"]) else "R") if b["lead"] == "blade" else gw.leads(b)


def actions(rows, sentence=""):
    """-> (every arm action {"b": beat, "sides", "blow"}, frames of each arm by where it is {"R": {place: frames}}, small waves [(beat, how many)]).
    Getting ready, the blow and its follow-through are one action."""
    beats = fc.beats(rows)
    out, where, waves = [], {"R": {}, "L": {}}, []
    state, ready = {"R": C["loose"], "L": C["loose"]}, None

    def act(b, sides, blow=False):
        out.append({"b": b, "sides": "".join(s for s in "RL" if s in sides), "blow": blow})
    for i, b in enumerate(beats):
        lead, verb, got, new = hands_of(b), b["verb"], gw.acts(b, sentence), dict(state)
        said = gw.pieces(b)[0]
        for s in "RL":
            on = next((m for m in map(HOLDS.search, said[s]) if m), None)
            if on and s not in lead:
                new[s] = "rests on the " + on[1].lower()
            elif gw.KNOWN.get(got[s]):
                new[s] = C["places"].get(got[s], AIR)
            elif got[s] == "rest" and s not in lead:
                new[s] = C["loose"]
        moved = [s for s in "RL" if gw.KNOWN.get(got[s]) and new[s] != state[s]]
        busy = set(lead) if verb not in ("wait", "hold") else set()
        if verb in reading.READY:
            if verb == "gather" and lead:
                ready = ready or (b, lead)
            others = [s for s in moved if s not in lead]
        else:
            deed = verb in reading.BLOW + ("cast", "gesture", "draw", "sheathe")
            if ready and deed and not set(ready[1]) & set(lead or moved):      # the hand was lifted for nothing
                act(*ready)
            if deed:
                sides = lead or "".join(moved) or ("R" if verb in ("draw", "sheathe") else "")
                if verb == "gesture" and sides and all(new[s] == state[s] != AIR for s in sides):
                    sides = ""      # it is there already
                if sides:
                    act(b, sides, verb in reading.BLOW + ("cast",))
                busy |= set(sides)
                others = [s for s in moved if s not in sides]
            else:
                others = moved if verb not in HOME else []
            if verb != "follow":
                ready = None
        if i and others:
            act(b, others)
            busy |= set(others)
        again = gc.reps_of(b) - 1 if verb == "gesture" else 0
        m = re.search(fc.LIMITS["body"]["wave"]["words"], b["pose"], re.I)
        if m:
            again = fc.LIMITS["body"]["wave"]["count"][m[1].lower()]
        if again:
            waves.append((b, again))
        for s in "RL":
            if (s in busy or s in lead) and new[s] == state[s] and new[s] != AIR:
                new[s] = AIR if verb not in HOME else C["loose"]
            place = "moves" if s in busy or (verb in HOME and state[s] == AIR) else new[s]
            if verb in HOME and new[s] == AIR:
                new[s] = C["loose"]
            where[s][place] = where[s].get(place, 0) + b["n"]
        state = new
    return out, where, waves


def rested(where):
    """The arm that rests more -> (side, share of the time, where it mostly is)"""
    def share(s):
        return sum(n for place, n in where[s].items() if place not in ("moves", AIR)) / max(1, sum(where[s].values()))
    side = max("RL", key=lambda s: (share(s), -where[s].get(C["loose"], 0)))
    places = {p: n for p, n in where[side].items() if p not in ("moves", AIR)}
    return side, share(side), max(places, key=places.get) if places else ""


def called(x):
    return '%s (%s: "%s")' % (x["b"]["label"], SIDE[x["sides"]], reading.few(x["b"]["pose"]))


def problems(head, rows):
    """[(FAIL, text)] and the line "Arms: ..." as the last one"""
    name, T = temper(head)
    acts, where, waves = actions(rows, head.get("SENTENCE", ""))
    side, share, place = rested(where)
    out, n = [], len(acts)
    blows = [x for x in acts if x["blow"] and x["b"]["a"] <= 0]
    main = blows[-1] if blows else next((x for x in acts if x["b"]["a"] <= 0), None)
    before = [x for x in acts if main and x is not main and x["b"]["a"] < main["b"]["a"]]
    after = [x for x in acts if main and x["b"]["a"] > main["b"]["a"]]
    acting = main["sides"][0] if main else "R"

    def drop(some, many):
        """What goes first: the other hand, then what comes last."""
        return "; ".join(called(x) for x in sorted(some, key=lambda x: (x["sides"] == acting, -x["b"]["a"]))[:many])
    if n > T["actions"]:
        out.append(("FAIL", "Arms: %d separate arm actions; a %s hero makes at most %d, else it looks nervous. Fix: drop %s. Show the temper with head, eyes, weight and hips." % (
            n, name, T["actions"], drop([x for x in acts if x is not main], n - T["actions"]))))
    if "before" in T and len(before) > T["before"]:
        out.append(("FAIL", "Arms: %d gestures before the blow; a %s hero makes at most %d. Fix: drop %s." % (len(before), name, T["before"], drop(before, len(before) - T["before"]))))
    if "after" in T and len(after) > T["after"]:
        out.append(("FAIL", "Arms: %d gestures after the blow; a %s hero makes at most %d. Fix: drop %s." % (len(after), name, T["after"], drop(after, len(after) - T["after"]))))
    if T["both"] is not None:
        both = [x for x in acts if x["sides"] == "RL"][T["both"]:]
        other = both + [x for x in acts if len(x["sides"]) == 1 and x["sides"] != acting]
        if other:
            free = "L" if acting == "R" else "R"
            out.append(("FAIL", "Arms: both hands are busy; a %s hero acts with one hand and rests the other. Fix: keep the %s on the hip, a book or hanging loose, and drop %s." % (
                name, SIDE[free], "; ".join(called(x) for x in other))))
    if share < T["rest"]:
        out.append(("FAIL", "Arms: the quieter arm (%s) rests %d%% of the time; a %s hero rests one arm at least %d%%. Fix: say where it rests (\"right hand on her hip\", \"left hand loose by her side\") and give its work to the other hand." % (
            SIDE[side], round(100 * share), name, round(100 * T["rest"]))))
    if waves and not T["waves"]:
        out.append(("FAIL", "Arms: %s repeats a small hand movement; that reads as nervous on a %s hero. Fix: one slow line (\"the hand sinks slowly\")." % (waves[0][0]["label"], name)))
    out.append(("", "Arms: %d action%s (%s hero, at most %d)%s" % (n, "" if n == 1 else "s", name, T["actions"], ", %s %s %d%%" % (SIDE[side], place, round(100 * share)) if place else "")))
    return out


# --- the finished recipe ---

def path(points, fps=60):
    """One hand seen from its own shoulder, in hip heights -> how far it travels, how many separate strokes it makes, how often
    it goes back the way it came, and the share of the time it is still. Star Rail's clips were measured with this too."""
    n = len(points)
    if n < 6:
        return {"path": 0.0, "strokes": 0, "turns": 0, "still": 1.0}
    q = [[sum(points[min(max(i + k, 0), n - 1)][a] for k in range(-2, 3)) / 5 for a in range(3)] for i in range(n)]
    v = [math.dist(a, b) * fps for a, b in zip(q, q[1:])]
    cuts = [0] + [i for i in range(2, len(v) - 2) if v[i] == min(v[max(0, i - 4):i + 5])] + [len(v)]

    def line(s):
        return [x - y for x, y in zip(q[s[1]], q[s[0]])]
    found = []
    for a, b in zip(cuts, cuts[1:]):
        w = line((a, b))
        if math.hypot(*w) < C["stroke_noise"]:
            continue
        if found:
            u = line(found[-1])
            if sum(x * y for x, y in zip(u, w)) > 0.5 * math.hypot(*u) * math.hypot(*w) and a - found[-1][1] <= 6:      # it goes on the same way
                found[-1][1] = b
                continue
        found.append([a, b])
    big = [s for s in found if math.hypot(*line(s)) >= C["stroke"]]
    turns = sum(sum(x * y for x, y in zip(line(a), line(b))) < 0 for a, b in zip(big, big[1:]))
    return {"path": sum(v) / fps, "strokes": len(big), "turns": turns, "still": sum(x < C["still"] for x in v) / len(v)}


def from_shoulder(bones, hip, side):
    """The hand seen from its shoulder, in the directions of the chest: a body that leans or turns does not count as arm work."""
    out = []
    for hips, neck, l, r, hand in zip(*(bones[k]["pos"] for k in ("Hips", "Neck", "LeftUpperArm", "RightUpperArm", side + "Hand"))):
        up = unit([a - b for a, b in zip(neck, hips)])
        x = [a - b for a, b in zip(l, r)]
        flat = sum(a * b for a, b in zip(x, up))
        x = unit([a - flat * b for a, b in zip(x, up)])
        z = [x[1] * up[2] - x[2] * up[1], x[2] * up[0] - x[0] * up[2], x[0] * up[1] - x[1] * up[0]]
        d = [(a - b) / hip for a, b in zip(hand, l if side == "Left" else r)]
        out.append([sum(a * b for a, b in zip(d, axis)) for axis in (x, up, z)])
    return out


def unit(v):
    size = math.hypot(*v) or 1.0
    return [a / size for a in v]


def recipe_lines(head, motions):
    """motions: what gesture_fit.motion gives for each recipe of the move -> (line for `plan`, WARN lines)"""
    name, T = temper(head)
    sums = {}
    for side in ("Right", "Left"):
        parts = [path(from_shoulder(m["bones"], m["hip"], side), m["fps"]) for m in motions]
        sums[side] = {k: sum(p[k] for p in parts) for k in ("path", "strokes", "turns")}
    said = "Arms in the recipe: " + ", ".join("%s hand travels %.1f hip heights and turns back %d times" % (s.lower(), v["path"], v["turns"]) for s, v in sums.items())
    warns = []
    for s, v in sums.items():
        if v["path"] > T["path"] or v["turns"] > T["turns"]:
            warns.append("WARN  the %s hand travels %.1f hip heights and turns back %d times; a %s hero stays under %.1f and %d.  Fix: fewer places for that hand, or keep it where it is."
                         % (s.lower(), v["path"], v["turns"], name, T["path"], T["turns"]))
    return said + " (%s hero: at most %.1f and %d)" % (name, T["path"], T["turns"]), warns

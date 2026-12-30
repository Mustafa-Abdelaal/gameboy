#!/usr/bin/env python3
"""tools/ult/ult.sh <id> card|body|camera|wire|watch|unwire [<card>] [--dry-run]

One ultimate, from its shot card (pipeline/<id>/forms/<Name>.form.md, KIND: ultimate) to the real battle. How to fill
a card: .claude/skills/animate-ultimate/references/card.md. Every number behind a word of the card is in shots.json.

  card    checks all rows; every FAIL line says how to fix it. Also writes the card for the body clip
          (pipeline/<id>/work/ult/<Name>.form.md, slow motion taken out)
  body    makes the body clip from the A rows: plans it, builds and checks it, saves it, names it in the skin.
          Stops at the first thing that needs a decision, with one STOP line. Running it again goes on from there
  camera  writes content/presentation/camera/moves/<id>_ult.tres and names it in camera_rig.tres
  wire    camera + timeline + effect schedule + skin lines. Running it twice changes nothing
  unwire  puts back what was there before the first wire
  watch   plays it in an invisible battle at 60 pictures a second, prints ANSWER lines, writes the picture strip
Exit code: 0 done, 1 a FAIL, a STOP or a no, 2 could not run, 3 WAIT memory (body: wait a minute, same command again).
"""
import argparse
import glob
import json
import math
import os
import re
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(os.path.dirname(HERE), "anim"))
import body  # noqa: E402
import check_form  # noqa: E402
import move  # noqa: E402
import plan_move  # noqa: E402
import wire_move as wm  # noqa: E402

ROOT = wm.ROOT
with open(os.path.join(HERE, "shots.json"), encoding="utf-8") as f:
    TABLE = json.load(f)
RIMS = {"orange": "1, 0.55, 0.22", "white": "0.85, 0.92, 1", "blue": "0.4, 0.65, 1", "red": "1, 0.25, 0.2"}    # W `stage dark, rim=white`
COLD_KEY = "0.6, 0.74, 1"      # W `stage dark, cold blue`: what is left of the light on the arena
SHOTS, MOVES, EASES, PLACES, LIM = (TABLE[k] for k in ("shots", "moves", "eases", "places", "limits"))
ANCHORS = {"ACTOR": 0, "TARGET": 1, "TARGETS_CENTRE": 2, "ENEMIES_CENTRE": 3, "PARTY_CENTRE": 4}
OWN = "SBXN"           # rows only an ultimate has
MOVE, EACH, LAST, FIRST = 0, 1, 2, 3    # TimelineCue.Scope
COLOUR_GOES = re.compile(r"\bcolou?rs? drains?\b", re.I)
RIG = "content/presentation/camera/camera_rig.tres"
VERBS = "appear grow rattle spin held fly open hover lock burst fade".split()
NOT_SEEN = "not seen"
PROPS, SETS = "content/presentation/props", "content/presentation/stage_sets"
Stop = wm.Stop


# ---------------------------------------------------------------- reading the card

class Card:
    def __init__(self, cid, path, text=None):
        self.cid, self.path = cid, path
        if text is None:
            blocks = check_form.forms(path)
            if len(blocks) != 1:
                raise Stop("%s must hold exactly one ```form block, it has %d." % (path, len(blocks)))
            text = blocks[0]
        self.text = text
        self.head, self.rows = check_form.parse(text)
        self.rows.update({k: [] for k in OWN})
        for line in text.splitlines():
            c = [x.strip() for x in line.split("|")]
            if c[0] in OWN and len(c) > 1:
                self.rows[c[0]].append(c[1:])
        self.name = self.head.get("MOVE", "")

    def excused(self, rule):
        return any(x[0].lower().startswith(rule) for x in self.rows["X"])


def ends(field):
    m = re.fullmatch(r"(-?\d+)>(-?\d+)", field)
    return (int(m[1]), int(m[2])) if m else None


def find_card(cid, given=None):
    if given:
        path = given if os.path.isabs(given) or os.path.isfile(given) else os.path.join(ROOT, given)
        if not os.path.isfile(path):
            raise Stop("there is no card %s. Fix: check the spelling." % given)
        return Card(cid, path)
    found = []
    for path in sorted(glob.glob(os.path.join(ROOT, "pipeline", cid, "forms", "*.form.md"))):
        with open(path, encoding="utf-8") as f:
            if re.search(r"^KIND:\s*ultimate", f.read(), re.M):
                found.append(path)
    if len(found) != 1:
        raise Stop("%s in pipeline/%s/forms/ with `KIND: ultimate`. Fix: %s." % (
            "there is no card" if not found else "there are %d cards" % len(found), cid,
            "write one, see references/card.md" if not found else "say which with --card <file>"))
    return Card(cid, found[0])


# ---------------------------------------------------------------- the two clocks

def lived_in(shown, speed):
    """Frames the game lives while the viewer sees `shown`: whole frames of a timeline, which count two each."""
    return shown if speed == 1 else max(2, 2 * round(shown * speed / 2))


def game_clock(rows):
    """Card frames are what the viewer sees, 60 a second. In a slow part (T row) the game itself lives fewer frames:
    24 card frames at 0.2 are 4. -> function card frame -> game frame, 0 stays 0."""
    slow = []
    for r in rows["T"]:
        speed = re.match(r"\d*\.?\d+", r[1])
        if speed and ends(r[0]):
            a, b = ends(r[0])
            slow.append((a, b, lived_in(b - a, float(speed[0])) / (b - a)))

    def g(frame):
        low, high = sorted((0, frame))
        lived = high - low
        for a, b, speed in slow:
            lived -= max(0, min(b, high) - max(a, low)) * (1 - speed)
        return lived if frame >= 0 else -lived
    return g


def on_game_clock(card):
    """The normal rows with every frame on the game's own clock (whole frames, 60 a second)."""
    g = game_clock(card.rows)
    out = {}
    for lane, lines in card.rows.items():
        out[lane] = []
        for r in lines:
            pair = ends(r[0])
            if pair:
                a, b = round(g(pair[0])), round(g(pair[1]))
                field = "%d>%d" % (a, max(b, a + 1))
            else:
                field = str(round(g(int(r[0])))) if lane in "CGN" and re.fullmatch(r"-?\d+", r[0]) else r[0]
            out[lane].append([field] + r[1:])
    return out


def body_card(card):
    """The card as tools/anim/move.sh reads it: normal rows only, on the game's clock."""
    clock = game_clock(card.rows)
    head = "\n".join("%s: %s" % (k, re.sub(r"\((-?\d+)\)", lambda m: "(%d)" % round(clock(int(m[1]))), v) if k == "WEAPON" else v) for k, v in card.head.items() if k != "FLURRY")
    rows = on_game_clock(card)
    for r in rows["A"]:     # frames named in the text of a pose: "snaps at -396"
        r[4:] = [re.sub(r"\b(at|on|by) (-?\d+)\b(?! ?(?:degrees|cm|m\b|%))", lambda m: "%s %d" % (m[1], round(clock(int(m[2])))), x) for x in r[4:]]
    lines = form_lines(rows)
    return "Written by tools/ult/ult.sh from %s. Do not edit.\n\n```form\n%s\n%s\n```\n" % (os.path.basename(card.path), head, "\n".join(lines))


def form_lines(rows):
    rows = dict(rows, C=[r for r in rows["C"] if not (r[0].startswith("-") and r[3] == "hit")])     # the first of two blows: check_form.py knows one hit
    return [" | ".join([lane] + r) for lane in "AECGFHPKVWTD" for r in for_form_check(lane, rows[lane]) + (falls_of_set(rows) if lane == "P" else [])]


def falls_of_set(rows):
    """A part of the set can be the thing that hits (a seal as wide as the stage): its state `fall` that ends on the hit counts as the flight check_form.py asks for."""
    out = []
    for w in rows["W"]:
        for state, a, b in (set_states(w) or (None, []))[1]:
            out += [["%d>%d" % (a, b), c[1], "fly", "above_target", "0.0 m", "a part of the set"] for c in rows["C"] if state == "fall" and b is not None and c[0] == str(b)]
    return out


def for_form_check(lane, lines):
    """check_form.py knows neither the two places nor the shorter rows only an ultimate has."""
    out = []
    for r in lines:
        if lane == "P" and len(r) > 3:
            r = r[:3] + [re.sub(r"above_enemies|between_enemies", "above_target", r[3])] + r[4:]
        elif lane == "E" and len(r) > 1 and r[1] == "crushed":
            r = [r[0], "jolt"] + r[2:]
        out.append(r)
    return out


def crushed(rows):
    """[(start, end)] of the E rows in which the enemies lie under the thing that hit them."""
    return [ends(r[0]) for r in rows["E"] if len(r) > 1 and r[1] == "crushed" and ends(r[0])]


def with_tumble(card_rows, frame, path):
    """The enemies' path, tumbling where an E row `fly`, `launch` or `tumble` says `tumbling <n> turns`, and off to one
    side of the picture where it says `<n> m left` or `<n> m right` (as seen from behind the hero)."""
    for r in card_rows["E"]:
        words = " ".join(r[2:])
        said = re.search(r"\btumbling (\d+(?:\.\d+)?) turns?\b", words)
        aside = re.search(r"\b(\d+(?:\.\d+)?) m (left|right)\b", words)
        if not (said or aside) or r[1] not in ("fly", "launch", "tumble"):
            continue
        a, b = (wm.half(x) - frame for x in wm.span(r))
        out = []
        for line in path:
            at, words = int(line.split()[0]), line.split()
            if at > a and words[1] != "home":
                place = len(words) - 1 if words[-1] in ("rise", "fall", "cut", "in_out") else len(words)
                share = min((at - a) / max(b - a, 1), 1)
                if said:
                    words.insert(place, "spin %s" % wm.num(round(float(said[1]) * share, 2)))
                if aside:       # the body faces the hero: its right is the picture's left
                    words[place:place] = [{"left": "right", "right": "left"}[aside[2]], wm.num(round(float(aside[1]) * share, 2))]
            out.append(" ".join(words))
        path = out
    return path


# ---------------------------------------------------------------- shots

def read_shot(r):
    """An S row -> dict, or a string that says what is wrong with it."""
    if len(r) != 8:
        return "has %d fields, needs 8: frames, start, shot, move, tilt, hero, enemies, what the viewer sees" % len(r)
    if not ends(r[0]) or ends(r[0])[0] >= ends(r[0])[1]:
        return "frames are written start>end, like -174>-76"
    a, b = ends(r[0])
    out = dict(a=a, b=b, start=r[1], hero=r[5], enemies=r[6], says=r[7], game=r[2] == "game idle", more={}, flags=set(), ease=None, move="still", tilt=0.0)
    if r[1] not in ("cut", "runs on"):
        return "starts with '%s', needs `cut` or `runs on`" % r[1]
    for who in ("hero", "enemies"):
        words = set(re.split(r"[,\s]+", out[who].replace(NOT_SEEN, "not_seen")))
        unknown = words - set(PLACES) - {"not_seen", "silhouette"}
        if unknown:
            return "%s on screen: unknown word '%s'. Use %s, silhouette or not seen" % (who, sorted(unknown)[0], ", ".join(PLACES))
        out[who] = words
    if out["game"]:
        return out
    name, _, yaw = r[2].partition("@")
    name, _, view = name.partition(":")
    if name not in SHOTS:
        return "unknown shot '%s'. Use one of: %s" % (name, " ".join(SHOTS))
    if (name == "SET") != bool(re.fullmatch(r"\w+", view)) or view and yaw:
        return "a view of a set is written SET:<view>, like SET:castle, without a yaw"
    out["view"] = view
    out.update(shot=name, yaw=float(yaw) if re.fullmatch(r"\d+(\.\d+)?", yaw) else SHOTS[name]["yaw"])
    if yaw and not re.fullmatch(r"\d+(\.\d+)?", yaw):
        return "yaw '%s' is not a number from 0 (behind the hero) to 180 (in front)" % yaw
    if not re.fullmatch(r"-?\d+(\.\d+)?", r[4]):
        return "tilt '%s' is not a number of degrees" % r[4]
    out["tilt"] = float(r[4])
    words = [w for w in re.split(r"[,\s]+", r[3]) if w]
    if not words or words[0] not in MOVES:
        return "unknown camera move '%s'. Use one of: %s" % (words[0] if words else "", " ".join(MOVES))
    out["move"] = words[0]
    for w in words[1:]:
        field, eq, value = w.partition("=")
        if w in EASES:
            out["ease"] = w
        elif w in ("from_head", "follow"):
            out["flags"].add(w)
        elif field in ("follow", "look") and eq and re.fullmatch(r"\w+", value):
            out[field] = value
        elif field in ("height", "look_height", "size", "fov", "yaw", "hold", "stand", "turn", "tilt", "end", "end_height") and re.fullmatch(r"-?\d+(\.\d+)?", value):
            out["more"][field] = float(value)
        else:
            return "unknown word '%s' after the move. Use an ease (%s), from_head, follow, follow=<body, R_hand, L_hand, hips or a prop>, look=<same>, or height= look_height= size= fov= yaw= hold= stand= turn= tilt=" % (w, " ".join(EASES))
    if view and out["move"] not in ("still", "travel"):
        return "SET:%s knows only `still` and `travel` (from the view's first place to its second)" % view
    if "follow" in out["flags"]:
        out.setdefault("follow", "body")
    return out


def screen_place(shot):
    """Off-centre by the word the card gives the one the camera is aimed at."""
    if shot["view"]:
        return (0.0, 0.0)       # the set's own camera decides
    words = shot["hero"] if SHOTS[shot["shot"]]["anchor"] == "ACTOR" else shot["enemies"]
    if "not_seen" in words:
        return (0.0, 0.0)
    return (sum(PLACES[w] for w in ("left", "right") if w in words), sum(PLACES[w] for w in ("top", "bottom") if w in words))


def camera_key(shot, end):
    """One end of a shot -> the fields of a CameraKey."""
    base, move, more = SHOTS[shot["shot"]], MOVES[shot["move"]], shot["more"]
    get = lambda k: more.get(k, base.get(k, 0.0))
    size, yaw, height, tilt = get("size"), more.get("yaw", shot["yaw"]), get("height"), shot["tilt"]
    look = get("look_height")
    if end:
        size = more.get("end", size * move.get("size_x", 1.0))
        raised = more["end_height"] - height if "end_height" in more else 0.0       # camera and the point it looks at, together
        height, look = height + move.get("up", 0.0) + raised, look + raised
        tilt = more.get("tilt", tilt)
        if "turn" in move:
            yaw -= more.get("turn", move["turn"] if yaw - move["turn"] >= 0 else -move["turn"])
    d = TABLE["hero_height"] / (2 * math.tan(math.radians(get("fov")) / 2) * size)
    rise = height - look
    flat = math.sqrt(max(d * d - rise * rise, 0.01))
    angle = math.radians(180 - yaw)
    out = dict(anchor=ANCHORS[base["anchor"]], look_at=ANCHORS[base["anchor"]], back=round(-flat * math.cos(angle), 3), side=round(flat * math.sin(angle), 3),
               height=round(height, 3), look_height=round(look, 3), look_share=0.0, roll_degrees=round(tilt, 2), fov=round(get("fov"), 2),
               path=0, ease=0, size_from=1 if base["anchor"] == "ACTOR" else 2)
    if shot["view"]:
        out["set_view"] = '&"%s_%s"' % (shot["view"], "to" if end or shot["move"] == "still" else "from")
    place = screen_place(shot)
    if any(place):
        out["screen_place"] = "Vector2(%s, %s)" % tuple(wm.num(p) for p in place)
    thing = shot.get("follow") or shot.get("look")
    if thing:
        out["follow"] = '&"%s"' % thing
        if "look" in shot:
            out["follow_look_only"] = "true"
    elif base.get("from_head") or "from_head" in shot["flags"]:
        out["from_head"] = "true"
    return out


def camera_keys(shots, g):
    """All keys of the move, frames counted from its first one. Two keys on one frame are a cut."""
    keys, first, before = [], g(shots[0]["a"]), None
    for s in shots:
        if s["game"]:
            break
        a, b = round(g(s["a"]) - first), round(g(s["b"]) - first)
        runs = s["start"] == "runs on" and before is not None
        start = dict(before) if runs else camera_key(s, False)
        end = camera_key(s, True)
        end["ease"] = EASES[s["ease"] or MOVES[s["move"]].get("ease", "LINEAR")]
        end["path"] = 1 if s["move"] in ("orbit", "travel") and not s["view"] else 0
        start.update(ease=0, path=0)
        if not runs:
            keys.append(dict(start, frame=a))
        if s["more"].get("hold"):
            keys.append(dict(start, frame=a + round(s["more"]["hold"])))
        if s["more"].get("stand"):
            keys.append(dict(end, frame=round(g(s["b"] - s["more"]["stand"]) - first)))
            end = dict(end, ease=0, path=0)
        keys.append(dict(end, frame=b))
        before = end
    return keys


def camera_text(keys, old):
    out = [wm.header("CameraMove", old), '[ext_resource type="Script" path="res://game/content_types/camera_move.gd" id="1"]',
           '[ext_resource type="Script" path="res://game/content_types/camera_key.gd" id="2"]']
    for i, k in enumerate(keys):
        out.append('\n[sub_resource type="Resource" id="key_%d"]\nscript = ExtResource("2")\nframe = %d' % (i, k["frame"]))
        out += ["%s = %s" % (n, v) for n, v in k.items() if n != "frame"]
    out.append('\n[resource]\nscript = ExtResource("1")\nfps = 60\nkeys = Array[ExtResource("2")]([%s])' % ", ".join('SubResource("key_%d")' % i for i in range(len(keys))))
    out.append('return_shot = &"idle"\nholds_camera = true\nheroes_only = true')
    return "\n".join(out) + "\n"


# ---------------------------------------------------------------- the check

def exists_any(folder, cid, name):
    return next((p for p in ("%s/%s_%s.tscn" % (folder, cid, name), "%s/%s.tscn" % (folder, name)) if wm.exists(p)), None)


def set_states(r):
    """W row `set <name> | state a>b, state a>b` -> (name, [(state, a, b or None)]) or None"""
    m = re.match(r"set (\w+)", r[1])
    if not m:
        return None
    return m[1], [(s, int(a), int(b) if b else None) for s, a, b in re.findall(r"(\w+) (-?\d+)(?:>(-?\d+))?", " ".join(r[2:]))]


def standing(s):
    """Frames of a shot in which the camera stands."""
    return s["b"] - s["a"] if s["move"] == "still" else min(s["more"].get("hold", 0) + s["more"].get("stand", 0), s["b"] - s["a"])


def set_text(scene):
    """The set's scene file; a hero's own version (`<hero>_<set>.tscn`) is built on a shared one, so that file's text comes with it."""
    text = wm.read(scene)
    base = re.search(r'\[node name="\w+" instance=ExtResource\("(\w+)"\)\]', text)
    path = base and re.search(r'type="PackedScene"[^\n]*path="res://([^"]+)" id="%s"' % base[1], text)
    return text + (wm.read(path[1]) if path and path[1] != scene else "")


def states_of(scene):
    """The animations of a set: what a `set` row may play."""
    return [n for lib in re.findall(r'\[sub_resource type="AnimationLibrary".*?(?=\n\[|\Z)', set_text(scene), re.S) for n in re.findall(r'"(\w+)": SubResource\(', lib)]


def views_of(scene):
    """The cameras a set brings: two markers each, <view>_from and <view>_to."""
    found = re.findall(r'\[node name="(\w+)_(from|to)" type="Marker3D"', set_text(scene))
    return sorted({v for v, _ in found if (v, "from") in found and (v, "to") in found})


def is_dark(r):
    return set_states(r) is None and re.search(r"\b(stage|arena) dark\b", r[1])


def clip_ready(card):
    """Is the body clip saved? move.sh keep writes it into the hero's own library."""
    path = os.path.join(ROOT, "assets/characters/%s/%s_anims.res" % (card.cid, card.cid))
    if not os.path.isfile(path):
        return False
    with open(path, "rb") as f:
        return card.name.encode() + b"\0" in f.read()


def time_to_see(card, shots):
    """A viewer sees the move once, at normal speed: every new thing needs time. -> [(row, frames, least, what)] that are too short"""
    rows, see, found, new = card.rows, TABLE["see"], [], []
    need = lambda where, long, key, what: long < see[key] and found.append((where, long, see[key], what))
    span = lambda r: ends(r[0]) or (0, 0)
    sets = [(r, set_states(r)[1]) for r in rows["W"] if set_states(r) and all(b is not None for _, _, b in set_states(r)[1])]
    for s in shots:
        if SHOTS[s["shot"]]["whole"] == "eyes" and "not_seen" not in s["hero"] and s["b"] - s["a"] > LIM["insert"][1]:
            busy = [span(r)[1] for r in rows["P"] if r[2] == "appear"] + [span(r)[0] for r in rows["F"]] + [b for _, states in sets for _, _, b in states[:1]]
            need("S %d>%d" % (s["a"], s["b"]), s["b"] - max([s["a"]] + [f for f in busy if s["a"] < f < s["b"]]), "face", "her last look, after everything new has appeared, is too short to read")
        if s["view"] and s["b"] <= 0:
            if "not_seen" in s["hero"] and "not_seen" in s["enemies"]:
                need("S %d>%d" % (s["a"], s["b"]), s["b"] - s["a"], "detail", "a part of the world that is being built is seen too short")
            elif s["move"] == "travel" and s["start"] == "runs on":
                need("S %d>%d" % (s["a"], s["b"]), standing(s), "whole", "the camera does not stand long enough on the whole world")
    for r in rows["A"]:
        if r[1] == "cast" and r[2].endswith(("_hand", "_hands")):
            a, b = span(r)
            does = [span(v)[0] for v in rows["V"] if a < span(v)[0] <= b]
            need("A %s" % r[0], min(does + [b]) - a, "hand", "the hand is up too short before it does something")
    for name in dict.fromkeys(r[1] for r in rows["P"]):
        mine = [r for r in rows["P"] if r[1] == name]
        new.append((span(mine[0])[0], "P %s" % name))
        form = [r for r in mine if r[2] in ("appear", "grow") and r[3] in ("between_hands", "R_hand", "L_hand")]
        if form:
            need("P %s" % name, sum(span(r)[1] - span(r)[0] for r in form), "form", "it forms in her hands too fast to see")
        for r, after in zip(mine, mine[1:]):
            if r[2] == "fly" and after[2] in ("lock", "burst"):
                need("P %s %s" % (r[0], name), span(r)[1] - span(r)[0], "fall", "it falls too fast to see")
    for r, states in sets:
        if states[0][1] < 0:
            new.append((states[0][1], "W %s" % r[0]))
            if len(states) > 1:
                need("W %s" % r[0], states[1][2] - states[1][1], "world", "the finished world is seen too short")
            state, a, b = states[-1]
            if a >= 0:
                need("W %s %s" % (r[0], state), b - a, "shatter", "it breaks too fast to see")
            for state, a, b in states:
                if state in ("charge", "held"):
                    need("W %s %s" % (r[0], state), b - a, state, "the charge is too short to feel how big it gets" if state == "charge" else "the silence before the blow is too short to feel")
                if state == "fall":
                    need("W %s %s" % (r[0], state), b - a, "fall", "it falls too fast to see")
    new = sorted(x for x in new if x[0] < 0)
    for (a, _), (b, what) in zip(new, new[1:]):
        need(what, b - a, "apart", "it starts together with another new thing: one at a time")
    return found


def check(card):
    """-> list of FAIL and WARN lines"""
    out, rows, L = [], card.rows, LIM

    def bad(where, what, fix, rule=None):
        if rule and card.excused(rule):
            return
        out.append("FAIL  %s: %s. Fix: %s.%s" % (where, what, fix, " Or, with the owner's words: a row `X | %s | ...`" % rule if rule else ""))

    if os.path.basename(card.path) != card.name + ".form.md":
        bad("MOVE", "'%s', but the file is %s" % (card.name, os.path.basename(card.path)), "give both the same name")
    plain = "\n".join(["%s: %s" % kv for kv in card.head.items() if kv[0] != "FLURRY"] + form_lines(rows))     # the flurry is checked here, on all C rows
    for line in check_form.check(plain):
        if line.startswith("FAIL"):
            out.append("FAIL  " + line[5:])
    if not out:     # slow motion takes frames away from a walk: the same metres are faster on the game's clock
        back = {round(game_clock(rows)(int(r[0]))): r[0] for r in rows["G"]}
        for line in check_form.check(body_card(card)):
            if line.startswith("FAIL G "):
                out.append("FAIL  %s Fix: fewer metres between these two G rows, or more time." % re.sub(
                    r"G (-?\d+)>(-?\d+):", lambda m: "G %s>%s, without the slow motion:" % (back.get(int(m[1]), m[1]), back.get(int(m[2]), m[2])), line[5:]))
    for fault in check_form.flurry(card.head, rows)[1]:
        bad(*fault.split(": ", 1), "see `Fast hits and the stand` in references/card.md")
    for c in rows["C"]:     # the hits form_lines leaves out; the main one is check_form.py's
        if len(c) == 9 and c[1] == "companion" and c[0].startswith("-") and not any(
                len(r) == 5 and ends(r[0]) and ends(r[0])[0] <= int(c[0]) <= ends(r[0])[1] and r[2] not in ("home", "front_of_hero", "beside_hero") for r in rows["K"]):
            bad("C %s" % c[0], "no K row has the companion at the enemy on this frame", "a K row that covers the frame at front_of_target, behind_target, above_target or between_enemies")
    if rows["K"] and not re.search(r"^companion = ", wm.read(skin_path(card.cid)), re.M):
        bad("K rows", "%s has no companion" % skin_path(card.cid), "give the skin its companion, or delete the K rows")
    if card.head.get("KIND") != "ultimate":
        bad("KIND", "is not ultimate", "write `KIND: ultimate`")
    if rows["M"]:
        bad("M rows", "an ultimate has none", "write the camera as S rows")

    # the shots
    shots = []
    for i, r in enumerate(rows["S"], 1):
        s = read_shot(r)
        if isinstance(s, str):
            bad("S row %d" % i, s, "write the row as in references/card.md")
        else:
            shots.append(s)
    if len(shots) != len(rows["S"]) or not shots or not rows["A"] or any(ends(r[0]) is None for r in rows["A"]):
        if not rows["S"]:
            bad("S rows", "there are none", "one row for each shot, see references/shots.md")
        return out
    first, last = ends(rows["A"][0][0])[0], ends(rows["A"][-1][0])[1]
    for i, s in enumerate(shots, 1):
        at, long = "S row %d (%d>%d)" % (i, s["a"], s["b"]), s["b"] - s["a"]
        if i == 1 and s["a"] != first:
            bad(at, "starts at %d, the A rows at %d" % (s["a"], first), "start both on one frame")
        if i > 1 and s["a"] != shots[i - 2]["b"]:
            bad(at, "the shot before ends at %d" % shots[i - 2]["b"], "start it there: no hole, no overlap")
        if i == len(shots):
            if s["b"] != last:
                bad(at, "ends at %d, the A rows at %d" % (s["b"], last), "end both on one frame")
            if not s["game"]:
                bad(at, "the last row is not `game idle`", "add a last S row with `game idle`, that is the way back to the battle")
            continue
        if s["game"]:
            bad(at, "`game idle` is not the last row", "only the last row hands the camera back")
            return out
        insert = L["insert"][0] <= long <= L["insert"][1] and s["a"] <= L["insert"][1] and s["b"] >= -L["insert"][1]   # only at the hit
        if not insert and not L["shot"][0] <= long <= L["shot"][1]:
            bad(at, "%d frames" % long, "%d to %d, or %d to %d for a short insert at the hit" % (*L["shot"], *L["insert"]), "shot length")
        if not L["yaw"][0] <= s["yaw"] <= L["yaw"][1]:
            bad(at, "yaw %g" % s["yaw"], "0 (behind the hero) to 180 (in front); the camera stays on one side", "yaw")
        most = L["tilt_asked"] if card.excused("tilt") else L["tilt"]
        if abs(s["tilt"]) > most:
            bad(at, "tilt %g" % s["tilt"], "at most %g degrees" % most, "tilt")
        if "from_head" in s["flags"] and not SHOTS[s["shot"]].get("from_head") and not {"height", "look_height"} <= set(s["more"]):
            bad(at, "from_head counts the camera's height from the head, and %s counts it from the floor: the picture would be above the head" % s["shot"],
                "take from_head out, or write height= and look_height= too, counted from the head (-0.3 is the chest)")
        least = SHOTS[s["shot"]].get("tall")
        if least and "not_seen" not in s["hero"] and s["more"].get("size", least) < least:
            bad(at, "size=%g: she would be a speck, %s needs %g of the picture's height" % (s["more"]["size"], s["shot"], least), "leave size= out, or size=%g or more" % least, "hero size")
        if s["view"]:
            here = [set_states(w)[0] for w in rows["W"] if set_states(w) and ends(w[0]) and ends(w[0])[0] < s["b"] and ends(w[0])[1] > s["a"]]
            known = [v for n in here for v in views_of(exists_any(SETS, card.cid, n) or "") ] if all(exists_any(SETS, card.cid, n) for n in here) else [s["view"]]
            if s["view"] not in known:
                bad(at, "no set that stands then has a view '%s'" % s["view"], "one of: %s" % (", ".join(known) or "none, put a `set` row with that time on the card"))
        for what in ("follow", "look"):
            thing = s.get(what)
            if thing and thing not in ("body", "R_hand", "L_hand", "hips") and thing not in {p[1] for p in rows["P"]}:
                bad(at, "%s=%s is no body part and no P row" % (what, thing), "use body, R_hand, L_hand, hips or the name of a P row")
        if i > 1:
            was = shots[i - 2]
            same = (was["shot"], was["yaw"], was["view"]) == (s["shot"], s["yaw"], s["view"])
            if s["start"] == "cut" and not same and not (s["view"] and was["view"]) and abs(SHOTS[was["shot"]]["step"] - SHOTS[s["shot"]]["step"]) < L["cut_steps"] and abs(was["yaw"] - s["yaw"]) < 30:
                bad(at, "cuts from %s to %s, nearly the same picture" % (was["shot"], s["shot"]), "two steps closer or wider on the ladder in references/shots.md, 30 degrees round, or `runs on`", "cut size")
            if s["start"] == "runs on" and s["move"] == "still" and not same:
                bad(at, "runs on from %s@%g to %s@%g without moving" % (was["shot"], was["yaw"], s["shot"], s["yaw"]), "move `travel`, or `cut`")
        elif s["start"] != "cut":
            bad(at, "the first shot runs on from nothing", "write `cut`")
    mine = [s for s in shots if not s["game"]]
    if not L["shots"][0] <= len(mine) <= L["shots"][1]:
        bad("S rows", "%d shots" % len(mine), "%d to %d before `game idle`" % tuple(L["shots"]), "number of shots")
    if not L["total"][0] <= last - first <= L["total"][1]:
        bad("length", "%d frames" % (last - first), "%d to %d, 60 a second" % tuple(L["total"]), "total length")
    still = sum(standing(s) for s in shots if not s["game"]) / max(last - first, 1)
    if still < L["still_share"]:
        bad("S rows", "the camera stands still %.0f%% of the time" % (still * 100), "%.0f%% or more: end a move earlier with stand=<frames>" % (L["still_share"] * 100), "camera still")
    run = 0
    for s in shots:
        run = run + 1 if standing(s) < L["rest_share"] * (s["b"] - s["a"]) else 0
        if run == L["moving_in_a_row"] + 1:
            bad("S row at %d" % s["a"], "the third moving shot in a row", "make one of them still, or let one stand at its end (stand=<frames>, a third of it)", "moving shots")
    cuts = [s["a"] for s in shots[1:] if s["start"] == "cut"]
    before, after = max([c for c in cuts if c <= 0] + [first]), min([c for c in cuts if c > 0] + [last])
    if after - before < L["unbroken"] or before == 0 != first:
        bad("S rows", "the picture around the hit runs from %d to %d" % (before, after), "%d frames or more without a cut, frame 0 inside" % L["unbroken"], "unbroken picture")
    if last < L["after_hit"]:
        bad("S rows", "only %d frames after the hit" % last, "%d or more" % L["after_hit"], "after the hit")
    big = [c for c in rows["C"] if len(c) > 5 and c[5] == "L4"]
    if len(big) != 1 or big[0][0] != "0":
        bad("C rows", "%d hits of level L4" % len(big), "exactly one, at frame 0", "main hit")
    slow = [r for r in rows["T"] if ends(r[0]) and ends(r[0])[0] < 0 and re.match(r"0?\.\d", r[1])]
    if len(slow) > L["slow_parts"]:
        bad("T rows", "%d slow parts before the hit" % len(slow), "one", "slow motion")
    if big and big[0][6].isdigit() and int(big[0][6]) and any(c > 0 for c in cuts):
        bad("C 0", "a freeze of %s frames holds the bodies, not the camera: after the cut at %d the hero is still where he struck" % (big[0][6], min(c for c in cuts if c > 0)),
            "write freeze 0; the slow part before the hit does its work, and a drawing still shows if the row says IMPACT_DRAWING")
    if big and re.search("IMPACT_DRAWING", big[0][7]) and re.search(r"\bflash\b", big[0][7]):
        bad("C 0", "a flash and an impact drawing", "one of the two", "flash or drawing")

    # what comes down on them either throws them at once or buries them
    for c in big:
        above = any(state == "fall" and b == int(c[0]) for w in rows["W"] for state, _, b in (set_states(w) or (None, []))[1])
        now = next((r for r in rows["E"] if ends(r[0]) and ends(r[0])[0] <= int(c[0]) < ends(r[0])[1]), None)
        if above and now and now[1] not in ("crushed", "launch", "fly", "tumble", "lie"):
            bad("E %s" % now[0], "a part of the set falls on the enemies and they only `%s`: they would stand unharmed on top of it" % now[1], "`crushed` from %s until the burst, then `fly`" % c[0], "crushed enemy")
    for a, b in crushed(rows):
        if str(a) not in [c[0] for c in rows["C"]]:
            bad("E %d" % a, "crushed, but nothing hits them on that frame", "start it on the frame of a C row")
        if not any(ends(r[0]) and ends(r[0])[0] == b and r[1] in ("fly", "launch", "tumble", "lie") for r in rows["E"]):
            bad("E %d" % a, "after `crushed` they just stand there again", "the next E row starts at %d with `fly`, `launch`, `tumble` or `lie`" % b)
        if b - a <= TABLE["hit"]["covered"]:
            bad("E %d" % a, "crushed for %d frames" % (b - a), "more than %d" % TABLE["hit"]["covered"])

    for where, long, least, what in time_to_see(card, mine):
        bad(where, "%s, %d frames" % (what, long), "%d frames or more: move the rows before it earlier, the hit stays at 0" % least, "time to see")

    # her smile waits for the name card
    smile = next((ends(r[0])[0] for r in rows["F"] if r[1] in ("wide_smile", "grin")), None)
    if smile is not None and smile < first + L["name_card"]:
        bad("F %d" % smile, "she smiles while the name card still lies over the picture", "start it at %d or later" % (first + L["name_card"]), "name card")
    # a charge promises a force that comes in steps, after a silence
    for name, states in (set_states(r) for r in rows["W"] if set_states(r)):
        if not any(s == "charge" for s, _, _ in states) or any(b is None for s, _, b in states[-1:]):
            continue
        steps = [(s, a) for s, a, _ in states if a >= 0]
        if len(steps) < L["force_steps"] or steps[0][1] != 0:
            bad("W set %s" % name, "after the charge the blow has %d steps" % len(steps), "%d or more states from frame 0 on, like `press 0>8, tear 8>28, blast 28>104`" % L["force_steps"], "force in steps")
        quiet = next(((a, states[i + 1][1]) for i, (s, a, b) in enumerate(states[:-1]) if s == "held"), None)
        if quiet is None:
            bad("W set %s" % name, "no silence between the charge and the fall", "a state `held` of %d frames or more" % TABLE["see"]["held"], "silence")
        else:
            spoken = wm.voice_sounds()    # one quiet word may be the joke of the silence
            for r in rows["N"]:
                if r[1] not in spoken and re.fullmatch(r"-?\d+", r[0]) and quiet[0] <= int(r[0]) < quiet[1]:
                    bad("N %s" % r[0], "a sound starts in the silence %d>%d" % quiet, "before or after it", "silence")

    # things, sets, effects, sounds
    for r in rows["P"]:
        where = "P %s %s" % (r[0], r[1])
        if not exists_any(PROPS, card.cid, r[1]):
            bad(where, "there is no prop scene %s/%s_%s.tscn" % (PROPS, card.cid, r[1]), "one of: %s" % ", ".join(sorted(os.path.basename(p)[:-5] for p in glob.glob(os.path.join(ROOT, PROPS, "*.tscn")))))
        sizes = [float(x) for x in re.findall(r"\d+(?:\.\d+)?", r[4])] if len(r) > 4 else []
        if not sizes:
            bad(where, "no size", "metres, `1.2 m` or `0.1 > 1.2 m`")
        elif r[3] == "between_hands" and max(sizes) > L["in_hands_m"]:
            bad(where, "%g m between the hands hides her body and face" % max(sizes), "at most %g m; let it grow after it has flown to above_enemies" % L["in_hands_m"], "prop size")
    for r in rows["W"]:
        rim = re.search(r"\brim=(\S+)", r[1]) if is_dark(r) else None
        if rim and rim[1].strip(",") not in RIMS:
            bad("W %s" % r[0], "there is no edge light '%s'" % rim[1], "one of: %s" % ", ".join(RIMS))
        made = re.match(r"effects (\w+)", r[1])
        if made and not os.path.exists(os.path.join(ROOT, "content/presentation/fx_schedules/%s.tres" % made[1])):
            bad("W %s" % r[0], "there is no effect schedule %s" % made[1], "a file in content/presentation/fx_schedules")
        found = set_states(r)
        if not found:
            continue
        name, states = found
        scene = exists_any(SETS, card.cid, name)
        if not scene:
            bad("W %s" % r[0], "there is no set %s" % name, "one of: %s" % ", ".join(sorted(os.path.basename(p)[:-5] for p in glob.glob(os.path.join(ROOT, SETS, "*.tscn")))))
            continue
        known = states_of(scene)
        for state, a, b in states:
            if state not in known:
                bad("W %s set %s" % (r[0], name), "it has no state '%s'" % state, "one of: %s" % ", ".join(known))
        if not states or states[-1][2] is None:
            bad("W %s set %s" % (r[0], name), "the last state has no end", "write states like `unfold -142>-100, idle -100>-26, shatter 2>68`")
    for r in rows["V"]:
        name, there = plan_move.preset(r[1], True)
        if not there:
            bad("V %s" % r[0], "there is no effect '%s' in content/presentation/fx_presets" % (name or r[1]), "take one of the shelf: %s" % ", ".join(sorted(os.path.basename(p)[:-5] for p in glob.glob(os.path.join(ROOT, "content/presentation/fx_presets/*.tres")))))
    out += wm.size_faults(rows)
    palettes = sorted(os.path.basename(p)[:-5] for p in glob.glob(os.path.join(ROOT, "content/presentation/fx_palettes/*.tres")))
    known = set(palettes) | set(wm.fx_sizes()) | {"auto", "across_lr", "across_rl", "down_right", "down_left", "up_right", "up_left", "up", "down"}
    for r in rows["V"]:
        if not plan_move.preset(r[1], True)[1]:
            continue
        said = re.sub(r"\(missing\)|\bon \w+|\bat -?[\d.]+, ?-?[\d.]+, ?-?[\d.]+", " ", r[1])      # what is left names a look
        for word in re.split(r"[,\s]+", said.strip())[1:]:
            if word and word not in known and not re.fullmatch(wm.SIZE_LIKE, word):
                bad("V %s" % r[0], "there is no palette '%s'" % word, "one of: %s" % ", ".join(palettes))
    sounds = wm.known_sounds()
    for r in rows["N"]:
        if len(r) < 2 or not re.fullmatch(r"-?\d+", r[0]):
            bad("N %s" % r[0], "not a sound row", "write `N | frame | sound name | what it is`")
        elif r[1] not in sounds:
            bad("N %s" % r[0], "there is no sound '%s'" % r[1], "a name of the sound lists in content/audio/")
    for r in rows["B"]:
        path = re.split(r" holds | says |\s", r[2])[0] if len(r) > 2 else ""
        if "/" in path and not os.path.exists(os.path.join(ROOT, path)):
            out.append("WARN  B %s: %s does not exist yet. The grey version can do without; the finished one cannot" % (r[0], path))
        elif "/" not in path:
            out.append("WARN  B %s: names no file, so nobody can check it" % r[0])
    if not clip_ready(card):
        out.append("WARN  body clip: custom/%s is not saved yet. Until then the hero plays the old clip (grey version). Make it: tools/ult/ult.sh %s body" % (card.name, card.cid))
    if not any(x.startswith("FAIL") for x in out):       # the game's own limits for a body's path; the whole way, forward and aside together
        far = wm.limits()
        for line in (x for c in build(card)["cues"] if c["kind"] == "path" for x in c["path"]):
            go = {k: float(v) for k, v in re.findall(r"\b(up|toward|away|left|right) ([\d.]+)", line)}
            level = math.hypot(go.get("toward", 0) - go.get("away", 0), go.get("left", 0) - go.get("right", 0))
            if level > far["path_max_sideways"] or go.get("up", 0) > far["path_max_height"]:
                bad("G", "a body goes %.1f m along the floor and %.1f m up, the game allows %g and %g" % (level, go.get("up", 0), far["path_max_sideways"], far["path_max_height"]), "less distance in the G rows, or fewer `m left` or `m right` in the E row")
                break
    return out


# ---------------------------------------------------------------- wiring

def build(card):
    """The whole plan: cues, schedule entries, beats, sounds, notes."""
    cid, rows, g = card.cid, on_game_clock(card), game_clock(card.rows)
    t = lambda frame: int(round(g(frame) / 2))          # timeline frames, 30 a second
    fine = lambda frame: wm.num(round(g(frame) / 2, 1))
    raw = card.rows
    first, last = ends(raw["A"][0][0])[0], ends(raw["A"][-1][0])[1]
    start, hit = t(first), TABLE["hit"]
    cues, entries, notes, sounds = [], [], [], {}
    lim = wm.limits()

    def cue(frame, kind, scope=None, **more):
        scope = scope if scope is not None else MOVE if frame < 0 else FIRST
        new = dict(frame=frame, kind=kind, scope=scope, **more)
        if new not in cues:
            cues.append(new)

    # the dark, the camera, the clip
    dark = next((r for r in raw["W"] if is_dark(r)), None)
    late = dark is not None and ends(dark[0])[0] > first     # it begins in daylight: the bars hide all the same
    if late:
        cue(start, "hud", name="hide")
    if dark:
        if late:        # hands the bars to the takeover: shown and hidden again within one picture, and back when the move is over
            cue(t(ends(dark[0])[0]), "hud", name="show")
        cue(t(ends(dark[0])[0]), "takeover")
        cue(t(ends(dark[0])[1]), "lights_up")
    else:       # only the takeover gives the bars back after the blow (a `hud show` there is refused); its dark ends in the same picture
        cue(start, "takeover")
        cue(start, "lights_up")
        notes.append("No W row `stage dark`: the arena keeps its light, only the bars hide")
    cue(start, "camera_move", name=cid + "_ult")
    for kind in ("overlay", "banner"):  # every hero's ultimate opens with a short dim and the hero's name
        cue(start, kind, name="in")
        cue(t(first + TABLE["limits"]["name_card"]), kind, name="out")
    clip = "custom/" + card.name
    if clip_ready(card):
        cue(start, "clip", name=clip)
    else:
        notes.append("GREY VERSION: %s is not saved yet, the old clip plays" % clip)

    # who is seen
    shots = [read_shot(r) for r in raw["S"]]
    for who, number in (("hero", 1), ("enemies", 0)):
        away = []
        for s in shots:
            if "not_seen" in s[who]:
                if away and away[-1][1] == s["a"]:
                    away[-1][1] = s["b"]
                else:
                    away.append([s["a"], s["b"]])
        for a, b in away:
            cue(t(a), "hide", who=number)
            cue(t(b), "show", who=number)

    for a, b in crushed(raw):       # under the thing that hit them; the drawing or the thing itself hides the moment they go
        cue(t(a + hit["covered"]), "hide", who=0)
        cue(t(b), "show", who=0)

    # the hit
    main = next(c for c in raw["C"] if c[0] == "0")
    cue(0, "number", EACH)
    muffled = lambda r: {"muffled": True} if wm.MUFFLED.search(" ".join(r[2:])) else {}
    cue(0, "sfx", EACH, **next((muffled(r) for r in raw["N"] if t(int(r[0])) == 0), {}))
    if main[6].isdigit() and int(main[6]):
        cue(0, "hitstop", FIRST, tier=hit["freeze_tier"], frames=int(main[6]) // 2)
    cue(0, "shake", FIRST, tier=hit["shake"])
    if re.search(r"\bflash\b", main[7]):
        cue(0, "finisher", LAST, name=hit["finisher"])
    no_drawing = "IMPACT_DRAWING" not in main[7]
    if no_drawing:
        notes.append("No IMPACT_DRAWING on the main hit: the game shows no drawing")
    sounds["move_hit_sounds"], said = wm.pick_sound(wm.HIT_SOUNDS, main[8], "hit_heavy")
    for r in raw["N"]:
        f = t(int(r[0]))
        if f == 0:
            sounds["move_hit_sounds"], said = r[1], r[1]
        else:
            cue(f, "sfx", name=r[1], **muffled(r))
    notes.append("Hit sound: %s" % said)

    # bodies
    for who, column, height, words, least, end in ((1, 1, 4, ("toward", "away"), wm.HERO_MOVES, rows["A"]), (0, 2, 3, ("away", "toward"), wm.ENEMY_MOVES, rows["E"])):
        frame, path, note = wm.body_path(rows["G"], column, height, words, least, [], lim, wm.span(end[-1])[1])
        if path:
            cue(frame, "path", who=who, path=path if who else with_tumble(rows, frame, path))
        else:
            notes.append("No path for the %s: %s" % ("hero" if who else "enemies", note))
    down, looks = None, []
    for r in rows["E"]:
        if r[1] == "notice":      # they look at a thing of the card, or at a part of a set: look=Seal
            a, b = (wm.half(x) for x in wm.span(r))
            named = re.search(r"\blook=(\w+)", " ".join(r[2:]))
            thing = named[1] if named else wm.noticed(r, rows["P"])
            if looks and looks[-1][2] == thing and looks[-1][1] == a:       # rows one after the other are one long look
                looks[-1][1] = b
            else:
                looks.append([a, b, thing])
            continue
        react = wm.REACTIONS.get(r[1])
        if react == "get_up" and not down or react in ("launch", "knockdown") and down:
            continue
        if react:
            cue(wm.half(wm.span(r)[0]), "react", name=react)
            down = react if react in ("launch", "knockdown") else None if react == "get_up" else down
    for a, b, thing in looks:
        cue(a, "look", who=0, name=thing, frames=max(b - a, 1))
    if down:
        cue(max(t(last), 1), "react", name="get_up")

    # face, things, scenery, light, speed, wind
    cuts = [t(s["a"]) for s in shots if s["start"] == "cut" and not s["game"]]     # the camera jumps there
    for frame, more in wm.face_cues(rows["F"], wm.half, cuts):
        cue(frame, "face", **more)
    things = {}
    for r in raw["P"]:
        things.setdefault(r[1], []).append(r)
    for name, lines in things.items():
        path = []
        for n, r in enumerate(lines):
            a, b = ends(r[0])
            when = "%s>%s" % (fine(a), fine(b)) if n == len(lines) - 1 else fine(a)
            path.append(" ".join([when, r[2], r[3]] + re.findall(r"\d+(?:\.\d+)?", r[4])[:2]))
        cue(cue_frame(path[0]), "prop", name=name, path=path)
    path = []       # the companion (lane K); its frames count from the main hit, like a prop's
    for n, r in enumerate(raw["K"]):
        a, b = ends(r[0])
        said, clip = wm.split_clip(r[3], lambda f: g(f) / 2)
        when = "%s>%s" % (fine(a), fine(b)) if n == len(raw["K"]) - 1 else fine(a)
        path.append(" ".join([when, r[1], r[2]] + re.findall(r"\d+(?:\.\d+)?", said)[:1] + clip))
    if path:
        cue(cue_frame(path[0]), "companion", path=path)
    counted = early_hit(card) is not None
    blows = [c for c in raw["C"] if c[0].startswith("-") and c[3] == "hit" and c[1] == "companion"]
    for c in blows:     # its blows before the main one: heard, not yet counted
        f = t(int(c[0]))
        name = wm.pick_sound(wm.HIT_SOUNDS, c[8], "hit_light")[0]
        if name and not any(t(int(r[0])) == f for r in raw["N"]):
            cue(f, "sfx", name=name)
    if blows and not counted:
        notes.append("The %d companion blows before the main hit are only heard, they do no damage: content/moves/%s_ultimate.tres needs `hits = %d`" % (len(blows), cid, len(blows) + 1))
    stands = next((r for r in raw["W"] if wm.WORLD_STANDS.search(r[1])), None)
    if stands:
        a, b = ends(stands[0])
        cues += wm.world_stop(t(a), t(b))
    palettes = re.findall(r'&"(\w+)": ExtResource', wm.read("content/presentation/fx_picks.tres").split("palettes = {")[1].split("}")[0])
    for r, plain in zip(raw["W"], rows["W"]):
        found = set_states(r)
        if found:
            name, states = found
            path = ["%s%s %s" % (fine(a), ">" + fine(b) if b is not None and (n == len(states) - 1 or states[n + 1][1] > b) else "", state) for n, (state, a, b) in enumerate(states)]
            cue(cue_frame(path[0]), "set", name=name, path=path)
        elif r[1].startswith("effects "):       # `W | 0>146 | effects mash_ultimate_wall`: a schedule of own scenes, made by hand
            cue(t(ends(r[0])[0]), "fx_schedule", name=r[1].split()[1])
        elif r is stands or stands and COLOUR_GOES.search(r[1]):     # stopped time takes the colour with it
            continue
        elif r is not dark:
            more, said = wm.surroundings(plain, palettes, 0)
            if more:
                cue(more.pop("frame"), more.pop("what"), **more)
            else:
                notes.append("W %s: nothing in the game shows '%s'" % (r[0], r[1]))
    for r in raw["T"]:
        a, b = ends(r[0])
        speed = float(re.match(r"\d*\.?\d+", r[1])[0])
        if speed != 1:
            lived = lived_in(b - a, speed)  # its first frame still runs at full speed, the rest makes up for that
            cue(t(a), "speed", amount=round((lived - 1) / (b - a - 1), 2) if speed < 1 else speed, frames=lived // 2)
    for r in rows["D"]:
        wind = next((w for w in wm.GUSTS if re.search(w[0], r[2], re.I)), None)
        a, b = (wm.half(x) for x in wm.span(r))
        blades = wm.blades_of(r, int(wm.limits()["blade_max_frames"]))
        if blades:
            cue(a, "blade", name=blades[0], who=1, frames=blades[1])
        elif wind:
            cue(a, "gust", name=wind[1], who=1, frames=max(1, min(b - a, wind[3])), amount=round(wm.strength(r[2], wind[2]), 2) if wind[1] != "toward" else wind[2])

    # effects
    sizes = wm.fx_sizes()
    for r in rows["V"]:
        words = re.split(r"[,\s]+", r[1])
        name, _ = plan_move.preset(r[1], True)
        f = wm.span(r)[0]       # the schedule counts 60 frames a second, like the card
        entries.append(dict(preset=name, palette=next((w for w in words if w in palettes), "light"), size=next((w for w in words if w in sizes), "M"),
                            direction=next((w for w in words if re.fullmatch("across_lr|across_rl|down_right|down_left|up_right|up_left|up|down", w)), "auto"),
                            at="contact" if f == 0 else "contact%+d" % f, weight="light", **plan_move.place(r[1])))
        if any(s["start"] == "cut" and s["a"] == wm.span(r)[1] for s in shots):      # its row ends on a cut: the effect is gone behind it
            entries[-1]["most_frames"] = wm.span(r)[1] - f
    if entries:
        cue(start, "fx_schedule", name=cid + "_ultimate")

    # the way back
    back = next(s for s in shots if s["game"])
    cue(t(back["a"]), "camera_shot", name="idle")
    beats = [(r[1], wm.half(wm.span(r)[0]) - start, wm.half(wm.span(r)[1]) - start) for r in rows["A"]]
    beats = [(n, max(a, 0), b) for n, a, b in beats if b > max(a, 0)]
    contact, gap = -start, hit["gap"]
    early = early_hit(card)
    if early is not None:       # more blows: the timeline's contact becomes the first one, the main one comes `before` later
        before, more = -t(early), move_hits(cid) - 1
        contact -= before
        split_at_first_hit(cues, entries, before, g(early))
        gap = max(int(round(before / more)), 1)      # the game spaces the hits of an ultimate evenly
        late = gap * more - before      # so the last one may count a little late: what waits for it comes that much sooner
        for c in cues:
            if c["kind"] == "world_stop" and c["scope"] == LAST:
                c["frame"] -= late
    order = sorted(range(len(cues)), key=lambda n: (cues[n]["frame"], n))
    return dict(cues=[cues[n] for n in order], entries=entries, contact=contact, gap=gap, beats=beats, sounds=sounds, notes=notes, no_drawing=no_drawing)


def move_hits(cid):
    """How many hits the rules count for this hero's ultimate."""
    text = wm.read("content/moves/%s_ultimate.tres" % cid)
    weights, hits = re.search(r"^hit_weights = [^\[]*\[?[^\[]*\[([^\]]*)\]", text, re.M), re.search(r"^hits = (\d+)", text, re.M)
    return len(weights[1].split(",")) if weights and weights[1].strip() else int(hits[1]) if hits else 1


def early_hit(card):
    """The card frame of the first of several blows: the `hit` C rows before frame 0, when the rules count exactly these and the main one.
    None without one."""
    found = [int(c[0]) for c in card.rows["C"] if c[0].startswith("-") and c[3] == "hit"]
    return min(found) if found and move_hits(card.cid) == len(found) + 1 else None


def later(line, frames):
    """A line of a set, a prop or a companion with every frame number in it `frames` later: its span, and where `clip x hit 8 on -20` lands."""
    move_on = lambda m: m[1] + ">".join(wm.num(float(x) + frames) for x in m[2].split(">"))
    line = re.sub(r"^()(-?[\d.]+(?:>-?[\d.]+)?)", move_on, line)
    if " on " not in line:      # a clip's hit without `on` lands on the hit of the move
        line = re.sub(r"( clip \S+ hit [\d.]+)", r"\1 on 0", line)
    return re.sub(r"( on )(-?[\d.]+)", move_on, line)


def split_at_first_hit(cues, entries, gap, early_frame):
    """Counts everything from the first blow, `gap` timeline frames before the main one. A blow's own cues cannot come
    before it, so what was timed before the main hit but after the first one now belongs to the first one."""
    for c in cues:
        if c["scope"] == MOVE:
            c["frame"] += gap
            if c["frame"] > 0:
                c["scope"] = FIRST
            elif c["kind"] in ("set", "prop", "companion"):      # their own frames count from the blow too
                c["path"] = [later(line, gap) for line in c["path"]]
        elif c["scope"] == FIRST:       # the main hit's freeze, shake and so on stay with the main hit
            c["frame"] += gap
        elif c["kind"] == "sfx" and c["scope"] == EACH:     # the full blast only on the second blow; the first has its N rows
            c["scope"] = LAST
    for e in entries:       # the effect schedule counts 60 a second from the contact
        at = (0 if e["at"] == "contact" else int(e["at"][len("contact"):])) - int(round(early_frame))
        e["at"] = "contact" if at == 0 else "contact%+d" % at


def cue_frame(line):
    return int(math.floor(float(re.match(r"-?[\d.]+", line)[0]) + 0.5))


def add_line(text, path, ident):
    """The file with one more ext_resource; nothing when it is there. -> (text, its id)"""
    have = re.search(r'^\[ext_resource [^\]]*path="res://%s"[^\]]* id="([^"]+)"\]' % re.escape(path), text, re.M)
    if have:
        return text, have[1]
    last = list(re.finditer(r"^\[ext_resource .*\n", text, re.M))[-1]
    return text[:last.end()] + '[ext_resource type="Resource" path="res://%s" id="%s"]\n' % (path, ident) + text[last.end():], ident


def drop_line(text, path):
    return re.sub(r'^\[ext_resource [^\]]*path="res://%s"[^\]]*\]\n' % re.escape(path), "", text, flags=re.M)


def rig_with(text, name, path):
    text, ident = add_line(text, path, name)
    if '&"%s": ExtResource' % name in text:
        return text
    return re.sub(r"(^moves = .*?)\n\}\)", lambda m: '%s,\n&"%s": ExtResource("%s")\n})' % (m[1].rstrip(","), name, ident), text, count=1, flags=re.M | re.S)


def rig_without(text, name, path):
    text = re.sub(r',\n&"%s": ExtResource\("[^"]+"\)(?=[,\n])' % name, "", text)
    return drop_line(text, path)


def dark_look(words, text):
    """`stage dark, cold blue, brightness=2 rim=white` -> the text of the light file: how much of the arena is left to see, the colour of the
    moonlight left on it, the colour of the edge light. The sky keeps the dark's own low value whatever `brightness` says: a sky
    turned up with the arena stays blue, and then the light has not gone out."""
    bright, rim = re.search(r"\bbrightness=(\d+(?:\.\d+)?)", words), re.search(r"\brim=(\w+)", words)
    if bright:
        text = re.sub(r"^((?:ambient|key)_energy) = (\S+)", lambda m: "%s = %s" % (m[1], wm.num(round(float(m[2]) * float(bright[1]), 3))), text, flags=re.M)
    if "cold blue" in words:
        text = re.sub(r"^key_color = .*", "key_color = Color(%s, 1)" % COLD_KEY, text, flags=re.M)
    if rim:
        text = re.sub(r"^rim_color = .*", "rim_color = Color(%s, 1)" % RIMS[rim[1]], text, flags=re.M)
    return text


def takeover_files(cid, words=""):
    """The hero's own dark, made once from Alice's (skin keeps its colour, warm edge from behind) with the words of the `stage dark`
    row; after that they belong to whoever tunes the look."""
    look, light = "content/presentation/%s_ultimate_takeover.tres" % cid, "content/lighting/%s_ultimate.tres" % cid
    made = {}
    for path, source in ((light, "content/lighting/alice_ultimate.tres"), (look, "content/presentation/alice_ultimate_takeover.tres")):
        if not wm.exists(path):
            text = re.sub(r' uid="[^"]+"', "", wm.read(source)).replace("alice_ultimate", cid + "_ultimate")
            made[path] = re.sub(r"^face_cutin = .*\n", "", dark_look(words, text) if path == light else text, flags=re.M)
    return look, made


def skin_path(cid):
    return "content/skins/%s_default.tres" % cid


def write(files, dry):
    """Writes the texts that differ. -> their paths"""
    changed = [p for p, text in files.items() if not wm.exists(p) or wm.read(p) != text]
    for p in changed:
        if not dry:
            wm.put(p, files[p])
    return changed


def camera_files(card):
    path, name = "content/presentation/camera/moves/%s_ult.tres" % card.cid, card.cid + "_ult"
    keys = camera_keys([read_shot(r) for r in card.rows["S"]], game_clock(card.rows))
    return {path: camera_text(keys, wm.read(path) if wm.exists(path) else ""), RIG: rig_with(wm.read(RIG), name, path)}


def stop_on_faults(card):
    faults = [x for x in check(card) if x.startswith("FAIL")]
    if faults:
        print("\n".join(faults))
        raise Stop("the card has %d faults. Fix them, then run this again" % len(faults))


def do_card(card):
    lines = check(card)
    print("\n".join(lines))
    faults = sum(x.startswith("FAIL") for x in lines)
    if faults:
        print("FAIL  %d faults on the card." % faults)
        return 1
    path = "pipeline/%s/work/ult/%s.form.md" % (card.cid, card.name)
    wm.put(path, body_card(card))
    print("PASS  the card is ready. Next: tools/ult/ult.sh %s %s" % (card.cid, "wire" if clip_ready(card) else "body"))
    return 0


def do_body(card, dry, fresh):
    faults = [x for x in check(card) if x.startswith("FAIL")]
    if faults:
        print("\n".join(faults))
        raise body.Decide("the card has %d faults. Fix: follow the Fix of each line above, then run `card` until it says PASS" % len(faults))
    if not os.path.isfile(os.path.join(ROOT, "assets/characters", card.cid, card.cid + "_model.tscn")):
        raise body.Decide("%s has no model in the game. Next: stop and report \"needs import\"" % card.cid)
    return body.body(card, body_card(card), dry, fresh, lambda: clip_ready(card))


def do_camera(card, dry):
    stop_on_faults(card)
    changed = write(camera_files(card), dry)
    print("%s  %s" % ("DRY RUN, would change" if dry else "WROTE", ", ".join(changed) or "nothing, all as it was"))
    return 0


def with_ends(text, entries):
    for i, e in enumerate(entries):
        if "most_frames" in e:
            text = re.sub(r'(id="e%d"\][^\[]*?weight = &"\w+")' % i, r"\1\nmost_frames = %d" % e["most_frames"], text, count=1)
    return text


def do_wire(card, dry):
    stop_on_faults(card)
    cid, plan = card.cid, build(card)
    move, skin = cid + "_ultimate", skin_path(cid)
    timeline, schedule = "content/presentation/timelines/%s.tres" % move, "content/presentation/fx_schedules/%s.tres" % move
    old = lambda p: wm.read(p) if wm.exists(p) else ""
    ways = "\nhits_in_turn = true\nhits_in_rounds = true" + ("\nno_impact_drawing = true" if plan["no_drawing"] else "")
    if not any(c["kind"] == "world_stop" for c in plan["cues"]):
        plan["cues"] = sorted(plan["cues"] + wm.kept_world_stop(old(timeline)), key=lambda c: c["frame"])
    text = wm.timeline_text(move, plan, old(timeline)).replace("\nbeats = Array", ways + "\nbeats = Array", 1)
    files = {timeline: text}
    if plan["entries"]:
        files[schedule] = with_ends(wm.schedule_text(plan, old(schedule)), plan["entries"])
    now = wm.read(skin)
    new, values = wm.skin_lines(now, move, "ultimate", timeline, plan["sounds"])
    if clip_ready(card):
        values["move_anims"] = '[&"custom/%s"]' % card.name
        new = wm.dict_set(new, "move_anims", move, values["move_anims"])
    extra = camera_files(card)
    if any(c["kind"] == "takeover" for c in plan["cues"]):
        look, made = takeover_files(cid, next((r[1] for r in card.rows["W"] if is_dark(r)), ""))
        extra.update(made)
        if not re.search(r"^ultimate_takeover = ", new, re.M):
            new, ident = add_line(new, look, "ult_takeover")
            new = new.rstrip("\n") + '\nultimate_takeover = ExtResource("%s")\n' % ident
    if dry:
        changed = write(dict(files, **extra), True) + ([skin] if new != now else [])
    else:
        changed = write(extra, False) + wm.save(cid, "ultimate", files, skin, new, values)
    for c in plan["cues"]:
        print("  %5d  %-12s %s" % (c["frame"], c["kind"], " ".join(str(c[k]) for k in ("name", "tier", "amount", "frames", "path") if k in c)))
    print("\n".join(["NOTE  " + n for n in plan["notes"]]))
    for p in changed:
        print("%s  %s" % ("WOULD CHANGE" if dry else "WROTE", p))
    found = re.search(r"^hits = (\d+)", wm.read("content/moves/%s.tres" % move), re.M)
    if found and int(found[1]) > 1:
        print("NOTE  content/moves/%s.tres has %s hits: the other numbers come %d frames of 30 later each. Not changed: that is the owner's number" % (move, found[1], plan["gap"]))
    print("PASS  %s. Next: tools/ult/ult.sh %s watch" % ("wired" if changed else "wired already, nothing changed", cid))
    return 0


def do_unwire(cid, dry):
    camera, skin = "content/presentation/camera/moves/%s_ult.tres" % cid, skin_path(cid)
    code, lines = wm.unwire(cid, "ultimate", dry)
    print("\n".join(lines))
    if code:
        return code
    text = wm.read(skin)
    look = "content/presentation/%s_ultimate_takeover.tres" % cid
    if re.search(r'id="ult_takeover"', text):
        text = drop_line(re.sub(r'^ultimate_takeover = ExtResource\("ult_takeover"\)\n', "", text, flags=re.M), look)
    write({skin: text, RIG: rig_without(wm.read(RIG), cid + "_ult", camera)}, dry)
    if wm.exists(camera) and not dry:
        os.remove(os.path.join(ROOT, camera))
    print("PASS  %s. The look files %s and its light stay on disk, nothing uses them" % ("would unwire" if dry else "unwired", look))
    return 0


def main(argv=None):
    p = argparse.ArgumentParser(prog="tools/ult/ult.sh", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("id")
    p.add_argument("command", choices=("card", "body", "camera", "wire", "watch", "unwire"))
    p.add_argument("path", nargs="?", help="the card, when the hero has more than one")
    p.add_argument("--card", help="the same, written as an option")
    p.add_argument("--fresh", action="store_true", help="body: plan again over files changed by hand (a copy of the old ones is kept)")
    p.add_argument("--dry-run", action="store_true", help="body, camera, wire, unwire: say what would change, write nothing into the game")
    p.add_argument("--shots", help="watch: only these shots, like 3,4: much faster, and only their questions are asked")
    p.add_argument("--frames", help="watch: only a large picture of these card frames, like -142,0,12")
    a = p.parse_args(argv)
    try:
        if not re.fullmatch(r"[a-z0-9_]+", a.id) or not wm.exists(skin_path(a.id)):
            raise Stop("no hero '%s': there is no %s" % (a.id, skin_path(a.id)))
        if a.command == "unwire":
            return do_unwire(a.id, a.dry_run)
        card = find_card(a.id, a.card or a.path)
        if a.command == "watch":
            import watch_ult
            return watch_ult.watch(card, a.frames, a.shots)
        if a.command == "body":
            return do_body(card, a.dry_run, a.fresh)
        return do_card(card) if a.command == "card" else do_camera(card, a.dry_run) if a.command == "camera" else do_wire(card, a.dry_run)
    except body.Decide as e:
        print("STOP  %s: %s." % (a.command, str(e).rstrip(".")))
        return 1
    except (move.Stop, subprocess.TimeoutExpired) as e:
        print(move.stop_line(a.command, e))
        return 3 if isinstance(e, move.WaitMemory) else 2
    except (Stop, OSError) as e:
        print("FAIL  %s: %s" % (a.command, e))
        return 2


if __name__ == "__main__":
    sys.exit(main())

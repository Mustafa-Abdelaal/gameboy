#!/usr/bin/env python3
"""tools/anim/move.sh <id> wire <form> [--dry-run]: write a move's timeline, effect schedule and skin lines from its form.
tools/anim/move.sh <id> unwire <form> [--dry-run]: put back what was there before.

The rules are .claude/skills/animate-moves/references/effects.md. It never touches content/moves/ (the gameplay numbers).
Exit code: 0 done, 1 the form has a FAIL or a file cannot be changed, 2 could not run.
"""
import argparse
import hashlib
import json
import glob
import os
import re
import shutil
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import camera_pick  # noqa: E402
import check_form  # noqa: E402
import corrections  # noqa: E402
import find_clip  # noqa: E402
import hit_clock  # noqa: E402
import plan_move  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(HERE))

WRITTEN, NOT_NEEDED, NOT_YET = "WRITTEN", "NOT NEEDED", "NOT IN THE GAME YET"

# Words of a form's sound field -> sound name in the sound lists (content/audio/). The first line that matches wins.
HIT_SOUNDS = ((r"crack|boom|thud|crash|heavy|blast", "hit_heavy"), (r"pop|sparkle|chime|magic|spark|burst", "welt_basic_hit"),
              (r"light|tap|slap|cut", "hit_light"))
NO_SWING = re.compile(r"\bno swing sound\b", re.I)    # in the sound field of any C row
SWING_SOUNDS = ((r"deep|heavy|big|roar", "swing_heavy"), (r"whoosh|swing|snap|hiss|swish", "swing"))

# How far (metres) a body must leave its place before it gets a path; a smaller move is left to the hit reaction and the clip.
HERO_MOVES, ENEMY_MOVES = 0.1, 0.25
LANDS_AT = 0.5    # the last stride of a run: the foot is down half way through the `step` row (filmed 2026-12-24); the body must stand from then on, else he glides
HOME_FRAMES = 23    # timeline frames for the way back when the form leaves a body away (two-bodies L_HOME, 46 form frames)
AT_ENEMY = (0, 1, 4)    # FxPreset.Place: effects that play at the enemy when the row says nothing
AT_HERO = re.compile(r"\b(?:his|her)(?: \w+)? (?:feet|foot|steps)\b|\bwhere (?:he|she) (?:lands|started|stood|stands)\b", re.I)
WEAR_NEEDS = {"soot": ("soot_meshes", "soot on the face"), "crooked_hat": ("hat_bones", "a crooked hat")}    # what the skin must name
# Where the eyes go (TimelineCue.LOOKS), by the F row's "eyes on". closed, ally and up are not here: the game decides.
LOOKS = {"target": "target", "camera": "camera", "hand": "down", "down": "down", "prop": "down", "away": "away", "ahead": "ahead"}
CUT_NEAR = 2        # a face cue this many timeline frames from a camera cut is put on the cut and is there at once
HIT_OFF = 2         # so many timeline frames a hit may land beside the blow of the body before wire speaks of it
HIT_GAP = 9         # frames between hits when the form has one hit and the old timeline says nothing
BEAT_COLOURS = ("0.35, 0.5, 0.9", "0.2, 0.75, 0.85", "1, 0.95, 0.5", "0.95, 0.6, 0.2", "0.85, 0.3, 0.3", "0.35, 0.75, 0.4")

# Words of a W row: a colour of fx_picks.tres plus "light", or these for a dimming -> share of the arena's light taken away.
DIMS = ((r"\b(very dark|black|night)\b", 0.65), (r"\b(dim|dims|dimmed|dimming|dark|darker|darkens)\b", 0.45))
STRENGTHS = ((r"\b(weak|soft|faint|slight)\b", 0.6), (r"\b(strong|hard|bright|big)\b", 1.4))
# Words of a W row that shakes the whole arena, and the camera with it: "0>50 | jolt | strong, the second kick after 0.4 s"
JOLT = re.compile(r"\bjolts?\b", re.I)
# A W row that takes the battle music away for its frames: "-300>0 | music out, fade=0.6, back=0.15" (seconds, both
# optional: content/audio/ holds the usual ones)
MUSIC_OUT = re.compile(r"\bmusic out\b", re.I)
WORLD_STANDS = re.compile(r"\b(world|time) (stands? still|stops?)\b", re.I)   # a W row: the game's stopped time, from its first frame to its last
# A sound row (N) with this word in its last field plays as if heard through a wall
MUFFLED = re.compile(r"\bmuffled\b", re.I)
# Words of a D row -> wind on the hero's cloth: (words, name, strength, most timeline frames). The springs do the swinging after it.
GUSTS = ((r"pushed back|blown|blast|gust|pressed", "away", 1.0, 12), (r"swing|settle|sway", "toward", 0.35, 8), (r"lift|rise|float|updraft", "up", 0.8, 14))
# Words of a D row -> what the hero wears for the time of the row (TimelineCue.WORN)
WORN = ((r"\bsoot|\bsooty|\bsmudge", "soot"), (r"\bcrooked|\baskew", "crooked_hat"))
# Words of a D row whose part is "blades", "left blade" or "right blade" -> the traced weapons of the hero (TimelineCue.BLADE_VERBS)
BLADES = ((r"\bshatter|\bbreak", "shatter"), (r"\btrace|\btracing|\bappear", "trace"), (r"\bfade", "leave"))
# A D row with one of these parts steers the big weapon in the right hand (SteerPath): "-48>-26 | shield | coil in_out"
STEERED = re.compile(r"\s*(?:shield|weapon)\s*$", re.I)
STEER_EASES = ("linear", "in", "out", "in_out", "cut")
WORN_IN, WORN_OUT = 2, 12    # timeline frames it takes to come, and at most to go
LIGHT_IN = 2        # frames a light or a dimming takes to come (stage_cues.tres fade_min_frames)

# The reaction an E row asks for, by its verb. Verbs not here are the game's own hit reaction or nothing.
REACTIONS = {"brace": "brace", "launch": "launch", "fly": "launch", "lie": "knockdown", "recover": "get_up"}
NAMED = re.compile(r"\b([EAXVHL]_[A-Z_]+)\b")


class Stop(Exception):
    pass


def half(frame):
    """A form frame (60 a second) on the timeline (30 a second), halves rounded toward 0."""
    return int(frame / 2)


def prop_frames(verb):
    """Timeline frames the last line of a prop lasts when it has no end of its own (last_frames in prop_cues.tres)."""
    block = re.search(r"^last_frames = .*?\{(.*?)\}", read("content/presentation/prop_cues.tres"), re.M | re.S)
    found = block and re.search(r'&"%s": (\d+)' % verb, block[1])
    return int(found[1]) if found else 1


def num(value):
    return "%g" % (round(value, 2) + 0)


def split_clip(text, precise):
    """A row's words and the clip words behind them (ClipWords): "1.2 clip Skill01 hit 32 on 14" -> ("1.2 ", ["clip", ...]).
    `hit` is a frame of the clip and stays, `on` is a frame of the form and goes to the timeline."""
    found = re.search(r"\bclip\s+\S+.*$", text)
    if not found:
        return text, []
    words = found[0].split()
    for i, word in enumerate(words[:-1]):
        if word == "on" and re.fullmatch(r"-?\d+(\.\d+)?", words[i + 1]):
            words[i + 1] = num(precise(float(words[i + 1])))
    return text[:found.start()], words


def read(path):
    with open(os.path.join(ROOT, path), encoding="utf-8") as f:
        return f.read()


def exists(path):
    return os.path.isfile(os.path.join(ROOT, path))


def span(row):
    a, b = row[0].split(">")
    return int(a), int(b)


def is_repeat(head):
    """True for the form of a move's repeat look: what it plays from its second use in a battle on."""
    return head.get("REPEAT", "").strip().lower() == "yes"


class Table:
    """One line per form row. A row may get several answers; none may get nothing."""

    def __init__(self, rows):
        self.rows = [(lane, i, r) for lane in "AECGFHPKVMWTDN" for i, r in enumerate(rows[lane])]
        self.answers = {(lane, i): [] for lane, i, _ in self.rows}

    def add(self, lane, i, status, detail):
        if (status, detail) not in self.answers[(lane, i)]:
            self.answers[(lane, i)].append((status, detail))

    def lines(self):
        out = []
        for lane, i, r in self.rows:
            label = "%s %s %s" % (lane, r[0], " ".join(r[1:3]))
            for status, detail in self.answers[(lane, i)] or [(NOT_YET, "no rule reads this row")]:
                out.append("%-34s | %-19s | %s" % (label[:34], status, detail))
        return out

    def count(self):
        """Rows by the worst answer they got: written, not needed, not in the game yet."""
        out = {WRITTEN: 0, NOT_NEEDED: 0, NOT_YET: 0}
        for key in self.answers:
            found = [s for s, _ in self.answers[key]] or [NOT_YET]
            out[NOT_YET if NOT_YET in found else WRITTEN if WRITTEN in found else NOT_NEEDED] += 1
        return out


def known_kinds():
    """Which of the newest cue kinds this build of the game knows."""
    text = "".join(read(p) for p in ("game/content_types/timeline_cue.gd", "game/battle/cue_player.gd") if exists(p))
    return {k for k in ("face", "prop", "companion") if '&"%s"' % k in text}


def limits():
    text = read("content/presentation/body_cues.tres")
    return {k: float(v) for k, v in re.findall(r"^(path_max_\w+|speed_\w+|blade_max_frames) = ([\d.]+)", text, re.M)}


def sound_lists():
    """The text of the game's sound library: the shared list and one file per hero."""
    heroes = sorted(glob.glob(os.path.join(ROOT, "content", "audio", "sounds", "*.tres")))
    return "\n".join(read(p) for p in ["content/audio/audio.tres"] + [os.path.relpath(h, ROOT) for h in heroes])


def known_sounds():
    """The names in the game's sound library."""
    return set(re.findall(r'^key = &"(\w+)"', sound_lists(), re.M))


def voice_sounds():
    """The names of the spoken lines: the sounds on the Voice bus."""
    blocks = re.split(r"^\[", sound_lists(), flags=re.M)
    return {m[1] for b in blocks if re.search(r'^bus = &"Voice"', b, re.M) for m in [re.search(r'^key = &"(\w+)"', b, re.M)] if m}


def pick_sound(table, words, fallback):
    """-> (sound name, the sentence that says how it was picked)"""
    keys = known_sounds()
    for pattern, name in table:
        if name in keys and re.search(r"\b(%s)" % pattern, words, re.I):
            return name, '%s for "%s"' % (name, words)
    return fallback, 'nearest %s, the form wishes "%s"' % (fallback, words or "nothing said")


def pick_swing(rows, words, kind):
    """The sound the skin plays when the move starts -> (sound name or None, the sentence that says how it was picked)"""
    if any(NO_SWING.search(c[8]) for c in rows["C"]):
        return None, 'none, the form says "no swing sound"'
    usual = "swing_heavy" if kind == "heavy" else "swing"
    own = ["%s at %s" % (r[1], r[0]) for r in rows["N"] if r[1].startswith("swing")]
    if words or not own:
        return pick_sound(SWING_SOUNDS, words, usual)
    return usual, '%s, the usual one of a %s, when the move starts; the N row plays %s as well. Too much? Write "no swing sound" in the last field of a C row' % (usual, kind, ", ".join(own))


# --- body paths from the G rows --------------------------------------------------

def strength(words, usual):
    return next((usual * share for pattern, share in STRENGTHS if re.search(pattern, words, re.I)), usual)


def worn_by(row):
    """What the hero wears while a D row lasts: (name, cue lines), gone at its last frame, or None."""
    name = next((name for pattern, name in WORN if re.search(pattern, " ".join(row[1:3]), re.I)), None)
    if not name:
        return None
    a, b = span(row)
    long = half(b) - half(a)
    out = max(min(long // 3, WORN_OUT), WORN_IN)
    return name, ["in %d" % WORN_IN, "hold %d" % max(long - WORN_IN - out, 0), "out %d" % out]


def blades_of(row, most):
    """What a D row does with the traced weapons: (cue name, timeline frames), or None when the row is about something else."""
    part = re.search(r"(?:\b(left|right) )?\bblades?\b", row[1], re.I)
    verb = next((name for pattern, name in BLADES if re.search(pattern, row[2], re.I)), None)
    if not part or not verb:
        return None
    a, b = span(row)
    return verb + ("_" + part[1].lower() if part[1] else ""), max(min(half(b) - half(a), most), 1)


def holds_of(cid):
    """The holds the hero's big weapon has (WeaponHolds): [name], none when she has no such file."""
    path = "content/presentation/weapon_holds/%s.tres" % cid
    found = re.search(r"^holds = .*?\{(.*?)^\}", read(path), re.M | re.S) if exists(path) else None
    return re.findall(r'^&"(\w+)":', found[1], re.M) if found else []


def steering(rows, known):
    """The D rows whose part is "shield" or "weapon": over the frames of a row it moves into the hold the row names and
    stays there until the next one. -> ({row index: problem or ""}, first form frame, cue lines)"""
    mine = sorted((span(r)[0], span(r)[1], i, r[2].split()) for i, r in enumerate(rows) if STEERED.match(r[1]))
    told, lines, begin, hold = {}, [], mine[0][0] if mine else 0, "free"
    last = 0
    for a, b, i, words in mine:
        if words[0] not in known + ["free"] or len(words) > 2 or words[1:] and words[1] not in STEER_EASES:
            told[i] = "'%s' is not a hold of this hero (%s, free), with one of %s behind it if you like" % (" ".join(words), ", ".join(known) or "none", ", ".join(STEER_EASES))
            continue
        start, end = half(a - begin), half(b - begin)
        if start > last:
            lines.append("%d %s linear" % (start, hold))    # it stays where it is until this row
        last = max(end, start + 1, last + 1)
        hold = words[0]
        lines.append("%d %s" % (last, " ".join(words)))
        told[i] = ""
    if lines and hold != "free":
        told[mine[-1][2]] = "the last row must give the weapon back to the hand: free"
    return told, begin, lines


def world_stop(start, end):
    """The two cues of stopped time (game/battle/world_stop.gd): it begins `start` timeline frames from the first hit and ends `end` frames
    after the last one. The numbers of the hits wait for the end too."""
    return [dict(frame=start, kind="world_stop", scope=0, name="start", raw={"holds_hits": "true"}), dict(frame=end, kind="world_stop", scope=2, name="end")]


def kept_world_stop(old_text, fps=30):
    """The stopped time somebody wrote into the timeline by hand, for a form that has no row for it: wiring again must not lose it.
    -> its cues, in frames of the new timeline"""
    was = re.search(r"^fps = (\d+)", old_text, re.M)
    share = fps / int(was[1]) if was else 1
    out = []
    for c in old_cues(old_text):
        if c["kind"] == '&"world_stop"':
            out.append(dict(frame=round(int(c.get("frame", 0)) * share), kind="world_stop", scope=int(c.get("scope", 1)), name=c["name"][2:-1],
                            **({"raw": {"holds_hits": c["holds_hits"]}} if "holds_hits" in c else {})))
    return out


def surroundings(row, palettes, after, clock=None, drawn=0):
    """A W row -> (cue fields or None, what it does). `after` = how many timeline frames the impact drawing at form frame
    `drawn` lasts. clock: the hits of the form (hit_clock.Clock), none = the only hit is at 0."""
    at = clock.at if clock else half
    a, b = span(row)
    words = " ".join(row[1:])
    if WORLD_STANDS.search(row[1]):
        return None, "surroundings: %s (only an ultimate can stop the world: tools/ult/ult.py writes it)" % row[1]
    asked = row[2].lower() if len(row) > 2 else words.lower()
    # what the row asks for comes before what it is called: "bomb light | crimson light on the floor" is crimson
    colour = next((p for text in (asked, words) for p in palettes if re.search(r"\b%s\b[\w -]*\b(light|glow)" % p, text, re.I)), None)
    share = next((s for pattern, s in DIMS if re.search(pattern, words, re.I)), None)
    if MUSIC_OUT.search(words):     # it ends where the row ends, drawing or not
        times = ["%s %s" % pair for pair in re.findall(r"\b(fade|back)=(\d+(?:\.\d+)?)(?![\w.])", words)]
        if len(times) != words.count("=") or at(b) <= at(a):
            return None, "surroundings: %s (music out knows fade=<seconds> and back=<seconds>)" % row[1]
        more = dict(frame=at(a), what="music", name="out", frames=at(b) - at(a), **({"path": times} if times else {}))
        return more, "the music is away for %d frames" % (at(b) - at(a))
    long = at(b) - (max(at(a), at(drawn) + after) if a >= drawn else at(a))
    if JOLT.search(words):    # one from the hit on waits for the impact drawing itself
        return dict(frame=at(a), what="jolt", amount=strength(words, 1.0), frames=max(long, 1)), "the arena and the camera shake for %d frames" % max(long, 1)
    if (not colour and not share) or long < 2 * LIGHT_IN:
        return None, "surroundings: %s" % row[1]
    more = dict(frame=at(a), what="light" if colour else "dim", path=["in %d" % LIGHT_IN])
    if colour:    # a light swells at once and fades out over the rest
        more.update(name=colour, amount=strength(asked, 1.0), place=1 if re.search(r"\b(her|his|hands?|hero)\b", words) else 2)
        hold = long // 5
        more["path"] += ["hold %d" % hold, "out %d" % (long - LIGHT_IN - hold)]
    else:         # a dimming stays, and comes back in the last third
        back = max(long // 3, LIGHT_IN)
        more.update(amount=strength(asked, share))
        more["path"] += ["hold %d" % (long - LIGHT_IN - back), "out %d" % back]
    return more, "%s (%s)" % ("%s light" % colour if colour else "dim", ", ".join(more["path"]))


def looks_at_camera(rows, shots):
    """When the hero turns the head to the player: the F rows with gaze `camera`, inside the form's own face shots (from
    camera_pick). A head that turns to a camera behind the back would only look broken. -> [(first, last form frame)]"""
    out = []
    moving = [m for m in rows["M"] if m[2] not in ("shake", "still")]
    for s in shots:
        m = rows["M"][s["row"]]
        if m[1] != "face":
            continue
        a, b = span(m)
        b = next((span(n)[0] for n in moving if span(n)[0] > a), b)
        seen = [span(r) for r in rows["F"] if r[2] == "camera" and span(r)[0] < b and span(r)[1] > a]
        if seen:
            out.append((max(a, min(x for x, _ in seen)), min(b, max(y for _, y in seen))))
    return out


def noticed(row, props):
    """What an E row `notice` looks at: the prop it names, else the only prop in the picture then, else nothing (= the hero)."""
    a, b = span(row)
    words = " ".join(row[2:]).lower()
    names = {p[1] for p in props}
    named = [n for n in names if re.search(r"\b%s\b" % re.escape(n.lower().split("_")[-1]), words)]
    there = {p[1] for p in props if span(p)[0] < b}
    return named[0] if len(named) == 1 else there.pop() if len(there) == 1 and not re.search(r"\bhero\b", words) else ""


def foot_lands(A):
    """{last frame of a `step` row that ends a run: the frame its foot is down}."""
    return {b["b"]: b["a"] + round((b["b"] - b["a"]) * LANDS_AT) for a, b in zip(A, A[1:]) if a["verb"] in ("run", "walk") and b["verb"] == "step"}


def held_at_hits(places, clock):
    """The enemy's way, one timeline frame later after each later blow of the body: the freeze starts on the frame of the hit, and a
    body that already leaves on that frame hangs half a metre away from the fist during the whole freeze."""
    if not clock.by_body:
        return places
    out = []
    later = {f - clock.first for f, c in clock.hits if f != clock.first}
    for g, after in zip(places, places[1:] + [None]):
        out.append(g)
        if int(g[0]) in later and after and int(after[0]) > int(g[0]) + 2 and g[2:4] != after[2:4]:
            out.append([str(int(g[0]) + 2)] + list(g[1:]))
    return out


def body_path(G, column, height, sign_words, least, hidden, lim, lane_end):
    """G rows -> (cue frame, path lines, note) for one body, (None, None, why) without one.
    column / height: the G fields of the body's place and height. sign_words: (farther x, nearer x)."""
    if len(G) < 2:
        return None, None, "no G rows"
    base = float(G[0][column])
    points = [(int(g[0]), float(g[column]) - base, float(g[height])) for g in G]
    if max(max(abs(x), y) for _, x, y in points) < least:
        return None, None, "moves less than %s m: the hit reaction and the clip cover it" % num(least)
    away = [i for i, (_, x, y) in enumerate(points) if abs(x) > 0.005 or y > 0.005]
    start, last = max(away[0] - 1, 0), min(away[-1] + 1, len(points) - 1)
    frame = half(points[start][0])
    by_time = {}
    for i in range(start + 1, last + 1):
        f, x, y = points[i]
        before = points[i - 1]
        words = []
        if y > 0.005:
            words.append("up %s" % num(y))
        if abs(x) > 0.005:
            words.append("%s %s" % (sign_words[0] if x > 0 else sign_words[1], num(abs(x))))
        line = " ".join(words) or "home"
        if (x, y) != (before[1], before[2]):
            if any(a <= before[0] and f <= b for a, b in hidden):
                line += " cut"
            elif y > before[2] + 0.005:
                line += " rise"
            elif y < before[2] - 0.005:
                line += " fall"
            elif line == "home":
                line += " in_out"
        by_time[max(half(f) - frame, 1)] = line
    note = ""
    end_f, end_x, end_y = points[last]
    if abs(end_x) > 0.005 or end_y > 0.005:
        back = max(half(max(end_f, lane_end)) - frame, max(by_time) + 1) + HOME_FRAMES
        by_time[back] = "home in_out"
        note = " (the form leaves it away from home: a way back of %d frames was added)" % HOME_FRAMES
    out = ["%d %s" % (t, by_time[t]) for t in sorted(by_time)]
    if max(by_time) > lim["path_max_frames"]:
        return None, None, "the path is %d frames, more than the %s allowed in body_cues.tres" % (max(by_time), num(lim["path_max_frames"]))
    if any(y > lim["path_max_height"] or abs(x) > lim["path_max_sideways"] for _, x, y in points):
        return None, None, "farther or higher than body_cues.tres allows"
    return frame, out, note


def face_cues(rows, at, cuts):
    """The F rows as face cues: [(frame, name and more)]. at: the row's first form frame -> timeline frame. cuts: the
    timeline frames where the camera cuts; the nearest face within CUT_NEAR of each goes onto it and gets `cut`."""
    out = [(at(span(r)[0]), dict(name=r[1], **({"look": LOOKS[r[2]]} if r[2] in LOOKS else {}))) for r in rows]
    for cut in sorted(set(cuts)):
        near = [i for i, (frame, more) in enumerate(out) if abs(frame - cut) <= CUT_NEAR and "cut" not in more]
        if near:
            i = min(near, key=lambda n: abs(out[n][0] - cut))
            out[i] = (cut, dict(out[i][1], cut=True))
    return out


# --- the plan: form -> cues, effects, sounds, table ------------------------------

def old_cues(text):
    """The cues of a timeline file as dicts of their raw lines."""
    out = []
    for block in re.findall(r'\[sub_resource type="Resource" id="[^"]*"\]\n(.*?)(?=\n\n|\n\[|\Z)', text, re.S):
        fields = dict(re.findall(r"^(\w+) = (.*)$", block, re.M))
        if "kind" in fields:
            out.append(fields)
    return out


def build(cid, moment, head, rows, old_text):
    """-> dict: cues, entries, contact, gap, beats, sounds {skin dict: name}, table, notes"""
    table, notes, cues, entries, sounds = Table(rows), [], [], [], {}
    kinds, lim, kind = known_kinds(), limits(), head["KIND"]
    move = "%s_%s" % (cid, moment)
    stem = move + ("_repeat" if is_repeat(head) else "")    # the name of this move's files
    first = int(rows["A"][0][0].split(">")[0])
    limbs = check_form.LIST["lead"]
    hits = sorted((int(c[0]), i, c) for i, c in enumerate(rows["C"]) if c[3] in ("hit", "give"))
    string = len(hits) > 1      # each hit has its own strength and sound
    run = check_form.flurry(head, rows)[0]     # very fast hits: no freeze each, one small shake when they start
    main = hits[-1][2]
    clock = hit_clock.Clock(rows, limbs)
    at = clock.at
    ally = all(c[3] == "give" for _, _, c in hits)
    thrown = all(c[1] not in limbs for _, _, c in hits)
    contact = half(hits[0][0] - first)

    frames_of = lambda c: half(int(c[6])) if c[6].isdigit() else 0
    # the game can hold its drawing on the first hit or on the last one
    drawn = next((c for _, _, c in hits if "IMPACT_DRAWING" in c[7] and c[3] == "hit" and (c is main or c is hits[0][2])), None)
    freeze = frames_of(main)
    after = frames_of(drawn) if drawn else 0    # what the freeze of the drawn hit holds back starts here
    drawn_at = int(drawn[0]) if drawn else 0
    waits = lambda f: max(at(f), at(drawn_at) + after) if f >= max(drawn_at, clock.first) else at(f)    # the same frame, but not before the drawing is over
    # EACH_HIT also plays on the last hit: only good when the last one is the strongest and nothing is drawn
    before = [(c[5], c[6]) for _, _, c in hits[:-1]]
    alone = string and (bool(run) or drawn is not None or len(set(before)) > 1 or any(level > main[5] for level, _ in before))

    def cue(frame, what, scope=0, **more):
        new = dict(frame=frame, kind=what, scope=scope, **more)
        if new not in cues:
            cues.append(new)
        return "%s at %d" % (what, frame)

    # contacts and sounds
    release = next((c for c in rows["C"] if c[3] == "release"), None)
    for i, c in enumerate(rows["C"]):
        f, what = int(c[0]), c[3]
        if what == "release":
            sounds["move_swing_sounds"], said = pick_swing(rows, c[8], kind)
            table.add("C", i, WRITTEN, "skin swing sound: %s%s" % (said, "" if sounds["move_swing_sounds"] is None else ". It plays when the move starts"))
        elif what == "miss":
            table.add("C", i, NOT_YET, "a miss has no cue of its own")
        else:
            level = c[5] if string else main[5]
            tier = {"tier": plan_move.LEVEL[level]} if level in plan_move.LEVEL else {}
            names = ["number", "sfx"]
            cue(0, "number", 1)
            silent = drawn is main and after and re.search(r"silen", main[8], re.I)
            if not string:
                cue(after if silent else 0, "sfx", 3 if silent else 1)
            elif c is main:
                cue(after if silent else 0, "sfx", 2)
            else:       # its own sound, so the row of hits climbs up to the last one
                cue(at(f), "sfx", 3, name=pick_sound(HIT_SOUNDS, c[8], "hit_light")[0])
            if what == "hit":
                # the form's one contact freezes and shakes once, however many hits the numbers count
                once = 3 if len(hits) == 1 else 1
                stop = freeze
                begin = 0
                if string:      # every hit has the strength of the first, the last one its own on top of it
                    once, stop = 2 if c is main else 1, frames_of(c)
                    if alone and c is not main:      # ... or every hit has only its own
                        once, begin = 3, at(f)
                cue(0, "flash", 1)
                if f in run:
                    if f == min(run):
                        cue(at(f), "shake", 3, **tier)
                elif not string or alone or c is main or c is hits[0][2]:
                    cue(begin, "hitstop", once, **tier, **({"frames": stop} if stop > 0 else {}))
                    cue(begin + (after if c is drawn else 0), "shake", once, **tier)
                names += ["flash"] + ([] if f in run else ["hitstop", "shake"])
            table.add("C", i, WRITTEN, "timeline: %s from %d%s" % (", ".join(names), at(f) if string else 0, ", tier %s" % tier["tier"] if tier and what == "hit" else ""))
            if c is main:
                sounds["move_hit_sounds"], said = pick_sound(HIT_SOUNDS, c[8], "hit_heavy" if level in ("L2", "L3", "L4") else "hit_light")
                table.add("C", i, WRITTEN, "skin hit sound: %s" % said)
            if "IMPACT_DRAWING" in c[7]:
                if c is drawn and after > 0:
                    table.add("C", i, WRITTEN, "timeline: %s for %d frames, the blast after it" % (cue(0, "impact", 3 if c is hits[0][2] else 2, frames=after), after))
                elif c is not drawn:
                    table.add("C", i, NOT_YET, "the game shows one impact drawing, on the first hit or on the last one")
                else:
                    table.add("C", i, NOT_YET, "the impact drawing lasts as long as the freeze, and this row has no freeze")
    if release is None and any(r[1] in ("strike", "toss") and r[2] not in ("body", "head", "none") for r in rows["A"]):
        sounds["move_swing_sounds"], said = pick_swing(rows, "", kind)
        notes.append("Swing sound: %s" % said)

    # the hero
    A = plan_move.fc.beats(rows)
    hidden = []
    for b in A:
        if b["verb"] == "vanish" or b["feet"] == "hidden":
            if hidden and hidden[-1][1] == b["a"]:
                hidden[-1] = (hidden[-1][0], b["b"])
            else:
                hidden.append((b["a"], b["b"]))
    for a, b in hidden:    # in step with the body: a freeze holds the body and its path, not these cues
        scope, to = (0, clock.at_body) if a < clock.last else (2, clock.end_body)
        cue(to(a), "hide", scope, who=1)
        cue(max(to(b), to(a) + 1), "show", scope, who=1)
    lands = foot_lands(A)
    places = [[str(lands.get(int(g[0]), int(g[0])) - clock.first)] + list(g[1:]) for g in rows["G"]]    # the paths count from the first hit
    unseen = [(a - clock.first, b - clock.first) for a, b in hidden]
    hero_frame, hero_path, hero_note = body_path(places, 1, 4, ("toward", "away"), HERO_MOVES, unseen, lim, A[-1]["b"] - clock.first)
    if hero_path:
        gap = float(rows["G"][0][2]) - float(rows["G"][0][1])
        if max(float(g[1]) - float(rows["G"][0][1]) for g in rows["G"]) >= gap / 2:    # he goes to the enemy: the game fits the way to the real distance
            hero_path = ["for %s" % num(gap)] + hero_path
        to_last = half(clock.last - clock.first)
        if hero_frame < to_last or not string and hero_frame < 0:
            hero_frame += clock.body_waits(hero_frame)
            cue(hero_frame, "path", 0, who=1, path=hero_path)
        else:
            hero_frame -= to_last
            hero_frame += clock.stops[-1][1] if hero_frame > 0 else 0
            cue(hero_frame, "path", 2, who=1, path=hero_path)
    travels = lambda a, b: bool(hero_path) and any(float(x[1]) != float(y[1]) or float(x[4]) != float(y[4])
                                                  for x, y in zip(rows["G"], rows["G"][1:]) if int(x[0]) < b and int(y[0]) > a)
    for i, b in enumerate(A):
        done = False
        if any(a <= b["a"] and b["b"] <= z for a, z in hidden):
            table.add("A", i, WRITTEN, "timeline: hide and show the hero, %d to %d" % (at(b["a"]), at(b["b"])))
            done = True
        if travels(b["a"], b["b"]):
            table.add("A", i, WRITTEN, "timeline: the hero's path at %d" % hero_frame)
            done = True
        elif NAMED.search(b["pose"]):
            table.add("A", i, NOT_YET, "%s: no path, %s" % (NAMED.search(b["pose"])[1], hero_note))
            done = True
        if b["verb"] == "home":
            if hero_path:
                table.add("A", i, NOT_NEEDED, "no return cue: the path brings the hero home")
            else:
                table.add("A", i, WRITTEN, "timeline: %s, last hit" % cue(clock.end(b["a"]), "return", 2))
        elif not done:
            table.add("A", i, NOT_NEEDED, "the clip plays it")

    # the enemy
    E = rows["E"]
    foe_frame, foe_path, foe_note = body_path(held_at_hits(places, clock), 2, 3, ("away", "toward"), ENEMY_MOVES, [], lim, span(E[-1])[1] - clock.first)
    if foe_path:
        foe_frame += clock.body_waits(foe_frame)
        cue(foe_frame, "path", 3, path=foe_path)    # from the form's contact, not from the last number
    down = None
    for i, r in enumerate(E):
        a, b = span(r)
        verb, named = r[1], NAMED.search(r[2])
        react = REACTIONS.get(verb)
        if react == "get_up" and not down:
            react = None
        if react in ("launch", "knockdown") and down:
            react = None
            table.add("E", i, NOT_NEEDED, "the enemy is already down or in the air")
        moving = foe_path and any(float(x[2]) != float(y[2]) or float(x[3]) != float(y[3])
                                  for x, y in zip(rows["G"], rows["G"][1:]) if int(x[0]) < b and int(y[0]) > a)
        if react:
            table.add("E", i, WRITTEN, "timeline: react %s at %d" % (react, at(a)))
            cue(at(a), "react", 3, name=react)
            down = react if react in ("launch", "knockdown") else None if react == "get_up" else down
        if moving:
            table.add("E", i, WRITTEN, "timeline: the enemy's path at %d" % foe_frame)
        if verb in ("sway", "duck", "hop_back"):
            table.add("E", i, NOT_YET, "the dodge pose%s" % (" (%s)" % named[1] if named else ""))
        elif verb == "notice":
            seen = noticed(r, rows["P"])
            table.add("E", i, WRITTEN, "timeline: %s, the enemy looks at %s" % (
                cue(at(a), "look", 0 if a < clock.first else 3, name=seen, frames=max(at(b) - at(a), 1)), seen or "the hero"))
        elif verb in ("unaware", "receive", "power_up"):
            table.add("E", i, NOT_YET, "the game has no cue for this acting (%s)" % verb)
        elif not react and not moving:
            if named:
                table.add("E", i, NOT_YET, "%s: no reaction cue and no path, %s" % (named[1], foe_note))
            else:
                table.add("E", i, NOT_NEEDED, "the game plays the enemy's own reaction or idle")
    if down:    # the game wants every launch and knockdown followed by get_up
        up = max(at(span(E[-1])[1]), max(c["frame"] for c in cues if c["kind"] == "react") + 1)
        cue(up, "react", 3, name="get_up")
        notes.append("The form leaves the enemy down: react get_up was added at %d." % up)

    # places
    for i, g in enumerate(rows["G"]):
        said = False
        x, y = float(g[1]) - float(rows["G"][0][1]), float(g[2]) - float(rows["G"][0][2])
        for who, path, value, height, why in (("hero", hero_path, x, float(g[4]), hero_note), ("enemy", foe_path, y, float(g[3]), foe_note)):
            if abs(value) > 0.005 or height > 0.005:
                if path:
                    table.add("G", i, WRITTEN, "timeline: a point of the %s's path" % who)
                elif why.startswith("moves less"):
                    table.add("G", i, NOT_NEEDED, "the %s %s" % (who, why))
                else:
                    table.add("G", i, NOT_YET, "%s: %s" % (who, why))
                said = True
        if not said:
            table.add("G", i, NOT_NEEDED, "both stand at their places")

    # effects
    missing = []
    weight = "light"  # x 1: the size and the frames of a V row are what the owner wants, the strength of the hit must not scale them again
    palettes = re.findall(r'&"(\w+)": ExtResource', read("content/presentation/fx_picks.tres").split("palettes = {")[1].split("}")[0])
    sizes = fx_sizes()
    for i, v in enumerate(rows["V"]):
        f = span(v)[0]
        name, there = plan_move.preset(v[1], thrown)
        if not there:
            wish = name or re.sub(r"^missing:\s*", "", v[1])
            missing.append(wish)
            table.add("V", i, NOT_YET, "effect missing: %s" % wish)
            continue
        words = re.split(r"[,\s]+", v[1])[1:]
        palette = next((w for w in words if w in palettes), None)
        if not palette:
            palette = "light"
            asked = next((w for w in words if w not in sizes), "none given")
            notes.append("palette missing: %s (V %s uses light)" % (asked, v[0]))
        size = next((w for w in words if w in sizes), None)
        if not size:
            metres = re.search(r"([\d.]+) m\b", v[4])
            m = float(metres[1]) if metres else None
            size = "M" if m is None else "S" if m < 0.7 else "M" if m <= 1.3 else "L" if m <= 2 else "XL"
            notes.append("size not given: V %s takes %s (%s)" % (v[0], size, "no metres either" if m is None else "from %g m" % m))
        direction = next((w for w in words if re.fullmatch(r"across_lr|across_rl|down_right|down_left|up_right|up_left|up|down", w)), "auto")
        when = "contact" if name == "bolt_small" or name == "glint" and thrown else clock.contact(f)
        spot = plan_move.place(v[1])
        if name == "blade_trail" and "bone" not in spot:    # the game would draw it along the weapon
            foot = next((a[2] for a in rows["A"] if a[1] == "strike" and a[2] in ("R_foot", "L_foot") and span(a)[0] < span(v)[1] and span(a)[1] > f), None)
            if foot:
                spot["bone"] = plan_move.LIMB_BONES[foot]
        entries.append(dict(preset=name, palette=palette, size=size, direction=direction, at=when, weight=weight, **spot))
        table.add("V", i, WRITTEN, "schedule: %s %s %s %s, %s%s" % (name, palette, size, direction, when, " on the bone %s" % spot["bone"] if "bone" in spot else ""))
        if "on" not in spot and "offset" not in spot and preset_place(name) in AT_ENEMY and AT_HERO.search(" ".join(v[3:])):
            notes.append("WARN  V %s: %s lands at the enemy, but the row says '%s'. Fix: write `on hero` behind the size, for example `%s on hero`."
                         % (v[0], name, AT_HERO.search(" ".join(v[3:]))[0], v[1]))
    old = old_cues(old_text)
    if entries:
        cue(at(first), "fx_schedule", 0, name=stem)

    # camera
    seen = clock.at_view
    shot = camera_pick.pick(kind, thrown, rows, at=seen)
    if shot["name"] and not ally:
        cue(shot["frame"], "camera_move", 0, name=shot["name"], path=shot["times"])
    own = {} if ally else {s["row"]: s for s in shot["shots"]}
    for s in own.values():
        # a cut on the hit comes one frame early, so the damage number is placed for the new view
        on_hit = span(rows["M"][s["row"]])[0] in (clock.first, clock.last if not thrown else clock.first)
        cue(s["frame"] - (on_hit and rows["M"][s["row"]][2] == "cut"), "camera_move", 0, name=s["name"], path=s["times"])
    for i, m in enumerate(rows["M"]):
        f, how = span(m)[0], m[2]
        if how == "return":
            table.add("M", i, WRITTEN, "timeline: %s idle, first hit" % cue(seen(f), "camera_shot", 3, name="idle"))
        elif how == "shake" and any(c["kind"] == "shake" for c in cues):
            table.add("M", i, NOT_NEEDED, "the shake cue of the hit does it")
        elif how == "still":
            table.add("M", i, NOT_NEEDED, "the camera stands still by itself")
        elif ally and how in camera_pick.MOVING + ("cut",):
            table.add("M", i, NOT_NEEDED, "a buff on an ally gets no camera move")
        elif i in own:
            table.add("M", i, WRITTEN, "timeline: camera_move at %d, %s (%s)" % (own[i]["frame"], own[i]["name"], "a cut" if how == "cut" else own[i]["times"][0]))
        elif i in shot["rows"] and shot["rows"][i] is None:
            table.add("M", i, WRITTEN, "timeline: camera_move at %d, %s (%s)" % (shot["frame"], shot["name"], ", ".join(shot["times"])))
        else:
            table.add("M", i, NOT_YET, "camera: %s" % shot["rows"].get(i, "%s %s" % (m[1], how)))

    # face, hands, props, surroundings, time, loose parts
    cuts = [c["frame"] for c in cues if c["kind"] == "camera_move" and "there 0" in c.get("path", [])]    # not a travelling move
    for i, (r, (frame, more)) in enumerate(zip(rows["F"], face_cues(rows["F"], seen, cuts))):
        if "face" in kinds:
            table.add("F", i, WRITTEN, "timeline: %s %s" % (cue(frame, "face", 0, **more), r[1]))
        else:
            table.add("F", i, NOT_YET, "face %s" % r[1])
    for a, b in looks_at_camera(rows, own.values()):
        cue(seen(a), "look", 0 if a < clock.first else 3, name="camera", who=1, frames=max(seen(b) - seen(a), 1))
    for i, _ in enumerate(rows["H"]):
        table.add("H", i, NOT_NEEDED, "hand shapes belong to the animation (plan puts them in a recipe), not the timeline")
    props = {}
    precise = lambda f: (f - clock.first) / 2 + clock.waits(half(f - clock.first))
    for i, r in enumerate(rows["P"]):
        props.setdefault(r[1], []).append((i, r))
    for prop, lines in props.items():
        path = []
        for i, r in lines:
            said, clip = split_clip(r[4], precise)
            sizes = re.findall(r"\d+(?:\.\d+)?", said)[:2]
            path.append(" ".join([num(precise(span(r)[0])), r[2], r[3]] + sizes + clip))
        begin, end = (precise(f) for f in span(lines[-1][1]))
        if end - begin > prop_frames(lines[-1][1][2]):    # shorter than the game's own length: a burst of 1 frame cannot be seen
            path[-1] = path[-1].replace(num(begin), "%s>%s" % (num(begin), num(end)), 1)
        if "prop" in kinds:
            cue(at(span(lines[0][1])[0]), "prop", 0, name=prop, path=path)
        for i, r in lines:
            table.add("P", i, WRITTEN if "prop" in kinds else NOT_YET, ("timeline: prop %s, %s" if "prop" in kinds else "prop %s: %s") % (prop, r[2]))
    path = []
    for i, r in enumerate(rows["K"]):
        said, clip = split_clip(r[3], precise)
        begin, end = (num(precise(f)) for f in span(r))
        path.append(" ".join([begin if i + 1 < len(rows["K"]) else "%s>%s" % (begin, end), r[1], r[2]] + re.findall(r"\d+(?:\.\d+)?", said)[:1] + clip))
        table.add("K", i, WRITTEN if "companion" in kinds else NOT_YET, "timeline: the companion, %s %s" % (r[1], r[2]))
    if path and "companion" in kinds:
        cue(at(span(rows["K"][0])[0]), "companion", 0, path=path)
    for i, r in enumerate(rows["W"]):
        more, said = surroundings(r, palettes, after, clock, drawn_at)
        if more:    # music and shakes that start before the first hit count from it
            scope = 0 if more["what"] in ("music", "jolt") and span(r)[0] < clock.first else 3
            table.add("W", i, WRITTEN, "timeline: %s, %s" % (cue(more.pop("frame"), more.pop("what"), scope, **more), said))
        else:
            table.add("W", i, NOT_YET, said)
    for i, r in enumerate(rows["T"]):
        a, b = span(r)
        speed = re.search(r"\d*\.?\d+", r[1])
        frames = max(half(b - a), 1)
        if speed and lim["speed_min"] <= float(speed[0]) <= lim["speed_max"] and frames <= lim["speed_max_frames"]:
            table.add("T", i, WRITTEN, "timeline: %s, speed %s for %d frames" % (cue(at(a), "speed", 0, amount=float(speed[0]), frames=frames), speed[0], frames))
        else:
            table.add("T", i, NOT_YET, "speed '%s' for %d frames: not a number inside the limits of body_cues.tres" % (r[1], frames))
    steered, steer_from, steer_lines = steering(rows["D"], holds_of(cid))
    if steer_lines and not any(steered.values()):
        steer_at = clock.at_body(steer_from)
        cue(steer_at, "steer", 0, who=1, path=steer_lines)
    for i, r in enumerate(rows["D"]):
        a, b = span(r)
        if i in steered:
            table.add("D", i, NOT_YET if any(steered.values()) else WRITTEN, steered[i] or ("another row of the weapon is wrong" if any(steered.values()) else "timeline: steer at %d, %s" % (steer_at, r[2])))
            continue
        worn = worn_by(r)
        if worn:
            table.add("D", i, WRITTEN, "timeline: %s, %s (%s)" % (cue(at(a), "wear", 0 if a < clock.first else 3, name=worn[0], path=worn[1], who=1), worn[0], ", ".join(worn[1])))
            continue
        blades = blades_of(r, int(lim["blade_max_frames"]))
        if blades:
            table.add("D", i, WRITTEN, "timeline: %s, %s in %d frames" % (cue(at(a), "blade", 0 if a < clock.first else 3, name=blades[0], frames=blades[1], who=1), blades[0], blades[1]))
            continue
        wind = next((g for g in GUSTS if re.search(g[0], r[2], re.I)), None)
        if wind:
            begin = waits(a)
            frames = max(min(at(b) - begin, wind[3]), 1)
            table.add("D", i, WRITTEN, "timeline: %s, %s for %d frames; the springs swing on by themselves" % (
                cue(begin, "gust", 3, name=wind[1], amount=round(strength(r[2], wind[2]), 2) if wind[1] != "toward" else wind[2], frames=frames, who=1), wind[1], frames))
        elif re.search(r"trail|drag|follow|still", r[2], re.I):
            table.add("D", i, NOT_NEEDED, "the springs of %s trail by themselves" % r[1])
        else:
            table.add("D", i, NOT_YET, "loose parts: %s" % r[1])

    # spoken lines and other sounds that belong to a frame, not to a contact
    for i, r in enumerate(rows["N"]):
        more = {"muffled": True} if MUFFLED.search(" ".join(r[2:])) else {}
        table.add("N", i, WRITTEN, "timeline: %s, %s%s" % (cue(at(int(r[0])), "sfx", 0, name=r[1], **more), r[1], ", muffled" if more else ""))

    # what stays from the old file when the form gives no effect
    if not entries:
        for o in old:
            if o["kind"] in ('&"vfx"', '&"tell"'):
                raw = {k: v for k, v in o.items() if k not in ("script", "frame", "kind", "scope")}
                cue(int(o.get("frame", "0")), o["kind"][2:-1], int(o.get("scope", "0")), raw=raw)
    made = {(c["kind"], c["frame"]) for c in cues}
    gone = ["%s at %s" % (o["kind"][2:-1], o.get("frame", "0")) for o in old if (o["kind"][2:-1], int(o.get("frame", "0"))) not in made]
    if gone:
        notes.append("Old cues the form does not ask for, removed: %s" % ", ".join(gone))

    beats = [(b["verb"] if b["verb"] != "home" else "return", half(b["a"] - hits[0][0]) + contact, half(b["b"] - hits[0][0]) + contact) for b in A]
    later = [f for f, _, _ in hits if f > hits[0][0]]
    found = re.search(r"^fallback_hit_gap_frames = (\d+)", old_text, re.M)
    gap = half(later[0] - hits[0][0]) if later else int(found[1]) if found else HIT_GAP
    if later and clock.held and not run:    # the freezes hold his body back, so his hits must come later too
        gap = clock.gap()
        for f, off in clock.uneven():
            if abs(off) > HIT_OFF:
                notes.append("WARN  the game spaces all hits of a move evenly: the number and flash of the hit at frame %d come %d frames %s the form says, its effect and sound on time. Nothing to change in the form; if it looks wrong in the film, tell the owner." % (f, 2 * abs(off), "later than" if off > 0 else "before"))
    order = sorted(range(len(cues)), key=lambda n: (cues[n]["frame"], n))
    return dict(cues=[cues[n] for n in order], entries=entries, contact=contact, gap=gap, beats=beats, sounds=sounds, table=table, notes=notes,
                missing=missing, props=sorted(props), form_hits=len(hits),
                marks=[(f - first) / 60 for f, _, _ in hits] if run else [])      # seconds into the clip: uneven times need their own


# --- the files -------------------------------------------------------------------

def header(script_class, old_text):
    """The first line, keeping the uid Godot gave an older file."""
    uid = re.search(r'^\[gd_resource[^\]]*uid="([^"]+)"', old_text)
    return '[gd_resource type="Resource" script_class="%s" format=3%s]\n' % (script_class, ' uid="%s"' % uid[1] if uid else "")


def timeline_text(move, plan, old_text):
    out = [header("MoveTimeline", old_text)]
    for n, name in ((1, "move_timeline"), (2, "timeline_beat"), (3, "timeline_cue")):
        out.append('[ext_resource type="Script" path="res://game/content_types/%s.gd" id="%d"]' % (name, n))
    for i, (name, a, b) in enumerate(plan["beats"]):
        out.append('\n[sub_resource type="Resource" id="beat_%d"]\nscript = ExtResource("2")\nname = &"%s"\nstart_frame = %d\nend_frame = %d\ncolor = Color(%s, 1)'
                   % (i, name, a, b, BEAT_COLOURS[i % len(BEAT_COLOURS)]))
    for i, c in enumerate(plan["cues"]):
        lines = ['\n[sub_resource type="Resource" id="cue_%d"]' % i, 'script = ExtResource("3")', "frame = %d" % c["frame"], 'kind = &"%s"' % c["kind"], "scope = %d" % c["scope"]]
        if "name" in c:
            lines.append('name = &"%s"' % c["name"])
        if "tier" in c:
            lines.append('tier = &"%s"' % c["tier"])
        for key in ("amount", "place", "who", "frames"):
            if key in c:
                lines.append("%s = %s" % (key, num(c[key])))
        if "path" in c:
            lines.append("path = PackedStringArray(%s)" % ", ".join(json.dumps(p) for p in c["path"]))
        if c.get("cut"):
            lines.append("cut = true")
        if c.get("muffled"):
            lines.append("muffled = true")
        if "look" in c:
            lines.append('look = &"%s"' % c["look"])
        lines += ["%s = %s" % kv for kv in c.get("raw", {}).items()]
        out.append("\n".join(lines))
    refs = lambda word, count: ", ".join('SubResource("%s_%d")' % (word, i) for i in range(count))
    out.append('\n[resource]\nscript = ExtResource("1")\nid = &"%s"\nfps = 30\ncontact_frame = %d\nfallback_hit_gap_frames = %d\none_clip = true' % (move, plan["contact"], plan["gap"]))
    out.append('beats = Array[ExtResource("2")]([%s])\ncues = Array[ExtResource("3")]([%s])' % (refs("beat", len(plan["beats"])), refs("cue", len(plan["cues"]))))
    return "\n".join(out) + "\n"


def schedule_text(plan, old_text):
    out = [header("FxSchedule", old_text),
           '[ext_resource type="Script" path="res://game/content_types/fx_schedule.gd" id="schedule"]',
           '[ext_resource type="Script" path="res://game/content_types/fx_schedule_entry.gd" id="entry"]']
    for i, e in enumerate(plan["entries"]):
        out.append('\n[sub_resource type="Resource" id="e%d"]\nscript = ExtResource("entry")\npreset = &"%s"\npalette = &"%s"\nsize = &"%s"\ndirection = &"%s"\nat = "%s"\nweight = &"%s"'
                   % (i, e["preset"], e["palette"], e["size"], e["direction"], e["at"], e["weight"]) + plan_move.place_lines(e))
    out.append('\n[resource]\nscript = ExtResource("schedule")\nentries = Array[ExtResource("entry")]([%s])' % ", ".join('SubResource("e%d")' % i for i in range(len(plan["entries"]))))
    return "\n".join(out) + "\n"


def dict_get(text, name, move):
    """The value of &"move" in the skin's dictionary `name`, or None."""
    block = re.search(r"^%s = \{\n(.*?)^\}" % name, text, re.M | re.S)
    found = block and re.search(r'^&"%s": (.*?),?$' % move, block[1], re.M)
    return found[1] if found else None


def dict_set(text, name, move, value):
    """Sets, adds or (value None) removes one line of a dictionary of the skin; nothing else changes."""
    line = '&"%s": %s' % (move, value)
    block = re.search(r"^%s = \{\n(.*?)^\}\n?" % name, text, re.M | re.S)
    if not block:
        return text if value is None else text.rstrip("\n") + "\n%s = {\n%s\n}\n" % (name, line)
    lines = [x.rstrip(",") for x in block[1].splitlines()]
    at = next((i for i, x in enumerate(lines) if x.startswith('&"%s": ' % move)), None)
    if value is None:
        if at is None:
            return text
        del lines[at]
    elif at is None:
        lines.append(line)
    else:
        lines[at] = line
    new = "%s = {\n%s\n}\n" % (name, ",\n".join(lines)) if lines else ""
    return text[:block.start()] + new + text[block.end():]


def skin_lines(text, move, moment, timeline, sounds, clip=None):
    """The skin with this move's timeline and sounds -> (text, {dict name: new value}).
    clip: the form is the repeat look, so only repeat_timelines and repeat_move_anims are written."""
    res = "res://" + timeline
    have = re.search(r'^\[ext_resource [^\]]*path="%s"[^\]]* id="([^"]+)"\]' % re.escape(res), text, re.M)
    ident = have[1] if have else "tl_%s%s" % (moment, "_repeat" if clip else "")
    if not have:
        if re.search(r'\bid="%s"' % ident, text):
            ident = "tl_wire_%s" % moment
        last = list(re.finditer(r"^\[ext_resource .*\n", text, re.M))[-1]
        text = text[:last.end()] + '[ext_resource type="Resource" path="%s" id="%s"]\n' % (res, ident) + text[last.end():]
    if clip:    # the sounds are the move's, shared with its first use
        values = {"repeat_timelines": 'ExtResource("%s")' % ident, "repeat_move_anims": '[&"%s"]' % clip}
    else:
        values = {"timelines": 'ExtResource("%s")' % ident}
        values.update({k: v and '&"%s"' % v for k, v in sounds.items()})    # None: the skin has no line for it
    for name, value in values.items():
        text = dict_set(text, name, move, value)
    return text, values


def sha(text):
    return hashlib.sha256(text.encode("utf-8")).hexdigest()


def put(path, text):
    full = os.path.join(ROOT, path)
    os.makedirs(os.path.dirname(full), exist_ok=True)
    with open(full, "w", encoding="utf-8", newline="\n") as f:
        f.write(text)


def backup_dir(cid, moment):
    return os.path.join("pipeline", cid, "work", "before_wire", moment)


# A word of a V row that means to give a size, whether the data has it or not.
SIZE_LIKE = r"X*[SML]|[xX]+[sSmMlL]|tiny|small|medium|big|large|huge|giant"


def fx_sizes():
    """The size words an effect may have, from the data the game reads."""
    return re.findall(r'&"(\w+)":', read("content/presentation/fx_picks.tres").split("sizes = {")[1].split("}")[0])


def size_faults(rows):
    """FAIL lines for V rows that give a size or a place the game does not have."""
    sizes, out = fx_sizes(), []
    for r in rows.get("V", []):
        if len(r) > 1 and plan_move.preset(r[1], True)[1]:
            out += ["FAIL  V %s: there is no size '%s'. Fix: one of: %s." % (r[0], w, ", ".join(sizes))
                    for w in re.split(r"[,\s]+", r[1])[1:] if re.fullmatch(SIZE_LIKE, w) and w not in sizes]
            places = re.findall(r'&"(\w+)": Place', read("game/content_types/fx_preset.gd")) + list(plan_move.LIMB_BONES)
            out += ["FAIL  V %s: there is no place '%s'. Fix: write `on` and one of: %s." % (r[0], w, ", ".join(places))
                    for w in re.findall(r"\bon (\w+)", r[1]) if places and w not in places]
    return out


def save(cid, moment, files, skin, skin_text, values, repeat=False):
    """Writes what differs, after keeping what was there before. -> the written paths"""
    own = moment + ("_repeat" if repeat else "")    # its own folder of kept files
    move, folder = "%s_%s" % (cid, moment), backup_dir(cid, own)
    manifest = json.loads(read(folder + "/manifest.json")) if exists(folder + "/manifest.json") else {"files": {}, "skin": {}}
    before = json.dumps(manifest, sort_keys=True)
    written = []
    for path, text in files.items():
        now = read(path) if exists(path) else None
        kept = manifest["files"].get(path)
        if kept is None or (now is not None and sha(now) != kept["wrote"] and now != text):    # someone changed it since: keep that version
            if now != text:
                if now is not None:
                    copy = folder + "/" + os.path.basename(os.path.dirname(path)) + "__" + os.path.basename(path)
                    if exists(copy) and read(copy) != now:      # unwire removes its own folder, so the older one goes outside it
                        older = os.path.join(ROOT, "pipeline", cid, "work", "before_wire_older", own)
                        print("KEPT   the older copy of %s: %s" % (path, plan_move.keep_old(older, os.path.basename(copy), read(copy))))
                    put(copy, now)
                manifest["files"][path] = {"existed": now is not None, "wrote": sha(text)}
        else:
            kept["wrote"] = sha(text)
        if now != text:
            put(path, text)
            written.append(path)
    old = read(skin)
    for name, value in values.items():
        now = dict_get(old, name, move)
        kept = manifest["skin"].get(name)
        if kept is None:
            if now != value:
                manifest["skin"][name] = {"before": now, "wrote": value}
        else:   # "before" stays what was there before the first wire, until someone changes the line by hand
            if now != kept["wrote"] and now != value:
                print("NOTE    %s: the skin's %s line was changed by hand, it was %s. unwire puts that one back." % (skin, name, now))
                kept.setdefault("older", []).append(kept["before"])
                kept["before"] = now
            kept["wrote"] = value
    if old != skin_text:
        put(skin, skin_text)
        written.append(skin)
    if json.dumps(manifest, sort_keys=True) != before:
        put(folder + "/manifest.json", json.dumps(manifest, indent=1, sort_keys=True) + "\n")
    return written


def unwire(cid, moment, dry=False, repeat=False):
    move, folder = "%s_%s" % (cid, moment), backup_dir(cid, moment + ("_repeat" if repeat else ""))
    if not exists(folder + "/manifest.json"):
        return 1, ["FAIL  unwire %s%s: nothing was wired (no %s)." % (move, " (repeat)" if repeat else "", folder)]
    manifest = json.loads(read(folder + "/manifest.json"))
    skin = "content/skins/%s_default.tres" % cid
    out, text = [], read(skin)
    for name, kept in manifest["skin"].items():
        ident = re.match(r'ExtResource\("(.*)"\)', kept["wrote"] or "")
        text = dict_set(text, name, move, kept["before"])
        if ident and kept["before"] != kept["wrote"] and text.count('ExtResource("%s")' % ident[1]) == 0:
            text = re.sub(r'^\[ext_resource [^\n]* id="%s"\]\n' % ident[1], "", text, flags=re.M)
        out.append("%s  skin %s: %s" % ("WOULD PUT BACK" if dry else "PUT BACK", name, kept["before"] or "no line"))
    for path, kept in manifest["files"].items():
        copy = folder + "/" + os.path.basename(os.path.dirname(path)) + "__" + os.path.basename(path)
        out.append("%s  %s" % (("WOULD PUT BACK" if dry else "PUT BACK") if kept["existed"] else ("WOULD DELETE" if dry else "DELETED"), path))
        if dry:
            continue
        if kept["existed"]:
            put(path, read(copy))
        elif exists(path):
            os.remove(os.path.join(ROOT, path))
    if not dry:
        put(skin, text)
        shutil.rmtree(os.path.join(ROOT, folder))
    return 0, out


def old_hit_times(cid, move, name, skin_text, anims="move_anims"):
    """Hit times saved for a clip win over the form's. -> (the marks file, its text without the form's own clip,
    [other clips the skin plays for this move that have saved times])"""
    path = "content/clip_marks/%s.tres" % cid
    if not exists(path):
        return path, None, []
    text, own = read(path), "custom/" + name
    played = re.findall(r'"([^"]+)"', dict_get(skin_text, anims, move) or "")
    other = [clip for clip in played if clip != own and '"%s":' % clip in text]
    block = re.search(r"^marks = \{\n(.*?)^\}", text, re.M | re.S)
    if block and '"%s":' % own in block[1]:
        lines = [x.rstrip(",") for x in block[1].splitlines() if '"%s":' % own not in x]
        text = text[:block.start(1)] + "".join(x + ",\n" for x in lines[:-1]) + "".join(x + "\n" for x in lines[-1:]) + text[block.end(1):]
    return path, text, other


def with_hit_times(cid, text, name, times):
    """The hero's clip marks with the times of this form's own clip added. text: the file without them, None = no file yet."""
    line = '"custom/%s": PackedFloat32Array(%s)' % (name, ", ".join("%g" % round(t, 3) for t in times))
    if text is None:
        return ('[gd_resource type="Resource" script_class="ClipMarks" format=3]\n\n'
                '[ext_resource type="Script" path="res://game/content_types/clip_marks.gd" id="1"]\n\n'
                '[resource]\nscript = ExtResource("1")\nid = &"%s"\ncharacter_id = &"%s"\nmarks = {\n%s\n}\n' % (cid, cid, line))
    block = re.search(r"^marks = \{(.*?)\}$", text, re.M | re.S)
    if not block:
        raise Stop("content/clip_marks/%s.tres has no `marks = {` block." % cid)
    lines = [x.rstrip(",") for x in block[1].splitlines() if x.strip()] + [line]
    return text[:block.start()] + "marks = {\n%s\n}" % ",\n".join(lines) + text[block.end():]


def preset_place(name):
    """Where an effect plays by itself (FxPreset.Place)."""
    found = re.search(r"^place = (\d+)", read("content/presentation/fx_presets/%s.tres" % name), re.M)
    return int(found[1]) if found else 0


def warnings(cid, moment, name, plan, skin_text="", anims="move_anims"):
    keys = known_sounds()
    out = ["WARN  the sound %s (skin, %s) is not in the sound lists (content/audio/): the game would play nothing. Report it." % (name, where)
           for where, name in sorted(plan["sounds"].items()) if name and name not in keys]
    out += ["WARN  the sound %s (N row) is not in the sound lists (content/audio/): the game would play nothing." % c["name"]
            for c in plan["cues"] if c["kind"] == "sfx" and c.get("name") and c["name"] not in keys]
    played = re.findall(r'"([^"]+)"', dict_get(skin_text, anims, "%s_%s" % (cid, moment)) or "") if skin_text else []
    if played and "custom/" + name not in played:
        out.append("WARN  the game still plays %s for %s_%s, not the clip of this form. Fix: run keep, and put the line it prints into content/skins/%s_default.tres." % (", ".join(played), cid, moment, cid))
    for c in plan["cues"]:
        needs, what = WEAR_NEEDS.get(c.get("name"), ("", "")) if c["kind"] == "wear" else ("traced_pair", "traced blades") if c["kind"] == "blade" else ("", "")
        if needs and not re.search(r"^%s = " % needs, skin_text, re.M):
            out.append("WARN  the form asks for %s, but the skin of %s has no `%s`: nothing would show. Fix: take the D row out, or tell the owner the skin needs it." % (what, cid, needs))
    move = "content/moves/%s_%s.tres" % (cid, moment)
    if not exists(move):
        out.append("WARN  no %s: the move's number of hits could not be compared." % move)
    else:
        found = re.search(r"^hits = (\d+)", read(move), re.M)
        hits = int(found[1]) if found else 1
        if hits != plan["form_hits"]:
            out.append("WARN  the form has %d hit(s), %s has %d. The move's numbers were not touched; tell the owner." % (plan["form_hits"], move, hits))
    return out


def wire(cid, form, dry=False, undo=False):
    """-> (exit code, printed lines)"""
    path = form if os.path.isabs(form) or os.path.isfile(form) else os.path.join(ROOT, form)
    if not os.path.isfile(path):
        raise Stop("there is no form %s. Fix: check the spelling." % form)
    blocks = check_form.forms(path)
    if len(blocks) != 1:
        raise Stop("%s must hold exactly one ```form block, it has %d." % (form, len(blocks)))
    blocks[0] = corrections.corrected(cid, re.sub(r"(\.form)?\.md$", "", os.path.basename(path)), blocks[0])
    checked = check_form.check(blocks[0], path=path)
    fails = [x for x in checked if x.startswith("FAIL")]
    head, rows = check_form.parse(blocks[0])
    if not fails:
        fails = size_faults(rows)
    if fails and not (undo and head.get("KIND")):
        return 1, fails + ["STOP  nothing was written. Next: report the FAIL lines; the form's writer fixes the form."]
    name, kind = head["MOVE"], head["KIND"]
    moment = "light" if kind == "followup" else kind
    move = "%s_%s" % (cid, moment)
    if undo:
        return unwire(cid, moment, dry, is_repeat(head))
    skin = "content/skins/%s_default.tres" % cid
    repeat = is_repeat(head)
    stem = move + ("_repeat" if repeat else "")
    anims = "repeat_move_anims" if repeat else "move_anims"
    timeline = "content/presentation/timelines/%s.tres" % stem
    schedule = "content/presentation/fx_schedules/%s.tres" % stem
    old_text = read(timeline) if exists(timeline) else ""
    ultimate = kind == "ultimate"
    plan = build(cid, moment, head, rows, old_text)
    out = [x for x in checked if x.startswith("WARN")]
    skin_text = read(skin) if exists(skin) else ""
    marks, marks_text, old_clips = old_hit_times(cid, move, name, skin_text, anims)
    written, refused = [], ""
    if ultimate:
        refused = "an ultimate is another skill's work. Nothing was written; WRITTEN below means what a normal timeline would hold."
    elif kind == "buff":
        refused = "the game has no slot for a buff on an ally yet, and the hero's light stays as it is. WRITTEN below means what a timeline would hold."
    elif re.search(r"^(hits_in_turn|fit_clip) = true", old_text, re.M):
        refused = "%s is a hand-built timeline with hits_in_turn or fit_clip. It is not replaced." % timeline
    elif not skin_text:
        refused = "no %s." % skin
    elif repeat and not (dict_get(skin_text, "timelines", move) and dict_get(skin_text, "move_anims", move)):
        refused = "this is a repeat look, and %s has no timeline and clip of its own for the first use. Wire that form first." % move
    elif old_clips:
        refused = ("the skin still plays %s for %s, and the hit times saved for it in %s would win over the form's. First put the lines "
                   "`keep` printed (custom/%s) into %s, then wire again." % (", ".join(old_clips), move, marks, name, skin))
    if not refused:
        files = {timeline: timeline_text(stem, plan, old_text)}
        if plan["marks"]:
            files[marks] = with_hit_times(cid, marks_text, name, plan["marks"])
            plan["notes"].append("Flurry: the %d uneven hit times of custom/%s are written into %s." % (len(plan["marks"]), name, marks))
            found = re.search(r"^hits = (\d+)", read("content/moves/%s.tres" % move), re.M) if exists("content/moves/%s.tres" % move) else None
            if not found or int(found[1]) != len(plan["marks"]):
                plan["notes"].append("WARN  content/moves/%s.tres has %s hits, the flurry form %d: until the kit has that number, the game plays its cues for the last hit on an early punch. The number is the owner's." % (move, found[1] if found else "1", len(plan["marks"])))
        elif marks_text is not None and marks_text != read(marks):
            files[marks] = marks_text
            plan["notes"].append("Hit times saved for custom/%s in %s are taken out: the form's own times count." % (name, marks))
        if plan["entries"]:
            files[schedule] = schedule_text(plan, read(schedule) if exists(schedule) else "")
        new_skin, values = skin_lines(skin_text, move, moment, timeline, plan["sounds"], "custom/" + name if repeat else None)
        for sound, value in plan["sounds"].items() if repeat else []:
            was = dict_get(skin_text, sound, move)
            if was != (value and '&"%s"' % value):
                plan["notes"].append("The repeat plays the first use's %s (%s); this form asks for %s. Sounds are per move, so they are not changed." % (sound, was or "no line", value or "none"))
        for sound, value in values.items():
            was = dict_get(skin_text, sound, move)
            if not repeat and sound != "timelines" and was and was != value:
                plan["notes"].append("Skin %s was %s, now %s." % (sound, was, value or "no line"))
        if dry:
            written = [p for p, t in files.items() if not exists(p) or read(p) != t] + ([skin] if new_skin != skin_text else [])
        else:
            written = save(cid, moment, files, skin, new_skin, values, repeat)
    out += plan["table"].lines()
    n = plan["table"].count()
    out.append("Rows: %d written, %d not needed, %d not in the game yet (%d in all)" % (n[WRITTEN], n[NOT_NEEDED], n[NOT_YET], sum(n.values())))
    if plan["missing"]:
        out.append("Missing effects: %s  (the game has none of these yet; put this line in the report)" % ", ".join(sorted(set(plan["missing"]))))
    if plan["props"] and "prop" not in known_kinds():
        out.append("Props the game cannot show yet: %s" % ", ".join(plan["props"]))
    first_time = refused and old_clips and dry
    out += [x if x.startswith("WARN") else "NOTE  " + x for x in plan["notes"]]
    out += [x for x in warnings(cid, moment, name, plan, skin_text, anims) if not (first_time and "the game still plays" in x)]
    if first_time:
        out.append("NOTE  DRY RUN: normal before the first `build`: the skin still plays %s for %s. `build` puts custom/%s into the skin first, then it wires. Nothing to do." % (", ".join(old_clips), move, name))
        return 0, out
    if refused:
        then = ("use the skill animate-ultimate" if ultimate else 'skip watch and report "buff: no slot yet"' if kind == "buff"
                else "put keep's lines into the skin, then run wire again" if old_clips else "stop and report this line")
        out.append("STOP  NOT WRITTEN: %s Next: %s." % (refused, then))
        return (0 if dry or ultimate else 1), out
    out.append("%s: %s" % ("DRY RUN, would change" if dry else "CHANGED", ", ".join(written) or "nothing"))    # the files wire wrote
    if not dry:
        out.append("Put it back with: tools/anim/move.sh %s unwire %s" % (cid, form))
    return 0, out


def main(argv=None):
    p = argparse.ArgumentParser(prog="tools/anim/move.sh", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("id")
    p.add_argument("command", choices=("wire", "unwire"))
    p.add_argument("form", help="pipeline/<id>/forms/<Name>.form.md")
    p.add_argument("--dry-run", action="store_true")
    a = p.parse_args(argv)
    try:
        if not re.fullmatch(r"[a-z0-9_]+", a.id):
            raise Stop("id is lower case letters, numbers, _.")
        code, out = wire(a.id, a.form, a.dry_run, a.command == "unwire")
    except (Stop, OSError, KeyError, IndexError, ValueError) as e:
        print("STOP  %s: %s: %s%s" % (a.command, type(e).__name__, e, "" if "Fix:" in str(e) else " Next: stop and report this line."))
        return 2
    print("\n".join(out))
    return code


if __name__ == "__main__":
    sys.exit(main())

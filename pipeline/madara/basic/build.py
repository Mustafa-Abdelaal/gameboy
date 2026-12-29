"""Writes the look of Madara's basic from ONE list of moments: timeline, three camera moves, effects, and how he holds the war fan.
Frames count from the start of the move, 30 a second. Two clocks: the BODY's (path, steer, his clip) stops in the freeze, the FILM's
(camera, faces, hide, show) runs on, so those stand FREEZE frames later after the hit. `at` of a ready-made effect counts 60 a second.
  python3 pipeline/madara/basic/build.py     the body itself: pipeline/madara/make_basic.gd (its frame 0 = CONTACT here, 60 a second)
Shot table: shot-table.md beside this file. Animation and look, not gameplay."""
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
SHOW = ROOT / "content/presentation"
FPS = 30
MOVE, EACH, LAST, FIRST = 0, 1, 2, 3
HE = 1
TARGET_BODY = 0
LINEAR, OUT, IN_OUT = 0, 2, 5
ACTOR, TARGET = 0, 1

CONTACT, FREEZE = 46, 7
GONE, THERE = 17, 19      # he is not on the stage between these two
CLOSE = 63                # the cut to his face
HOME, BACK = 78, 80       # the same for the way home (film)
END = 86

# How he holds the fan: place of the fist from between his shoulders (x to his right, y up, z to the enemy), then where its broad face
# looks (yaw 0 = the enemy, 90 = his right, -90 = his left), tilt, and roll 90 = the fan's body level, 0 = hanging down.
# The face always leads: it turns with the swing from his right over the front to his left, so the camera never sees a thin edge for long.
HOLDS = {
    "sweep_low": ((0.42, -0.5, -0.05), 70, 0, 42),
    "sweep_back": ((0.42, -0.36, -0.3), 88, 4, 78),
    "sweep_far": ((0.36, -0.26, -0.44), 104, 6, 94),
    "sweep_side": ((0.6, -0.22, 0.2), 20, 0, 92),
    "sweep_hit": ((0.2, -0.2, 0.5), -68, 0, 90),
    "sweep_press": ((0.12, -0.2, 0.52), -80, 0, 90),
    "sweep_through": ((-0.14, -0.3, 0.4), -132, 0, 78),
}
STEER = (GONE, ["1 sweep_low cut", "15 sweep_back flow", "26 sweep_far flow", "28 sweep_side in", "29 sweep_hit linear", "31 sweep_press out", "37 sweep_through in_out",
                "53 sweep_through linear", "55 free cut"])
PATH = (GONE, ["for 11.5", "1 toward 9.3 cut", "54 toward 9.3", "55 home cut"])

# frame, back, side, height, look_height, look_ahead, fov, ease, roll in degrees
FACE_CAM = [(0, -1.5, -0.12, 1.47, 1.45, 0.0, 24, LINEAR), (17, -1.3, -0.16, 1.47, 1.46, 0.0, 23, IN_OUT)]
SIDE_CAM = [
    (0, -1.1, 3.75, 1.25, 1.0, 1.0, 42, LINEAR), (23, -1.5, 3.35, 1.12, 1.0, 0.8, 42, IN_OUT), (27, -1.65, 3.3, 1.08, 1.0, 1.2, 42, LINEAR),
    (28, -1.7, 2.95, 1.0, 1.16, 1.3, 41, LINEAR, 3.5), (30, -1.7, 3.2, 1.06, 0.92, 1.3, 42, LINEAR, -1.8), (33, -1.7, 3.12, 1.08, 1.02, 1.3, 42, OUT, 0.4),
    (35, -1.72, 3.1, 1.1, 1.0, 1.3, 42, LINEAR), (CLOSE - THERE, -1.95, 3.45, 1.15, 1.0, 1.95, 44, IN_OUT)]
# the cut to his face is its own move: a move that fits tall enemies would step back from his face too
# Counted from his head, on his left: the side of his face the fringe leaves free. One slow push, nothing else moves.
SMIRK_CAM = [(0, -1.18, -0.2, 0.06, 0.02, 0.0, 15.5, LINEAR), (HOME - CLOSE, -1.15, -0.2, 0.06, 0.018, 0.0, 13.5, OUT)]
SMIRK_PLACE = (0.2, 0.0)  # where the look point (his head bone) stands on the screen: his face is left of it

CUES = [
    (0, "face", MOVE, {"name": "cold", "cut": True, "look": "down"}),
    (4, "face", MOVE, {"name": "cold", "look": "target"}),
    (GONE, "hide", MOVE, {"who": HE}), (THERE, "show", MOVE, {"who": HE}),
    (THERE, "face", MOVE, {"name": "cold", "cut": True, "look": "target"}),
    (2, "sfx", MOVE, {"name": "madara_vo_basic"}),
    (THERE + 4, "look", MOVE, {"name": "", "frames": 9}),
    (-11, "react", FIRST, {"name": "brace"}),
    (CONTACT - 3, "sfx", MOVE, {"name": "swing_heavy"}),
    (0, "number", EACH, {}), (0, "sfx", EACH, {}), (0, "sfx", FIRST, {"name": "madara_heavy_punch"}), (0, "flash", EACH, {"amount": 0.35}),
    (0, "react", FIRST, {"name": "heavy"}), (1, "hitstop", FIRST, {"tier": "heavy", "frames": FREEZE}), (0, "shake", FIRST, {"tier": "heavy", "amount": 1.4}),
    (0, "path", FIRST, {"path": ["1 away 0.15 spin 0.055", "5 away 0.36 spin 0.08 out", "11 away 0.6 spin 0.04 out", "16 away 0.6 spin 0 in_out", "24 away 0.6 spin 0 linear", "25 home cut"]}),
    (0, "gust", FIRST, {"name": "toward", "amount": 0.6, "who": HE, "frames": 10}),
    (CLOSE - CONTACT, "camera_move", FIRST, {"name": "madara_basic_smirk", "path": ["there 0"]}),
    (CLOSE - CONTACT, "face", FIRST, {"name": "cold", "cut": True, "look": "target"}),
    (CLOSE + 2 - CONTACT, "face", FIRST, {"name": "half_smile", "look": "camera"}),
    (CLOSE, "hide", FIRST, {"who": TARGET_BODY}), (HOME, "show", FIRST, {"who": TARGET_BODY}),  # a boss is so big that the close-up would look through him
    (HOME, "hide", LAST, {"who": HE}), (HOME, "camera_shot", FIRST, {"name": "idle"}), (HOME - CONTACT, "face", FIRST, {"name": "neutral", "cut": True}), (BACK, "show", LAST, {"who": HE}),
]
FX = [
    {"preset": "dust_puff", "size": "S", "at": "contact%+d" % ((GONE - CONTACT) * 2), "on": "hero"},
    {"preset": "dust_puff", "size": "S", "at": "contact%+d" % ((THERE - CONTACT) * 2 + 1), "on": "hero"},
    {"scene": "gunbai_ring", "start": CONTACT, "frames": 9, "attach": TARGET, "offset": (0, 1.05, 0), "scale": 0.72},
    {"preset": "hit_blunt", "palette": "light", "size": "S", "at": "contact"},
    {"preset": "dust_puff", "size": "M", "at": "contact+14"},
]
BEATS = [("look", 0, GONE), ("vanish", GONE, THERE), ("wind_up", THERE, 42), ("strike", 42, CONTACT + 1), ("hold", CONTACT + 1, 54), ("follow", 54, CLOSE), ("smirk", CLOSE, HOME), ("home", HOME, END)]


def value(v):
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, str):
        return '&"%s"' % v
    if isinstance(v, list):
        return "PackedStringArray(%s)" % ", ".join('"%s"' % s for s in v)
    return str(v)


def write(path, text):
    path.write_text(text)
    print("wrote", path.relative_to(ROOT))


def timeline():
    out = ['[gd_resource type="Resource" script_class="MoveTimeline" format=3]\n', '[ext_resource type="Script" path="res://game/content_types/move_timeline.gd" id="1"]',
           '[ext_resource type="Script" path="res://game/content_types/timeline_beat.gd" id="2"]', '[ext_resource type="Script" path="res://game/content_types/timeline_cue.gd" id="3"]\n']
    for i, (name, a, b) in enumerate(BEATS):
        out.append('[sub_resource type="Resource" id="beat_%d"]\nscript = ExtResource("2")\nname = &"%s"\nstart_frame = %d\nend_frame = %d\ncolor = Color(%.2f, 0.4, 0.45, 1)\n' % (i, name, a, b, 0.25 + 0.08 * i))
    cues = [(0, "fx_schedule", MOVE, {"name": "madara_basic"}), (0, "camera_move", MOVE, {"name": "madara_basic_face", "path": ["there 0"]}),
            (THERE, "camera_move", MOVE, {"name": "madara_basic_walk", "path": ["there 0"]}),
            (STEER[0], "steer", MOVE, {"who": HE, "path": STEER[1]}), (PATH[0], "path", MOVE, {"who": HE, "path": PATH[1]})] + CUES
    for i, (frame, kind, scope, more) in enumerate(cues):
        from_hit = scope == MOVE or kind in ("hide", "show", "camera_shot")
        lines = "".join("%s = %s\n" % (k, value(v)) for k, v in more.items())
        out.append('[sub_resource type="Resource" id="cue_%d"]\nscript = ExtResource("3")\nframe = %d\nkind = &"%s"\nscope = %d\n%s' % (i, frame - CONTACT if from_hit else frame, kind, scope, lines))
    subs = lambda word, n: ", ".join('SubResource("%s_%d")' % (word, i) for i in range(n))
    out.append('[resource]\nscript = ExtResource("1")\nid = &"madara_basic"\nfps = %d\ncontact_frame = %d\nfallback_hit_gap_frames = 9\none_clip = true\nbeats = Array[ExtResource("2")]([%s])\ncues = Array[ExtResource("3")]([%s])\n'
               % (FPS, CONTACT, subs("beat", len(BEATS)), subs("cue", len(cues))))
    write(SHOW / "timelines/madara_basic.tres", "\n".join(out))


def camera(name, rows, more, head=False):
    out = ['[gd_resource type="Resource" script_class="CameraMove" format=3]\n', '[ext_resource type="Script" path="res://game/content_types/camera_move.gd" id="1"]',
           '[ext_resource type="Script" path="res://game/content_types/camera_key.gd" id="2"]\n']
    for i, (frame, back, side, height, look_height, ahead, fov, ease, *roll) in enumerate(rows):
        out.append('[sub_resource type="Resource" id="key_%d"]\nscript = ExtResource("2")\nframe = %d\nanchor = 0\nlook_at = %d\nback = %s\nside = %s\nheight = %s\nlook_height = %s\nlook_share = 0.0\nroll_degrees = %s\nfov = %s\npath = %d\nease = %d\neven_turn = true\nlook_ahead = %s\nsize_from = 1\n%s'
                   % (i, frame, 0 if head or name == "madara_basic_face" else 1, back, side, height, look_height, roll[0] if roll else 0.0, float(fov), 1 if i == 0 else 0, ease, ahead, "from_head = true\nscreen_place = Vector2(%s, %s)\n" % SMIRK_PLACE if head else 'follow = &"body"\n'))
    keys = ", ".join('SubResource("key_%d")' % i for i in range(len(rows)))
    out.append('[resource]\nscript = ExtResource("1")\nid = &"%s"\nfps = %d\n%skeys = Array[ExtResource("2")]([%s])\nreturn_shot = &""\nheroes_only = true\nhides_tags = %s\n'
               % (name, FPS, "fits_tall_targets = true\n" if more else "", keys, value(not more)))
    write(SHOW / "camera/moves" / (name + ".tres"), "\n".join(out))


def effects():
    scenes = sorted({e["scene"] for e in FX if "scene" in e})
    out = ['[gd_resource type="Resource" script_class="FxSchedule" format=3]\n', '[ext_resource type="Script" path="res://game/content_types/fx_schedule.gd" id="schedule"]',
           '[ext_resource type="Script" path="res://game/content_types/fx_schedule_entry.gd" id="entry"]']
    out += ['[ext_resource type="PackedScene" path="res://assets/effects/madara/%s.tscn" id="%s"]' % (s, s) for s in scenes] + [""]
    for i, e in enumerate(FX):
        lines = ['[sub_resource type="Resource" id="e%d"]' % i, 'script = ExtResource("entry")']
        if "scene" in e:
            lines += ['scene = ExtResource("%s")' % e["scene"], "start = %.4f" % (e["start"] / FPS), "seconds = %.4f" % (e["frames"] / FPS), "attach = %d" % e["attach"],
                      "offset = Vector3(%s, %s, %s)" % e["offset"], "scale = %s" % e["scale"]]
        else:
            lines += ['preset = &"%s"' % e["preset"], 'palette = &"%s"' % e.get("palette", "light"), 'size = &"%s"' % e["size"], 'direction = &"auto"', 'at = "%s"' % e["at"], 'weight = &"light"']
            lines += ['on = &"%s"' % e["on"]] if "on" in e else []
            lines += ["most_frames = %d" % e["most_frames"]] if "most_frames" in e else []
        out.append("\n".join(lines) + "\n")
    out.append('[resource]\nscript = ExtResource("schedule")\nentries = Array[ExtResource("entry")]([%s])\n' % ", ".join('SubResource("e%d")' % i for i in range(len(FX))))
    write(SHOW / "fx_schedules/madara_basic.tres", "\n".join(out))


def holds():
    """Adds or replaces only the holds above; the others of the file stay as they are."""
    path = SHOW / "weapon_holds/madara.tres"
    text = path.read_text()
    for name, (place, yaw, tilt, roll) in HOLDS.items():
        block = '[sub_resource type="Resource" id="%s"]\nscript = ExtResource("hold")\nplace = Vector3(%s, %s, %s)\nyaw = %s\ntilt = %s\nroll = %s\n\n' % (name, *place, float(yaw), float(tilt), float(roll))
        old = re.compile(r'\[sub_resource type="Resource" id="%s"\]\n.*?\n\n' % name, re.S)
        if old.search(text):
            text = old.sub(lambda _: block, text)
        else:
            text = text.replace("[resource]\n", block + "[resource]\n", 1)
            text = re.sub(r'(: SubResource\("\w+"\))\n\}\)', lambda f: '%s,\n&"%s": SubResource("%s")\n})' % (f.group(1), name, name), text, count=1)
    write(path, text)


timeline()
camera("madara_basic_face", FACE_CAM, False)
camera("madara_basic_walk", SIDE_CAM, True)
camera("madara_basic_smirk", SMIRK_CAM, False, head=True)
effects()
holds()

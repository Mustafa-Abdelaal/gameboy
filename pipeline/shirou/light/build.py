"""Writes the data of Shirou's light from ONE list of moments: timeline, camera, effects and their looks, traced look, style.
Frames are 30 a second. Two clocks: the BODY's (clip, path) stops in a freeze; the FILM's (camera, effects, cues) runs on, so after the hits
the film is 3, 6 and then 13 frames further than the body. `at` of a ready-made effect counts 60 a second from the first hit.
  python3 -I pipeline/shirou/light/build.py
  then two_blades.gd (it makes the clip and reads the path below) and an import
Shot table: shot-table.md beside this file. Animation and look, not gameplay."""
import random
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
SHOW = ROOT / "content/presentation"
ART = ROOT / "assets/effects/shirou"
FPS = 30
MOVE, EACH, LAST, FIRST = 0, 1, 2, 3
HE = 1
LINEAR, IN_OUT, OUT = 0, 5, 2
NAME, CLIP = "shirou_light", "Shirou_Light_KanshouBakuya"
CONTACT, GAP = 46, 14
LAST_HIT = CONTACT + 2 * GAP
BODY_END = 86
END = BODY_END + 13

BEATS = [("ready", 0, 6), ("cast", 6, 19), ("gather", 19, 23), ("pounce", 23, 40), ("gather", 40, 44), ("strike", 44, 47), ("gather", 47, 55), ("strike", 55, 58),
         ("gather", 58, 66), ("strike", 66, 69), ("hold", 69, 77), ("vanish", 77, 78), ("ready", 78, BODY_END)]

# where he is, metres to the enemy, on the body's clock; up = the one long low leap
PUSH, LAND, UP = 24, 40, 0.26
WAY = [(23, 0.05), (24, 0.35), (26, 1.55), (28, 3.05), (30, 4.55), (32, 6.0), (34, 7.35), (36, 8.5), (38, 9.4), (40, 10.0), (42, 10.28), (44, 10.4), (46, 10.52), (48, 10.58), (54, 10.6), (57, 10.68), (62, 10.72), (66, 10.82), (68, 10.96), (70, 11.02), (76, 11.04)]
HOME = 77


def path():
    start = 22
    rows = ["for 11.5"]
    for frame, metres in WAY:
        share = (frame - PUSH) / (LAND - PUSH)
        up = UP * 4 * share * (1 - share) if 0 < share < 1 else 0
        rows.append("%d toward %s%s" % (frame - start, metres, " up %.3f" % up if up else ""))
    return start, rows + ["%d home cut" % (HOME - start)]


# frame, back, side, height, look_height, look_ahead, fov, ease, roll in degrees (all from his body, wherever it is; back below 0 = ahead of him)
CAMERA = [
    (4, -2.3, 1.75, 0.95, 1.06, 0.2, 40, OUT), (19, -1.8, 1.3, 0.78, 1.1, 0.15, 39, IN_OUT), (22, -1.85, 1.4, 0.76, 1.0, 0.2, 40, LINEAR), (27, -1.7, 3.1, 0.95, 0.85, 0.7, 44, IN_OUT),
    # past his side during the leap: at the cuts it stands a little behind him, so a big enemy's own weapon hangs beyond him and not before him
    (38, -0.3, 3.6, 0.95, 0.98, 1.0, 44, LINEAR), (45, 0.45, 3.3, 0.86, 1.2, 1.05, 45, OUT), (47, 0.45, 2.75, 0.8, 1.36, 1.1, 45, LINEAR, 3.5), (49, 0.47, 3.0, 0.84, 1.1, 1.05, 45, LINEAR, -1.5), (52, 0.5, 2.95, 0.84, 1.2, 1.05, 45, OUT),
    (59, 0.62, 2.95, 0.84, 1.18, 1.05, 45, IN_OUT), (61, 0.62, 2.5, 0.78, 1.4, 1.1, 45, LINEAR, -3.5), (63, 0.64, 2.8, 0.84, 1.14, 1.05, 45, LINEAR, 1.5), (66, 0.68, 2.75, 0.84, 1.2, 1.05, 45, OUT),
    (70, 0.8, 2.6, 0.82, 1.3, 1.0, 44, IN_OUT), (73, 0.82, 2.5, 0.8, 1.28, 1.0, 44, LINEAR), (75, 0.8, 1.95, 0.72, 1.45, 1.1, 44, LINEAR, 5.0), (78, 0.85, 2.65, 0.8, 1.05, 1.05, 45, LINEAR, -2.8),
    (81, 0.85, 2.7, 0.82, 1.22, 1.05, 45, OUT, 0.6), (89, 0.95, 3.2, 0.9, 1.15, 1.1, 46, OUT)]

CUES = [
    (0, "face", MOVE, {"name": "focused", "look": "target"}),
    (3, "circuits", MOVE, {"amount": 0.8, "who": HE, "frames": 40}),
    (6, "blade", MOVE, {"name": "trace_right", "who": HE, "frames": 13}), (8, "blade", MOVE, {"name": "trace_left", "who": HE, "frames": 12}),
    (6, "sfx", MOVE, {"name": "shirou_trace_chime"}), (9, "sfx", MOVE, {"name": "shirou_trace_chime_low"}),
    (23, "sfx", MOVE, {"name": "shirou_push"}), (25, "sfx", MOVE, {"name": "shirou_leap_air"}),
    (24, "gust", MOVE, {"name": "away", "amount": 0.45, "who": HE, "frames": 14}),
    (40, "sfx", MOVE, {"name": "shirou_land"}),
    (43, "sfx", MOVE, {"name": "swing"}), (56, "sfx", MOVE, {"name": "swing"}), (71, "sfx", MOVE, {"name": "swing_heavy"}), (71, "sfx", MOVE, {"name": "shirou_effort"}),
    (0, "number", EACH, {}), (0, "flash", EACH, {"amount": 0.3}),
    (0, "sfx", FIRST, {"name": "shirou_blade_hit"}), (GAP, "sfx", FIRST, {"name": "shirou_blade_hit"}), (0, "sfx", LAST, {}),
    (0, "react", FIRST, {"name": "light"}), (1, "hitstop", FIRST, {"tier": "light", "frames": 3}), (0, "shake", FIRST, {"tier": "light", "amount": 1.1}),
    (GAP, "react", FIRST, {"name": "light"}), (GAP + 1, "hitstop", FIRST, {"tier": "light", "frames": 3}), (GAP, "shake", FIRST, {"tier": "light", "amount": 1.2}),
    (62, "circuits", MOVE, {"amount": 1.0, "who": HE, "frames": 24}),
    (0, "react", LAST, {"name": "heavy"}), (1, "hitstop", LAST, {"tier": "heavy", "frames": 7}), (0, "shake", LAST, {"tier": "heavy", "amount": 2.0}),
    (0, "jolt", LAST, {"amount": 0.6, "frames": 9}),
    (0, "gust", LAST, {"name": "toward", "amount": 0.5, "who": HE, "frames": 9}),
    # the enemy on its body clock from the first hit: gives to one side, tips the other way, is thrown back
    (0, "path", FIRST, {"path": ["1 away 0.2 left 0.1 spin 0.045", "4 away 0.6 left 0.2 spin 0.085 out", "10 away 0.2 left 0.06 spin 0.015", "12 away 0.36 up 0.14 right 0.12 spin 0.07",
                                 "15 away 0.7 up 0.3 right 0.16 spin 0.085 out", "21 away 0.3 right 0.06 spin 0.02", "23 away 0.85 up 0.12 spin 0.09", "26 away 2.1 up 0.3 spin 0.13 out", "31 away 2.6 spin 0.04 out",
                                 "34 away 2.6 spin 0", "42 home in_out"]}),
    (LAST_HIT + 9, "blade", LAST, {"name": "shatter", "who": HE, "frames": 20}), (LAST_HIT + 9, "sfx", LAST, {"name": "shirou_blade_break"}),
    (HOME + 13, "camera_shot", LAST, {"name": "idle"}), (HOME + 14, "face", LAST, {"name": "neutral", "look": "target"}),
]
LATE = ("blade", "camera_shot", "face")  # written as frames of the move, counted from their own hit

FX = [
    {"scene": "trace_arcs", "start": 5, "frames": 16, "attach": 4, "bone": "RightHand", "upright": True, "offset": (0, 0.05, 0), "scale": 1.0},
    {"scene": "trace_arcs", "start": 7, "frames": 16, "attach": 4, "bone": "LeftHand", "upright": True, "offset": (0, 0.05, 0), "scale": 1.0},
    {"scene": "trace_flash", "start": 16, "frames": 8, "attach": 4, "bone": "RightHand", "upright": True, "offset": (0, 0.05, 0), "scale": 0.8},
    {"scene": "trace_flash", "start": 18, "frames": 8, "attach": 4, "bone": "LeftHand", "upright": True, "offset": (0, 0.05, 0), "scale": 0.8},
    {"preset": "dust_puff", "palette": "light", "size": "M", "at": "contact-46", "on": "hero"},
    {"preset": "dust_puff", "palette": "light", "size": "S", "at": "contact-12", "on": "hero"},
    {"preset": "blade_trail", "palette": "steel", "size": "M", "at": "contact-5", "bone": "RightHand", "most_frames": 14},
    {"preset": "blade_trail", "palette": "teal", "size": "M", "at": "contact+23", "bone": "LeftHand", "most_frames": 14},
    {"preset": "blade_trail", "palette": "steel", "size": "M", "at": "contact+51", "bone": "RightHand", "most_frames": 22},
    {"preset": "blade_trail", "palette": "teal", "size": "M", "at": "contact+51", "bone": "LeftHand", "most_frames": 22},
    # sparks at the height of the blade, not at the chest: a big enemy's chest is far above the picture
    {"scene": "cut_spark", "start": CONTACT, "frames": 16, "attach": 1, "offset": (0, 1.3, 0), "scale": 1.0},
    {"scene": "cut_spark", "start": CONTACT + GAP, "frames": 16, "attach": 1, "offset": (0, 1.45, 0), "scale": 1.0},
    {"scene": "cross_cut", "start": LAST_HIT, "frames": 20, "attach": 1, "offset": (0, 1.45, 0), "scale": 1.1},
    {"preset": "dust_puff", "palette": "light", "size": "M", "at": "contact+72"},
]


def value(v):
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, str):
        return '&"%s"' % v
    if isinstance(v, list):
        return "PackedStringArray(%s)" % ", ".join('"%s"' % s for s in v)
    return str(v)


def write(path, text):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text)
    print("wrote", path.relative_to(ROOT))


def timeline():
    out = ['[gd_resource type="Resource" script_class="MoveTimeline" format=3]\n', '[ext_resource type="Script" path="res://game/content_types/move_timeline.gd" id="1"]',
           '[ext_resource type="Script" path="res://game/content_types/timeline_beat.gd" id="2"]', '[ext_resource type="Script" path="res://game/content_types/timeline_cue.gd" id="3"]\n']
    colours = ["0.35, 0.5, 0.9", "0.2, 0.75, 0.85", "1, 0.95, 0.5", "0.95, 0.6, 0.2", "0.85, 0.3, 0.3", "0.35, 0.75, 0.4"]
    for i, (name, a, b) in enumerate(BEATS):
        out.append('[sub_resource type="Resource" id="beat_%d"]\nscript = ExtResource("2")\nname = &"%s"\nstart_frame = %d\nend_frame = %d\ncolor = Color(%s, 1)\n' % (i, name, a, b, colours[i % len(colours)]))
    start, rows = path()
    cues = [(0, "fx_schedule", MOVE, {"name": NAME}), (0, "camera_move", MOVE, {"name": NAME}), (start, "path", MOVE, {"who": HE, "path": rows})] + CUES
    for i, (frame, kind, scope, more) in enumerate(cues):
        counted = frame - CONTACT if scope == MOVE else frame - LAST_HIT if scope == LAST and frame > LAST_HIT else frame
        lines = "".join("%s = %s\n" % (k, value(v)) for k, v in more.items())
        out.append('[sub_resource type="Resource" id="cue_%d"]\nscript = ExtResource("3")\nframe = %d\nkind = &"%s"\nscope = %d\n%s' % (i, counted, kind, scope, lines))
    subs = lambda word, n: ", ".join('SubResource("%s_%d")' % (word, i) for i in range(n))
    out.append('[resource]\nscript = ExtResource("1")\nid = &"%s"\nfps = %d\ncontact_frame = %d\nfallback_hit_gap_frames = %d\none_clip = true\nno_impact_drawing = true\nbeats = Array[ExtResource("2")]([%s])\ncues = Array[ExtResource("3")]([%s])\n'
               % (NAME, FPS, CONTACT, GAP, subs("beat", len(BEATS)), subs("cue", len(cues))))
    write(SHOW / "timelines" / (NAME + ".tres"), "\n".join(out))


def camera():
    out = ['[gd_resource type="Resource" script_class="CameraMove" format=3]\n', '[ext_resource type="Script" path="res://game/content_types/camera_move.gd" id="1"]',
           '[ext_resource type="Script" path="res://game/content_types/camera_key.gd" id="2"]\n']
    for i, (frame, back, side, height, look_height, ahead, fov, ease, *roll) in enumerate(CAMERA):
        out.append('[sub_resource type="Resource" id="key_%d"]\nscript = ExtResource("2")\nframe = %d\nanchor = 0\nlook_at = 1\nback = %s\nside = %s\nheight = %s\nlook_height = %s\nlook_share = 0.0\nroll_degrees = %s\nfov = %s\npath = %d\nease = %d\neven_turn = true\nlook_ahead = %s\nsize_from = 1\nfollow = &"body"\n'
                   % (i, frame, back, side, height, look_height, roll[0] if roll else 0.0, float(fov), 1 if i == 0 else 0, ease, ahead))
    keys = ", ".join('SubResource("key_%d")' % i for i in range(len(CAMERA)))
    out.append('[resource]\nscript = ExtResource("1")\nid = &"%s"\nfps = %d\nfits_tall_targets = true\nkeys = Array[ExtResource("2")]([%s])\nreturn_shot = &""\nheroes_only = true\n' % (NAME, FPS, keys))
    write(SHOW / "camera/moves" / (NAME + ".tres"), "\n".join(out))


def effects():
    scenes = sorted({e["scene"] for e in FX if "scene" in e})
    out = ['[gd_resource type="Resource" script_class="FxSchedule" format=3]\n', '[ext_resource type="Script" path="res://game/content_types/fx_schedule.gd" id="schedule"]',
           '[ext_resource type="Script" path="res://game/content_types/fx_schedule_entry.gd" id="entry"]']
    out += ['[ext_resource type="PackedScene" path="res://content/presentation/shirou_light_fx/%s.tscn" id="%s"]' % (s, s) for s in scenes] + [""]
    for i, e in enumerate(FX):
        lines = ['[sub_resource type="Resource" id="e%d"]' % i, 'script = ExtResource("entry")']
        if "scene" in e:
            lines += ['scene = ExtResource("%s")' % e["scene"], "start = %.4f" % (e["start"] / FPS), "seconds = %.4f" % (e["frames"] / FPS), "attach = %d" % e["attach"],
                      "offset = Vector3(%s, %s, %s)" % e["offset"], "scale = %s" % e["scale"]]
            lines += ['bone = &"%s"' % e["bone"], "upright = true"] if "bone" in e else []
        else:
            lines += ['preset = &"%s"' % e["preset"], 'palette = &"%s"' % e["palette"], 'size = &"%s"' % e["size"], 'direction = &"auto"', 'at = "%s"' % e["at"], 'weight = &"light"']
            lines += ['%s = &"%s"' % (k, e[k]) for k in ("on", "bone") if k in e]
            lines += ["offset = Vector3(%s, %s, %s)" % e["move"]] if "move" in e else []
            lines += ["most_frames = %d" % e["most_frames"]] if "most_frames" in e else []
        out.append("\n".join(lines) + "\n")
    out.append('[resource]\nscript = ExtResource("schedule")\nentries = Array[ExtResource("entry")]([%s])\n' % ", ".join('SubResource("e%d")' % i for i in range(len(FX))))
    write(SHOW / "fx_schedules" / (NAME + ".tres"), "\n".join(out))


def scene(name):
    node = "".join(w.capitalize() for w in name.split("_"))
    write(SHOW / "shirou_light_fx" / (name + ".tscn"), '[gd_scene load_steps=3 format=3]\n\n[ext_resource type="Script" path="res://game/battle/scene_fx.gd" id="1"]\n'
          '[ext_resource type="Resource" path="res://content/presentation/shirou_light_fx/%s.tres" id="2"]\n\n[node name="Shirou%s" type="Node3D"]\nscript = ExtResource("1")\nlook = ExtResource("2")\n' % (name, node))


def arcs():
    """Teal lightning that crawls round a hand while the sword comes: the game's own bent bolts, two at a time, each a tenth of a second."""
    dice = random.Random(28)
    meshes = ["res://assets/effects/welt/meshes/Eff_Model_Lighting_03_0%d.obj" % i for i in (1, 2, 3, 4)]
    pictures = ["res://assets/effects/welt/textures/Eff_Lightning_0%d.png" % i for i in (5, 7, 3)]
    out = ['[gd_resource type="Resource" script_class="SceneFxLook" format=3]\n', '[ext_resource type="Script" path="res://game/content_types/scene_fx_look.gd" id="look"]',
           '[ext_resource type="Script" path="res://game/content_types/scene_fx_layer.gd" id="layer"]']
    out += ['[ext_resource type="ArrayMesh" path="%s" id="m%d"]' % (p, i) for i, p in enumerate(meshes)] + ['[ext_resource type="Texture2D" path="%s" id="t%d"]' % (p, i) for i, p in enumerate(pictures)] + [""]
    count = 12
    for i in range(count):
        bright = i % 2 == 0
        size = round(dice.uniform(0.28, 0.48), 3)
        out.append('[sub_resource type="Resource" id="l%d"]\nscript = ExtResource("layer")\nname = &"bolt_%d"\nmesh = ExtResource("m%d")\ntexture = ExtResource("t%d")\nshape = 2\ntexture_channel = 1\nbillboard = false\n'
                   'color = Color(%s, 1)\nbrightness = %s\nsize_start = %s\nsize_end = %s\ndelay = %.4f\nlife = %.4f\npeak = 0.2\nhold_until = 0.6\nrotation_degrees = Vector3(%.1f, %.1f, %.1f)\noffset = Vector3(%.3f, %.3f, %.3f)\n'
                   % (i, i, dice.randrange(4), 0 if bright else dice.randrange(3), "0.7, 1, 0.93" if bright else "0.12, 0.85, 0.68", 6.5 if bright else 6.0, size, size, i * 0.035, dice.uniform(0.07, 0.11),
                      dice.choice((0, 180)), dice.uniform(0, 360), dice.uniform(-50, 50), dice.uniform(-0.06, 0.06), dice.uniform(-0.05, 0.2), dice.uniform(-0.06, 0.06)))
    out.append('[resource]\nscript = ExtResource("look")\nid = &"shirou_trace_arcs"\nlayers = Array[ExtResource("layer")]([%s])\n' % ", ".join('SubResource("l%d")' % i for i in range(count)))
    write(SHOW / "shirou_light_fx/trace_arcs.tres", "\n".join(out))
    scene("trace_arcs")


def cross():
    """The X of the last cut: a blue ray and a teal one through the enemy, thin, with a short orange star in the middle."""
    head = '[gd_resource type="Resource" script_class="%s" format=3]\n\n'
    write(SHOW / "shirou_light_fx/palette.tres", head % "SceneFxPalette" + '[ext_resource type="Script" path="res://game/content_types/scene_fx_palette.gd" id="1"]\n\n[resource]\nscript = ExtResource("1")\nid = &"shirou_blades"\ncolors = {\n'
          '&"core": Color(4.4, 5.6, 6.0, 1),\n&"white_body": Color(0.18, 0.62, 1.5, 1),\n&"white_glow": Color(0.05, 0.3, 1.0, 1),\n&"black_body": Color(0.05, 1.0, 0.78, 1),\n&"black_glow": Color(0.0, 0.6, 0.45, 1),\n'
          '&"orange": Color(2.6, 0.95, 0.16, 1),\n&"orange_deep": Color(0.9, 0.2, 0.02, 1),\n&"orange_core": Color(5.5, 3.6, 1.7, 1)\n}\n')
    archer = (SHOW / "archer_basic_fx/cross.tres").read_text()
    curves = "".join(m + "\n" for m in re.findall(r'\[sub_resource type="Curve".*?\n\n', archer, re.S))
    out = [head % "SceneFxLook" + '[ext_resource type="Script" path="res://game/content_types/scene_fx_look.gd" id="look"]\n[ext_resource type="Script" path="res://game/content_types/scene_fx_layer.gd" id="layer"]\n'
           '[ext_resource type="Script" path="res://game/content_types/scene_fx_ramp_layer.gd" id="ramp"]\n[ext_resource type="Resource" path="res://content/presentation/shirou_light_fx/palette.tres" id="palette"]\n'
           '[ext_resource type="Texture2D" path="res://assets/effects/archer/textures/basic_needle.png" id="needle"]\n[ext_resource type="Texture2D" path="res://assets/effects/library/chunky_noise.png" id="noise"]\n'
           '[ext_resource type="Texture2D" path="res://assets/effects/library/impact_star.png" id="star"]\n[ext_resource type="Texture2D" path="res://assets/effects/library/streak.png" id="streak"]\n', curves]
    names = []
    #        ray       degrees delay  long  thick
    for ray, degrees, delay, length in (("white", -41, 0.0, 4.6), ("black", 38, 0.017, 4.3)):
        for part, tone, long, thick, life, order in (("glow", ray + "_glow", 1.0, 0.34, 0.42, 0), ("body", ray + "_body", 1.0, 0.13, 0.46, 1), ("core", "core", 0.62, 0.055, 0.3, 2)):
            names.append(ray + "_" + part)
            out.append('[sub_resource type="Resource" id="%s"]\nscript = ExtResource("ramp")\nname = &"%s"\nkind = 0\ntexture = ExtResource("needle")\nnoise = ExtResource("noise")\ndelay = %s\nlife = %s\nsize_start = 1\nsize_end = 0.12\n'
                       'tone_low = &"%s"\ntone_mid = &"%s"\ntone_high = &"%s"\nedge_soft = 0.5\nerode_rim = 0\ndraw_order = %d\npull = 0.6\nadditive = %s\nstretch = Vector2(%s, %s)\nwidth_curve = SubResource("long")\nstrength_curve = SubResource("bloom")\n'
                       'turn_degrees = Vector3(0, 0, %s)\nmove_share = 0.01\n%s' % (names[-1], names[-1], delay, life, tone, tone, tone, order, "true" if part == "glow" else "false", round(length * long, 3), thick, degrees, "opacity = 0.6\n" if part == "glow" else ""))
    names += ["star", "dashes", "embers"]
    out.append('[sub_resource type="Resource" id="star"]\nscript = ExtResource("ramp")\nname = &"star"\nkind = 0\ntexture = ExtResource("star")\nnoise = ExtResource("noise")\nlife = 0.2\nsize_start = 0.75\nsize_end = 1.15\nerode_curve = SubResource("rise")\n'
               'tone_low = &"orange_deep"\ntone_mid = &"orange"\ntone_high = &"orange_core"\ndraw_order = 2\npull = 0.62\nadditive = false\n')
    out.append('[sub_resource type="Resource" id="dashes"]\nscript = ExtResource("ramp")\nname = &"dashes"\nkind = 3\ntexture = ExtResource("streak")\ndelay = 0.034\nlife = 0.5\nspark_count = 16\nspark_size = 0.026\nbit_size_min = 0.4\nbit_stretch = 11\nspark_speed = 5.5\n'
               'spark_speed_min_share = 0.3\nspark_spread_degrees = 180\nspark_gravity = 0.6\nspark_damping_min_share = 1.2\nspark_damping_max_share = 2.2\nspark_emit_radius = 0.25\nbit_life_spread = 0.5\nsize_curve = SubResource("fade")\ntone_low = &"black_body"\ntone_mid = &"white_body"\n'
               'tone_high = &"core"\ndraw_order = 2\npull = 0.6\nadditive = false\n')
    embers = out[-1].replace('id="dashes"', 'id="embers"').replace('&"dashes"', '&"embers"').replace("spark_count = 16", "spark_count = 22").replace("delay = 0.034", "delay = 0")
    for tone, new in (("black_body", "orange_deep"), ("white_body", "orange"), ('core"\ndraw', 'orange_core"\ndraw')):
        embers = embers.replace('&"' + tone, '&"' + new)
    out.append(embers)
    out.insert(2, '[sub_resource type="Curve" id="rise"]\n_data = [Vector2(0, 0), 0.0, 0.0, 1, 1, Vector2(0.45, 0.05), 0.2, 0.2, 1, 1, Vector2(1, 1), 2.5, 0.0, 1, 1]\npoint_count = 3\n')
    out.append('[resource]\nscript = ExtResource("look")\nid = &"shirou_light_cross"\npalette = ExtResource("palette")\nlayers = Array[ExtResource("layer")]([%s])\n' % ", ".join('SubResource("%s")' % n for n in names))
    write(SHOW / "shirou_light_fx/cross_cut.tres", "\n".join(out))
    scene("cross_cut")
    small = "\n".join(out[:-1]) + "\n" + '[resource]\nscript = ExtResource("look")\nid = &"shirou_light_spark"\npalette = ExtResource("palette")\nlayers = Array[ExtResource("layer")]([SubResource("star"), SubResource("embers")])\n'
    small = re.sub(r'(?s)\[sub_resource type="Resource" id="(?!star|embers).*?\n\n?(?=\[)', "", small)
    write(SHOW / "shirou_light_fx/cut_spark.tres", small)
    scene("cut_spark")
    # the swords are whole: one teal star in each hand. No lamp in it: a coloured lamp this near paints his whole suit green
    flash = small.replace("shirou_light_spark", "shirou_trace_flash").replace(', SubResource("embers")', "")
    flash = re.sub(r'(?s)\[sub_resource type="Resource" id="embers".*?(?=\[resource\])', "", flash)
    for tone, new in (("orange_deep", "black_glow"), ("orange_core", "core"), ("orange", "black_body")):
        flash = flash.replace('&"%s"' % tone, '&"%s"' % new)
    write(SHOW / "shirou_light_fx/trace_flash.tres", flash)
    scene("trace_flash")


def small_files():
    """His own colour for the making and breaking of the swords (Archer's stays blue), and his own hit colour."""
    look = (SHOW / "traced/trace_on.tres").read_text()
    for key, new in (("line_color", "Color(0.12, 0.95, 0.76, 1)"), ("edge_color", "Color(0.6, 1, 0.9, 1)"), ("line_energy", "3.2"), ("line_width", "0.0045"), ("shard_speed", "3.2")):
        look = re.sub(r"(?m)^%s = .*$" % key, "%s = %s" % (key, new), look)
    look = look.rstrip() + "\nshade_color = Color(0.93, 0.95, 1, 1)\n"  # Bakuya is white, also on the side away from the sun
    write(SHOW / "traced/shirou_trace_blades.tres", look)
    pair = SHOW / "traced/shirou_twin_blades.tres"
    write(pair, pair.read_text().replace("traced/trace_on.tres", "traced/shirou_trace_blades.tres"))
    write(SHOW / "styles/shirou_light.tres", (SHOW / "styles/shirou_reinforced_basic.tres").read_text().replace("shirou_reinforced_basic", "shirou_light"))


timeline()
camera()
arcs()
cross()
effects()
small_files()

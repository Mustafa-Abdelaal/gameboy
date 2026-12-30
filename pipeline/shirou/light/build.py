"""Writes the data of Shirou's light from ONE list of moments: join file, timeline, camera, effects and their looks, traced look, style.
Frames are 30 a second. Two clocks: the BODY's (clip, path) stops in a freeze; the FILM's (camera, effects, cues) runs on, so after the hits
the film is 3, 6 and then 13 frames further than the body. `at` of a ready-made effect counts 60 a second from the first hit.
  python3 -I pipeline/shirou/light/build.py
  then tools/anim/move.sh shirou try Shirou_Light_KanshouBakuya --moment light, and keep; then two_blades.gd with `fresh` (it reads the path below)
Shot table: shot-table.md beside this file. Animation and look, not gameplay."""
import json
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
WAY = [(23, 0.05), (24, 0.35), (26, 1.5), (28, 2.95), (30, 4.4), (32, 5.8), (34, 7.1), (36, 8.2), (38, 9.05), (40, 9.6), (42, 9.88), (44, 10.0), (46, 10.12),
       (48, 10.18), (54, 10.2), (57, 10.28), (62, 10.32), (66, 10.42), (68, 10.56), (70, 10.62), (76, 10.64)]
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
    (8, -2.7, 2.1, 1.12, 1.02, 0.3, 40, OUT), (20, -2.55, 1.9, 1.02, 0.95, 0.35, 37, LINEAR), (27, -1.5, 3.4, 0.95, 0.85, 0.75, 44, IN_OUT),
    (38, -1.45, 3.9, 0.95, 0.92, 0.95, 44, LINEAR), (46, -1.75, 3.35, 1.1, 1.0, 0.95, 41, OUT), (47, -1.73, 3.15, 1.08, 1.08, 0.97, 41, LINEAR, 2.2), (49, -1.75, 3.3, 1.1, 0.96, 0.95, 41, LINEAR, -0.8),
    (59, -1.85, 3.2, 1.12, 1.02, 0.95, 40, IN_OUT), (61, -1.83, 3.0, 1.12, 1.1, 0.97, 40, LINEAR, -2.2), (63, -1.85, 3.15, 1.12, 0.98, 0.95, 40, LINEAR, 0.8),
    (69, -1.95, 2.85, 1.05, 1.08, 0.9, 39, IN_OUT), (74, -2.0, 2.8, 1.03, 1.02, 0.9, 39, LINEAR), (75, -1.95, 2.5, 0.95, 1.22, 0.95, 38, LINEAR, 4.0), (77, -1.98, 2.95, 1.02, 0.86, 0.95, 39, LINEAR, -2.2),
    (80, -1.98, 2.95, 1.04, 1.02, 0.95, 39, OUT, 0.5), (89, -2.05, 3.35, 1.12, 0.98, 1.0, 41, OUT)]

CUES = [
    (0, "face", MOVE, {"name": "focused", "look": "target"}),
    (3, "circuits", MOVE, {"amount": 0.8, "who": HE, "frames": 40}),
    (6, "blade", MOVE, {"name": "trace_right", "who": HE, "frames": 13}), (8, "blade", MOVE, {"name": "trace_left", "who": HE, "frames": 12}),
    (6, "sfx", MOVE, {"name": "shirou_trace_chime"}), (9, "sfx", MOVE, {"name": "shirou_trace_chime_low"}),
    (23, "sfx", MOVE, {"name": "shirou_push"}), (25, "sfx", MOVE, {"name": "shirou_leap_air"}),
    (24, "gust", MOVE, {"name": "away", "amount": 0.45, "who": HE, "frames": 14}),
    (32, "react", MOVE, {"name": "brace"}),
    (40, "sfx", MOVE, {"name": "shirou_land"}),
    (43, "sfx", MOVE, {"name": "swing"}), (56, "sfx", MOVE, {"name": "swing"}), (71, "sfx", MOVE, {"name": "swing_heavy"}), (71, "sfx", MOVE, {"name": "shirou_effort"}),
    (0, "number", EACH, {}), (0, "flash", EACH, {"amount": 0.3}),
    (0, "sfx", FIRST, {"name": "shirou_blade_hit"}), (GAP, "sfx", FIRST, {"name": "shirou_blade_hit"}), (0, "sfx", LAST, {}),
    (0, "react", FIRST, {"name": "light"}), (1, "hitstop", FIRST, {"tier": "light", "frames": 3}), (0, "shake", FIRST, {"tier": "light", "amount": 0.7}),
    (GAP, "react", FIRST, {"name": "light"}), (GAP + 1, "hitstop", FIRST, {"tier": "light", "frames": 3}), (GAP, "shake", FIRST, {"tier": "light", "amount": 0.8}),
    (62, "circuits", MOVE, {"amount": 1.0, "who": HE, "frames": 24}),
    (0, "react", LAST, {"name": "heavy"}), (1, "hitstop", LAST, {"tier": "heavy", "frames": 7}), (0, "shake", LAST, {"tier": "heavy", "amount": 1.5}),
    (0, "jolt", LAST, {"amount": 0.35, "frames": 9}),
    (0, "gust", LAST, {"name": "toward", "amount": 0.5, "who": HE, "frames": 9}),
    # the enemy on its body clock from the first hit: gives to one side, tips the other way, is thrown back
    (0, "path", FIRST, {"path": ["1 away 0.1 left 0.06 spin 0.02", "4 away 0.16 left 0.1 spin 0.035 out", "10 away 0.15 left 0.08 spin 0.02", "12 away 0.24 right 0.06 spin 0.035",
                                 "15 away 0.3 right 0.1 spin 0.045 out", "21 away 0.3 right 0.08 spin 0.025", "23 away 0.55 spin 0.06", "26 away 0.95 spin 0.08 out", "31 away 1.15 spin 0.03 out",
                                 "34 away 1.15 spin 0", "40 home in_out"]}),
    (LAST_HIT + 9, "blade", LAST, {"name": "shatter", "who": HE, "frames": 20}), (LAST_HIT + 9, "sfx", LAST, {"name": "shirou_blade_break"}),
    (HOME + 13, "camera_shot", LAST, {"name": "idle"}), (HOME + 14, "face", LAST, {"name": "neutral", "look": "target"}),
]
LATE = ("blade", "camera_shot", "face")  # written as frames of the move, counted from their own hit

FX = [
    {"scene": "trace_arcs", "start": 5, "frames": 16, "attach": 4, "bone": "RightHand", "upright": True, "offset": (0, 0.05, 0), "scale": 1.0},
    {"scene": "trace_arcs", "start": 7, "frames": 16, "attach": 4, "bone": "LeftHand", "upright": True, "offset": (0, 0.05, 0), "scale": 1.0},
    {"preset": "glint_snap", "palette": "teal", "size": "M", "at": "contact-54", "bone": "RightHand"},
    {"preset": "glint_snap", "palette": "teal", "size": "M", "at": "contact-50", "bone": "LeftHand"},
    {"preset": "dust_puff", "palette": "light", "size": "M", "at": "contact-46", "on": "hero"},
    {"preset": "dust_puff", "palette": "light", "size": "S", "at": "contact-12", "on": "hero"},
    {"preset": "blade_trail", "palette": "steel", "size": "M", "at": "contact-5", "bone": "RightHand", "most_frames": 14},
    {"preset": "spark_shower", "palette": "fire", "size": "S", "at": "contact", "most_frames": 24, "move": (0, -0.1, 0)},
    {"preset": "blade_trail", "palette": "teal", "size": "M", "at": "contact+23", "bone": "LeftHand", "most_frames": 14},
    {"preset": "spark_shower", "palette": "fire", "size": "S", "at": "contact+28", "most_frames": 24, "move": (0, -0.1, 0)},
    {"preset": "blade_trail", "palette": "steel", "size": "M", "at": "contact+51", "bone": "RightHand", "most_frames": 22},
    {"preset": "blade_trail", "palette": "teal", "size": "M", "at": "contact+51", "bone": "LeftHand", "most_frames": 22},
    {"scene": "cross_cut", "start": LAST_HIT, "frames": 20, "attach": 1, "offset": (0, 1.2, 0), "scale": 1.0},
    {"preset": "spark_shower", "palette": "fire", "size": "M", "at": "contact+56", "most_frames": 34, "move": (0, -0.1, 0)},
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


def join_file():
    """Only the traced idle, as long as the move: every other pose is written over it by two_blades.gd. The last part is the idle he comes home to."""
    idle = "custom/Shirou_Idle_Traced"
    parts = [{"clip": idle, "to": round(BODY_END / FPS, 4)}]
    write(ROOT / "pipeline/shirou/recipes" / (CLIP + ".move.json"), json.dumps({"parts": parts}, indent=1) + "\n")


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
    out.append('[resource]\nscript = ExtResource("1")\nid = &"%s"\nfps = %d\ncontact_frame = %d\nfallback_hit_gap_frames = %d\none_clip = true\nbeats = Array[ExtResource("2")]([%s])\ncues = Array[ExtResource("3")]([%s])\n'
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
        size = round(dice.uniform(0.5, 0.85), 3)
        out.append('[sub_resource type="Resource" id="l%d"]\nscript = ExtResource("layer")\nname = &"bolt_%d"\nmesh = ExtResource("m%d")\ntexture = ExtResource("t%d")\nshape = 2\ntexture_channel = 1\nbillboard = false\n'
                   'color = Color(%s, 1)\nbrightness = %s\nsize_start = %s\nsize_end = %s\ndelay = %.4f\nlife = %.4f\npeak = 0.2\nhold_until = 0.6\nrotation_degrees = Vector3(%.1f, %.1f, %.1f)\noffset = Vector3(%.3f, %.3f, %.3f)\n'
                   % (i, i, dice.randrange(4), 0 if bright else dice.randrange(3), "0.7, 1, 0.93" if bright else "0.12, 0.85, 0.68", 3.2 if bright else 4.0, size, size, i * 0.035, dice.uniform(0.07, 0.11),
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
    names += ["star", "dashes"]
    out.append('[sub_resource type="Resource" id="star"]\nscript = ExtResource("ramp")\nname = &"star"\nkind = 0\ntexture = ExtResource("star")\nnoise = ExtResource("noise")\nlife = 0.2\nsize_start = 0.75\nsize_end = 1.15\nerode_curve = SubResource("rise")\n'
               'tone_low = &"orange_deep"\ntone_mid = &"orange"\ntone_high = &"orange_core"\ndraw_order = 2\npull = 0.62\nadditive = false\n')
    out.append('[sub_resource type="Resource" id="dashes"]\nscript = ExtResource("ramp")\nname = &"dashes"\nkind = 3\ntexture = ExtResource("streak")\ndelay = 0.034\nlife = 0.5\nspark_count = 16\nspark_size = 0.026\nbit_size_min = 0.4\nbit_stretch = 11\nspark_speed = 5.5\n'
               'spark_speed_min_share = 0.3\nspark_spread_degrees = 180\nspark_gravity = 0.6\nspark_damping_min_share = 1.2\nspark_damping_max_share = 2.2\nspark_emit_radius = 0.25\nbit_life_spread = 0.5\nsize_curve = SubResource("fade")\ntone_low = &"black_body"\ntone_mid = &"white_body"\n'
               'tone_high = &"core"\ndraw_order = 2\npull = 0.6\nadditive = false\n')
    out.insert(2, '[sub_resource type="Curve" id="rise"]\n_data = [Vector2(0, 0), 0.0, 0.0, 1, 1, Vector2(0.45, 0.05), 0.2, 0.2, 1, 1, Vector2(1, 1), 2.5, 0.0, 1, 1]\npoint_count = 3\n')
    out.append('[resource]\nscript = ExtResource("look")\nid = &"shirou_light_cross"\npalette = ExtResource("palette")\nlayers = Array[ExtResource("layer")]([%s])\n' % ", ".join('SubResource("%s")' % n for n in names))
    write(SHOW / "shirou_light_fx/cross_cut.tres", "\n".join(out))
    scene("cross_cut")


def small_files():
    """His own colour for the making and breaking of the swords (Archer's stays blue), and his own hit colour."""
    look = (SHOW / "traced/trace_on.tres").read_text()
    for key, new in (("line_color", "Color(0.12, 0.95, 0.76, 1)"), ("edge_color", "Color(0.6, 1, 0.9, 1)"), ("line_energy", "3.2"), ("line_width", "0.0045"), ("shard_speed", "3.2")):
        look = re.sub(r"(?m)^%s = .*$" % key, "%s = %s" % (key, new), look)
    write(SHOW / "traced/shirou_trace_blades.tres", look)
    pair = SHOW / "traced/shirou_twin_blades.tres"
    write(pair, pair.read_text().replace("traced/trace_on.tres", "traced/shirou_trace_blades.tres"))
    write(SHOW / "styles/shirou_light.tres", (SHOW / "styles/shirou_reinforced_basic.tres").read_text().replace("shirou_reinforced_basic", "shirou_light"))


join_file()
timeline()
camera()
arcs()
cross()
effects()
small_files()

"""Writes Mash's heavy (Guardian's Protection) from ONE list of times: body recipe, timeline, camera, effect scenes, schedule, holds, sounds.
Run from anywhere: python3 pipeline/mash/heavy/build.py , then for the body:
  tools/anim/move.sh mash try Mash_Heavy_GuardiansProtection --moment heavy && tools/anim/move.sh mash keep Mash_Heavy_GuardiansProtection
All times are game seconds from the start of the move. Shots: shot-table.md beside this file. Look and timing, not gameplay."""
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
SHOW = ROOT / "content/presentation"
RECIPES = ROOT / "pipeline/mash/recipes"
FX = ROOT / "assets/effects/mash"
FPS = 60

UP, DIP, SET = 0.58, 1.04, 1.2  # the shield is up, gathers, stands on the floor: the pulse
MARKS = 1.75  # the first mark and the word "Shield"; the battle shows the others 0.18 s apart by itself
HOME = 1.9  # the shield leaves the floor again
WAVE_SPEED = 12.0  # metres a second over the floor
WAVE_REACH = 8.5  # the farthest hero of four stands 6.4 m away
f = lambda s: round(s * FPS)

# ------------------------------------------------------------------ the body: on the feet of her own idle, so they never move
CLIP = "Mash_Heavy_GuardiansProtection"
STANCE = "imported/Shared_stock_Stock_Sword_And_Shield_Block_Idle"
IDLE = "imported/Shared_mydei_idle"
# hips (x, y, z in metres), then turns in degrees (x forward, y to her left) of hips, spine, chest, head
WEIGHT = [  # the stance itself crouches low and leans; she is confident, so the list stands her up in it
    (0.0, (0, 0, 0), (0, 0), (0, 0), (0, 0), (0, 0), "linear"),
    (0.24, (0, -0.07, 0.0), (0, 0), (5, 5), (3, 4), (-3, 0), "inout"),  # the knees give
    (UP, (0, 0.19, -0.02), (0, 0), (-8, -5), (-5, -4), (5, -4), "out"),  # up with the shield
    (0.84, (0, 0.175, -0.01), (0, 0), (-6, -5), (-3, -4), (3, -5), "inout"),
    (DIP, (0, 0.215, -0.03), (0, 0), (-10, -6), (-6, -4), (6, -5), "inout"),  # a breath in
    (SET, (0, 0.0, 0.03), (0, 0), (5, -4), (3, -3), (-5, -4), "in"),  # her weight goes down with it
    (SET + 0.09, (0, -0.025, 0.03), (0, 0), (7, -4), (4, -3), (-6, -6), "out"),
    (1.48, (0, 0.11, 0.02), (0, 0), (-4, -8), (-3, -6), (1, -22), "inout"),  # she looks along her party
    (1.72, (0, 0.125, 0.015), (0, 0), (-6, -9), (-4, -7), (2, -26), "inout"),
    (HOME, (0, 0.115, 0.015), (0, 0), (-5, -7), (-3, -5), (1, -18), "inout"),
    (2.35, (0, 0, 0), (0, 0), (0, 0), (0, 0), (0, 0), "inout"),
]
SLOW = 0.02  # the stance all but stands still: the weight list moves her
IN_BLEND, OUT_BLEND = 0.25, 0.4
PARTS = [{"clip": IDLE, "to": 0.05, "blend": IN_BLEND},
         {"clip": STANCE, "legs": IDLE, "from": 0.118, "to": round(0.118 + (HOME - 0.05 - IN_BLEND) * SLOW, 4), "speed": SLOW, "planned_speed": SLOW, "blend": OUT_BLEND},
         {"clip": IDLE, "to": 0.3}]
# place (x right, y up, z ahead), yaw (0 = at the enemy, 90 = to her right), tilt, roll, extra lines
HOLDS = {"ward_up": ((0.32, 0.08, 0.5), 80, 0, 0, ""), "ward_high": ((0.32, 0.28, 0.46), 80, 6, 0, ""),
         "ward_set": ((0.34, 0.0, 0.54), 80, 0, 0, "stands = true\nleft_hand = true\nleft_at = Vector2(-0.2, 0.25)\n")}
# straight from her idle and straight back: her `carry` hold is the shield on its head behind her, going through it makes it tumble
STEER = ["ward_up out %s" % UP, "ward_up linear 0.84", "ward_high in_out %s" % DIP, "ward_set in %s" % SET, "ward_set linear %s" % HOME, "free in_out 2.4"]


def body():
    lines = ",\n".join("  " + json.dumps(p) for p in PARTS)
    write(RECIPES / (CLIP + ".move.json"), '{"parts": [\n%s\n], "over": "%s_weight"}\n' % (lines, CLIP))
    length = round(HOME + OUT_BLEND + 0.3, 3)
    keys = {"Hips_pos": []} | {n: [] for n in ("Hips", "Spine", "Chest", "Head")}
    for t, pos, *turns, ease in WEIGHT + [(length, (0, 0, 0), (0, 0), (0, 0), (0, 0), (0, 0), "linear")]:
        keys["Hips_pos"].append([t, *pos, ease])
        for name_, (x, y) in zip(("Hips", "Spine", "Chest", "Head"), turns):
            keys[name_].append([t, x, y, 0, ease])
    data = {"name": CLIP + "_weight", "about": "Laid over the braced stance (written by pipeline/mash/heavy/build.py): knees give, up with the shield, down with it, a look along the party, home.",
            "length": length, "loop": False, "hold_end": True, "interp": "eased", "base": "stance_relaxed", "keys": keys}
    write(RECIPES / (CLIP + "_weight.json"), json.dumps(data, indent=1).replace("\n    ", " ").replace("\n   ]", "]").replace("[ ", "[") + "\n")


# ------------------------------------------------------------------ the camera: one move from her right side, over the party
LINEAR, IN, OUT, IN_OUT = 0, 1, 2, 5
ACTOR, PARTY = 0, 4
# second, from, back, side (plus = right), height, height of the look point, look point ahead, fov, ease
CAMERA = [
    (0.0, ACTOR, 3.2, 6.4, 2.1, 0.8, 2.9, 40, LINEAR), (0.45, ACTOR, 3.1, 6.2, 2.05, 0.8, 2.8, 39, IN_OUT), (SET, ACTOR, 3.0, 6.0, 1.95, 0.8, 2.8, 38, IN_OUT),
    (1.75, PARTY, 4.1, 6.0, 2.3, 0.95, 2.3, 44, IN_OUT), (2.35, PARTY, 4.2, 6.1, 2.35, 0.95, 2.3, 44.5, OUT),
]


def camera():
    out = ['[gd_resource type="Resource" script_class="CameraMove" format=3]\n', '[ext_resource type="Script" path="res://game/content_types/camera_move.gd" id="1"]',
           '[ext_resource type="Script" path="res://game/content_types/camera_key.gd" id="2"]\n']
    for i, (t, anchor, back, side, height, look, ahead, fov, ease) in enumerate(CAMERA):
        out.append('[sub_resource type="Resource" id="key_%d"]\nscript = ExtResource("2")\nframe = %d\nanchor = %d\nlook_at = 3\nback = %s\nside = %s\nheight = %s\nlook_height = %s\nlook_share = 0.0\nlook_ahead = %s\nroll_degrees = 0.0\nfov = %s\npath = 0\nease = %d\n'
                   % (i, f(t), anchor, float(back), float(side), height, look, ahead, float(fov), ease))
    out.append('[resource]\nscript = ExtResource("1")\nid = &"mash_heavy"\nfps = %d\nkeys = Array[ExtResource("2")]([%s])\nreturn_shot = &"idle"\nheroes_only = true\nnumbers_follow = true\n'
               % (FPS, ", ".join('SubResource("key_%d")' % i for i in range(len(CAMERA)))))
    write(SHOW / "camera/moves/mash_heavy.tres", "\n".join(out))
    rig = SHOW / "camera/camera_rig.tres"
    text = rig.read_text()
    if "moves/mash_heavy.tres" not in text:
        light = '[ext_resource type="Resource" path="res://content/presentation/camera/moves/mash_light.tres" id="mash_light"]\n'
        text = text.replace(light, light + light.replace("mash_light", "mash_heavy"))
        text = text.replace('&"mash_light": ExtResource("mash_light"),\n', '&"mash_light": ExtResource("mash_light"),\n&"mash_heavy": ExtResource("mash_heavy"),\n')
        rig.write_text(text)


# ------------------------------------------------------------------ the three effect scenes: one flat shape and its clock
def effect(name_, shader, mesh, size, seconds, place="", more="", sound=""):
    """`progress` of the shader runs from 0 to 1 in `seconds`. sound: (file, dB) of a tone that starts with it."""
    res, node = "", ""
    if sound:
        res = '[ext_resource type="AudioStream" path="res://%s" id="tone"]\n' % sound[0]
        node = '\n[node name="Tone" type="AudioStreamPlayer" parent="."]\nstream = ExtResource("tone")\nvolume_db = %s\nautoplay = true\nbus = &"SFX"\n' % sound[1]
    write(FX / ("heavy/%s.tscn" % name_), '''[gd_scene format=3]

[ext_resource type="Shader" path="res://assets/effects/mash/heavy/%s.gdshader" id="shader"]
%s
[sub_resource type="ShaderMaterial" id="look"]
resource_local_to_scene = true
shader = ExtResource("shader")
shader_parameter/progress = 0.0
%s
[sub_resource type="%s" id="shape"]
size = Vector2(%s, %s)

[sub_resource type="Animation" id="play"]
length = %.4f
tracks/0/type = "value"
tracks/0/imported = false
tracks/0/enabled = true
tracks/0/path = NodePath("Shape:material_override:shader_parameter/progress")
tracks/0/interp = 1
tracks/0/loop_wrap = false
tracks/0/keys = {
"times": PackedFloat32Array(0, %.4f),
"transitions": PackedFloat32Array(1, 1),
"update": 0,
"values": [0.0, 1.0]
}

[sub_resource type="AnimationLibrary" id="library"]
_data = {
&"play": SubResource("play")
}

[node name="%s" type="Node3D"]

[node name="Shape" type="MeshInstance3D" parent="."]
%smaterial_override = SubResource("look")
cast_shadow = 0
extra_cull_margin = 2.0
mesh = SubResource("shape")

[node name="Clock" type="AnimationPlayer" parent="."]
libraries = {
&"": SubResource("library")
}
autoplay = &"play"
%s''' % (shader, res, more, mesh, *size, seconds, seconds, "".join(w.title() for w in name_.split("_")), place, node))


PATTERN = (0.5, SET + 0.5)  # from, to
WAVE_SECONDS = WAVE_REACH / WAVE_SPEED
OUTLINE_SECONDS = 0.66
TONE = ("assets/audio/sfx/shared/Ev_sfx_avatar_atk_cast_hit_mar7th_02.ogg", -9.0)
# scene, start, seconds, attach, offset, more lines
ENTRIES = [
    ("ward_pattern", PATTERN[0], PATTERN[1] - PATTERN[0], 7, (0, 0.09, 0), ""),
    ("ward_wave", SET, WAVE_SECONDS, 0, (0, 0.03, 0), "upright = true\n"),
    ("ward_outline", SET + 0.02, OUTLINE_SECONDS, 9, (0, 0, 0), "delay_per_metre = %.4f\n" % (1 / WAVE_SPEED)),
]


def effects():
    (FX / "heavy").mkdir(exist_ok=True)
    span = PATTERN[1] - PATTERN[0]
    effect("ward_pattern", "ward_pattern", "PlaneMesh", (0.66, 0.66), span, more="shader_parameter/pulse_at = %.4f\n" % ((SET - PATTERN[0]) / span))
    effect("ward_wave", "ward_wave", "PlaneMesh", (WAVE_REACH * 2,) * 2, WAVE_SECONDS, more="shader_parameter/reach = %s\n" % WAVE_REACH)
    effect("ward_outline", "ward_outline", "QuadMesh", (2.4, 2.4), OUTLINE_SECONDS, place="transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 1.08, 0)\n", sound=TONE)
    out = ['[gd_resource type="Resource" script_class="FxSchedule" format=3]\n', '[ext_resource type="Script" path="res://game/content_types/fx_schedule.gd" id="schedule"]',
           '[ext_resource type="Script" path="res://game/content_types/fx_schedule_entry.gd" id="entry"]']
    out += ['[ext_resource type="PackedScene" path="res://assets/effects/mash/heavy/%s.tscn" id="%s"]' % (e[0], e[0]) for e in ENTRIES] + [""]
    for i, (scene, start, seconds, attach, offset, more) in enumerate(ENTRIES):
        out.append('[sub_resource type="Resource" id="e%d"]\nscript = ExtResource("entry")\nscene = ExtResource("%s")\nstart = %.4f\nseconds = %.4f\nattach = %d\noffset = Vector3(%s, %s, %s)\n%s' % (i, scene, start, seconds, attach, *offset, more))
    out.append('[resource]\nscript = ExtResource("schedule")\nentries = Array[ExtResource("entry")]([%s])\n' % ", ".join('SubResource("e%d")' % i for i in range(len(ENTRIES))))
    write(SHOW / "fx_schedules/mash_heavy.tres", "\n".join(out))


# ------------------------------------------------------------------ sounds: real game files only. key: (file, dB, extra lines)
SFX = "res://assets/audio/"
SHARED = "sfx/shared/Ev_sfx_avatar_"
SOUNDS = {
    "mash_ward_lift": ("saber/sfx/Ev_sfx_avatar_saber_Skill01_Hit_07.ogg", -15.0, ""),
    "mash_ward_hum": ("welt/sfx/Ev_sfx_avatar_skill_maze_welt_01.wav", -12.0, ""),
    "mash_ward_rise": (SHARED + "atk_cast_fuxuan_02.ogg", -13.0, ""),
    "mash_ward_set": (SHARED + "skill_cast_hit_clara_02.ogg", -7.0, 'layers = Array[StringName]([&"mash_ward_low", &"mash_ward_lift"])\n'),
    "mash_ward_low": (SHARED + "atk_cast_hit_luka_01.ogg", -9.0, ""),
    "mash_ward_pulse": (SHARED + "skill_cast_hit_tingyun_02.ogg", -8.0, ""),
    "mash_ward_wave": (SHARED + "skill_cast_natasha_02.ogg", -11.0, ""),
    "mash_vo_guard": ("mash/voice/mash_shield_effect.wav", 0.0, 'chance = 1.0\npriority = 3\ncooldown = 0.0\nbus = &"Voice"\npitch_random = 0.0\n'),
}
ENTRY = "2_ent"
LINE = '''[sub_resource type="Resource" id="vo_mash_vo_guard"]
script = ExtResource("2_ent")
key = &"mash_vo_guard"
speaker = "Mash"
color = Color(0.72, 0.62, 0.92, 1)
lines = {
"mash_shield_effect": "Shield effect, activating!"
}

'''


def sounds():
    path = ROOT / "content/audio/sounds/mash.tres"
    text = path.read_text()
    text = re.sub(r'\[sub_resource type="Resource" id="mash_(?:ward_[a-z]+|vo_guard)"\]\n(?:[^\n]+\n)+\n', "", text)
    text = re.sub(r', SubResource\("mash_(?:ward_[a-z]+|vo_guard)"\)', "", text)
    new = "".join('[sub_resource type="Resource" id="%s"]\nscript = ExtResource("%s")\nkey = &"%s"\npath = "%s%s"\nvolume_db = %s\n%s\n' % (n, ENTRY, n, SFX, p, db, more) for n, (p, db, more) in SOUNDS.items())
    head, tail = text.split("[resource]\n")
    tail = re.sub(r"(\nsounds = [^\n]*)\]\)", lambda m: m[1] + "".join(', SubResource("%s")' % n for n in SOUNDS) + "])", tail)
    path.write_text(head + new + "[resource]\n" + tail)
    path = ROOT / "content/audio/subtitles/mash.tres"
    text = path.read_text()
    if "mash_vo_guard" not in text:
        text = text.replace("[resource]\n", LINE + "[resource]\n", 1)
        path.write_text(re.sub(r"(\nentries = [^\n]*)\]\)", r'\1, SubResource("vo_mash_vo_guard")])', text))


# ------------------------------------------------------------------ the timeline
name = lambda n: 'name = &"%s"' % n
face = lambda n, look: 'name = &"%s"\ncut = true\nlook = &"%s"' % (n, look)
gust = lambda way, amount, seconds: 'name = &"%s"\namount = %s\nwho = 1\nframes = %d' % (way, amount, f(seconds))
CUES = [
    (0.0, "steer", "who = 1\npath = PackedStringArray(%s)" % ", ".join('"%d %s %s"' % (f(float(s.split()[2])), s.split()[0], s.split()[1]) for s in STEER)),
    (0.0, "clip", name("custom/" + CLIP)), (0.0, "fx_schedule", name("mash_heavy")), (0.0, "camera_move", name("mash_heavy")), (0.0, "face", face("focused", "target")),
    (0.0, "sfx", name("mash_vo_guard")), (0.14, "sfx", name("mash_step")), (0.3, "sfx", name("mash_ward_lift")), (0.35, "sfx", name("mash_ward_hum")), (0.2, "sfx", name("mash_ward_rise")),
    (0.55, "gust", gust("up", 0.25, 0.5)),
    (SET, "sfx", name("mash_ward_set")), (SET, "sfx", name("mash_ward_pulse")), (SET + 0.05, "sfx", name("mash_ward_wave")), (SET, "shake", 'tier = &"light"\namount = 0.35'),
    (SET, "gust", gust("up", 0.7, 0.5)),
    (MARKS, "gust", gust("up", 0.25, 0.4)),  # the last cue of the move: the shields come right after it
    (MARKS, "number", ""),  # every timeline must have one; it belongs to a hit, and this move has none, so it never plays
]
BEATS = [("knees", 0, 0.26), ("up", 0.26, UP), ("held", UP, DIP), ("set", DIP, SET), ("wave", SET, MARKS), ("contact", MARKS, MARKS), ("return", MARKS, 2.6)]
COLORS = ["0.35, 0.5, 0.9", "0.9, 0.55, 0.2", "0.2, 0.75, 0.85", "0.9, 0.25, 0.25", "0.6, 0.35, 0.8", "0.35, 0.75, 0.4"]


def timeline():
    out = ['[gd_resource type="Resource" script_class="MoveTimeline" format=3]\n']
    out += ['[ext_resource type="Script" path="res://game/content_types/%s.gd" id="%d"]' % (s, i) for i, s in enumerate(["move_timeline", "timeline_beat", "timeline_cue"], 1)] + [""]
    for i, (n, a, b) in enumerate(BEATS):
        out.append('[sub_resource type="Resource" id="beat_%d"]\nscript = ExtResource("2")\nname = &"%s"\nstart_frame = %d\nend_frame = %d\ncolor = Color(%s, 1)\n' % (i, n, f(a), f(b), COLORS[i % 6]))
    cues = sorted(CUES, key=lambda c: c[0])
    for i, (t, kind, extra) in enumerate(cues):
        out.append('[sub_resource type="Resource" id="cue_%d"]\nscript = ExtResource("3")\nframe = %d\nkind = &"%s"\nscope = %d\n%s' % (i, f(t) - f(MARKS), kind, kind == "number", extra + "\n" if extra else ""))
    refs = lambda word, n: ", ".join('SubResource("%s_%d")' % (word, i) for i in range(n))
    out.append('[resource]\nscript = ExtResource("1")\nid = &"mash_heavy"\nfps = %d\ncontact_frame = %d\nhits_in_turn = true\nbeats = Array[ExtResource("2")]([%s])\ncues = Array[ExtResource("3")]([%s])\n'
               % (FPS, f(MARKS), refs("beat", len(BEATS)), refs("cue", len(cues))))
    write(SHOW / "timelines/mash_heavy.tres", "\n".join(out))


def holds():
    path = SHOW / "weapon_holds/mash.tres"
    text = path.read_text()
    for n, (place, yaw, tilt, roll, more) in HOLDS.items():
        block = '[sub_resource type="Resource" id="%s"]\nscript = ExtResource("hold")\nplace = Vector3(%s, %s, %s)\nyaw = %s\ntilt = %s\nroll = %s\n%s\n' % (n, *place, float(yaw), float(tilt), float(roll), more)
        old = re.compile(r'\[sub_resource type="Resource" id="%s"\]\n.*?\n\n' % n, re.S)
        if old.search(text):
            text = old.sub(lambda _: block, text)
        else:
            text = text.replace("[resource]\n", block + "[resource]\n", 1)
            text = re.sub(r'(: SubResource\("\w+"\))\n\}\)', lambda m: '%s,\n&"%s": SubResource("%s")\n})' % (m[1], n, n), text, count=1)
    path.write_text(text)


def write(path, text):
    path.write_text(text)
    print("wrote", path.relative_to(ROOT))


body()
camera()
effects()
sounds()
timeline()
holds()

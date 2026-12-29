"""Writes Mash's heavy (Guardian's Protection) from ONE list of times: body recipe, timeline, camera, effect scenes, schedule, holds, sounds.
Run from anywhere: python3 pipeline/mash/heavy/build.py , then for the body:
  tools/anim/move.sh mash try Mash_Heavy_GuardiansProtection --moment heavy && tools/anim/move.sh mash keep Mash_Heavy_GuardiansProtection
  tools/godot.sh headless --script res://pipeline/mash/heavy/step.gd -- fresh     (her step: `keep` makes feet that never move), then import
After a change of the feet or the path only: step.gd again, without `fresh`.
All times are game seconds from the start of the move. Shots: shot-table.md beside this file. Look and timing, not gameplay."""
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
SHOW = ROOT / "content/presentation"
RECIPES = ROOT / "pipeline/mash/recipes"
FX = ROOT / "assets/effects/mash"
FPS = 60

STEP = (0.26, 0.58)  # her foot leaves the floor and lands
UP, DIP, SET = 0.76, 0.94, 1.08  # the shield is up, gathers, stands on the floor: the pulse
MARKS = 1.3  # the first word "Shield"; the battle shows the others 0.18 s apart by itself, about as fast as the wave runs
HOME = 2.65  # the shield leaves the floor again, when the camera goes
END = 3.2  # she stands in her idle again; the next turn waits for it
AHEAD = 0.36  # metres her step carries her
WAVE_SPEED = 9.0  # metres a second over the floor
WAVE_REACH = 8.5  # the farthest hero of four stands 6.4 m away
f = lambda s: round(s * FPS)

# ------------------------------------------------------------------ the body: on the feet of her own idle, so they never move
CLIP = "Mash_Heavy_GuardiansProtection"
IDLE = "imported/Shared_mydei_idle"  # upright and calm. Do not use a stock block stance: it is a deep crouch
# hips (x, y, z in metres), then turns in degrees (x forward, y to her left) of hips, spine, chest, head
WEIGHT = [
    (0.0, (0, 0, 0), (0, 0), (0, 0), (0, 0), (0, 0), "linear"),
    (0.34, (0, -0.045, 0.02), (0, 0), (4, 0), (2, 0), (-3, 0), "inout"),  # into the step
    (STEP[1], (0, -0.05, 0.03), (0, 0), (3, -3), (2, -2), (-3, -2), "inout"),
    (UP, (0, 0.035, 0.0), (0, 0), (-5, -4), (-4, -3), (-3, -24), "out"),  # tall, the shield comes up
    (DIP, (0, 0.045, -0.015), (0, 0), (-7, -4), (-5, -3), (-2, -26), "inout"),  # a breath in
    (SET, (0, -0.05, 0.03), (0, 0), (5, -4), (3, -3), (-8, -20), "in"),  # her weight goes down with it
    (SET + 0.1, (0, -0.065, 0.035), (0, 0), (6, -4), (3, -3), (-9, -20), "out"),
    (1.55, (0, 0.04, 0.0), (0, 0), (-6, -5), (-5, -5), (-8, -28), "inout"),  # tall behind it, she looks along her party
    (2.0, (0, 0.05, 0.0), (0, 0), (-7, -6), (-6, -6), (-8, -32), "inout"),
    (HOME, (0, 0.035, 0.0), (0, 0), (-5, -5), (-4, -4), (-5, -22), "inout"),
    (2.93, (0, -0.04, -0.01), (0, 0), (2, -2), (1, -1), (-1, -6), "inout"),
    (END, (0, 0, 0), (0, 0), (0, 0), (0, 0), (0, 0), "inout"),
]
PARTS = [{"clip": IDLE, "to": 2.33, "speed": round(2.33 / END, 4), "planned_speed": round(2.33 / END, 4)}]  # once through her idle, a little slower: it goes on breathing; the weight list and step.gd do the rest
# her way over the floor (frames of the move, metres ahead) and what each foot does: second, metres ahead, up, heel lifted (degrees)
PATH = ["%d toward 0" % f(STEP[0]), "%d toward %s in_out" % (f(STEP[1] + 0.12), AHEAD), "%d toward %s" % (f(HOME + 0.06), AHEAD), "%d home in_out" % f(END - 0.05)]
FEET = {
    "Right": [(STEP[0], 0, 0, 0), (0.42, 0.28, 0.1, 16), (STEP[1], 0.58, 0, 0), (2.87, 0.58, 0, 0), (2.99, 0.26, 0.05, 8), (END - 0.03, 0, 0, 0)],
    "Left": [(0.48, 0, 0, 0), (0.62, 0.03, 0, 24), (0.75, 0.2, 0.04, 12), (0.88, 0.34, 0, 0), (HOME, 0.34, 0, 0), (2.77, 0.16, 0.05, 8), (2.89, 0, 0, 0)],
}
# place (x right, y up, z ahead), yaw (0 = at the enemy, 90 = to her right), tilt, roll, extra lines
HOLDS = {"ward_up": ((0.3, -0.04, 0.62), 86, 0, 0, "left_hand = true\nleft_at = Vector2(-0.2, 0.05)\n"), "ward_high": ((0.3, 0.08, 0.62), 86, 5, 0, "left_hand = true\nleft_at = Vector2(-0.2, 0.05)\n"),
         "ward_set": ((0.3, 0.0, 0.66), 86, 0, 0, "stands = true\nleft_hand = true\nleft_at = Vector2(-0.2, 0.05)\n")}
# straight from her idle and straight back: her `carry` hold is the shield on its head behind her, going through it makes it tumble
STEER = ["free linear 0.2", "ward_up in_out %s" % UP, "ward_high in_out %s" % DIP, "ward_set in %s" % SET, "ward_set linear %s" % HOME, "free in_out %s" % (END - 0.05)]


def body():
    lines = ",\n".join("  " + json.dumps(p) for p in PARTS)
    write(RECIPES / (CLIP + ".move.json"), '{"parts": [\n%s\n], "over": "%s_weight"}\n' % (lines, CLIP))
    length = END
    keys = {"Hips_pos": []} | {n: [] for n in ("Hips", "Spine", "Chest", "Head")}
    for t, pos, *turns, ease in WEIGHT:
        keys["Hips_pos"].append([t, *pos, ease])
        for name_, (x, y) in zip(("Hips", "Spine", "Chest", "Head"), turns):
            keys[name_].append([t, x, y, 0, ease])
    data = {"name": CLIP + "_weight", "about": "Laid over her idle (written by pipeline/mash/heavy/build.py): into the step, tall, down with the shield, tall behind it with a look along the party, home.",
            "length": length, "loop": False, "hold_end": True, "interp": "eased", "base": "stance_relaxed", "keys": keys}
    write(ROOT / "pipeline/mash/heavy/feet.json", json.dumps(FEET).replace('], "Left"', '],\n "Left"') + "\n")
    write(RECIPES / (CLIP + "_weight.json"), json.dumps(data, indent=1).replace("\n    ", " ").replace("\n   ]", "]").replace("[ ", "[") + "\n")


# ------------------------------------------------------------------ the camera: one move from her right side, over the party
LINEAR, IN, OUT, IN_OUT = 0, 1, 2, 5
ACTOR, PARTY = 0, 4
# second, from, back, side (plus = right), height, height of the look point, look point ahead, fov, ease
# The first key is not at 0, so the camera flies there from wherever it was. Near her the camera looks between the heroes: no enemy
# behind another hero. It leaves when the last word "Shield" is nearly gone.
CAMERA = [
    (0.48, ACTOR, 1.5, 3.8, 1.9, 0.72, 2.95, 44, IN_OUT), (SET, ACTOR, 1.4, 3.9, 1.85, 0.75, 2.95, 43, IN_OUT),
    (1.52, PARTY, 3.5, 6.6, 2.35, 1.2, 2.5, 44, IN_OUT), (2.92, PARTY, 3.6, 6.7, 2.4, 1.2, 2.5, 44, OUT),
]

def camera():
    out = ['[gd_resource type="Resource" script_class="CameraMove" format=3]\n', '[ext_resource type="Script" path="res://game/content_types/camera_move.gd" id="1"]',
           '[ext_resource type="Script" path="res://game/content_types/camera_key.gd" id="2"]\n']
    for i, (t, anchor, back, side, height, look, ahead, fov, ease) in enumerate(CAMERA):
        out.append('[sub_resource type="Resource" id="key_%d"]\nscript = ExtResource("2")\nframe = %d\nanchor = %d\nlook_at = 3\nback = %s\nside = %s\nheight = %s\nlook_height = %s\nlook_share = 0.0\nlook_ahead = %s\nroll_degrees = 0.0\nfov = %s\npath = 0\nease = %d\n'
                   % (i, f(t), anchor, float(back), float(side), height, look, ahead, float(fov), ease))
    out.append('[resource]\nscript = ExtResource("1")\nid = &"mash_heavy"\nfps = %d\nkeys = Array[ExtResource("2")]([%s])\nreturn_shot = &"idle"\nheroes_only = true\nnumbers_follow = true\nholds_camera = true\n'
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


PATTERN = (0.62, SET + 0.5)  # from, to
WAVE_SECONDS = WAVE_REACH / WAVE_SPEED
DRAWS, STANDS, SETTLES = 0.2, 0.2, 0.26  # seconds: the outline is drawn, stands, closes into the mark
TONE = ("assets/audio/sfx/shared/Ev_sfx_avatar_atk_cast_hit_mar7th_02.ogg", -9.0)
# scene, start, seconds, attach, offset, more lines
ENTRIES = [
    ("ward_pattern", PATTERN[0], PATTERN[1] - PATTERN[0], 7, (0, 0.09, 0), ""),
    ("ward_wave", SET, WAVE_SECONDS, 0, (0, 0.03, 0), "upright = true\n"),
    ("ward_outline", SET, WAVE_SECONDS + 1.0, 9, (0, 0, 0), ""),  # MarkArrival waits for the wave by itself
]


def outline():
    """The one shape a hero gets: large round his upper body, then his lasting mark (game/battle/mark_arrival.gd)."""
    write(FX / "heavy/ward_outline.tscn", '''[gd_scene format=3]

[ext_resource type="Shader" path="res://assets/effects/mash/heavy/ward_outline.gdshader" id="shader"]
[ext_resource type="Script" path="res://game/battle/mark_arrival.gd" id="arrival"]
[ext_resource type="Resource" path="res://content/presentation/shield_marks/snowflake.tres" id="mark"]
[ext_resource type="AudioStream" path="res://%s" id="tone"]

[sub_resource type="ShaderMaterial" id="look"]
resource_local_to_scene = true
shader = ExtResource("shader")
shader_parameter/large = Vector2(0.3, 0.42)
shader_parameter/large_line = 0.0045
shader_parameter/room = 1.5

[sub_resource type="QuadMesh" id="shape"]
size = Vector2(1.5, 1.5)

[node name="WardOutline" type="MeshInstance3D"]
material_override = SubResource("look")
cast_shadow = 0
extra_cull_margin = 2.0
mesh = SubResource("shape")
script = ExtResource("arrival")
look = ExtResource("mark")
wave_speed = %s
middle = 1.25
rest = 1.15
draws = %s
stands = %s
settles = %s
strength = 0.85

[node name="Tone" type="AudioStreamPlayer" parent="."]
stream = ExtResource("tone")
volume_db = %s
bus = &"SFX"
''' % (TONE[0], WAVE_SPEED, DRAWS, STANDS, SETTLES, TONE[1]))


def effects():
    (FX / "heavy").mkdir(exist_ok=True)
    span = PATTERN[1] - PATTERN[0]
    effect("ward_pattern", "ward_pattern", "PlaneMesh", (0.66, 0.66), span, more="shader_parameter/pulse_at = %.4f\n" % ((SET - PATTERN[0]) / span))
    effect("ward_wave", "ward_wave", "PlaneMesh", (WAVE_REACH * 2,) * 2, WAVE_SECONDS, more="shader_parameter/reach = %s\n" % WAVE_REACH)
    outline()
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
    (0.0, "path", "who = 1\npath = PackedStringArray(%s)" % ", ".join('"%s"' % p for p in PATH)),
    (0.0, "sfx", name("mash_vo_guard")), (STEP[1], "sfx", name("mash_step")), (0.5, "sfx", name("mash_ward_lift")), (0.52, "sfx", name("mash_ward_hum")), (0.44, "sfx", name("mash_ward_rise")),
    (0.55, "gust", gust("up", 0.25, 0.5)),
    (SET, "sfx", name("mash_ward_set")), (SET, "sfx", name("mash_ward_pulse")), (SET + 0.05, "sfx", name("mash_ward_wave")), (SET, "shake", 'tier = &"light"\namount = 0.35'),
    (SET, "gust", gust("up", 0.7, 0.5)),
    (MARKS, "face", face("determined", "ahead")),  # the words "Shield" start after the last cue BEFORE the number, so something real has to sit here
    (MARKS, "number", ""),  # the last cue of the move: the shields come right after it. every timeline must have one; it belongs to a hit, and this move has none, so it never plays
]
BEATS = [("step", 0, STEP[1]), ("up", STEP[1], UP), ("held", UP, DIP), ("set", DIP, SET), ("wave", SET, MARKS), ("contact", MARKS, MARKS), ("marks", MARKS, HOME), ("return", HOME, END)]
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

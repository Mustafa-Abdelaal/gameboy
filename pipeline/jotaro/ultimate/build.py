"""Writes Jotaro's ultimate (THE WORLD) from ONE list of times: timeline, camera, effect schedules and scenes, light, the cut rush voice.
Run from anywhere: python3 -I pipeline/jotaro/ultimate/build.py . The stand's own clip: pipeline/star_platinum/recipes/make_the_world.py ;
Jotaro's: pipeline/jotaro/recipes/Jotaro_Ultimate_TheWorld.move.json .
All times are the design's card frames: 60 a second, 0 = the last blow. Shots: shot-table.md beside this file. Look and timing, not gameplay."""
import math
import re
import struct
import wave
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
SHOW = ROOT / "content/presentation"
FX = "assets/effects/jotaro/"
FPS = 60

BEGIN, SEEN = -312, -300  # the picture is black under the wipe for the first 12
LIGHT, STAND, HAND = -260, -236, -192
EYES_UP = -258  # his head lifts a little until -241 (Jotaro_Ultimate_TheWorld_weight.json) and the eyes come up under the brim
STOP = -150
FIRST, BARRAGE, LAST = -76, [-56, -52, -48, -44, -40, -36, -32], 0
RUNS, DRAWS_BACK, STAND_HOME = 30, 40, 66
TIMELINE_FPS = 30  # the timeline alone counts 30: a companion's lines and clips only keep time in a timeline of 30 a second
GAP = 4  # in timeline frames: the rule's nine hits run evenly; nobody sees them (shot-table.md, "Timing in the game")
WHIP, CAP, ENDS = 65, 74, 114  # the camera whips back from the enemy, the cut to his hand at the cap, and back to the battle's own camera
LATE = -8  # how many frames after card frame 0 the rule's last hit really comes; measured in the film

# ------------------------------------------------------------------ the camera. key: (card frame, what it stands on and looks at, numbers, ease)
LINEAR, IN, OUT, IN_OUT = 0, 1, 2, 5
FACE = dict(anchor=0, look_at=0, from_head=True, size_from=1)
HIS = dict(anchor=0, look_at=1)
FOE = dict(anchor=1, look_at=0)
CHASE = dict(anchor=1, look_at=1, follow='&"body"', follow_look_only=True)  # back = metres toward Jotaro; it turns after the thrown body


def side_view(side, fov, roll=0.0, jump=0.0, height=1.3, look=1.27):
    """From the side, at the height of the fists. The enemy stands on ONE place of the picture, however near the camera is. jump: the whole picture hops up (+) or down."""
    ahead = ENEMY_AT * side * math.tan(math.radians(fov / 2)) * 16 / 9
    return dict(back=0.0, side=-side, height=height, look_height=look - jump, look_ahead=ahead, fov=fov, roll_degrees=roll)


ENEMY_AT = 0.34  # of half the picture's width, right of the middle


def knocks():
    """Each fist of the barrage throws the camera: there in one frame, half way back before the next. It creeps nearer all the while."""
    keys = [(FIRST + 6, FOE, side_view(2.62, 36), LINEAR)]
    for i, card in enumerate(BARRAGE):
        side, way, big = 2.55 - 0.06 * i, 1 if i % 2 else -1, 1 + 0.1 * i
        keys.append((card - 1, FOE, side_view(side, 36, 0.3 * way), LINEAR))
        keys.append((card, FOE, side_view(side - 0.12 * big, 36, -1.3 * way * big, 0.035 * way * big), LINEAR))
    return keys


CAMERA = {
    "jotaro_ult": [
        # it creeps in and sinks from the first frame to the last, so it ends looking up at the eyes under the brim
        (-300, FACE, dict(back=-2.5, side=1.4, height=0.0, look_height=-0.03, fov=15), LINEAR),
        (-241, FACE, dict(back=-1.65, side=0.75, height=-0.52, look_height=-0.02, fov=14.5, roll_degrees=-1.5), LINEAR),
        (-240, HIS, dict(back=-2.5, side=1.75, height=1.5, look_height=1.48, look_ahead=-0.2, fov=33), LINEAR),
        (-181, HIS, dict(back=-2.2, side=1.45, height=1.4, look_height=1.5, look_ahead=-0.2, fov=33), LINEAR),
        (-180, HIS, dict(back=3.4, side=2.3, height=1.75, look_height=1.25, look_ahead=3.0, fov=48), LINEAR),
        (-131, HIS, dict(back=3.4, side=2.3, height=1.75, look_height=1.25, look_ahead=3.0, fov=48), LINEAR),
    ],
    # its own move, because it stands further back from a tall enemy (fits_tall_targets) and the faces above must not
    "jotaro_ult_fists": [
        (-130, FOE, side_view(3.5, 43) | dict(look_ahead=1.35), LINEAR),
        (-100, FOE, side_view(3.2, 42), OUT),
        (-77, FOE, side_view(2.75, 41), LINEAR),
        (-75, FOE, side_view(2.5, 42, 2.0, 0.05), LINEAR),
        (-71, FOE, side_view(2.75, 41), OUT),
        *knocks(),
        (BARRAGE[-1] + 3, FOE, side_view(2.2, 36), LINEAR),
        (-14, FOE, side_view(2.95, 36, look=1.24), IN_OUT),  # it backs off with the fist: room for the big one
        (-1, FOE, side_view(2.7, 36, look=1.24), LINEAR),
        (1, FOE, side_view(2.95, 38, 2.6, 0.09), LINEAR),
        (4, FOE, side_view(2.85, 37, -1.5, -0.06), LINEAR),
        (7, FOE, side_view(2.92, 37, 0.7, 0.02), LINEAR),
        (12, FOE, side_view(2.9, 37), OUT),
        (60, FOE, side_view(2.9, 37), LINEAR),
    ],
    # time runs on: right behind the enemy as he flies off, then a whip back to Jotaro. The whip also carries the number out of the picture:
    # it is held at its place in the world one frame late, so after a plain cut it stood on Jotaro's chest for a frame
    "jotaro_ult_runs": [
        (RUNS, CHASE, dict(back=3.6, side=1.7, height=1.15, look_height=1.0, fov=42), LINEAR),
        (RUNS + 12, CHASE, dict(back=2.9, side=1.6, height=1.2, look_height=0.9, fov=38), OUT),
        (WHIP, CHASE, dict(back=1.0, side=1.5, height=1.25, look_height=0.8, fov=36), LINEAR),
        (CAP - 1, HIS, dict(back=-2.4, side=0.56, height=1.45, look_height=1.57, look_ahead=-0.15, fov=30, even_turn=True), IN_OUT),
    ],
    "jotaro_ult_cap": [
        (CAP, HIS, dict(back=-2.35, side=0.55, height=1.45, look_height=1.57, look_ahead=-0.15, fov=30), LINEAR),
        (ENDS, HIS, dict(back=-1.75, side=0.35, height=1.4, look_height=1.6, look_ahead=-0.15, fov=29), OUT),
    ],
}
FITS_TALL = ["jotaro_ult_fists", "jotaro_ult_runs"]
SHOWS_TAGS = ["jotaro_ult_runs", "jotaro_ult_cap"]


def write(path, text):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text)
    print("wrote", path.relative_to(ROOT))


def camera():
    rig = SHOW / "camera/camera_rig.tres"
    rig_text = rig.read_text()
    for name, keys in CAMERA.items():
        out = ['[gd_resource type="Resource" script_class="CameraMove" format=3]\n', '[ext_resource type="Script" path="res://game/content_types/camera_move.gd" id="1"]',
               '[ext_resource type="Script" path="res://game/content_types/camera_key.gd" id="2"]\n']
        shown = -99
        for i, (card, stands, numbers, ease) in enumerate(keys):
            frame = card - keys[0][0]
            cut = i + 1 < len(keys) and keys[i + 1][0] == card + 1  # the next shot begins one frame later: a cut is two keys on one frame
            if cut:
                frame += 1
            assert frame >= shown, (name, card)
            shown = frame
            row = {"back": 0.0, "side": 0.0, "height": 0.0, "look_height": 0.0, "look_share": 0.0, "look_ahead": 0.0, "roll_degrees": 0.0, "fov": 40.0} | {k: float(v) for k, v in numbers.items() if k != "even_turn"}
            more = {k: ("true" if v is True else v) for k, v in stands.items()} | ({"even_turn": "true"} if "even_turn" in numbers else {})
            out.append('[sub_resource type="Resource" id="key_%d"]\nscript = ExtResource("2")\nframe = %d\n%s\npath = 0\nease = %d\n' % (i, frame, "\n".join("%s = %s" % p for p in (more | row).items()), ease))
        out.append('[resource]\nscript = ExtResource("1")\nid = &"%s"\nfps = %d\nkeys = Array[ExtResource("2")]([%s])\nreturn_shot = &""\nheroes_only = true\nhides_tags = %s\nalong_body = false\nnumbers_follow = true\nfits_tall_targets = %s\n'
                   % (name, FPS, ", ".join('SubResource("key_%d")' % i for i in range(len(keys))), "false" if name in SHOWS_TAGS else "true", "true" if name in FITS_TALL else "false"))
        write(SHOW / ("camera/moves/%s.tres" % name), "\n".join(out))
        if '&"%s"' % name not in rig_text:
            last = [m for m in re.finditer(r'\[ext_resource[^\n]*\n', rig_text)][-1]
            rig_text = rig_text[:last.end()] + '[ext_resource type="Resource" path="res://content/presentation/camera/moves/%s.tres" id="%s"]\n' % (name, name) + rig_text[last.end():]
            rig_text = rig_text.replace('&"mash_ult_camelot": ExtResource("mash_ult_camelot"),\n', '&"mash_ult_camelot": ExtResource("mash_ult_camelot"),\n&"%s": ExtResource("%s"),\n' % (name, name))
            assert '&"%s"' % name in rig_text
    if rig_text != rig.read_text():
        rig.write_text(rig_text)


# ------------------------------------------------------------------ effect scenes, each with its own clock
FILES, SUBS, NODES, TRACKS = [], [], [], []


def file(kind, path, ident):
    FILES.append('[ext_resource type="%s" path="res://%s" id="%s"]' % (kind, path, ident))
    return 'ExtResource("%s")' % ident


def sub(kind, ident, **props):
    SUBS.append('[sub_resource type="%s" id="%s"]\n%s\n' % (kind, ident, "\n".join("%s = %s" % p for p in props.items())))
    return 'SubResource("%s")' % ident


def node(name, kind, parent=".", **props):
    NODES.append("\n".join(['[node name="%s" type="%s" parent="%s"]' % (name, kind, parent)] + ["%s = %s" % p for p in props.items()]) + "\n")


def track(path, zero, *points, jump=False):
    """points: (card frame, value); zero = the card frame the scene starts on."""
    TRACKS.append((path, ["%.4f" % (max(c - zero, 0) / FPS) for c, _ in points], [v if isinstance(v, str) else repr(float(v)) for _, v in points], jump))


def scene(name, seconds):
    rows = ["length = %.3f" % seconds]
    for i, (where, times, values, jump) in enumerate(TRACKS):
        rows.append('tracks/%d/type = "value"\ntracks/%d/imported = false\ntracks/%d/enabled = true\ntracks/%d/path = NodePath("%s")\ntracks/%d/interp = 1\ntracks/%d/loop_wrap = false\ntracks/%d/keys = {\n"times": PackedFloat32Array(%s),\n"transitions": PackedFloat32Array(%s),\n"update": %d,\n"values": [%s]\n}'
                    % (i, i, i, i, where, i, i, i, ", ".join(times), ", ".join(["1"] * len(times)), 1 if jump else 0, ", ".join(values)))
    SUBS.append('[sub_resource type="Animation" id="play"]\n%s\n' % "\n".join(rows))
    SUBS.append('[sub_resource type="AnimationLibrary" id="library"]\n_data = {\n&"play": SubResource("play")\n}\n')
    NODES.append('[node name="Clock" type="AnimationPlayer" parent="."]\nlibraries = {\n&"": SubResource("library")\n}\nautoplay = &"play"\n')
    title = "".join(w.capitalize() for w in name.split("_"))
    write(ROOT / FX / (name + ".tscn"), "[gd_scene format=3]\n\n" + "\n".join(FILES) + "\n\n" + "\n".join(SUBS) + '\n[node name="%s" type="Node3D"]\n\n' % title + "\n".join(NODES))
    for each in (FILES, SUBS, NODES, TRACKS):
        each.clear()


def sheet():
    """A plate over the whole picture, under the battle's bars and words."""
    shader = file("Shader", FX + "world.gdshader", "world")
    plate = sub("ShaderMaterial", "plate", shader=shader, **{"shader_parameter/veil": "Color(0.7, 0.68, 1, 1)", "shader_parameter/ring_width": 0.1})
    node("Layer", "CanvasLayer", layer=-1)
    node("Plate", "ColorRect", "Layer", material=plate, anchors_preset=15, anchor_right=1.0, anchor_bottom=1.0, grow_horizontal=2, grow_vertical=2, mouse_filter=2)
    return "Layer/Plate:material:shader_parameter/"


VEIL_FROM = STOP - 2
VEIL_END = RUNS + 8


def world():
    p = sheet()
    track(p + "veil_share", VEIL_FROM, (VEIL_FROM, 0), (STOP, 0), (STOP + 15, 0.85), (RUNS, 0.85), (VEIL_END, 0))
    track(p + "edge_dark", VEIL_FROM, (VEIL_FROM, 0), (STOP, 0), (STOP + 15, 0.35), (RUNS, 0.35), (VEIL_END, 0))
    track(p + "negative", VEIL_FROM, (VEIL_FROM, 0), (STOP - 0.5, 0), (STOP, 0.9), (STOP + 3, 0.75), (STOP + 8, 0))
    track(p + "ring_at", VEIL_FROM, (VEIL_FROM, "Vector2(%s, %s)" % RING_1), (LAST - 1, "Vector2(%s, %s)" % RING_2), jump=True)
    track(p + "ring_radius", VEIL_FROM, (VEIL_FROM, 0), (STOP, 0.02), (STOP + 6, 0.5), (STOP + 20, 1.7), (LAST - 1, 0.05), (LAST, 0.08), (LAST + 5, 0.34), (LAST + 18, 0.72))
    track(p + "ring_bend", VEIL_FROM, (VEIL_FROM, 0), (STOP - 0.5, 0), (STOP, 0.07), (STOP + 12, 0.05), (STOP + 20, 0), (LAST - 0.5, 0), (LAST, 0.05), (LAST + 5, 0.035), (LAST + 18, 0))
    scene("world_stands", (VEIL_END - VEIL_FROM) / FPS)


RING_1, RING_2 = (0.42, 0.33), (0.6, 0.47)  # on the picture: the stand's raised hand in shot 3, the last fist in shot 6


def runs():
    p = sheet()
    track(p + "negative", 0, (0, 0.8), (3, 0.6), (6, 0))
    track(p + "white", 0, (0, 0.1), (2, 0.35), (4, 0.95), (7, 0.6), (15, 0))
    track(p + "ring_at", 0, (0, "Vector2(0.5, 0.45)"), jump=True)
    track(p + "ring_radius", 0, (0, 0.05), (8, 0.35), (26, 1.2))
    track(p + "ring_bend", 0, (0, 0.05), (8, 0.045), (26, 0))
    scene("time_runs", 28 / FPS)


def stand_light():
    """The purple light of the stand on his cheek and back; it is there before the stand is. +x = his left, where the stand comes."""
    node("Lamp", "OmniLight3D", transform="Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0.6, 1.75, -0.55)", light_color="Color(0.55, 0.32, 1, 1)", light_energy=0.0, omni_range=2.6, light_specular=0.3)
    track("Lamp:light_energy", SEEN, (SEEN, 0), (LIGHT, 0), (LIGHT + 15, 1.6), (STAND, 2.2), (STAND + 24, 2.8), (-190, 1.9), (STOP, 1.9), (STOP + 6, 0))
    scene("stand_light", (STOP + 8 - SEEN) / FPS)


def face_light():
    """The last shot: the noon sun stands behind the cap, so his face gets a soft light from below the brim. +z = in front of him."""
    node("Lamp", "OmniLight3D", transform="Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, -0.25, 1.3, 0.75)", light_color="Color(1, 0.93, 0.85, 1)", light_energy=0.0, omni_range=1.6, light_specular=0.0)
    track("Lamp:light_energy", CAP, (CAP, 1.6), (ENDS - 6, 1.6), (ENDS, 0))
    scene("face_light", (ENDS - CAP) / FPS)


def smear():
    """One fist's smear, seen from the side. +z = from the enemy to the stand."""
    m = sub("ShaderMaterial", "streaks", shader=file("Shader", FX + "smear.gdshader", "smear"), resource_local_to_scene="true", **{"shader_parameter/share": 1.0, "shader_parameter/seed": 0.0})
    node("Streaks", "MeshInstance3D", mesh=sub("QuadMesh", "square", size="Vector2(1.05, 0.34)"), material_override=m, cast_shadow=0,
         transform="Transform3D(0, 0, 1, 0, 1, 0, -1, 0, 0, 0, 0, 0.55)")  # its x runs along -z, to the enemy
    track("Streaks:material_override:shader_parameter/share", 0, (0, 1.0), (4, 0.8), (6.5, 0))  # gone before the stopped world catches it (7 frames): seven hanging smears hid the last fist
    scene("fist_smear", 24 / FPS)


def blow_light():
    node("Lamp", "OmniLight3D", transform="Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, -0.5, 1.4, 0.7)", light_color="Color(0.8, 0.72, 1, 1)", light_energy=0.0, omni_range=4.0, light_specular=0.4)
    track("Lamp:light_energy", 0, (0, 5.0), (3, 3.0), (7, 0.9), (40, 0))
    scene("blow_light", 40 / FPS)


# ------------------------------------------------------------------ schedules: (card frame, entry)
ACTOR, TARGET, CAMERA_AT = 0, 1, 5


def shown(card, name, seconds, attach, offset=(0, 0, 0)):
    return card, dict(scene=name, seconds="%.4f" % seconds, attach=attach, offset="Vector3(%s, %s, %s)" % offset)


NEAR = 0.34  # the ready-made burst is drawn for the battle's far camera; these hang for a second, three metres away


LASTS = 3.0  # the stopped world catches an effect 0.12 s after its start; the ready-made burst lives 0.15 s, so it would hang there almost gone


def near_burst():
    text = (SHOW / "fx_presets/ink_burst.tres").read_text().replace('id = &"ink_burst"', 'id = &"ink_burst_near"')
    text = re.sub(r"(?m)^life = ([\d.]+)$", lambda m: "life = %.4f" % (float(m[1]) * LASTS), text)
    text = re.sub(r"(?m)^lamp_energy = .*$", "lamp_energy = 0.5", text)  # nine of these lamps hang at once
    write(SHOW / "fx_presets/ink_burst_near.tres", re.sub(r'(script = ExtResource\("look"\)\nid = [^\n]*\n)', r"\g<1>scale = %s\n" % NEAR, text, count=1))


def burst(card, size, palette, weight, offset):
    return card, dict(preset='&"ink_burst_near"', palette='&"%s"' % palette, size='&"%s"' % size, direction='&"auto"', at='"contact"', weight='&"%s"' % weight, on='&"floor"', offset="Vector3(%s, %s, %s)" % offset)


def dust(card, size):
    """Off the ground under the enemy: once as he is thrown, once where he comes down."""
    return card, dict(preset='&"dust_puff"', palette='&"light"', size='&"%s"' % size, direction='&"auto"', at='"contact"', weight='&"heavy"', on='&"floor"')


# where each blow lands on the enemy's body: metres from the height of his fist (up, toward the camera, toward (-) or away from the stand = sideways
# in the picture), so also on a boss of three metres
SPOTS = [(0.24, 0.0, -0.1), (-0.16, 0.06, 0.13), (0.06, -0.05, -0.15), (0.36, 0.05, 0.12), (-0.3, 0.0, -0.05), (0.15, 0.08, 0.16), (-0.05, 0.0, -0.02)]
FIST, FRONT = 1.3, -0.3  # metres over the floor, and from the middle of the enemy toward the stand
SCHEDULES = {
    "jotaro_ultimate_light": (SEEN, [shown(SEEN, "stand_light", (STOP + 8 - SEEN) / FPS, ACTOR)]),
    "jotaro_ultimate_world": (VEIL_FROM, [shown(VEIL_FROM, "world_stands", (VEIL_END - VEIL_FROM) / FPS, CAMERA_AT, (0, 0, -0.5))]),
    "jotaro_ultimate_fists": (FIRST, [burst(FIRST, "M", "ink", "light", (0, FIST, FRONT)), shown(FIRST, "fist_smear", 0.4, TARGET, (0, 1.25, 0.6))]
                              + [e for i, (card, (up, near, along)) in enumerate(zip(BARRAGE, SPOTS))
                                 for e in (burst(card, "M" if i % 3 == 0 else "S", "violet" if i % 2 else "ink", "light", (near, FIST + up, FRONT + along)), shown(card, "fist_smear", 0.4, TARGET, (0.05 + near, 1.25 + up * 0.8, 0.6 - along)))]
                              + [burst(LAST, "XL", "ink", "light", (0, FIST + 0.04, FRONT)), burst(LAST, "L", "violet", "light", (0.1, FIST + 0.04, FRONT)), shown(LAST, "blow_light", 40 / FPS, TARGET)]),
    "jotaro_ultimate_runs": (RUNS, [shown(RUNS, "time_runs", 28 / FPS, CAMERA_AT, (0, 0, -0.5)), dust(RUNS + 6, "L"), dust(RUNS + 30, "M"), shown(CAP, "face_light", (ENDS - CAP) / FPS, ACTOR)]),
}


PICKS_FPS = int(float(re.search(r"(?m)^fps = ([\d.]+)", (SHOW / "fx_picks.tres").read_text())[1]))


def schedules():
    for name, (zero, entries) in SCHEDULES.items():
        scenes = sorted({e["scene"] for _, e in entries if "scene" in e})
        out = ['[gd_resource type="Resource" script_class="FxSchedule" format=3]\n', '[ext_resource type="Script" path="res://game/content_types/fx_schedule.gd" id="schedule"]', '[ext_resource type="Script" path="res://game/content_types/fx_schedule_entry.gd" id="entry"]']
        out += ['[ext_resource type="PackedScene" path="res://%s%s.tscn" id="%s"]' % (FX, s, s) for s in scenes] + [""]
        for i, (card, e) in enumerate(entries):
            rows = {k: ('ExtResource("%s")' % v if k == "scene" else v) for k, v in e.items()}
            if "preset" in e:  # the game works out `start` of a ready-made effect itself, from `at`: without a number all of them come at once
                rows["at"] = '"contact+%d"' % round((card - zero) * PICKS_FPS / FPS) if card > zero else '"contact"'
            out.append('[sub_resource type="Resource" id="e%d"]\nscript = ExtResource("entry")\nstart = %.4f\n%s\n' % (i, (card - zero) / FPS, "\n".join("%s = %s" % p for p in rows.items())))
        out.append('[resource]\nscript = ExtResource("schedule")\nentries = Array[ExtResource("entry")]([%s])\n' % ", ".join('SubResource("e%d")' % i for i in range(len(entries))))
        write(SHOW / ("fx_schedules/%s.tres" % name), "\n".join(out))


# ------------------------------------------------------------------ the light of the stage while he has it
def light():
    write(ROOT / "content/lighting/jotaro_ultimate.tres", '''[gd_resource type="Resource" script_class="LightingPreset" format=3]

[ext_resource type="Script" path="res://game/content_types/lighting_preset.gd" id="1_lp"]

[resource]
script = ExtResource("1_lp")
id = &"jotaro_ultimate"
ambient_color = Color(0.5, 0.52, 0.66, 1)
ambient_energy = 0.55
sky_energy = 0.5
key_color = Color(1, 0.96, 0.92, 1)
key_energy = 1.25
key_angle_degrees = Vector2(-48, -35)
rim_color = Color(0.5, 0.42, 1, 1)
rim_energy = 1.4
rim_angle_degrees = Vector2(-22, 165)
rim_specular = 0.0
exposure = 1.0
agx_white = 16.29
agx_contrast = 1.35
saturation = 1.0
glow_intensity = 0.6
glow_strength = 0.9
glow_bloom = 0.05
glow_hdr_threshold = 1.0
blend_in_seconds = 0.25
blend_out_seconds = 0.3
''')
    base = (SHOW / "mash_ultimate_takeover.tres").read_text()
    for old, new in (("mash_ultimate_takeover", "jotaro_ultimate_takeover"), ("content/lighting/mash_ultimate", "content/lighting/jotaro_ultimate")):
        base = base.replace(old, new)
    # no spotlight, no beam: it is the same battlefield, only quieter; a small front lamp keeps the face readable under the cap
    for field, value in (("spot_energy", "0.0"), ("beam_color", "Color(0.6, 0.6, 1, 0)"), ("pool_color", "Color(0.6, 0.6, 1, 0)"), ("front_light_energy", "0.5"), ("back_light_energy", "0.0"),
                         ("wipe_color", "Color(0.03, 0.02, 0.06, 1)"), ("wipe_edge_color", "Color(0.72, 0.6, 1, 1)")):
        base = re.sub(r"(?m)^%s = .*$" % field, "%s = %s" % (field, value), base)
    write(SHOW / "jotaro_ultimate_takeover.tres", base)


# ------------------------------------------------------------------ the rush voice, cut so that it stops dead with the fists
RUSH_FROM, RUSH_END = -58, -29


def rush_voice():
    source = ROOT / "assets/audio/jotaro/voice/jotaro_ora_rush_01.wav"
    with wave.open(str(source)) as w:
        rate, params = w.getframerate(), w.getparams()
        count = int(rate * (RUSH_END - RUSH_FROM) / FPS)
        data = list(struct.unpack("<%dh" % count, w.readframes(count)))
    fade = int(rate * 0.02)
    for i in range(fade):
        data[-1 - i] = int(data[-1 - i] * i / fade)
    out = source.with_name("jotaro_ora_rush_stop.wav")
    with wave.open(str(out), "wb") as w:
        w.setparams(params)
        w.writeframes(struct.pack("<%dh" % count, *data))
    print("wrote", out.relative_to(ROOT), round(count / rate, 2), "s")
    sounds = ROOT / "content/audio/sounds/jotaro.tres"
    text = sounds.read_text()
    if "vo_jotaro_vo_ora_rush_stop" not in text:
        text = text.replace("[resource]\n", '[sub_resource type="Resource" id="vo_jotaro_vo_ora_rush_stop"]\nscript = ExtResource("2_ent")\nkey = &"jotaro_vo_ora_rush_stop"\npath = "res://assets/audio/jotaro/voice/jotaro_ora_rush_stop.wav"\nvolume_db = -1.0\npriority = 2\nbus = &"Voice"\npitch_random = 0.0\n\n[resource]\n', 1)
        text = text.replace('SubResource("vo_jotaro_vo_ora_rush")', 'SubResource("vo_jotaro_vo_ora_rush"), SubResource("vo_jotaro_vo_ora_rush_stop")')
        sounds.write_text(text)
    words = ROOT / "content/audio/subtitles/jotaro.tres"
    text = words.read_text()
    if "vo_jotaro_vo_ora_rush_stop" not in text:
        text = text.replace("[resource]\n", '[sub_resource type="Resource" id="vo_jotaro_vo_ora_rush_stop"]\nscript = ExtResource("2_ent")\nkey = &"jotaro_vo_ora_rush_stop"\nspeaker = "Jotaro"\ncolor = Color(0.45, 0.62, 0.95, 1)\nlines = {\n"jotaro_ora_rush_stop": "Ora ora ora ora!"\n}\n\n[resource]\n', 1)
        text = text.replace('SubResource("vo_jotaro_vo_ora_rush")', 'SubResource("vo_jotaro_vo_ora_rush"), SubResource("vo_jotaro_vo_ora_rush_stop")')
        words.write_text(text)


# ------------------------------------------------------------------ the timeline
MOVE, EACH, LAST_HIT, FIRST_HIT = 0, 1, 2, 3
name = lambda n: 'name = &"%s"' % n
face = lambda n, look, cut="true": 'name = &"%s"\ncut = %s\nlook = &"%s"' % (n, cut, look)
gust = lambda way, amount, frames, who=1: 'name = &"%s"\namount = %s\nwho = %d\nframes = %d' % (way, amount, who, frames // 2)
half = lambda card: ("%.1f" % ((card - FIRST) / 2)).replace(".0", "")  # companion lines count 30 a second from the first hit
ALLIES = "who = 0\nallies = true"
STAND_LINES = ["%s stay home" % half(STAND), "%s stay home clip StarPlatinum_TheWorld" % half(HAND), "%s rush front_of_target 2.2" % half(-131), "%s go front_of_target 1.25" % half(-130),
               "%s stay front_of_target 1.25" % half(-100), "%s>%s go home" % (half(DRAWS_BACK), half(STAND_HOME))]
CUES = [
    (BEGIN, "takeover", MOVE, ""), (BEGIN, "music", MOVE, name("out") + '\nframes = %d\npath = PackedStringArray("fade 0.5", "back 0.3")' % ((RUNS - BEGIN) // 2)),
    (BEGIN, "clip", MOVE, name("custom/Jotaro_Ultimate_TheWorld")),
    (SEEN, "camera_move", MOVE, name("jotaro_ult")), (SEEN, "hide", MOVE, ALLIES), (SEEN, "fx_schedule", MOVE, name("jotaro_ultimate_light")),
    (SEEN, "face", MOVE, face("focused", "down")), (EYES_UP, "face", MOVE, face("focused", "target", "false")), (SEEN + 4, "sfx", MOVE, name("jotaro_vo_star_platinum")), (SEEN + 10, "gust", MOVE, gust("toward", 0.8, 60)),
    (-268, "sfx", MOVE, name("jotaro_time_stop_build")), (-241, "face", MOVE, face("neutral", "target")),
    (STAND, "companion", MOVE, "path = PackedStringArray(%s)" % ", ".join('"%s"' % s for s in STAND_LINES)), (STAND, "sfx", MOVE, name("jotaro_stand_appear")), (STAND + 6, "gust", MOVE, gust("away", 1.1, 40)),
    (-208, "sfx", MOVE, name("jotaro_vo_the_world")), (-184, "sfx", MOVE, name("jotaro_arm_move")),
    (VEIL_FROM, "fx_schedule", MOVE, name("jotaro_ultimate_world")), (STOP, "world_stop", MOVE, name("start") + "\nholds_hits = true"), (STOP, "sfx", MOVE, name("jotaro_time_stop_hit")), (STOP + 20, "sfx", MOVE, name("jotaro_stopped_world_tone")),
    (-130, "camera_move", MOVE, name("jotaro_ult_fists")), (-128, "sfx", MOVE, name("jotaro_arm_move")), (-80, "sfx", MOVE, name("swing_heavy")),
    # from the first hit on, everything hangs on one clock
    (FIRST, "number", EACH, name("one")), (FIRST, "flash", EACH, ""),
    (FIRST, "fx_schedule", FIRST_HIT, name("jotaro_ultimate_fists")), (FIRST, "sfx", FIRST_HIT, name("jotaro_punch_3")), (FIRST, "sfx", FIRST_HIT, name("jotaro_punch_2")),
    (RUSH_FROM, "sfx", FIRST_HIT, name("jotaro_vo_ora_rush_stop")),
    *[(card, "sfx", FIRST_HIT, name("jotaro_punch_1" if i % 2 else "jotaro_punch_2")) for i, card in enumerate(BARRAGE)],
    (LAST - 3, "sfx", FIRST_HIT, name("swing_heavy")), (LAST, "sfx", FIRST_HIT, name("jotaro_punch_3")), (LAST, "sfx", FIRST_HIT, name("hit_heavy")), (LAST, "sfx", FIRST_HIT, name("jotaro_time_stop_hit")),
    # time runs on
    (RUNS, "camera_move", LAST_HIT, name("jotaro_ult_runs")), (RUNS, "world_stop", LAST_HIT, name("end")), (RUNS, "lights_up", FIRST_HIT, ""), (RUNS, "fx_schedule", LAST_HIT, name("jotaro_ultimate_runs")),
    (RUNS, "show", LAST_HIT, ALLIES), (RUNS, "sfx", LAST_HIT, name("jotaro_time_resume")), (RUNS, "sfx", LAST_HIT, name("hit_heavy_body")), (RUNS, "sfx", LAST_HIT, name("jotaro_punch_3")),
    (RUNS, "react", LAST_HIT, name("launch")), (RUNS, "path", LAST_HIT, 'path = PackedStringArray("7 up 1.5 away 2.2 rise", "15 away 4.4 fall", "20 away 4.9", "34 home in_out")'),
    (RUNS + 36, "react", LAST_HIT, name("get_up")), (RUNS, "gust", LAST_HIT, gust("away", 1.2, 40)), (CAP, "camera_move", LAST_HIT, name("jotaro_ult_cap")), (CAP, "face", LAST_HIT, face("neutral", "target")),
    (ENDS, "return", LAST_HIT, ""), (ENDS, "camera_shot", LAST_HIT, name("idle")),
]
BEATS = [("stare", BEGIN, -240), ("declaration", -240, -180), ("time_stops", -180, -130), ("first_strike", -130, FIRST), ("contact", FIRST, FIRST), ("barrage", FIRST, -30), ("last_blow", -30, RUNS), ("time_runs", RUNS, 121)]
COLORS = ["0.35, 0.5, 0.9", "0.9, 0.55, 0.2", "0.2, 0.75, 0.85", "0.9, 0.25, 0.25", "0.6, 0.35, 0.8", "0.35, 0.75, 0.4"]


def timeline():
    out = ['[gd_resource type="Resource" script_class="MoveTimeline" format=3]\n']
    out += ['[ext_resource type="Script" path="res://game/content_types/%s.gd" id="%d"]' % (s, i) for i, s in enumerate(["move_timeline", "timeline_beat", "timeline_cue"], 1)] + [""]
    for i, (n, a, b) in enumerate(BEATS):
        out.append('[sub_resource type="Resource" id="beat_%d"]\nscript = ExtResource("2")\nname = &"%s"\nstart_frame = %d\nend_frame = %d\ncolor = Color(%s, 1)\n' % (i, n, (a - BEGIN) // 2, (b - BEGIN) // 2, COLORS[i % 6]))
    cues = sorted(CUES, key=lambda c: c[0])
    for i, (card, kind, scope, extra) in enumerate(cues):
        frame = card - LATE if scope == LAST_HIT else card - FIRST
        out.append('[sub_resource type="Resource" id="cue_%d"]\nscript = ExtResource("3")\nframe = %d\nkind = &"%s"\nscope = %d\n%s' % (i, frame // 2, kind, scope, extra + "\n" if extra else ""))
    refs = lambda word, n: ", ".join('SubResource("%s_%d")' % (word, i) for i in range(n))
    out.append('[resource]\nscript = ExtResource("1")\nid = &"jotaro_ultimate"\nfps = %d\ncontact_frame = %d\nfallback_hit_gap_frames = %d\nhits_in_turn = true\nhits_in_rounds = true\nno_impact_drawing = true\nbeats = Array[ExtResource("2")]([%s])\ncues = Array[ExtResource("3")]([%s])\n'
               % (TIMELINE_FPS, (FIRST - BEGIN) // 2, GAP, refs("beat", len(BEATS)), refs("cue", len(cues))))
    write(SHOW / "timelines/jotaro_ultimate.tres", "\n".join(out))


def skin():
    path = ROOT / "content/skins/jotaro_default.tres"
    text = path.read_text()
    text = text.replace('&"jotaro_ultimate": [&"imported/Shared_mydei_ultimate"]', '&"jotaro_ultimate": [&"custom/Jotaro_Ultimate_TheWorld"]')
    if "jotaro_ultimate_takeover" not in text:
        text = text.replace("\n[resource]\n", '[ext_resource type="Resource" path="res://content/presentation/jotaro_ultimate_takeover.tres" id="takeover"]\n\n[resource]\n', 1)
        text = text.replace('companion = ExtResource("stand")\n', 'companion = ExtResource("stand")\nultimate_takeover = ExtResource("takeover")\n', 1)
    path.write_text(text)


camera()
world()
runs()
stand_light()
face_light()
smear()
blow_light()
near_burst()
schedules()
light()
rush_voice()
timeline()
skin()

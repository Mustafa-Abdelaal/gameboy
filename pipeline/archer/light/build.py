"""Archer's light attack: every time of the move in one place. Run from the repo root: python3 pipeline/archer/light/build.py
Writes the timeline, the enemy shot of the camera, the effect schedule, the sky's end and the paths of the thrown swords.
The body (Ani_PassiveSkill) and the camera up to CUT (archer_passiveskill.tres) are Star Rail's own; the track only gets back the way his
hips travel, which our import leaves out (see TRAVEL)."""
import math
import re
from pathlib import Path

P = Path("content/presentation")
FX = P / "archer_light_fx"
FPS = 60

# --- seconds since the move began (= seconds of the clip) ---
THROW = 0.55    # the swords leave the hands
CUT = 1.217     # Star Rail's camera ends, the enemy shot begins
HIT_1 = 1.367   # the first sword goes through the enemy
HIT_2 = 1.55    # the cross bursts
END = 2.0       # the camera goes home

# --- the swords as the lens sees them, read off Star Rail's own film: (film second, x, y, width) in a 400 x 225 picture ---
FILM = 0.135    # the film starts this much into the clip
FOV = 26.5
SCALE = 1.6
SEEN = 1.4      # metres across a spinning sword of that scale, with its light
LEFT = [(0.684, 172, 103, 53), (0.701, 150, 104, 50), (0.734, 115, 100, 50), (0.767, 92, 97, 52), (0.801, 80, 93, 56), (0.834, 62, 86, 66),
        (0.901, 50, 76, 78), (1.001, 48, 74, 86), (1.101, 52, 67, 96), (1.201, 62, 60, 125), (1.268, 72, 54, 170), (1.301, 98, 56, 220), (1.335, 140, 78, 400), (1.354, 170, 95, 800)]
RIGHT = [(0.684, 226, 112, 53), (0.701, 245, 118, 50), (0.734, 272, 123, 50), (0.767, 290, 128, 52), (0.801, 303, 133, 56), (0.834, 320, 143, 66),
         (0.901, 338, 147, 78), (1.001, 352, 149, 86), (1.101, 350, 151, 96), (1.201, 344, 155, 125), (1.268, 306, 152, 170), (1.301, 296, 148, 220), (1.335, 272, 144, 400), (1.354, 240, 135, 800)]
GHOSTS = 14     # copies of the sword itself behind it, each fainter: its afterimage
GHOST_STEP = 7.0  # degrees between them: wider and the copies read as petals


def script(path, i):
    return f'[ext_resource type="Script" path="res://game/content_types/{path}.gd" id="{i}"]\n'


def resource(name, ext, subs, tail):
    return f'[gd_resource type="Resource" script_class="{name}" format=3]\n\n' + "".join(ext) + "\n" + "".join(subs) + "[resource]\n" + tail


def refs(name, n):
    return ", ".join(f'SubResource("{name}_{i}")' for i in range(n))


def basis(x, y, z, at=(0, 0, 0)):
    """Transform3D as a scene file writes it: row by row."""
    return "Transform3D(" + ", ".join(f"{v:.4f}" for v in (x[0], y[0], z[0], x[1], y[1], z[1], x[2], y[2], z[2], *at)) + ")"


def track(i, path, times, values):
    return (f'tracks/{i}/type = "value"\ntracks/{i}/imported = false\ntracks/{i}/enabled = true\ntracks/{i}/path = NodePath("{path}")\n'
            f'tracks/{i}/interp = 1\ntracks/{i}/loop_wrap = false\ntracks/{i}/keys = {{\n"times": PackedFloat32Array({", ".join(f"{t:.4f}" for t in times)}),\n'
            f'"transitions": PackedFloat32Array({", ".join("1" for _ in times)}),\n"update": 0,\n"values": [{", ".join(values)}]\n}}\n')


def far_swords():
    """The two swords from the hands to the lens. They hang on the camera, so they sit where Star Rail's film shows them whichever
    place Archer stands in (a path measured from him to the enemy changes by half with the places)."""
    out = "[gd_scene format=3]\n\n" + "".join(f'[ext_resource type="PackedScene" path="res://assets/weapons/twin_blades/{w}.tscn" id="{w}"]\n' for w in ("bakuya", "kanshou"))
    out += '[ext_resource type="Script" path="res://game/battle/gravity_fx.gd" id="fx"]\n[ext_resource type="Resource" path="res://content/presentation/archer_light_fx/sword_light.tres" id="light"]\n'
    out += '[ext_resource type="Script" path="res://game/battle/scene_fx.gd" id="sparks_fx"]\n[ext_resource type="Resource" path="res://content/presentation/archer_light_fx/trail_sparks.tres" id="sparks"]\n\n'
    for g in range(GHOSTS):
        k = 0.3 * (1 - g / GHOSTS) ** 1.3
        out += (f'[sub_resource type="StandardMaterial3D" id="ghost_{g}"]\ntransparency = 1\nblend_mode = 1\nshading_mode = 0\ncull_mode = 2\ndepth_draw_mode = 2\n'
                f"albedo_color = Color({0.12 * k:.4f}, {0.6 * k:.4f}, {1.3 * k:.4f}, 1)\n\n")
    out += '[sub_resource type="StandardMaterial3D" id="shine"]\ntransparency = 1\nblend_mode = 1\nshading_mode = 0\nalbedo_color = Color(0.03, 0.26, 0.85, 1)\n\n'
    tracks, nodes = "", ""
    seconds = LEFT[-1][0] - FILM - THROW
    for n, (name, weapon, keys, way) in enumerate((("Left", "bakuya", LEFT, 1), ("Right", "kanshou", RIGHT, -1))):
        half = math.tan(math.radians(FOV / 2)) / 112.5
        where = []
        for t, x, y, width in keys:
            d = SEEN / (width * half)
            where.append(f"Vector3({(x - 200) * half * d:.3f}, {(112.5 - y) * half * d:.3f}, {-d:.3f})")
        times = [max(t - FILM - THROW, 0.0) for t, *_ in keys]
        tracks += track(2 * n, f"{name}:position", times, where)
        tracks += track(2 * n + 1, f"{name}/Tilt/Spin:rotation", [0, seconds], ["Vector3(0, 0, 0)", f"Vector3(0, 0, {way * math.tau * 3.6 * seconds:.4f})"])
        nodes += f'[node name="{name}" type="Node3D" parent="."]\ntransform = {basis((1, 0, 0), (0, 1, 0), (0, 0, 1))}\n\n'
        nodes += f'[node name="Tilt" type="Node3D" parent="{name}"]\nrotation_degrees = Vector3(-62, 0, -14)\n\n[node name="Spin" type="Node3D" parent="{name}/Tilt"]\n\n'
        for g in range(-1, GHOSTS):
            # the blade lies flat in the disc it spins in: its length (Y) stays, its thin side (X) looks out of the disc
            a = math.radians(-way * GHOST_STEP * (g + 1))
            turn = lambda v: (v[0] * math.cos(a) - v[1] * math.sin(a), v[0] * math.sin(a) + v[1] * math.cos(a), v[2])
            x, y, z = (tuple(SCALE * c for c in turn(v)) for v in ((0, 0, -1), (0, 1, 0), (1, 0, 0)))
            at = tuple(-0.264 * y[i] - 0.021 * z[i] for i in range(3))
            node = "Sword" if g < 0 else f"Ghost{g}"
            nodes += f'[node name="{node}" parent="{name}/Tilt/Spin" instance=ExtResource("{weapon}")]\ntransform = {basis(x, y, z, at)}\n\n'
            look = 'material_overlay = SubResource("shine")' if g < 0 else f'material_override = SubResource("ghost_{g}")'
            nodes += f'[node name="{weapon}" parent="{name}/Tilt/Spin/{node}/Blade" index="0"]\n{look}\ncast_shadow = 0\n\n'
        ahead = (-0.92, 0.25, 0.3) if way > 0 else (0.92, -0.25, 0.3)
        size = math.sqrt(sum(c * c for c in ahead))
        ahead = tuple(c / size for c in ahead)
        side = (-ahead[2] / math.hypot(ahead[0], ahead[2]), 0, ahead[0] / math.hypot(ahead[0], ahead[2]))
        up = (side[1] * ahead[2] - side[2] * ahead[1], side[2] * ahead[0] - side[0] * ahead[2], side[0] * ahead[1] - side[1] * ahead[0])
        nodes += f'[node name="Light" type="Node3D" parent="{name}"]\ntransform = {basis(ahead, up, side)}\nscript = ExtResource("fx")\nlook = ExtResource("light")\n\n'
        nodes += f'[node name="Sparks" type="Node3D" parent="{name}"]\nscript = ExtResource("sparks_fx")\nlook = ExtResource("sparks")\n\n'
    out += f'[sub_resource type="Animation" id="play"]\nresource_name = "play"\nlength = {seconds:.4f}\n{tracks}\n[sub_resource type="AnimationLibrary" id="library"]\n_data = {{\n&"play": SubResource("play")\n}}\n\n'
    out += f'[node name="ArcherLightSwordsFar" type="Node3D"]\nmetadata/warm_up = true\n\n{nodes}[node name="Player" type="AnimationPlayer" parent="."]\nlibraries = {{\n&"": SubResource("library")\n}}\nautoplay = &"play"\n'
    (FX / "swords_far.tscn").write_text(out)


# --- where his hips stand in Star Rail's clip, metres to the side and forward, at its start and its end. The import (--no-root-motion)
# takes out the straight slide between the two, which put his face 0.3 m too close to the lens ---
TRAVEL = ((-0.0127, -0.295), (-0.1096, -0.0061))
CLIP_SECONDS = 2.7167


def travel():
    path = P / "camera/tracks/hsr/archer_passiveskill.tres"
    t = path.read_text()
    frames = len(re.search(r"rolls = PackedFloat32Array\((.*?)\)", t).group(1).split(","))
    at = [[a + (b - a) * i / FPS / CLIP_SECONDS for a, b in zip(*TRAVEL)] for i in range(frames)]
    line = "body_offsets = PackedVector3Array(" + ", ".join(f"{x:.5f}, 0, {z:.5f}" for x, z in at) + ")\nbody_cuts = true\n"
    path.write_text(re.sub(r"body_offsets = .*\n|body_cuts = .*\n", "", t).rstrip("\n") + "\n" + line)


# --- the same swords in the enemy shot: (second, share of the way to the enemy, metres to the right, height) ---
RUSH = {
    "rush_first": [(CUT - 0.08, 0.56, -2.3, 2.7), (CUT, 0.7, -1.5, 2.2), (HIT_1 - 0.06, 0.85, -0.9, 1.75), (HIT_1, 1, 0, 1.2), (HIT_1 + 0.09, 1.16, 1.7, 0.5), (HIT_1 + 0.18, 1.27, 3.2, 0.1)],
    "rush_second": [(HIT_1 + 0.01, 0.67, 0.1, 2.3), (HIT_1 + 0.07, 0.8, 0.35, 2), (HIT_2 - 0.05, 1, 0, 1.2), (HIT_2 + 0.03, 1.14, -1.6, 0.5), (HIT_2 + 0.11, 1.25, -3, 0.1)],
}


def rush_swords():
    path = FX / "swords.tres"
    t = path.read_text()
    for name, keys in RUSH.items():
        line = ", ".join("Vector4(%.3f, %g, %g, %g)" % k for k in keys)
        t, n = re.subn(r'(id="%s"\]\n(?:(?!\n\[).)*?\nkeys = Array\[Vector4\]\()\[.*?\]' % name, lambda m: m.group(1) + f"[{line}]", t, flags=re.S)
        assert n == 1, name
    t = re.sub(r'\[sub_resource type="Resource" id="(right|left)"\]\n.*?\n\n', "", t, flags=re.S).replace('SubResource("right"), SubResource("left"), ', "")
    t = t.replace('[ext_resource type="Resource" path="res://content/presentation/archer_light_fx/sword_light.tres" id="light"]\n', "")
    path.write_text(t)


# --- effects: (scene, start, seconds, attach, extra lines). Attach 0 = him, 5 = the camera ---
AT_ENEMY = "offset = Vector3(0, 1.15, 0)\nfly_seconds = 0.001\nfly_to = Vector3(0, 1.15, 0)"
ENTRIES = [("night", 0.42, CUT - 0.42, 0, "face_enemies = true"), ("swords_far", THROW - 1 / FPS, CUT - THROW + 1 / FPS, 5, ""), ("swords", 0, HIT_2 + 0.2, 0, ""),
           ("cut", HIT_1, 0.4, 0, AT_ENEMY), ("cross", HIT_2 - 0.055, 0.6, 0, AT_ENEMY)]

# --- ready-made presets (content/presentation/fx_presets): (preset, palette, size, at, bone or ""). "contact-80" = 80 frames before the first blow
BOTH_HANDS = ("RightHand", "LeftHand")
PRESETS = [("charge_snap", "azure", "S", "contact-80", hand) for hand in BOTH_HANDS]
PRESETS += [("release_burst", "azure", "L", "contact-49", hand) for hand in BOTH_HANDS]  # the throw
PRESETS += [("load_glow", "azure", "M", "contact-81", "Head")]  # his face turns bluer while the energy loads
PRESETS += [("after_dots", "azure", "M", "contact+11", "")]  # thin dots that carry on after the second hit


def preset_entry(i, preset, palette, size, at, bone):
    return (f'[sub_resource type="Resource" id="p_{i}"]\nscript = ExtResource("entry")\npreset = &"{preset}"\npalette = &"{palette}"\nsize = &"{size}"\n'
            f'at = "{at}"\n' + (f'bone = &"{bone}"\n' if bone else "") + "\n")


def schedule():
    ext = [script("fx_schedule", "schedule"), script("fx_schedule_entry", "entry")]
    ext += [f'[ext_resource type="PackedScene" path="res://{FX}/{e[0]}.tscn" id="{e[0]}"]\n' for e in ENTRIES]
    ext += ['[ext_resource type="Resource" path="res://content/presentation/backdrops/archer_light.tres" id="backdrop"]\n']
    subs = [f'[sub_resource type="Resource" id="e_{i}"]\nscript = ExtResource("entry")\nscene = ExtResource("{n}")\nstart = {at:.3f}\nseconds = {s:.3f}\nattach = {a}\n' + (x + "\n" if x else "") + "\n"
            for i, (n, at, s, a, x) in enumerate(ENTRIES)]
    subs += [preset_entry(i, *p) for i, p in enumerate(PRESETS)]
    tail = f'script = ExtResource("schedule")\nentries = Array[ExtResource("entry")]([{refs("e", len(ENTRIES))}, {refs("p", len(PRESETS))}])\nbackdrop = ExtResource("backdrop")\n'
    (P / "fx_schedules/archer_light.tres").write_text(resource("FxSchedule", ext, subs, tail))
    path = P / "backdrops/archer_light.tres"
    path.write_text(re.sub(r"\nend = [\d.]+", f"\nend = {END:.3f}", path.read_text()))


# --- the enemy shot, from CUT: (second, back, side, height) ---
SHOT = [(CUT, -5.1, 0.95, 1.92), (HIT_1, -4.65, 0.76, 1.76), (END + 0.4, -4.15, 0.5, 1.62)]


def camera():
    subs = [f'[sub_resource type="Resource" id="key_{i}"]\nscript = ExtResource("2")\nframe = {round((t - CUT) * FPS)}\nanchor = 1\nlook_at = 0\nback = {b}\nside = {s}\nheight = {h}\n'
            f"look_height = 1.45\nfov = 48.0\nease = 5\nsize_from = 1\n\n" for i, (t, b, s, h) in enumerate(SHOT)]
    tail = f'script = ExtResource("1")\nfps = {FPS}\nkeys = Array[ExtResource("2")]([{refs("key", len(SHOT))}])\nheroes_only = true\nhides_tags = true\nflows = true\n'
    (P / "camera/moves/archer_light.tres").write_text(resource("CameraMove", [script("camera_move", 1), script("camera_key", 2)], subs, tail))


# --- timeline: (second, kind, scope, extra lines). Scope 0 = the opening, 1 = each hit, 2 = the last hit. The first blow lands when
# the last opening cue is over, so one of them (the wind) stands exactly on HIT_1 ---
CLIP = "imported/Ani_PassiveSkill"
CUES = [
    (0, "clip", 0, f'name = &"{CLIP}"'), (0, "blade", 0, 'name = &"trace"\nwho = 1\nframes = 2'), (0, "hide", 0, ""),
    (0, "camera_move", 0, 'name = &"archer_light"'), (0, "fx_schedule", 0, 'name = &"archer_light"'),
    # the air round him lights blue while the energy loads (place 1 = on him), and dies after the throw
    (1 / FPS, "light", 0, 'name = &"azure"\namount = 1.4\nplace = 1\npath = PackedStringArray("in 30", "hold 4", "out 16")'),
    (THROW - 0.05, "sfx", 0, 'name = &"swing"'), (THROW + 1 / FPS, "blade", 0, 'name = &"leave"\nwho = 1\nframes = 1'),
    (CUT - 2 / FPS, "show", 0, ""), (HIT_1 - 0.1, "sfx", 0, 'name = &"swing"'), (HIT_1, "gust", 0, 'name = &"away"\namount = 0.6\nframes = 32\nwho = 1'),
    (HIT_1, "number", 1, ""),
    (HIT_1, "light", 1, 'name = &"azure"\namount = 0.9\npath = PackedStringArray("in 3", "hold 6", "out 14")'), (HIT_1, "sfx", 1, ""), (HIT_1, "flash", 1, "amount = 0.3"), (HIT_1, "hitstop", 1, "amount = 0.7"), (HIT_1, "shake", 1, ""),
    (END, "camera_shot", 2, 'name = &"idle"'),
]
BEATS = [("face", 0, 0.45), ("throw", 0.45, THROW), ("flight", THROW, CUT), ("close", CUT, HIT_1), ("cross", HIT_1, HIT_2), ("burst", HIT_2, END)]


def timeline():
    f = lambda s: round(s * FPS)
    subs = [f'[sub_resource type="Resource" id="beat_{i}"]\nscript = ExtResource("2")\nname = &"{n}"\nstart_frame = {f(a)}\nend_frame = {f(b)}\n\n' for i, (n, a, b) in enumerate(BEATS)]
    for i, (s, kind, scope, extra) in enumerate(CUES):
        subs.append(f'[sub_resource type="Resource" id="cue_{i}"]\nscript = ExtResource("3")\nframe = {f(s) - f(HIT_2 if scope == 2 else HIT_1)}\nkind = &"{kind}"\nscope = {scope}\n' + (extra + "\n" if extra else "") + "\n")
    tail = (f'script = ExtResource("1")\nid = &"archer_light"\nfps = {FPS}\ncontact_frame = {f(HIT_1)}\nfallback_hit_gap_frames = {f(HIT_2) - f(HIT_1)}\none_clip = true\nno_impact_drawing = true\n'
            f'hits_in_turn = true\nhits_in_rounds = true\nbeats = Array[ExtResource("2")]([{refs("beat", len(BEATS))}])\ncues = Array[ExtResource("3")]([{refs("cue", len(CUES))}])\n')
    (P / "timelines/archer_light.tres").write_text(resource("MoveTimeline", [script("move_timeline", 1), script("timeline_beat", 2), script("timeline_cue", 3)], subs, tail))


if __name__ == "__main__":
    travel()
    far_swords()
    rush_swords()
    schedule()
    camera()
    timeline()

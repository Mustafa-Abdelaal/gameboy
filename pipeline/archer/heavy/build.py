"""Writes every time of Archer's heavy attack into its game files: body keys, cameras, effects, sky, bow and timeline.
Run from the repo's top folder: python3 pipeline/archer/heavy/build.py , then overlay_clip.gd if BODY changed.
All times are game seconds since the move began; see shot-table.md."""
import json
import re
from pathlib import Path

P = Path("content/presentation")
FX = Path("assets/effects/archer/heavy")
FPS = 60
SIDE, WIDE = 0.80, 1.20            # cuts while he draws
R = 1.95                           # the string is let go
RIDE = 2.37                        # cut to the flying arrow
C = round(2.78 * FPS) / FPS        # it goes into the enemy
INK = 3.00                         # the white and black picture
B = round(3.08 * FPS) / FPS        # the world behind him goes up
W = 3.17                           # the wind reaches Archer
CALM, NIGHT_ENDS, SKY_BACK = 4.05, 4.15, 0.75
HOME = 4.50                        # camera starts home
END = 5.0

# --- body: what is laid over Star Rail's clip (see overlay_clip.gd) ------------------------------------------------
BODY = {
    "time": [(0, 0.0, ""), (0.42, 0.86, ""), (0.80, 1.03, "in_out"), (R, 1.235, ""), (R + 0.05, 1.30, ""), (3.85, 1.345, ""), (4.35, 1.70, "in_out"), (END, 2.0, "")],
    "Hips_pos": [(0, 0, 0, 0, ""), (0.38, 0, 0.02, 0.05, "out"), (0.80, 0, -0.06, -0.10, "in_out"), (R - 0.10, 0.0, -0.10, -0.14, "in_out"), (R, 0, -0.13, -0.16, "in"),
                 (R + 0.07, 0, -0.05, -0.30, "out"), (R + 0.16, 0, -0.07, -0.33, "out"), (2.50, 0, -0.15, -0.25, "in_out"), (C, 0, -0.20, -0.22, ""), (W, 0, -0.23, -0.18, ""),
                 (W + 0.09, 0, -0.14, -0.38, "out"), (3.75, 0, -0.24, -0.28, "in_out"), (4.05, 0, -0.20, -0.27, ""), (4.50, 0, 0, 0, "in_out")],
    "Hips_turn": [(0, 0, 0, 0, ""), (0.80, 0, -5, 0, "in_out"), (R, -2, -9, 0, ""), (R + 0.08, -9, 12, 0, "out"), (2.50, 2, 6, 0, "in_out"), (W, 2, 6, 0, ""), (W + 0.1, -7, 12, 0, "out"),
                  (3.75, 4, 8, 0, "in_out"), (4.05, 3, 6, 0, ""), (4.50, 0, 0, 0, "in_out")],
    "Trunk": [(0, 0, 0, 0, ""), (0.38, -9, 0, 0, "out"), (0.80, -4, -6, 0, "in_out"), (R - 0.10, -11, -10, 0, "in_out"), (R, -14, -12, 0, "in"), (R + 0.07, -34, 14, 0, "out"),
              (R + 0.18, -31, 16, 0, "out"), (2.50, 14, 8, 0, "in_out"), (C, 20, 8, 0, ""), (W, 24, 8, 0, ""), (W + 0.09, -20, 14, 0, "out"), (3.72, 22, 6, 0, "in_out"),
              (4.05, 17, 4, 0, ""), (4.50, 0, 0, 0, "in_out")],
    "Head": [(0, 0, 0, 0, ""), (0.38, -8, 0, 0, "out"), (0.80, 0, 0, 0, "in_out"), (R, 4, 0, 0, ""), (R + 0.08, -10, 0, 0, "out"), (2.5, 2, 0, 0, "in_out"), (W + 0.09, -8, 8, 0, "out"),
             (3.72, 6, 0, 0, "in_out"), (4.5, 0, 0, 0, "in_out")],
    "LeftHand": [(0, 0.05, 0.10, -0.25, ""), (0.34, 0.30, 0.40, -0.40, "out"), (0.46, 0.31, 0.41, -0.41, ""), (0.80, 0, -0.02, 0.03, "in_out"), (R, 0, -0.02, 0.05, ""),
                 (R + 0.07, 0.0, 0.42, -0.16, "out"), (R + 0.18, 0.02, 0.38, -0.12, "out"), (2.55, -0.26, 0.12, 0.22, "in_out"), (W, -0.28, 0.12, 0.22, ""), (W + 0.10, -0.26, 0.24, 0.08, "out"),
                 (3.80, -0.32, 0.04, 0.28, "in_out"), (4.10, -0.16, 0, 0.10, ""), (4.50, 0, 0, 0, "in_out")],
    "RightHand": [(0, 0.12, 0.15, 0.20, ""), (0.34, -0.08, 0.46, 0.16, "out"), (0.46, -0.08, 0.47, 0.15, ""), (0.80, 0, -0.02, -0.10, "in_out"), (R - 0.10, 0, -0.02, -0.18, ""), (R, 0, -0.02, -0.22, "in"),
                  (R + 0.06, -0.38, 0.10, -0.28, "out"), (R + 0.18, -0.42, -0.02, -0.30, "out"), (2.55, -0.26, -0.30, -0.18, "in_out"), (W, -0.26, -0.32, -0.16, ""),
                  (W + 0.10, -0.40, 0.05, -0.26, "out"), (3.80, -0.22, -0.36, -0.08, "in_out"), (4.10, -0.18, -0.34, -0.05, ""), (4.50, 0, 0, 0, "in_out")],
    "LeftFoot": [(0, 0, 0, 0, ""), (R, 0, 0, 0, ""), (R + 0.05, 0, 0.03, 0, "out"), (R + 0.30, 0, 0, -0.05, "in"), (4.10, 0, 0, -0.05, ""), (4.45, 0, 0, 0, "in_out")],
    "RightFoot": [(0, 0, 0, 0, ""), (0.55, 0, 0, 0, ""), (0.68, 0, 0.05, -0.05, "out"), (0.80, 0, 0, -0.08, "in"), (R, 0, 0, -0.08, ""), (R + 0.32, -0.20, 0, -0.32, "out"), (W, -0.20, 0, -0.32, ""),
                  (W + 0.26, -0.22, 0, -0.44, "out"), (4.10, -0.22, 0, -0.44, ""), (4.28, -0.10, 0.06, -0.24, "in_out"), (4.46, 0, 0, 0, "in_out")],
    "Tremble": [(0, 0, ""), (0.82, 0, ""), (WIDE, 0.003, ""), (R - 0.05, 0.012, "in"), (R, 0.014, ""), (R + 0.02, 0, ""), (W, 0, ""), (W + 0.1, 0.007, ""), (3.9, 0.002, ""), (4.1, 0, "")],
}
CLIP = {"model": "res://assets/characters/archer/archer_model.tscn", "from": "res://assets/characters/archer/archer_imported.res", "clip": "Ani_Skill02",
        "into": "res://assets/characters/archer/archer_anims.res", "name": "Archer_Heavy_Shot", "seconds": 4.75, "keys": BODY}

# --- camera: (second, back, side, height, look height, share, fov, roll, place x, place y); a cut = the same second twice ---
FACE, BODY_, FAR = dict(from_head=True), {}, {}
CAMERA = [
    (0.00, -1.42, 0.20, -0.16, 0.0, 0, 33, -5, -0.10, 0.06, FACE), (0.44, -1.10, 0.14, -0.12, 0.0, 0, 31, -4, -0.10, 0.08, FACE), (SIDE, -0.96, 0.20, -0.10, -0.04, 0, 30, -1, -0.14, 0.12, FACE),
    (SIDE, -1.42, 1.27, 0.02, -0.16, 0, 36, -3, -0.40, 0.20, FACE), (WIDE, -1.15, 1.00, 0.00, -0.14, 0, 30, -4, -0.40, 0.20, FACE),
    (WIDE, -2.35, 3.50, 1.05, 1.35, 0, 38, -3, -0.45, 0.30, BODY_), (R - 0.12, -1.80, 2.60, 1.05, 1.38, 0, 29, -5, -0.42, 0.24, BODY_), (R, -1.75, 2.52, 1.05, 1.38, 0, 27, -5, -0.42, 0.24, BODY_),
    (R, -2.05, 1.95, 0.75, 1.10, 0, 58, 4, -0.36, 0.06, BODY_), (R + 0.06, -2.45, 2.25, 0.62, 1.15, 0, 66, 9, -0.38, 0.02, BODY_), (R + 0.18, -2.35, 2.20, 0.70, 1.10, 0, 60, 4, -0.36, 0.06, BODY_),
    (RIDE, -2.20, 2.10, 0.72, 1.08, 0, 56, 5, -0.34, 0.06, BODY_),
    (RIDE, -0.60, 1.55, 0.95, 1.10, 1, 58, 12, 0.34, -0.05, FAR), (C - 0.14, -3.90, 1.95, 0.85, 1.10, 1, 47, 10, 0.32, -0.05, FAR), (C, -4.80, 2.20, 0.75, 1.10, 1, 33, 8, 0.24, -0.05, FAR),
    (C + 0.10, -4.95, 2.25, 0.75, 1.10, 1, 36, 8, 0.24, -0.05, FAR), (B, -5.05, 2.30, 0.75, 1.10, 1, 40, 7, 0.22, -0.05, FAR),
    (B, 4.20, 3.75, 0.85, 0.70, 1, 30, 10, 0.40, 0.00, FAR), (W, 5.10, 4.25, 1.05, 0.62, 1, 31, 5, 0.40, 0.02, FAR), (3.52, 4.85, 4.10, 0.85, 0.60, 1, 29, 9, 0.40, -0.01, FAR),
    (3.86, 5.00, 4.15, 1.00, 0.60, 1, 28.5, 6, 0.40, 0.01, FAR), (4.20, 4.80, 4.00, 0.92, 0.62, 1, 28, 7, 0.40, 0.00, FAR), (HOME, 4.80, 3.60, 1.00, 0.75, 0.9, 29.5, 5, 0.34, 0.00, FAR),
    (END, 4.60, 1.90, 1.50, 1.30, 0.55, 38, 1, 0.0, 0.0, dict(look_at=3)),
]


def resource(kind, scripts, subs, tail):
    out = f'[gd_resource type="Resource" script_class="{kind}" format=3]\n\n' + "".join(scripts) + "\n"
    return out + "".join(subs) + "[resource]\n" + tail


def script(path, i):
    return f'[ext_resource type="Script" path="res://game/content_types/{path}.gd" id="{i}"]\n'


def refs(name, n):
    return ", ".join(f'SubResource("{name}_{i}")' for i in range(n))


def camera():
    subs = []
    for i, (t, back, side, height, look, share, fov, roll, x, y, more) in enumerate(CAMERA):
        subs.append(f'''[sub_resource type="Resource" id="key_{i}"]
script = ExtResource("2")
frame = {round(t * FPS)}
anchor = 0
look_at = {more.get("look_at", 1)}
back = {back}
side = {side}
height = {height}
look_height = {look}
look_share = {float(share)}
roll_degrees = {float(roll)}
fov = {float(fov)}
path = 0
ease = 5
size_from = 1
from_head = {str(more.get("from_head", False)).lower()}
screen_place = Vector2({x}, {y})

''')
    tail = f'''script = ExtResource("1")
fps = {FPS}
keys = Array[ExtResource("2")]([{refs("key", len(CAMERA))}])
return_shot = &""
heroes_only = true
hides_tags = true
numbers_follow = true
holds_camera = true
flows = true
'''
    (P / "camera/moves/archer_heavy.tres").write_text(resource("CameraMove", [script("camera_move", 1), script("camera_key", 2)], subs, tail))


# --- effect scenes made for this move -----------------------------------------------------------------------------
def scene(name, seconds, sheets):
    """sheets: (shader, render priority, mesh line, node kind, shader numbers, node lines)."""
    shaders = list(dict.fromkeys(s[0] for s in sheets))
    out = "[gd_scene format=3]\n\n" + "".join(f'[ext_resource type="Shader" path="res://{FX}/archer_heavy_{s}.gdshader" id="{s}"]\n' for s in shaders) + "\n"
    tracks, nodes = "", ""
    for i, (shader, priority, mesh, kind, numbers, lines) in enumerate(sheets):
        out += f'[sub_resource type="ShaderMaterial" id="look_{i}"]\nrender_priority = {priority}\nshader = ExtResource("{shader}")\n' + "".join(f"shader_parameter/{k} = {v}\n" for k, v in numbers.items()) + "\n"
        out += f'[sub_resource type="{mesh[0]}" id="mesh_{i}"]\nmaterial = SubResource("look_{i}")\n{mesh[1]}\n\n'
        held = f'mesh = SubResource("mesh_{i}")\n'
        if kind == "MultiMeshInstance3D":
            count = lines.pop("count")
            one = "1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0"
            out += f'[sub_resource type="MultiMesh" id="many_{i}"]\ntransform_format = 1\ninstance_count = {count}\nmesh = SubResource("mesh_{i}")\nbuffer = PackedFloat32Array({", ".join([one] * count)})\n\n'
            held = f'multimesh = SubResource("many_{i}")\n'
        tracks += f'''tracks/{i}/type = "value"
tracks/{i}/imported = false
tracks/{i}/enabled = true
tracks/{i}/path = NodePath("Sheet{i}:instance_shader_parameters/age")
tracks/{i}/interp = 1
tracks/{i}/loop_wrap = false
tracks/{i}/keys = {{
"times": PackedFloat32Array(0, {seconds}),
"transitions": PackedFloat32Array(1, 1),
"update": 0,
"values": [0.0, {float(seconds)}]
}}
'''
        nodes += f'[node name="Sheet{i}" type="{kind}" parent="."]\ncast_shadow = 0\ncustom_aabb = AABB(-60, -60, -60, 120, 120, 120)\n{held}instance_shader_parameters/age = 0.0\n' + "".join(f"{k} = {v}\n" for k, v in lines.items()) + "\n"
    out += f'[sub_resource type="Animation" id="play"]\nresource_name = "play"\nlength = {seconds}\n{tracks}\n[sub_resource type="AnimationLibrary" id="library"]\n_data = {{\n&"play": SubResource("play")\n}}\n\n'
    camel = "".join(w.title() for w in name.split("_"))
    out += f'[node name="{camel}" type="Node3D"]\nmetadata/warm_up = true\n\n{nodes}[node name="Player" type="AnimationPlayer" parent="."]\nlibraries = {{\n&"": SubResource("library")\n}}\nautoplay = &"play"\n'
    (FX / f"{name}.tscn").write_text(out)


def scenes():
    quad = ("QuadMesh", "size = Vector2(1, 1)")
    scene("archer_heavy_frame", 5.3, [
        ("light", -4, quad, "MeshInstance3D", dict(pierce_at=C, blast_at=B, calm_at=CALM, gone_at=NIGHT_ENDS + SKY_BACK, scar_gone_at=5.2), {}),
        ("front", 110, quad, "MeshInstance3D", dict(release_at=R, ride_at=RIDE, pierce_at=C, ink_at=INK, blast_at=B), {})])
    tail = "MeshInstance3D"
    lying = "Transform3D(1, 0, 0, 0, 0, 1, 0, -1, 0, 0, 0, -3.4)"      # the quad's top points forward, seen from above
    standing = "Transform3D(0, 1, 0, -1, 0, 0, 0, 0, 1, 0, 0, -3.4)"
    upright = "Transform3D(0, 0, 1, 1, 0, 0, 0, 1, 0, 0, 0, -3.4)"
    plane = ("QuadMesh", "size = Vector2(0.7, 7.0)")
    ring = ("QuadMesh", "size = Vector2(1, 1)")
    scene("archer_heavy_arrow_flight", 0.6, [("arrow", 20, plane, tail, {}, {"transform": lying}), ("arrow", 20, plane, tail, {}, {"transform": upright})] +
          [("ring", 21, ring, tail, dict(speed=22.0), {"instance_shader_parameters/turn": round(i / 4, 3)}) for i in range(4)])
    del standing
    many = "MultiMeshInstance3D"
    scene("archer_heavy_dust", 1.9, [("dust", 6, quad, many, dict(reach=9.0, seconds=1.8), {"count": 54}), ("dust", 30, quad, many, dict(ember=1.0, reach=8.0, seconds=1.8), {"count": 90})])
    scene("archer_heavy_kick", 0.9, [("dust", 6, quad, many, dict(reach=2.6, seconds=0.85, strength=0.42, dust="Color(0.24, 0.36, 0.55, 1)", lit="Color(0.35, 0.7, 1, 1)"), {"count": 20})])


# --- effect schedule: (scene, start, seconds, attach, extra lines) ----------------------------------------------------
OLD, NEW = "res://assets/effects/archer/original/%s.tscn", f"res://{FX}/%s.tscn"
HAND = 'bone = &"LeftHand"\noffset = Vector3(0, 0, %s)\nupright = true\nface_enemies = true'
CHARGE = R - 1.32
ENTRIES = [
    (OLD % "archer_great_bow", 0, 4.9, 0, ""), (OLD % "archer_bow_charge", CHARGE, R + 0.02 - CHARGE, 4, HAND % 0.75),
    (NEW % "archer_heavy_kick", R, 0.9, 0, "offset = Vector3(0, 0, 0)"),
    (OLD % "archer_bow_beam", R + 0.02, 0.72, 4, HAND % 0.6 + "\nstretch_to_target = true\nfly_to = Vector3(0, 1.1, 0)"),
    (NEW % "archer_heavy_arrow_flight", RIDE - 0.06, 0.50, 4, HAND % 0.6 + f"\nfly_seconds = {C - RIDE + 0.06:.3f}\nfly_to = Vector3(0, 1.1, 0)"),
    (OLD % "archer_bow_burst", B - 0.67, 1.1, 1, "offset = Vector3(0, 1.1, 0)"), (OLD % "archer_bow_dome", B + 0.04, 1.65, 1, "upright = true\nscale = 1.35\noffset = Vector3(0, 0, 2.4)"),
    (NEW % "archer_heavy_dust", B, 1.9, 1, ""), (NEW % "archer_heavy_frame", 0, 5.25, 1, ""),
]
DOME_STRETCH = 1.9
DOME = {"sky_glow": (0, 0.8), "low_cloud_a": (0, 0.8), "low_cloud_b": (0, 0.8), "dome": (0, 0.8), "disc_low": (0.03, 0.77), "disc_high": (0.05, 0.75), "band_high": (0.04, 0.76),
        "rocks": (0, 0.8), "embers": (0, 0.8), "rocks_hanging": (0.05, 0.8), "band_low": (0.04, 0.76)}

# The ring lands with the arrow; the white ball waits, so the freeze shows the enemy with the arrow in him.
BURST = {"hit_glow": (0.33, 0.24), "ring": (0.34, 0.32), "ring_small": (0.42, 0.24), "ball_rays": (0.54, 0.145), "ball": (0.54, 0.145)}


def schedule():
    out = [script("fx_schedule", "schedule"), script("fx_schedule_entry", "entry"), '[ext_resource type="Resource" path="res://content/presentation/backdrops/archer_heavy.tres" id="backdrop"]\n']
    out += [f'[ext_resource type="PackedScene" path="{e[0]}" id="s{i}"]\n' for i, e in enumerate(ENTRIES)]
    subs = [f'[sub_resource type="Resource" id="e_{i}"]\nscript = ExtResource("entry")\nscene = ExtResource("s{i}")\nstart = {at:.3f}\nseconds = {secs:.3f}\nattach = {attach}\n' + (extra + "\n" if extra else "") + "\n"
            for i, (_, at, secs, attach, extra) in enumerate(ENTRIES)]
    tail = f'script = ExtResource("schedule")\nentries = Array[ExtResource("entry")]([{refs("e", len(ENTRIES))}])\nbackdrop = ExtResource("backdrop")\n'
    (P / "fx_schedules/archer_heavy.tres").write_text(resource("FxSchedule", out, subs, tail))
    layers("dome", {name: (delay * DOME_STRETCH, life * DOME_STRETCH) for name, (delay, life) in DOME.items()})
    layers("burst", BURST)


def layers(file, times):
    path = P / f"archer_heavy_fx/{file}.tres"
    t = path.read_text()
    for name, (delay, life) in times.items():
        def longer(m):
            block = re.sub(r"\ndelay = [\d.]+", f"\ndelay = {round(delay, 3)}", m.group(0))
            return re.sub(r"\nlife = [\d.]+", f"\nlife = {round(life, 3)}", block)
        t, n = re.subn(r'\nname = &"%s"\n(?:(?!\n\[).)*' % name, longer, t, flags=re.S)
        assert n == 1, name
    path.write_text(t)


# --- sky, ground and light: key -> second ----------------------------------------------------------------------------
SKY = {"k0": 0.0, "k1": SIDE, "k2": SIDE, "k3": WIDE + 0.06, "k4": WIDE + 0.26, "k5": RIDE, "k6": RIDE, "k7": B, "k8": B, "k8b": B + 0.35, "k9": NIGHT_ENDS}
BOW = {"bow_at": 0.04, "arrow_at": 0.62, "draw_from": 0.44, "draw_seconds": 0.36, "release_at": R, "break_at": 4.45, "heat_from": 0.64, "heat_full": 0.78, "cool_from": WIDE, "cool_full": WIDE + 0.2,
       "arrow_fx_at": 0.76}


def sky_and_bow():
    path = P / "backdrops/archer_heavy.tres"
    t = path.read_text()
    for k, at in SKY.items():
        t, n = re.subn(r'(id="%s"\]\nscript = ExtResource\("key"\)\nat = )[\d.]+' % k, lambda m: m.group(1) + f"{at:.3f}", t)
        assert n == 1, k
    for k, v in {"start": 0.0, "end": NIGHT_ENDS + SKY_BACK, "out_seconds": SKY_BACK}.items():
        t, n = re.subn(rf"\n{k} = [\d.]+", f"\n{k} = {v:.3f}", t)
        assert n == 1, k
    path.write_text(t)
    path = P / "archer_heavy_fx/bow_rig.tres"
    t = path.read_text()
    for k, v in BOW.items():
        t, n = re.subn(rf"\n{k} = [\d.]+", f"\n{k} = {v:.3f}", t)
        assert n == 1, k
    path.write_text(t)


# --- timeline: (second, kind, scope, extra lines). Scope 0 = the opening, 3 = the first of the three hits, 2 = the last ---
def way(at, points):
    return "path = PackedStringArray(" + ", ".join(f'"{round((s - at) * FPS)} {w}"' for s, w in points) + ")"


def gust(at, name, amount, seconds, who=1):
    return (at, "gust", 0, f'name = &"{name}"\namount = {amount}\nframes = {round(seconds * FPS)}\nwho = {who}')


HITS = 3
CUES = [
    (0.0, "camera_move", 0, 'name = &"archer_heavy"'), (0.0, "fx_schedule", 0, 'name = &"archer_heavy"'), (C - 0.2, "travel", 0, ""),
    (0.0, "sfx", 0, 'name = &"archer_heavy_draw"'), (C, "sfx", 3, 'name = &"archer_heavy_pierce"'), (B, "sfx", 2, ""),
    (2.62, "music", 0, 'name = &"out"\nframes = 40'),
    gust(0.10, "up", 0.35, 0.8), gust(0.85, "toward", 0.5, 0.6), gust(1.2, "toward", 0.9, 0.5), gust(1.55, "toward", 1.3, 0.4),
    gust(R, "away", 2.0, 0.45), gust(W, "away", 2.6, 0.5), gust(W + 0.35, "away", 1.5, 0.5), gust(4.0, "away", 0.6, 0.6),
    (R, "light", 0, 'name = &"azure"\namount = 1.6\nplace = 1\npath = PackedStringArray("in 2", "hold 5", "out 20")'),
    (R, "jolt", 0, "amount = 0.7\nframes = 14"), (C, "jolt", 3, "amount = 0.5\nframes = 5"), (B, "jolt", 2, "amount = 1.5\nframes = 66"),
    (C, "hitstop", 3, "amount = 0.35\nframes = 8"), (C, "flash", 3, "amount = 0.5"), (C, "react", 3, 'name = &"heavy"'),
    (B, "react", 2, 'name = &"launch"'), (4.25, "react", 2, 'name = &"get_up"'),
    (C, "path", 3, way(C, [(C + 0.05, "away 0.35 out"), (B, "away 0.4"), (B + 0.36, "up 2.3 toward 1.3 spin 0.6 rise"), (B + 0.76, "toward 2.7 spin 1 fall"), (4.25, "toward 2.9 spin 1 out"), (4.95, "home in_out")])),
    (B + 0.05, "number", 1, 'name = &"one"'),  # the three hits read as one blow: one number, their sum
    (HOME + 0.1, "return", 2, ""), (END - 0.05, "camera_shot", 2, 'name = &"idle"'),
]
BEATS = [("raise", 0, 0.46), ("pull", 0.46, SIDE), ("hold", SIDE, R), ("release", R, RIDE), ("travel", RIDE, C), ("contact", C, B), ("blast", B, CALM), ("aftermath", CALM, HOME), ("return", HOME, END)]


def timeline():
    f = lambda s: round(s * FPS)
    subs = [f'[sub_resource type="Resource" id="beat_{i}"]\nscript = ExtResource("2")\nname = &"{n}"\nstart_frame = {f(a)}\nend_frame = {f(b)}\ncolor = Color({0.2 + 0.08 * i:.2f}, 0.45, 0.8, 1)\n\n' for i, (n, a, b) in enumerate(BEATS)]
    for i, (s, kind, scope, extra) in enumerate(CUES):
        base = f(C) + (HITS - 1 if scope == 2 else 0)
        subs.append(f'[sub_resource type="Resource" id="cue_{i}"]\nscript = ExtResource("3")\nframe = {f(s) - base}\nkind = &"{kind}"\nscope = {scope}\n' + (extra + "\n" if extra else "") + "\n")
    tail = f'script = ExtResource("1")\nid = &"archer_heavy"\nfps = {FPS}\ncontact_frame = {f(C)}\nfallback_hit_gap_frames = 1\none_clip = true\nno_impact_drawing = true\n'
    tail += f'beats = Array[ExtResource("2")]([{refs("beat", len(BEATS))}])\ncues = Array[ExtResource("3")]([{refs("cue", len(CUES))}])\n'
    (P / "timelines/archer_heavy.tres").write_text(resource("MoveTimeline", [script("move_timeline", 1), script("timeline_beat", 2), script("timeline_cue", 3)], subs, tail))


if __name__ == "__main__":
    Path("pipeline/archer/heavy/body.json").write_text(json.dumps(CLIP, indent=1) + "\n")
    camera()
    scenes()
    schedule()
    sky_and_bow()
    timeline()

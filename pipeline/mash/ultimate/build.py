"""Writes Mash's ultimate (Lord Camelot) from ONE list of shot times: body recipe, timeline, camera, effect scenes, schedules, holds, sounds.
Run from anywhere: python3 pipeline/mash/ultimate/build.py , then for the body:
  tools/anim/move.sh mash try Mash_Ultimate_Camelot --moment ultimate && tools/anim/move.sh mash keep Mash_Ultimate_Camelot
All times are game seconds from the start of the move. Shots: shot-table.md beside this file. Look and timing, not gameplay."""
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
SHOW = ROOT / "content/presentation"
RECIPES = ROOT / "pipeline/mash/recipes"
FX = ROOT / "assets/effects/mash"
FPS = 60

START = 0.2  # the picture turns black under the wipe
SHOUT, RAISE, PLANT, CIRCLE, WALLS, GATE, HOME = 2.1, 2.9, 4.2, 5.35, 6.2, 7.6, 9.7
FALL, STRIKE, THAW = 4.4, 4.48, 4.62  # the shield hangs until FALL, its long end hits the floor, everything stands still until THAW
WHITE_GONE = 10.35
CONTACT = 10.23  # the white is thin enough to see the battle: only now the marks and the word "Shield"
GATE_Z = 4.2  # metres in front of her: the front of the gate
TOWERS_STAND, WALLS_STAND, FAR_STANDS = 6.72, 7.05, 8.2
f = lambda s: round(s * FPS)

# ------------------------------------------------------------------ the body: one stance, both feet stay where they are
CLIP = "Mash_Ultimate_Camelot"
STANCE = "imported/Shared_stock_Stock_Sword_And_Shield_Block_Idle"
IDLE = "imported/Shared_mydei_idle"
# hips (x, y, z in metres), then turns in degrees (x forward, y to her left) of hips, spine, chest, head
WEIGHT = [
    (0.0, (0, -0.10, 0.02), (0, 0), (9, 0), (3, 0), (-7, -56), "linear"),
    (0.55, (0, -0.18, 0.07), (0, 0), (15, 0), (7, 0), (-12, -54), "inout"),  # the weight goes into the shield
    (0.95, (0, -0.145, 0.05), (0, 0), (11, 2), (2, 2), (-7, -58), "inout"),  # breath in
    (1.35, (0, -0.16, 0.06), (0, 0), (13, 0), (6, 0), (-11, -55), "inout"),  # and out
    (1.58, (0, -0.2, 0.13), (1, 0), (19, -2), (8, -2), (-15, -52), "out"),  # a push against it
    (1.8, (0, -0.15, 0.045), (0, 0), (11, 1), (3, 1), (-8, -56), "inout"),
    (1.84, (0, -0.16, 0.06), (0, 0), (13, 0), (6, 0), (-10, -56), "inout"),
    (SHOUT, (0, -0.15, 0.08), (0, 0), (16, -8), (7, -8), (-26, -78), "in"),  # with the cut she already looks out at you
    (2.24, (0, -0.17, 0.13), (0, 0), (18, -9), (8, -9), (-31, -84), "out"),
    (RAISE - 0.05, (0, -0.16, 0.11), (0, 0), (17, -9), (8, -9), (-28, -84), "inout"),
    (RAISE - 0.034, (0, -0.19, -0.02), (2, -9), (15, -8), (7, -7), (-13, -20), "linear"),  # the dip is on its way at the cut (the body runs two frames behind the camera)
    (3.14, (0, -0.26, -0.06), (4, -14), (17, -12), (9, -10), (-15, -10), "inout"),
    (3.24, (0, -0.27, -0.06), (4, -15), (18, -13), (9, -10), (-16, -10), "linear"),
    (3.56, (0, 0.02, 0.0), (0, 0), (-5, 0), (-5, 0), (-6, -44), "in"),
    (3.72, (0, -0.02, 0.0), (0, 0), (-2, 0), (-2, 0), (-4, -44), "out"),
    (4.2, (0, 0.01, -0.03), (0, 0), (-8, 0), (-7, 0), (2, -44), "inout"),
    (FALL, (0, 0.03, -0.04), (0, 0), (-10, 0), (-9, 0), (6, -40), "out"),  # as tall as she gets
    (STRIKE, (0, -0.1, 0.04), (0, 0), (10, 4), (6, 6), (-6, 14), "in"),  # the arms are pulled down, the body is not there yet
    (THAW, (0, -0.1, 0.04), (0, 0), (10, 4), (6, 6), (-6, 14), "linear"),  # the freeze
    (4.74, (0, -0.35, 0.1), (4, 0), (25, 6), (11, 8), (-17, 14), "in"),  # now her weight comes down behind it
    (4.95, (0, -0.27, 0.07), (2, 0), (18, 6), (8, 8), (-13, 14), "inout"),
    (CIRCLE, (0, -0.23, 0.06), (0, 0), (15, 6), (6, 8), (-14, 14), "inout"),
    (CIRCLE + 0.13, (0, -0.24, -0.08), (0, 0), (4, 0), (2, 0), (-2, 0), "out"),
    (5.95, (0, -0.16, 0.04), (0, 0), (12, 0), (6, 0), (-16, 0), "inout"),
    (TOWERS_STAND, (0, -0.15, 0.05), (0, 0), (12, 0), (6, 0), (-16, 0), "inout"),
    (TOWERS_STAND + 0.08, (0, -0.21, 0.04), (0, 0), (16, 0), (8, 0), (-18, 0), "out"),
    (7.5, (0, -0.14, 0.05), (0, 0), (11, 0), (5, 0), (-16, 0), "inout"),
    (8.4, (0, -0.12, 0.05), (0, 0), (9, 0), (4, 0), (-18, 0), "inout"),
    (9.7, (0, -0.13, 0.05), (0, 0), (11, 0), (5, 0), (-18, 0), "inout"),
    (9.71, (0, 0, 0), (0, 0), (0, 0), (0, 0), (0, 0), "linear"),
]
SLOW = 0.02  # the stance all but stands still: the weight list moves her
PARTS = [{"clip": STANCE, "from": 0.118, "to": round(0.118 + HOME * SLOW, 4), "speed": SLOW, "planned_speed": SLOW, "blend": 0}, {"clip": IDLE, "to": 0.8}]
HOLDS = {"drop": ((0.08, 0.6, 0.56), 0, 0, 0), "low_back": ((0.24, -0.42, -0.44), 150, 0, 120)}
STEER = ["planted cut 0.2", "planted linear 2.85", "low_back cut 2.867", "low_back linear 3.24", "high out 3.6", "high linear 4.18", "drop cut 4.2", "drop linear %s" % FALL,
         "planted in %s" % STRIKE, "planted linear %s" % HOME, "free cut %s" % (HOME + 0.02)]


def body():
    lines = ",\n".join("  " + json.dumps(p) for p in PARTS)
    write(RECIPES / (CLIP + ".move.json"), '{"parts": [\n%s\n], "over": "%s_weight"}\n' % (lines, CLIP))
    length = round(HOME + 0.8, 3)
    keys = {"Hips_pos": []} | {n: [] for n in ("Hips", "Spine", "Chest", "Head")}
    for t, pos, *turns, ease in WEIGHT + [(length, (0, 0, 0), (0, 0), (0, 0), (0, 0), (0, 0), "linear")]:
        keys["Hips_pos"].append([t, *pos, ease])
        for name, (x, y) in zip(("Hips", "Spine", "Chest", "Head"), turns):
            keys[name].append([t, x, y, 0, ease])
    data = {"name": CLIP + "_weight", "about": "Laid over the braced stance (written by pipeline/mash/ultimate/build.py): brace, shout, dip and raise, the drop with the shield, holding against the light.",
            "length": length, "loop": False, "hold_end": True, "interp": "eased", "base": "stance_relaxed", "keys": keys}
    write(RECIPES / (CLIP + "_weight.json"), json.dumps(data, indent=1).replace("\n    ", " ").replace("\n   ]", "]").replace("[ ", "[") + "\n")


# ------------------------------------------------------------------ the camera, all from her feet; minus back = in front of her
# second, back, side (plus = her right), height, height of the look point, look point ahead of her, fov, ease, roll
LINEAR, IN, OUT, IN_OUT = 0, 1, 2, 5
CAMERA = [
    (START, -1.5, 3.9, 0.95, 0.86, 0.3, 40, LINEAR), (SHOUT, -1.2, 3.3, 0.9, 0.88, 0.3, 39, OUT),
    (SHOUT, -1.08, 1.6, 0.86, 1.02, 0.24, 40, LINEAR), (RAISE, -0.98, 1.38, 0.84, 1.03, 0.22, 39, OUT),
    (RAISE, -2.0, 3.2, 0.95, 0.95, 0.0, 42, LINEAR), (3.24, -2.0, 3.1, 0.9, 0.9, 0.0, 42, IN_OUT), (3.6, -1.7, 2.5, 0.75, 1.35, 0.1, 43, OUT), (PLANT, -1.35, 1.95, 0.85, 1.62, 0.1, 42, OUT),
    # the plant: she and the hanging shield, down with the fall, one hard kick that stands still for the freeze, then it swings out
    (PLANT, -2.9, -0.95, 0.3, 0.92, 0.5, 44, LINEAR), (FALL, -2.85, -0.93, 0.29, 0.95, 0.5, 44, LINEAR), (STRIKE, -2.6, -0.84, 0.26, 0.5, 0.6, 42, IN),
    (STRIKE + 0.034, -2.05, -0.68, 0.17, 0.2, 0.62, 40, LINEAR, 5.0), (THAW, -2.03, -0.67, 0.17, 0.21, 0.62, 40, LINEAR, 4.6),
    (THAW + 0.07, -2.6, -0.84, 0.3, 0.58, 0.62, 41, LINEAR, -2.6), (THAW + 0.15, -2.5, -0.81, 0.25, 0.4, 0.62, 41, LINEAR, 1.3), (THAW + 0.25, -2.6, -0.84, 0.28, 0.5, 0.62, 41, OUT, -0.5),
    (THAW + 0.36, -2.6, -0.84, 0.28, 0.47, 0.62, 41, OUT, 0.0), (CIRCLE, -2.75, -0.88, 0.3, 0.5, 0.62, 41, LINEAR),
    (CIRCLE, -3.3, -0.12, 1.05, 1.15, 0.0, 46, LINEAR), (CIRCLE + 0.15, -3.75, -0.1, 1.05, 1.18, 0.0, 48, OUT), (WALLS, -4.5, 0.0, 1.1, 1.35, 0.0, 50, LINEAR),
    (TOWERS_STAND, -9.2, 0.0, 1.45, 3.1, 0.0, 61, IN_OUT), (TOWERS_STAND + 0.04, -9.25, 0.0, 1.3, 2.7, 0.0, 60, LINEAR, 0.8), (TOWERS_STAND + 0.11, -9.35, 0.0, 1.52, 3.4, 0.0, 61, LINEAR, -0.4),
    (TOWERS_STAND + 0.2, -9.45, 0.0, 1.45, 3.15, 0.0, 61, OUT), (WALLS_STAND, -9.7, 0.0, 1.47, 3.2, 0.0, 62, LINEAR), (WALLS_STAND + 0.04, -9.7, 0.0, 1.4, 3.02, 0.0, 62, LINEAR), (WALLS_STAND + 0.14, -9.75, 0.0, 1.48, 3.25, 0.0, 62, OUT),
    (GATE, -10.4, 0.0, 1.55, 3.5, 0.0, 67, OUT), (HOME, -9.6, 0.0, 1.5, 3.2, 0.0, 65, IN_OUT),
]


def camera():
    out = ['[gd_resource type="Resource" script_class="CameraMove" format=3]\n', '[ext_resource type="Script" path="res://game/content_types/camera_move.gd" id="1"]',
           '[ext_resource type="Script" path="res://game/content_types/camera_key.gd" id="2"]\n']
    for i, (t, back, side, height, look, ahead, fov, ease, *roll) in enumerate(CAMERA):
        out.append('[sub_resource type="Resource" id="key_%d"]\nscript = ExtResource("2")\nframe = %d\nanchor = 0\nlook_at = 0\nback = %s\nside = %s\nheight = %s\nlook_height = %s\nlook_share = 0.0\nlook_ahead = %s\nroll_degrees = %s\nfov = %s\npath = 0\nease = %d\n'
                   % (i, f(t) - f(START), float(back), float(side), height, look, ahead, roll[0] if roll else 0.0, float(fov), ease))
    out.append('[resource]\nscript = ExtResource("1")\nid = &"mash_ult_camelot"\nfps = %d\nkeys = Array[ExtResource("2")]([%s])\nreturn_shot = &""\nheroes_only = true\nhides_tags = true\nalong_body = true\n'
               % (FPS, ", ".join('SubResource("key_%d")' % i for i in range(len(CAMERA)))))
    write(SHOW / "camera/moves/mash_ult_camelot.tres", "\n".join(out))
    rig = SHOW / "camera/camera_rig.tres"
    text = rig.read_text().replace("mash_ult_wall", "mash_ult_camelot")
    rig.write_text(text)


# ------------------------------------------------------------------ the scenery: one scene, gone at HOME
FILES, SUBS, NODES, TRACKS = [], [], [], []


def file(kind, path, ident):
    FILES.append('[ext_resource type="%s" path="res://%s" id="%s"]' % (kind, path, ident))
    return 'ExtResource("%s")' % ident


def sub(kind, ident, **props):
    SUBS.append('[sub_resource type="%s" id="%s"]\n%s\n' % (kind, ident, "\n".join("%s = %s" % p for p in props.items())))
    return 'SubResource("%s")' % ident


def node(name, kind, parent=".", **props):
    head = '[node name="%s" parent="%s" instance=%s]' % (name, parent, kind) if kind.startswith("Ext") else '[node name="%s" type="%s" parent="%s"]' % (name, kind, parent)
    NODES.append("\n".join([head] + ["%s = %s" % p for p in props.items()]) + "\n")


def at(x, y, z, scale=1.0):
    return "Transform3D(%s, 0, 0, 0, %s, 0, 0, 0, %s, %s, %s, %s)" % (scale, scale, scale, x, y, z)


SMOOTH = lambda t: t * t * (3 - 2 * t)
SPRING = lambda t: 1 - (1 - t) ** 3 * (1 - 3.2 * t)
HEAVY = lambda t: t ** 1.7  # stone: starts slowly, still moving when it stops


def track(path, *points, ease=None, jump=False):
    """points: (game second, value). Values are numbers, words or tuples of three."""
    times, values = [], []
    for i, (t, v) in enumerate(points):
        if ease and i and v != points[i - 1][1]:
            t0, v0 = points[i - 1]
            for k in range(1, 12):
                share = ease(k / 12)
                times.append(t0 + (t - t0) * k / 12)
                values.append(tuple(a + (b - a) * share for a, b in zip(v0, v)) if isinstance(v, tuple) else v0 + (v - v0) * share)
        times.append(t)
        values.append(v)
    show = lambda v: v if isinstance(v, str) else "Vector3(%.4f, %.4f, %.4f)" % v if isinstance(v, tuple) else repr(round(float(v), 4))
    TRACKS.append((path, ["%.4f" % max(t - START, 0.0) for t in times], [show(v) for v in values], jump))


def particles(name, material, at_, size, amount, life, box, up, speed, gravity, spread=20, one_shot=False, scale=(0.5, 1.0), curve=None, damping=0, mesh=None, more=None):
    quad = mesh or sub("QuadMesh", "mesh_" + name, material=material, size="Vector2(%s, %s)" % (size, size))
    props = {"transform": at(*at_), "cast_shadow": "0", "emitting": "false", "amount": amount, "lifetime": life, "mesh": quad, "emission_shape": 3, "emission_box_extents": "Vector3(%s, %s, %s)" % box,
             "direction": "Vector3(%s, %s, %s)" % up, "spread": spread, "gravity": "Vector3(0, %s, 0)" % gravity, "initial_velocity_min": speed[0], "initial_velocity_max": speed[1],
             "scale_amount_min": scale[0], "scale_amount_max": scale[1], "damping_min": damping, "damping_max": damping, "color_ramp": 'SubResource("fade")', "anim_offset_max": 1.0} | (more or {})
    if curve:
        props["scale_amount_curve"] = curve
    if one_shot:
        props |= {"one_shot": "true", "explosiveness": 0.92}
    node(name, "CPUParticles3D", **props)


def scenery():
    wall = file("PackedScene", "assets/effects/mash/camelot/camelot_wall.tscn", "wall")
    bay = file("PackedScene", "assets/effects/mash/camelot/camelot_bay.tscn", "bay")
    ring = file("PackedScene", "assets/effects/mash/camelot/camelot_circle.glb", "ring")
    night = file("Shader", "assets/effects/mash/camelot/night.gdshader", "night")
    pool = file("Shader", "assets/effects/mash/camelot/pool.gdshader", "pool")
    light = file("Shader", "assets/effects/mash/camelot/light.gdshader", "light")
    soft = file("Shader", "assets/effects/mash/camelot/soft.gdshader", "soft")
    glow = lambda ident, colour, power=2.0: sub("ShaderMaterial", ident, shader=soft, **{"shader_parameter/colour": colour, "shader_parameter/power": power, "shader_parameter/strength": "0.0"})
    sub("Gradient", "fade", offsets="PackedFloat32Array(0, 0.15, 0.6, 1)", colors="PackedColorArray(1, 1, 1, 0, 1, 1, 1, 1, 1, 1, 1, 0.8, 1, 1, 1, 0)")
    sub("Gradient", "burst", offsets="PackedFloat32Array(0, 0.04, 0.4, 1)", colors="PackedColorArray(1, 1, 1, 0.5, 1, 1, 1, 1, 1, 1, 1, 0.75, 1, 1, 1, 0)")
    # sky and floor
    sky = sub("ShaderMaterial", "m_night", shader=night, render_priority=-100, **{"shader_parameter/lift": "0.0", "shader_parameter/streaks": "0.0", "shader_parameter/violet": "0.0"})
    node("Night", "MeshInstance3D", mesh=sub("SphereMesh", "ball", radius=70.0, height=140.0, radial_segments=32, rings=16), material_override=sky, cast_shadow=0, extra_cull_margin=200.0)
    ground = sub("ShaderMaterial", "m_pool", shader=pool, **{"shader_parameter/blue": "0.0", "shader_parameter/white": "0.0", "shader_parameter/wave": "0.0", "shader_parameter/reach": "2.2", "shader_parameter/circuit": "0.0"})
    node("Ground", "MeshInstance3D", mesh=sub("PlaneMesh", "plane", size="Vector2(140, 140)"), material_override=ground, cast_shadow=0, transform=at(0, 0.0, 0))
    night_, ground_ = "Night:material_override:shader_parameter/", "Ground:material_override:shader_parameter/"
    track(night_ + "streaks", (START, 0), (SHOUT - 0.01, 0), (SHOUT, 1), (RAISE - 0.01, 1), (RAISE, 0))
    track(night_ + "lift", (START, 0.0), (RAISE - 0.01, 0), (RAISE, 1.1), (STRIKE, 1.0), (CIRCLE, 0.9), (WALLS, 0.55), (HOME, 0.75))
    track("Ground:visible", (START, "true"), (SHOUT, "false"), (RAISE, "true"), jump=True)
    track(ground_ + "circuit", (START, 0), (STRIKE, 0), (CIRCLE, 0.9), (WALLS, 0.8), (GATE, 0.0), (HOME, 0.0))
    track(night_ + "violet", (START, 0), (FAR_STANDS, 0), (8.85, 1), (HOME, 1), ease=SMOOTH)
    track(ground_ + "blue", (START, 0.2), (0.9, 1), (SHOUT - 0.01, 0.9), (SHOUT, 0.4), (RAISE, 0.35), (PLANT, 0.35), (STRIKE, 0.35), (STRIKE + 0.03, 1.9), (THAW, 1.7), (CIRCLE, 1.3), (HOME, 1.5))
    track(ground_ + "reach", (START, 1.5), (0.9, 2.2), (STRIKE, 2.2), (CIRCLE, 3.6), (WALLS, 3.8), (GATE, 6.5), (HOME, 7.0))
    track(ground_ + "white", (START, 0), (STRIKE, 0), (STRIKE + 0.02, 1.5), (THAW, 0.95), (THAW + 0.3, 0.55), (CIRCLE + 0.4, 0.5), (WALLS, 0.12), (HOME, 0.12))
    track(ground_ + "wave", (START, 0), (STRIKE, 0), (STRIKE + 0.017, 0.45), (THAW, 0.75), (THAW + 0.65, 9.5), (THAW + 0.66, 0))
    # lamps: hers from below, the sun of the stone, the far end
    node("FootLamp", "OmniLight3D", transform=at(0.2, 0.35, 1.0), light_color="Color(0.3, 0.62, 1, 1)", light_energy=0.0, omni_range=3.5, light_specular=0.2)
    track("FootLamp:light_energy", (START, 0.2), (0.9, 1.2), (STRIKE, 0.7), (STRIKE + 0.03, 4.0), (THAW + 0.2, 2.2), (CIRCLE, 2.0), (CIRCLE + 0.06, 5.0), (WALLS, 2.0), (HOME, 2.0))
    node("StoneLamp", "OmniLight3D", transform=at(0, 5.0, GATE_Z + 9.0), light_color="Color(1, 0.97, 0.94, 1)", light_energy=0.0, omni_range=22.0, omni_attenuation=0.5, light_specular=0.0)
    track("StoneLamp:light_energy", (START, 0), (WALLS, 0), (TOWERS_STAND, 0.9), (GATE, 1.1), (HOME, 1.1))
    node("GateLamp", "OmniLight3D", transform=at(0, 2.2, 0.8), light_color="Color(0.3, 0.7, 1, 1)", light_energy=0.0, omni_range=9.0, light_specular=0.0)
    track("GateLamp:light_energy", (START, 0), (WALLS, 0), (TOWERS_STAND, 1.8), (FAR_STANDS, 1.8), (HOME, 1.0))
    node("FarLamp", "OmniLight3D", transform=at(0, 2.4, GATE_Z - 10.6), light_color="Color(0.35, 0.75, 1, 1)", light_energy=0.0, omni_range=13.0, light_specular=0.0)
    track("FarLamp:light_energy", (START, 0), (GATE - 0.3, 0), (FAR_STANDS, 9), (8.85, 11), (HOME, 26))
    track("FarLamp:light_color", (START, "Color(0.35, 0.75, 1, 1)"), (FAR_STANDS, "Color(0.35, 0.75, 1, 1)"), (8.85, "Color(0.85, 0.4, 1, 1)"), (HOME, "Color(1, 0.7, 0.95, 1)"))
    # sparks round her, dust and splinters of light where the shield strikes
    spark = glow("m_spark", "Color(0.25, 0.65, 1, 1)", 3.0)
    i = next(i for i, s in enumerate(SUBS) if 'id="m_spark"' in s)
    SUBS[i] = SUBS[i].replace("shader_parameter/strength = 0.0", "shader_parameter/strength = 2.5")
    puff = file("Shader", "assets/effects/mash/camelot/dust.gdshader", "dust")
    dust = lambda ident, colour, lit, strength: sub("ShaderMaterial", ident, shader=puff, **{"shader_parameter/colour": colour, "shader_parameter/lit": lit, "shader_parameter/strength": strength})
    blow, stone_dust = dust("m_blow", "Color(0.2, 0.27, 0.45, 1)", "Color(0.62, 0.74, 0.95, 1)", 0.75), dust("m_stone_dust", "Color(0.36, 0.41, 0.52, 1)", "Color(0.56, 0.65, 0.8, 1)", 0.6)
    grow = sub("Curve", "grow", _data="[Vector2(0, 0.3), 0.0, 3.5, 0, 0, Vector2(1, 1), 0.3, 0.0, 0, 0]", point_count=2)
    gone = sub("Curve", "gone", _data="[Vector2(0, 1), 0.0, 0.0, 0, 0, Vector2(0.7, 1), 0.0, 0.0, 0, 0, Vector2(1, 0), 0.0, 0.0, 0, 0]", point_count=3)
    particles("Sparks", spark, (0, 0.5, 0.2), 0.07, 40, 2.2, (1.6, 0.4, 1.4), (0, 1, 0), (0.15, 0.6), 0.1)
    # the blow: dust shoots out low to both sides (the shield itself stays clear), chips of the floor fly up and fall
    for side, x in (("Left", 1), ("Right", -1)):
        particles("Blow" + side, blow, (0.22 * x, 0.14, 0.6), 0.8, 24, 0.95, (0.12, 0.05, 0.2), (x, 0.14, -0.12), (1.6, 4.7), 0.0, 20, True, curve=grow, damping=7.0, more={"color_ramp": 'SubResource("burst")'})
    rock = sub("StandardMaterial3D", "m_chip", albedo_color="Color(0.2, 0.2, 0.22, 1)", roughness=0.9)
    chip = sub("PrismMesh", "chip", material=rock, size="Vector3(1, 0.75, 0.45)", left_to_right=0.3)
    for name, amount, low, high, size, up in (("ChipsHigh", 14, 2.2, 5.2, (0.03, 0.085), (0, 1, 0.1)), ("ChipsLow", 20, 2.5, 5.5, (0.02, 0.055), (0, 0.5, 0.35))):
        particles(name, None, (0, 0.05, 0.68), 1, amount, 0.95, (0.25, 0.02, 0.12), up, (low, high), -11, 62, True, scale=size, curve=gone, mesh=chip, more={"particle_flag_align_y": "true"})
    particles("Snow", spark, (0, 3.0, 5.0), 0.08, 70, 3.0, (6.5, 3.0, 4.0), (0, 1, 0), (0.1, 0.5), 0.05)
    track("Sparks:emitting", (START, "true"), (HOME, "true"), jump=True)
    for name, t in (("BlowLeft", STRIKE), ("BlowRight", STRIKE), ("ChipsHigh", STRIKE), ("ChipsLow", STRIKE), ("Snow", WALLS + 0.4)):
        track(name + ":emitting", (START, "false"), (t, "true"), jump=True)
        if t == STRIKE:  # they burst out for two pictures, hang in the freeze, and go on
            track(name + ":speed_scale", (START, "1.0"), (STRIKE, "3.0"), (STRIKE + 0.034, "0.04"), (THAW, "1.0"), jump=True)
    # the white where the shield stands, and the circle that springs out of it
    square = sub("QuadMesh", "square", size="Vector2(1, 1)")
    glow("m_strike", "Color(0.45, 0.72, 1, 1)", 2.2)
    node("Strike", "MeshInstance3D", mesh=square, material_override='SubResource("m_strike")', cast_shadow=0, transform=at(0, 0.12, 0.8, 3.0))
    track("Strike:material_override:shader_parameter/strength", (START, 0), (STRIKE, 0), (STRIKE + 0.017, 0.9), (STRIKE + 0.034, 0.45), (THAW, 0.14), (THAW + 0.2, 0.08), (CIRCLE - 0.01, 0.08), (CIRCLE, 2.4), (CIRCLE + 0.35, 0.6), (WALLS, 0.35), (HOME, 0.4))
    track("Strike:position:y", (START, 0.12), (CIRCLE - 0.01, 0.12), (CIRCLE, 1.1))
    round_ = sub("ShaderMaterial", "m_round", shader=light, **{"shader_parameter/strength": "0.0", "shader_parameter/boost": 0.9, "shader_parameter/cover": 0.25})
    node("Round", ring, transform=at(0, 1.15, 0.42, 0.3), visible="false")
    NODES.append('[node name="Mesh" parent="Round" index="0"]\nmaterial_override = %s\ncast_shadow = 0\n' % round_)
    track("Round:visible", (START, "false"), (CIRCLE + 0.02, "true"), jump=True)
    track("Round/Mesh:material_override:shader_parameter/strength", (START, 0), (CIRCLE + 0.02, 0), (CIRCLE + 0.08, 2.8), (CIRCLE + 0.4, 1.5), (HOME, 1.8))
    track("Round:scale", (CIRCLE, (0.08,) * 3), (CIRCLE + 0.42, (0.46,) * 3), ease=SPRING)
    track("Round:rotation", (CIRCLE, (0, 0, -0.9)), (CIRCLE + 0.42, (0, 0, 0)), (HOME, (0, 0, 0.8)), ease=None)
    # the castle
    node("Castle", wall, transform=at(0, 0, GATE_Z), visible="false")
    track("Castle:visible", (START, "false"), (WALLS, "true"), jump=True)
    for hidden in ("MagicCircle", "Blaze", "Corridor/Floor"):
        track("Castle/%s:visible" % hidden, (START, "false"), jump=True)
    for name, x in (("LeftFar", -9.75), ("RightFar", 6.55), ("LeftEnd", -12.95), ("RightEnd", 9.75)):
        node(name, bay, transform=at(x, 0, GATE_Z), visible="false")
        track(name + ":visible", (START, "false"), (WALLS, "true"), jump=True)

    def rise(part, a, b, meshes, high=9.0, low=-3.0):
        track(part + ":position:y", (START, low), (a, low), (b, 0.0), ease=HEAVY)
        for mesh in meshes:
            track("%s/%s:instance_shader_parameters/formed" % (part, mesh) if mesh else part + ":instance_shader_parameters/formed", (START, 0.0), (a, 0.0), (b + 0.25, high + 3.0))

    both = ("Span/Mesh", "Pillar/Mesh")
    for side in ("Left", "Right"):
        rise("Castle/Gate/Tower" + side, WALLS, TOWERS_STAND, ["Mesh"])
        rise("Castle/Wall%s/Bay1" % side, WALLS + 0.13, TOWERS_STAND + 0.12, both)
        rise(side + "Far", WALLS + 0.24, TOWERS_STAND + 0.23, both)
        rise(side + "End", WALLS + 0.34, WALLS_STAND, both)
        for i in range(4):
            rise("Castle/Corridor/%s/Bay%d" % (side, i + 1), 6.75 + 0.17 * i, 7.15 + 0.17 * i, both)
    rise("Castle/Corridor/FarEnd", GATE, FAR_STANDS, ["Mesh"], low=0.0)
    track("Castle/Corridor/FarGlow/Mesh:material_override:shader_parameter/strength", (START, 0), (FAR_STANDS, 0), (8.85, 1.2), (HOME, 3.5))
    for name, x, t, wide in (("FootLeft", 2.9, TOWERS_STAND, 1.7), ("FootRight", -2.9, TOWERS_STAND, 1.7), ("EndLeft", 9.0, WALLS_STAND - 0.05, 3.0), ("EndRight", -9.0, WALLS_STAND - 0.05, 3.0)):
        particles(name, stone_dust, (x, 0.35, GATE_Z + 0.6), 2.0, 22, 1.3, (wide, 0.1, 0.25), (0, 0.1, 1), (1.0, 4.4), 0.0, 40, True, curve=grow, damping=4.0, more={"color_ramp": 'SubResource("burst")'})
        track(name + ":emitting", (START, "false"), (t, "true"), jump=True)
    glow("m_far", "Color(0.3, 0.7, 1, 1)", 1.8)
    node("FarHaze", "MeshInstance3D", mesh=square, material_override='SubResource("m_far")', cast_shadow=0, transform=at(0, 1.6, GATE_Z - 12.2, 11.0))
    track("FarHaze:material_override:shader_parameter/strength", (START, 0), (WALLS + 0.3, 0), (TOWERS_STAND, 2.0), (GATE, 2.4), (FAR_STANDS, 2.4), (8.85, 2.2), (HOME, 5.0))
    track("FarHaze:material_override:shader_parameter/colour", (START, "Color(0.12, 0.6, 1, 1)"), (FAR_STANDS, "Color(0.12, 0.6, 1, 1)"), (8.85, "Color(0.75, 0.3, 1, 1)"), (HOME, "Color(1, 0.75, 0.95, 1)"))
    # the thin line of light across the gate, just before the white
    glow("m_streak", "Color(0.95, 0.7, 1, 1)", 1.6)
    node("Streak", "MeshInstance3D", mesh=square, material_override='SubResource("m_streak")', cast_shadow=0, extra_cull_margin=20.0, transform="Transform3D(26, 0, 0, 0, 0.32, 0, 0, 0, 1, 0, 1.75, %s)" % (GATE_Z + 1.3))
    track("Streak:material_override:shader_parameter/strength", (START, 0), (8.55, 0), (8.75, 2.6), (9.2, 3.2), (HOME, 4.5))
    track("Streak:scale", (START, (3.0, 0.1, 1.0)), (8.55, (3.0, 0.1, 1.0)), (8.95, (15.0, 0.2, 1.0)), (HOME, (26.0, 0.3, 1.0)), ease=SMOOTH)
    track("FarHaze:scale", (START, (11.0,) * 3), (8.7, (13.0,) * 3), (HOME, (26.0,) * 3), ease=SMOOTH)
    scene(FX / "camelot/lord_camelot.tscn", "LordCamelot", HOME - START, ["Round"])


def white():
    soft = file("Shader", "assets/effects/mash/camelot/white.gdshader", "white")
    m = sub("ShaderMaterial", "m_white", shader=soft, render_priority=127, **{"shader_parameter/share": "0.0", "shader_parameter/colour": "Color(1, 0.86, 0.97, 1)"})
    node("Sheet", "MeshInstance3D", mesh=sub("QuadMesh", "sheet", size="Vector2(2, 2)"), material_override=m, cast_shadow=0, extra_cull_margin=16000.0)
    track("Sheet:material_override:shader_parameter/share", (START, 0), (8.95, 0), (HOME - 0.05, 1), (HOME + 0.08, 1), (WHITE_GONE, 0), ease=SMOOTH)
    track("Sheet:material_override:shader_parameter/colour", (START, "Color(1, 0.8, 0.97, 1)"), (9.3, "Color(1, 0.8, 0.97, 1)"), (HOME - 0.05, "Color(1, 1, 1, 1)"))
    scene(FX / "camelot/lord_camelot_white.tscn", "LordCamelotWhite", WHITE_GONE - START, [])


def scene(path, name, length, editable):
    rows = ["length = %.3f" % length]
    for i, (where, times, values, jump) in enumerate(TRACKS):
        rows.append('tracks/%d/type = "value"\ntracks/%d/imported = false\ntracks/%d/enabled = true\ntracks/%d/path = NodePath("%s")\ntracks/%d/interp = 1\ntracks/%d/loop_wrap = false\ntracks/%d/keys = {\n"times": PackedFloat32Array(%s),\n"transitions": PackedFloat32Array(%s),\n"update": %d,\n"values": [%s]\n}'
                    % (i, i, i, i, where, i, i, i, ", ".join(times), ", ".join(["1"] * len(times)), 1 if jump else 0, ", ".join(values)))
    SUBS.append('[sub_resource type="Animation" id="play"]\n%s\n' % "\n".join(rows))
    SUBS.append('[sub_resource type="AnimationLibrary" id="library"]\n_data = {\n&"play": SubResource("play")\n}\n')
    NODES.append('[node name="Clock" type="AnimationPlayer" parent="."]\nlibraries = {\n&"": SubResource("library")\n}\nautoplay = &"play"\n')
    text = "[gd_scene format=3]\n\n" + "\n".join(FILES) + "\n\n" + "\n".join(SUBS) + '\n[node name="%s" type="Node3D"]\n\n' % name + "\n".join(NODES)
    text += "".join('\n[editable path="%s"]' % e for e in editable) + "\n"
    write(path, text)
    for each in (FILES, SUBS, NODES, TRACKS):
        each.clear()


def schedule(name, scene_path, seconds, attach, hide_arena, offset):
    write(SHOW / "fx_schedules" / (name + ".tres"), '''[gd_resource type="Resource" script_class="FxSchedule" format=3]

[ext_resource type="Script" path="res://game/content_types/fx_schedule.gd" id="schedule"]
[ext_resource type="Script" path="res://game/content_types/fx_schedule_entry.gd" id="entry"]
[ext_resource type="PackedScene" path="res://%s" id="scene"]

[sub_resource type="Resource" id="e0"]
script = ExtResource("entry")
scene = ExtResource("scene")
start = 0.0
seconds = %.4f
attach = %d
offset = Vector3(%s, %s, %s)
upright = %s

[resource]
script = ExtResource("schedule")
entries = Array[ExtResource("entry")]([SubResource("e0")])
hide_arena = %s
''' % (scene_path, seconds, attach, *offset, "true" if attach == 0 else "false", "true" if hide_arena else "false"))


# ------------------------------------------------------------------ sounds: real game files only. key: (file, dB, extra lines)
SFX = "res://assets/audio/"
SOUNDS = {
    "mash_ult_glow": ("sfx/shared/Ev_sfx_avatar_skill_cast_fuxuan_01.ogg", -8.0, ""),
    "mash_ult_plant": ("madara/sfx/ult_touch.ogg", 6.0, 'layers = Array[StringName]([&"mash_ult_deep", &"mash_shield_thud", &"mash_shield_clang", &"mash_shield_ring", &"hit_heavy_body"])\n'),
    "mash_ult_deep": ("madara/sfx/ult_land.ogg", -8.0, ""),
    "mash_ult_circle": ("sfx/shared/Ev_sfx_avatar_skill_cast_fuxuan_02.ogg", -6.5, ""),
    "mash_ult_rise": ("madara/sfx/ult_sink.ogg", -5.0, ""),
    "mash_ult_stand": ("madara/sfx/ult_land.ogg", -5.0, ""),
    "mash_ult_stones": ("madara/sfx/ult_crumbs.ogg", -13.0, ""),
    "mash_ult_light": ("sfx/shared/Ev_sfx_avatar_ultra_skill_cast_natasha_01.ogg", -5.0, ""),
}


def sounds():
    path = ROOT / "content/audio/sounds/mash.tres"
    text = path.read_text()
    text = re.sub(r'\[sub_resource type="Resource" id="mash_ult_[a-z_]+"\]\n(?:[^\n]+\n)+\n', "", text)
    text = re.sub(r', SubResource\("mash_ult_[a-z_]+"\)', "", text)
    entry = re.search(r'entry\.gd" id="([^"]+)"', text) or re.search(r'sound[a-z_]*\.gd" id="([^"]+)"', text)
    new = "".join('[sub_resource type="Resource" id="%s"]\nscript = ExtResource("%s")\nkey = &"%s"\npath = "%s%s"\nvolume_db = %s\n%s\n' % (n, ENTRY or entry[1], n, SFX, p, db, more) for n, (p, db, more) in SOUNDS.items())
    head, tail = text.split("[resource]\n")
    tail = re.sub(r"(\nsounds = [^\n]*)\]\)", lambda m: m[1] + "".join(', SubResource("%s")' % n for n in SOUNDS) + "])", tail)
    path.write_text(head + new + "[resource]\n" + tail)


ENTRY = "2_ent"

# ------------------------------------------------------------------ the timeline
name = lambda n: 'name = &"%s"' % n
face = lambda n, look: 'name = &"%s"\ncut = true\nlook = &"%s"' % (n, look)
gust = lambda way, amount, seconds: 'name = &"%s"\namount = %s\nwho = 1\nframes = %d' % (way, amount, f(seconds))
ALLIES = "who = 0\nallies = true"  # she is alone in her own pictures
CUES = [
    (0.0, "takeover", ""), (0.0, "music", name("out") + '\nframes = %d\npath = PackedStringArray("fade 0.4", "back 0.3")' % f(HOME)),
    (START - 0.02, "steer", "who = 1\npath = PackedStringArray(%s)" % ", ".join('"%d %s %s"' % (f(float(s.split()[2])) - f(START - 0.02), s.split()[0], s.split()[1]) for s in STEER)),
    (START - 0.02, "clip", name("custom/" + CLIP)),
    (START, "fx_schedule", name("mash_ultimate_camelot")), (START, "fx_schedule", name("mash_ultimate_white")), (START, "camera_move", name("mash_ult_camelot")), (START, "hide", ALLIES),
    (START, "face", face("focused", "target")), (START + 0.1, "banner", name("in")), (1.0, "banner", name("out")),
    (0.15, "sfx", name("mash_ult_glow")), (0.35, "gust", gust("toward", 0.5, 0.9)), (1.0, "gust", gust("up", 0.35, 0.9)), (1.5, "gust", gust("toward", 0.6, 0.7)), (1.3, "sfx", name("mash_vo_ult")),
    (SHOUT, "face", face("shout", "camera")), (SHOUT - 0.2, "gust", gust("up", 0.4, 0.8)),
    (RAISE, "face", face("focused", "target")), (3.3, "sfx", name("swing_heavy")), (3.4, "gust", gust("up", 0.6, 0.6)),
    (3.95, "sfx", name("mash_vo_ult_name")), (3.95, "face", face("shout", "target")),
    (FALL - 0.1, "sfx", name("swing_heavy")), (STRIKE, "sfx", name("mash_ult_plant")), (THAW, "sfx", name("mash_ult_stones")), (THAW, "gust", gust("up", 1.6, 0.7)),
    (5.0, "face", face("focused", "target")),
    (CIRCLE, "sfx", name("mash_ult_circle")), (CIRCLE, "gust", gust("away", 0.9, 0.9)),
    (WALLS - 0.5, "sfx", name("mash_ult_rise")), (TOWERS_STAND, "sfx", name("mash_ult_stand")), (WALLS_STAND + 0.2, "sfx", name("mash_ult_stones")),
    (8.9, "sfx", name("mash_ult_light")),
    (CONTACT, "number", ""), (HOME, "show", ALLIES), (HOME, "lights_up", ""), (HOME, "return", ""), (HOME, "camera_shot", name("idle")),
    (CONTACT, "gust", gust("up", 0.5, 0.5)),  # the last cue of the move: the shields come right after it
]
BEATS = [("brace", 0, SHOUT), ("shout", SHOUT, RAISE), ("raise", RAISE, PLANT), ("plant", PLANT, CIRCLE), ("circle", CIRCLE, WALLS), ("walls", WALLS, GATE), ("gate", GATE, HOME), ("home", HOME, CONTACT), ("contact", CONTACT, CONTACT), ("return", CONTACT, CONTACT + 0.7)]
COLORS = ["0.35, 0.5, 0.9", "0.9, 0.55, 0.2", "0.2, 0.75, 0.85", "0.9, 0.25, 0.25", "0.6, 0.35, 0.8", "0.35, 0.75, 0.4"]


def timeline():
    out = ['[gd_resource type="Resource" script_class="MoveTimeline" format=3]\n']
    out += ['[ext_resource type="Script" path="res://game/content_types/%s.gd" id="%d"]' % (s, i) for i, s in enumerate(["move_timeline", "timeline_beat", "timeline_cue"], 1)] + [""]
    for i, (n, a, b) in enumerate(BEATS):
        out.append('[sub_resource type="Resource" id="beat_%d"]\nscript = ExtResource("2")\nname = &"%s"\nstart_frame = %d\nend_frame = %d\ncolor = Color(%s, 1)\n' % (i, n, f(a), f(b), COLORS[i % 6]))
    cues = sorted(CUES, key=lambda c: c[0])
    for i, (t, kind, extra) in enumerate(cues):
        out.append('[sub_resource type="Resource" id="cue_%d"]\nscript = ExtResource("3")\nframe = %d\nkind = &"%s"\nscope = %d\n%s' % (i, f(t) - f(CONTACT), kind, kind == "number", extra + "\n" if extra else ""))
    refs = lambda word, n: ", ".join('SubResource("%s_%d")' % (word, i) for i in range(n))
    out.append('[resource]\nscript = ExtResource("1")\nid = &"mash_ultimate"\nfps = %d\ncontact_frame = %d\nhits_in_turn = true\nbeats = Array[ExtResource("2")]([%s])\ncues = Array[ExtResource("3")]([%s])\n'
               % (FPS, f(CONTACT), refs("beat", len(BEATS)), refs("cue", len(cues))))
    write(SHOW / "timelines/mash_ultimate.tres", "\n".join(out))


def holds():
    path = SHOW / "weapon_holds/mash.tres"
    text = path.read_text()
    for n, (place, yaw, tilt, roll) in HOLDS.items():
        block = '[sub_resource type="Resource" id="%s"]\nscript = ExtResource("hold")\nplace = Vector3(%s, %s, %s)\nyaw = %s\ntilt = %s\nroll = %s\n\n' % (n, *place, float(yaw), float(tilt), float(roll))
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
scenery()
white()
schedule("mash_ultimate_camelot", "assets/effects/mash/camelot/lord_camelot.tscn", HOME - START, 0, True, (0, 0, 0))
schedule("mash_ultimate_white", "assets/effects/mash/camelot/lord_camelot_white.tscn", WHITE_GONE - START, 5, False, (0, 0, -0.5))
sounds()
timeline()
holds()

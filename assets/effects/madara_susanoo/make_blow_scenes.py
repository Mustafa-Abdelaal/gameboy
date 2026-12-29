#!/usr/bin/env python3
"""Writes the effect scenes of Madara's heavy (the four blades of his Susanoo): the cut of each beat, the two pillars of
blue flame, the dust, the stones, the band across the lens, and the sky and light while the giant stands. An AnimationPlayer
moves the `age` of each part.
Run it after changing a number: python3 assets/effects/madara_susanoo/make_blow_scenes.py
Places are metres from the enemy: x to the side, y up, z on along the blow."""
import math
import os
import random

HERE = os.path.dirname(os.path.abspath(__file__))
RES = "res://assets/effects/madara_susanoo"

# name: [shader, sheet size, its numbers, seconds, sheets (place, own numbers)]
SCENES = {
    "blade_cut_1": ["cut", (12, 12), {"roll": 62, "reach": 4.2, "thick": 0.10, "glow_wide": 1.4, "line_life": 0.17}, 0.36, [((0, 1.3, 0), {})]],
    "blade_cut_2": ["cut", (14, 14), {"roll": 128, "reach": 5.2, "thick": 0.13, "glow_wide": 1.8, "line_life": 0.17}, 0.36, [((0, 1.3, 0), {})]],
    "blade_cut_3": ["cut", (18, 18), {"roll": 58, "reach": 7.0, "thick": 0.17, "glow_wide": 2.6, "line_life": 0.2}, 0.4, [((0, 1.2, 0), {})]],
    "blade_cut_4": ["cut", (18, 18), {"roll": 122, "reach": 7.0, "thick": 0.17, "glow_wide": 2.6, "line_life": 0.2}, 0.4, [((0, 1.2, 0), {})]],
    "blade_pillars": ["pillar", (12, 16), {}, 0.88, [((-5.2, -0.1, 0.6), {"own": 1.3, "bend": -1}), ((5.2, -0.1, 0.6), {"own": 4.7, "bend": 1})]],
    # it breaks out of the ground: heaps at its foot, 4.6 m behind Madara (the rise_ ones stand on him, not on the enemy)
    "rise_dust": ["dust", (14, 11), {"torn_from": 0.5, "torn_to": 1.2, "lump": 1.5, "peaks": 0.4, "sink": 0.3}, 1.3, [
        ((-4.6, -0.3, -4.6), {"own": 0.9, "heap": (3.4, 4.0), "slant": -0.25}),
        ((5.0, -0.3, -5.2), {"own": 2.7, "late": 0.08, "heap": (2.6, 5.6), "slant": 0.12, "pace": 1.15}),
        ((0.4, -0.3, -8.4), {"own": 5.1, "late": 0.05, "heap": (4.6, 4.6)}),
        ((-8.4, -0.3, -4.0), {"own": 6.6, "late": 0.12, "heap": (2.6, 2.4), "pace": 1.25}),
        ((8.6, -0.3, -3.6), {"own": 8.8, "late": 0.16, "heap": (3.6, 3.0), "slant": 0.4}),
    ]],
    # the first two blows: low clouds beside and behind the enemy, never before it; the second half as big again and leaning the other way
    "blade_dust_1": ["dust", (14, 12), {"shoot": 11.0, "bend": 0.6, "torn_from": 0.5, "torn_to": 1.3, "lump": 1.2, "peaks": 0.5, "sink": 0.25, "climb": 1.0}, 1.38, [
        ((-3.2, -0.3, 1.6), {"own": 0.7, "heap": (2.9, 4.5), "slant": -0.2}),
        ((-1.2, -0.3, 4.6), {"own": 4.1, "late": 0.05, "heap": (4.2, 6.6), "slant": 0.25}),
        ((-2.6, -0.3, -3.6), {"own": 2.2, "late": 0.09, "heap": (3.4, 2.8), "pace": 1.2}),
        ((3.0, -0.3, 3.4), {"own": 5.3, "late": 0.03, "heap": (2.3, 3.0), "slant": 0.4, "pace": 1.3}),
    ]],
    "blade_dust_2": ["dust", (20, 17), {"shoot": 11.0, "bend": 0.6, "torn_from": 0.5, "torn_to": 1.4, "lump": 1.6, "peaks": 0.42, "sink": 0.25, "climb": 1.3}, 1.48, [
        ((3.8, -0.3, 1.8), {"own": 1.6, "heap": (4.0, 6.7), "slant": 0.2}),
        ((1.6, -0.3, 5.4), {"own": 5.8, "late": 0.04, "heap": (5.5, 9.9), "slant": 0.3}),
        ((3.4, -0.3, -4.4), {"own": 3.3, "late": 0.10, "heap": (4.5, 3.8), "slant": -0.4, "pace": 1.15}),
        ((-3.4, -0.3, 4.0), {"own": 7.7, "late": 0.02, "heap": (2.8, 3.8), "slant": -0.4, "pace": 1.3}),
    ]],
    # dust from everywhere: walls left and right first, then heaps behind the enemy that swallow the feet of the pillars and the
    # giant's waist, low rolls in the corners by the lens. It is thinnest where he flies: he and the camera are on z +
    "blade_dust": ["dust", (30, 28), {"torn_from": 0.8, "torn_to": 1.9, "sink": 0.2, "lump": 1.9, "bend": 0.45, "peaks": 0.2, "climb": 2.2, "edge": 1.9, "shoot": 10.0}, 2.3, [
        ((-14.5, -0.3, -3.5), {"own": 0.3, "late": 0.08, "heap": (9.5, 20.0), "slant": -0.2}),
        ((-8.4, -0.3, -1.8), {"own": 1.1, "late": 0.01, "heap": (5.4, 14.0), "slant": -0.25, "pace": 1.05}),
        ((-6.0, -0.3, 1.6), {"own": 2.7, "late": 0.05, "heap": (3.8, 6.4), "slant": -0.4, "pace": 1.15}),
        ((8.4, -0.3, -2.6), {"own": 5.2, "late": 0.03, "heap": (5.4, 22.0), "slant": 0.12}),
        ((14.2, -0.3, -4.6), {"own": 6.8, "late": 0.13, "heap": (8.5, 15.5), "slant": 0.3, "pace": 0.9}),
        ((6.4, -0.3, 2.2), {"own": 3.9, "late": 0.07, "heap": (4.4, 5.2), "slant": 0.5, "pace": 1.1}),
        # behind the enemy, one after the other
        ((-3.4, -0.3, -4.2), {"own": 7.3, "late": 0.10, "heap": (6.4, 10.5), "slant": -0.1, "pace": 1.05}),
        ((3.8, -0.3, -5.4), {"own": 8.6, "late": 0.19, "heap": (6.2, 11.5), "slant": 0.08}),
        ((0.4, -0.3, -1.6), {"own": 10.2, "late": 0.07, "heap": (7.5, 8.0), "pace": 0.95}),
        # far behind the giant, so that the whole horizon goes up
        ((-3.0, -0.3, -21.0), {"own": 9.4, "late": 0.10, "heap": (15.0, 12.0), "pace": 0.9}),
    ]],
    # what still hangs over the ground when the picture is back behind Madara: thin, low and sinking
    "blade_settle": ["dust", (16, 8), {"torn_from": 0.5, "torn_to": 2.0, "sink": 0.55, "lump": 1.3, "bend": 0.45, "peaks": 0.2, "climb": 0.35, "edge": 2.6, "shoot": 4.0, "thick": 0.5}, 2.1, [
        ((-4.6, -0.3, -1.4), {"own": 1.4, "heap": (5.4, 3.0), "slant": -0.3}),
        ((4.8, -0.3, 0.6), {"own": 3.8, "late": 0.05, "heap": (5.8, 3.6), "slant": 0.3, "pace": 0.95}),
        ((0.6, -0.3, 4.4), {"own": 6.2, "late": 0.1, "heap": (7.0, 4.4), "pace": 0.9}),
    ]],
    # the last blow reaches Madara: low dust rolls past him, beside and behind, below the giant that burns away above it
    "blast_dust": ["dust", (15, 10), {"torn_from": 0.35, "torn_to": 1.3, "lump": 1.0, "peaks": 0.35, "sink": 0.3, "climb": 1.0, "shoot": 5.0, "edge": 2.4, "thick": 0.62, "dark_color": "Color(0.46, 0.39, 0.33, 1)", "mid_color": "Color(0.64, 0.55, 0.44, 1)", "bend": 0.45}, 1.6, [
        ((-5.4, -0.3, -2.6), {"own": 1.9, "heap": (3.4, 4.4), "slant": -0.4}),
        ((5.8, -0.3, -3.4), {"own": 4.3, "late": 0.07, "heap": (4.2, 5.6), "slant": 0.3, "pace": 0.9}),
        ((-1.6, -0.3, -7.4), {"own": 6.1, "late": 0.14, "heap": (5.6, 4.2), "slant": -0.2, "pace": 0.85}),
        ((9.8, -0.3, -6.0), {"own": 8.3, "late": 0.18, "heap": (4.6, 6.4), "slant": 0.4}),
    ]],
    # the stones: [seed, how many, ring they start on (from, to), size (from, to), speed up (from, to), speed out (from, to)]
    "rise_rocks": ["stones", None, {"clear": 1, "sink_from": 0.75, "sink_to": 1.05}, 1.3, [
        ((0, 0, -4.8), [3, 16, (1.6, 4.4), (0.10, 0.50), (3.5, 8.0), (1.0, 4.0)])]],
    "blade_rocks_1": ["stones", None, {"clear": 2, "sink_from": 0.85, "sink_to": 1.1}, 1.38, [
        ((0, 0, 0.4), [5, 24, (1.5, 3.0), (0.08, 0.42), (5.0, 9.0), (2.0, 5.5)])]],
    "blade_rocks_2": ["stones", None, {"clear": 2, "sink_from": 1.05, "sink_to": 1.35}, 1.7, [
        ((0, 0, 0.4), [8, 36, (1.8, 3.8), (0.09, 0.62), (5.0, 10.5), (2.2, 6.5)])]],
    "blade_rocks_3": ["stones", None, {"clear": 1, "lane": 2.6, "short": 1.4, "lens": (-3.7, 9.7), "sink_from": 0.95, "sink_to": 1.4}, 1.8, [
        ((0, 0, 0.4), [13, 80, (2.4, 6.8), (0.09, 0.90), (6.0, 15.0), (2.5, 8.0)]),
        # these come past the lens
        ((0, 0, 3.2), [29, 28, (2.8, 5.2), (0.18, 0.55), (6.5, 12.5), (1.5, 4.5)])]],
    # small ones that were thrown so high that they are still falling when it is over
    "blade_pebbles": ["stones", None, {"short": 1.4, "sink_from": 2.3, "sink_to": 2.6}, 2.9, [
        ((0, 0, 0.4), [47, 60, (1.0, 5.5), (0.05, 0.20), (9.5, 18.0), (0.8, 3.4)])]],
    # the ground breaks open in a ring round the enemy and closes again
    "blade_slabs_2": ["stones", None, {"pushed": 1, "sink_from": 0.40, "sink_to": 0.8}, 1.2, [
        ((0, 0, 0.3), [21, 9, (2.4, 3.0), (0.22, 0.50), (0, 0), (1, 1)])]],
    "blade_slabs_3": ["stones", None, {"pushed": 1, "sink_from": 0.65, "sink_to": 1.15}, 1.7, [
        ((0, 0, 0.3), [34, 18, (3.5, 5.8), (0.30, 0.95), (0, 0), (1, 1)])]],
    # the cracks in the ground: they glow, cool down and close
    "blade_crack_1": ["crack", (4.4, 4.4), {"seconds": 1.3}, 1.3, [((0, 0.03, 0.2), {"own": 0.6})]],
    "blade_crack_2": ["crack", (7.0, 7.0), {"seconds": 1.6}, 1.6, [((0, 0.04, 0.3), {"own": 2.3})]],
    "blade_crack_3": ["crack", (13.0, 13.0), {"seconds": 1.9, "glow": 3.4}, 1.9, [((0, 0.05, 0.3), {"own": 4.4})]],
    # the blade goes past the lens: hangs before the camera (attach 5)
    "sweep_1": ["sweep", (5, 3), {"seconds": 0.10, "roll": 64, "from": 0.95, "to": -0.55, "wide": 0.26, "bow": 0.10, "torn": 0.16, "own": 1.0}, 0.1, [((0, 0, 0), {})]],
    "sweep_2": ["sweep", (5, 3), {"seconds": 0.11, "roll": 118, "from": 1.05, "to": -0.6, "wide": 0.40, "bow": -0.12, "torn": 0.20, "own": 2.0}, 0.11, [((0, 0, 0), {})]],
    "sweep_3": ["sweep", (5, 3), {"seconds": 0.12, "roll": 12, "from": 1.0, "to": -0.55, "wide": 0.72, "bow": 0.22, "torn": 0.24, "own": 3.0}, 0.12, [((0, 0, 0), {})]],
}
# the picture while the giant stands: a dark, clouded sky and the light that falls from him. Seconds from the start of the move.
SKY = {"low": (0.20, 0.25, 0.36), "high": (0.03, 0.045, 0.09), "share": [(0.0, 0.0), (0.45, 0.78), (4.1, 0.78), (4.65, 0.0)]}
LAMP = {"place": (0, 7.0, -5.5), "range": 26.0, "fade": 0.7, "color": (0.25, 0.60, 1.0),
        # it grows with him, jumps at each blow and goes out with him
        "energy": [(0.0, 0.0), (0.45, 0.0), (0.85, 5.0), (1.58, 4.0), (1.62, 9.0), (1.85, 4.0), (2.24, 4.0), (2.28, 11.0), (2.53, 4.5),
                   (3.11, 4.5), (3.15, 17.0), (3.48, 6.0), (4.0, 5.5), (4.55, 0.0)]}


def text(value):
    if isinstance(value, str):
        return value
    if isinstance(value, tuple):
        return "Vector%d(%s)" % (len(value), ", ".join("%g" % v for v in value))
    return repr(float(value))


def track(number, path, keys):
    times, values = zip(*keys)
    return ['tracks/%d/%s' % (number, line) for line in (
        'type = "value"', 'imported = false', 'enabled = true', 'path = NodePath("%s")' % path, 'interp = 1', 'loop_wrap = false',
        'keys = {\n"times": PackedFloat32Array(%s),\n"transitions": PackedFloat32Array(%s),\n"update": 0,\n"values": [%s]\n}' % (
            ", ".join("%g" % t for t in times), ", ".join("1" for _ in times), ", ".join(text(v) for v in values)))]


def write(name, head, tracks, seconds, nodes):
    out = ['[gd_scene format=3]', ''] + head
    out += ['', '[sub_resource type="Animation" id="play"]', 'resource_name = "play"', 'length = %g' % seconds]
    for i, (path, keys) in enumerate(tracks):
        out += track(i, path, keys)
    out += ['', '[sub_resource type="AnimationLibrary" id="library"]', '_data = {\n&"play": SubResource("play")\n}', '',
            '[node name="%s" type="Node3D"]' % "".join(part.capitalize() for part in name.split("_")), 'metadata/warm_up = true']
    out += nodes
    out += ['', '[node name="Player" type="AnimationPlayer" parent="."]', 'libraries = {\n&"": SubResource("library")\n}', 'autoplay = &"play"', '']
    with open(os.path.join(HERE, name + ".tscn"), "w") as file:
        file.write("\n".join(out))


PRIORITY = {"cut": 3, "sweep": 20, "dust": 1, "pillar": 1}


def look(shader, numbers):
    out = ['[ext_resource type="Shader" path="%s/susanoo_%s.gdshader" id="shader"]' % (RES, shader), '',
           '[sub_resource type="ShaderMaterial" id="look"]', 'render_priority = %d' % PRIORITY.get(shader, 0), 'shader = ExtResource("shader")']
    return out + ['shader_parameter/%s = %s' % (key, text(value)) for key, value in numbers.items()]


def at(place):
    return 'transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, %g, %g, %g)' % place


CRACK_PICTURE = '[ext_resource type="Texture2D" path="res://assets/effects/library/floor_crack.png" id="picture"]'


def sheets_scene(name, shader, size, numbers, seconds, sheets):
    head = look(shader, numbers if shader in ("sweep", "crack") else dict(size=size, **numbers))
    if shader == "crack":
        head = [head[0], CRACK_PICTURE] + head[1:] + ['shader_parameter/picture = ExtResource("picture")']
    head += ['', '[sub_resource type="QuadMesh" id="sheet"]', 'material = SubResource("look")', 'size = %s' % text(size)]
    if shader == "crack":
        head += ['orientation = 1']  # it lies on the floor
    elif shader not in ("cut", "sweep"):  # it stands on the floor
        head += ['center_offset = %s' % text((0, size[1] / 2, 0))]
    big = max(size)
    nodes = []
    for i, (place, own) in enumerate(sheets):
        nodes += ['', '[node name="Sheet%d" type="MeshInstance3D" parent="."]' % i, at(place),
                  'cast_shadow = 0', 'custom_aabb = AABB(%g, %g, %g, %g, %g, %g)' % (-big / 2, -big / 2, -big / 2, big, big * 1.5, big),
                  'mesh = SubResource("sheet")', 'instance_shader_parameters/age = 0.0']
        nodes += ['instance_shader_parameters/%s = %s' % (key, text(value)) for key, value in own.items()]
    write(name, head, [("Sheet%d:instance_shader_parameters/age" % i, [(0, 0.0), (seconds, seconds)]) for i in range(len(sheets))], seconds, nodes)


def stones_scene(name, numbers, seconds, groups):
    numbers = dict(numbers)
    clear = numbers.pop("clear", 0)  # small stones only on the side of the camera: 1 = it looks from z +, 2 = from the side (x + and -)
    lane = numbers.pop("lane", 0)  # so many metres to the left and right of the enemy's way through the air stay free
    short = numbers.pop("short", 0)  # metres a second it flies toward Madara at most: a stone may not land before his own picture
    lens = numbers.pop("lens", None)  # where the camera stands (x, z): a stone that comes close to it, or flies between it and the enemy, stays small
    head = look("stones", numbers)
    head += ['', '[sub_resource type="SphereMesh" id="stone"]', 'material = SubResource("look")', 'radius = 1.0', 'height = 2.0',
             'radial_segments = 7', 'rings = 3']
    nodes = []
    for i, (place, (seed, many, ring, sizes, up, out)) in enumerate(groups):
        dice = random.Random(seed)
        buffer = []
        for n in range(many):
            # spread round the ring, but never evenly
            way = math.tau * (n + dice.uniform(-0.45, 0.45)) / many * (1 if numbers.get("pushed") else 5)
            start = dice.uniform(*ring)
            # many small ones, few big ones
            big = sizes[0] + (sizes[1] - sizes[0]) * dice.random() ** 2.2
            if clear == 2 and abs(math.cos(way)) > 0.5 or clear != 2 and (clear or numbers.get("pushed")) and math.sin(way) > -0.2:
                big *= 0.42  # the camera looks from there: the enemy stays in sight
            fast = dice.uniform(*out)
            lift = dice.uniform(*up) * (1.15 - 0.4 * (big - sizes[0]) / (sizes[1] - sizes[0]))
            x, z = math.cos(way), math.sin(way)
            beside, far = x * start, z * fast
            if lane and abs(beside) < lane:
                beside = math.copysign(lane + dice.uniform(0.0, 1.2), x)
            if short:
                far = max(far, -short)
            if lens:
                spots = [(place[0] + beside + x * fast * t / 10, place[2] + z * start + far * t / 10) for t in range(11)]
                big = min([big] + [0.09 * math.dist(spot, lens) for spot in spots])
                if any(lens[0] - 1.5 < px < 1.5 and pz > 0.5 for px, pz in spots):
                    big = min(big, 0.24)
            buffer += [1, 0, 0, beside, 0, 1, 0, 0, 0, 0, 1, z * start, x * fast, lift, far, big]
        head += ['', '[sub_resource type="MultiMesh" id="stones%d"]' % i, 'transform_format = 1', 'use_custom_data = true', 'instance_count = %d' % many,
                 'mesh = SubResource("stone")', 'buffer = PackedFloat32Array(%s)' % ", ".join("%.4g" % v for v in buffer)]
        nodes += ['', '[node name="Stones%d" type="MultiMeshInstance3D" parent="."]' % i, at(place), 'custom_aabb = AABB(-20, -3, -20, 40, 20, 40)',
                  'multimesh = SubResource("stones%d")' % i, 'instance_shader_parameters/age = 0.0']
    write(name, head, [("Stones%d:instance_shader_parameters/age" % i, [(0, 0.0), (seconds, seconds)]) for i in range(len(groups))], seconds, nodes)


def giant_air_scene():
    seconds = SKY["share"][-1][0]
    head = ['[ext_resource type="Shader" path="res://game/battle/madara_fire_sky.gdshader" id="shader"]',
            '[ext_resource type="Texture2D" path="res://assets/effects/madara/fire_petals.png" id="petals"]', '',
            '[sub_resource type="ShaderMaterial" id="look"]', 'render_priority = -100', 'shader = ExtResource("shader")',
            'shader_parameter/petals = ExtResource("petals")', 'shader_parameter/colour_sky_low = Color(%g, %g, %g, 1)' % SKY["low"],
            'shader_parameter/colour_sky_high = Color(%g, %g, %g, 1)' % SKY["high"], 'shader_parameter/share = 0.0', '',
            '[sub_resource type="SphereMesh" id="ball"]', 'material = SubResource("look")', 'radius = 45.0', 'height = 90.0']
    nodes = ['', '[node name="Sky" type="MeshInstance3D" parent="."]', 'cast_shadow = 0', 'mesh = SubResource("ball")',
             '', '[node name="Lamp" type="OmniLight3D" parent="."]', at(LAMP["place"]), 'light_color = Color(%g, %g, %g, 1)' % LAMP["color"],
             'light_energy = 0.0', 'light_specular = 0.2', 'omni_range = %g' % LAMP["range"], 'omni_attenuation = %g' % LAMP["fade"]]
    write("giant_air", head, [("Sky:mesh:material:shader_parameter/share", SKY["share"]), ("Lamp:light_energy", LAMP["energy"])], seconds, nodes)


def scene(name, shader, size, numbers, seconds, parts):
    if shader == "stones":
        stones_scene(name, numbers, seconds, parts)
    else:
        sheets_scene(name, shader, size, numbers, seconds, parts)


giant_air_scene()
print("wrote giant_air")
for scene_name, parts in SCENES.items():
    scene(scene_name, *parts)
    print("wrote", scene_name)

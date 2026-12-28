#!/usr/bin/env python3
"""Writes the effect scenes of Madara's heavy (the four blades of his Susanoo): the cut of each beat, the two pillars of
blue flame and the wall of dust. Every scene is a few flat sheets with an AnimationPlayer that moves their `age`.
Run it after changing a number: python3 assets/effects/madara_susanoo/make_blow_scenes.py
Places are metres from the enemy: x to the side, y up, z on along the blow."""
import os

HERE = os.path.dirname(os.path.abspath(__file__))
RES = "res://assets/effects/madara_susanoo"

# name: [shader, sheet size, its numbers, seconds, sheets (place, own numbers)]
SCENES = {
    "blade_cut_1": ["cut", (12, 12), {"roll": 62, "reach": 4.2, "thick": 0.10, "glow_wide": 1.4}, 0.36, [((0, 1.3, 0), {})]],
    "blade_cut_2": ["cut", (14, 14), {"roll": 128, "reach": 5.2, "thick": 0.13, "glow_wide": 1.8}, 0.36, [((0, 1.3, 0), {})]],
    "blade_cut_3": ["cut", (18, 18), {"roll": 58, "reach": 7.0, "thick": 0.17, "glow_wide": 2.6, "line_life": 0.36}, 0.4, [((0, 1.2, 0), {})]],
    "blade_cut_4": ["cut", (18, 18), {"roll": 122, "reach": 7.0, "thick": 0.17, "glow_wide": 2.6, "line_life": 0.36}, 0.4, [((0, 1.2, 0), {})]],
    "blade_pillars": ["pillar", (12, 16), {}, 0.88, [((-5.2, -0.1, 0.6), {"own": 1.3, "bend": -1}), ((5.2, -0.1, 0.6), {"own": 4.7, "bend": 1})]],
    # it breaks out of the ground: heaps at its foot, 4.6 m behind Madara (this one stands on him, not on the enemy)
    "rise_dust": ["dust", (16, 12), {"torn_from": 0.6, "torn_to": 1.3, "lump": 1.7, "peaks": 0.55, "sink": 0.45}, 1.3, [
        ((-4.4, -0.3, -4.4), {"own": 0.9, "heap": (2.8, 3.6)}),
        ((4.6, -0.3, -4.8), {"own": 2.7, "late": 0.04, "heap": (3.0, 4.2)}),
        ((0.2, -0.3, -8.4), {"own": 5.1, "late": 0.07, "heap": (4.6, 5.0)}),
    ]],
    # the first two blows: low heaps beside the enemy that stay up for more than a second, the second half as big again
    "blade_dust_1": ["dust", (9, 7), {"torn_from": 0.6, "torn_to": 1.4, "lump": 1.3, "peaks": 0.7, "sink": 0.4}, 1.4, [
        ((-2.9, -0.3, 1.4), {"own": 0.7, "heap": (2.0, 3.4)}),
        ((2.7, -0.3, 1.0), {"own": 2.2, "late": 0.03, "heap": (1.7, 2.6)}),
        ((0.4, -0.3, 3.4), {"own": 4.1, "late": 0.05, "heap": (2.4, 4.2)}),
    ]],
    "blade_dust_2": ["dust", (12, 11), {"torn_from": 0.65, "torn_to": 1.5, "lump": 1.8, "peaks": 0.55, "sink": 0.4}, 1.5, [
        ((-4.0, -0.3, 1.2), {"own": 1.6, "heap": (3.0, 5.4)}),
        ((4.2, -0.3, 1.6), {"own": 3.3, "late": 0.03, "heap": (3.0, 5.0)}),
        ((0.6, -0.3, 4.2), {"own": 5.8, "late": 0.05, "heap": (4.0, 3.4)}),
        ((-8.6, -0.3, -6.0), {"own": 6.4, "late": 0.08, "heap": (2.8, 3.2)}),
        ((8.8, -0.3, -6.2), {"own": 7.7, "late": 0.09, "heap": (3.0, 3.6)}),
    ]],
    # close to the camera of each of the two blows, which stands 15.5 m beside the way of the blade: round heaps in both
    # halves of the picture and a low one that is gone first, so the enemy and its number stay in sight between them
    "blade_near_1": ["puff", (10, 9), {"torn_from": 0.26, "torn_to": 0.75, "lump": 1.3}, 0.8, [
        ((8.0, -0.4, -10.6), {"own": 1.2, "heap": (3.6, 4.2)}),
        ((8.4, -0.4, 3.0), {"own": 3.4, "late": 0.02, "heap": (3.0, 3.4)}),
        ((9.0, -0.4, -6.2), {"own": 5.6, "late": 0.03, "heap": (2.8, 1.7)}),
    ]],
    "blade_near_2": ["puff", (12, 11), {"torn_from": 0.24, "torn_to": 0.66, "lump": 1.6}, 0.72, [
        ((-8.0, -0.4, -11.0), {"own": 2.1, "heap": (4.6, 6.6)}),
        ((-8.4, -0.4, 3.4), {"own": 4.3, "late": 0.02, "heap": (3.8, 5.6)}),
        ((-9.0, -0.4, -6.4), {"own": 6.5, "late": 0.03, "heap": (3.6, 2.5)}),
        ((-5.0, -0.4, 5.6), {"own": 7.9, "late": 0.05, "heap": (4.0, 7.0)}),
    ]],
    "blade_rocks_1": ["rocks", (13, 11), {"smallest": 0.14, "largest": 0.62}, 1.2, [
        ((8.6, -0.3, -7.6), {"own": 1.7, "heap": (3.0, 11.0)}),
        ((8.2, -0.3, 1.6), {"own": 3.8, "heap": (2.0, 9.0)}),
    ]],
    "blade_rocks_2": ["rocks", (14, 13), {"smallest": 0.2, "largest": 1.0, "rocks": 9}, 0.78, [
        ((-8.8, -0.3, -7.8), {"own": 2.9, "heap": (3.4, 13.0)}),
        ((-8.0, -0.3, 2.4), {"own": 5.3, "heap": (2.6, 11.5)}),
        ((-2.0, -0.3, 2.6), {"own": 6.1, "heap": (3.0, 13.0)}),
    ]],
    # big round heaps between Madara and the giant's waist: it comes up out of them (this one stands on Madara)
    "rise_puffs": ["puff", (11, 8), {"torn_from": 0.6, "torn_to": 1.12, "lump": 1.2, "shoot": 9}, 1.2, [
        ((-3.4, -0.4, -3.0), {"own": 1.4, "heap": (3.4, 3.0)}),
        ((3.2, -0.4, -2.8), {"own": 3.7, "late": 0.03, "heap": (3.4, 2.7)}),
        ((0.0, -0.4, -3.3), {"own": 5.2, "late": 0.05, "heap": (2.8, 1.9)}),
        ((-7.6, -0.4, -4.0), {"own": 6.6, "late": 0.07, "heap": (3.0, 3.6)}),
        ((7.6, -0.4, -4.0), {"own": 8.8, "late": 0.08, "heap": (3.0, 3.4)}),
    ]],
    # walls to the left and the right, open in the middle: the giant and the enemy stay in the picture
    "blade_dust": ["dust", (16, 19), {"torn_from": 0.9, "torn_to": 1.95, "sink": 0.35}, 2.0, [
        ((-15.5, -0.3, -4.5), {"own": 0.3, "late": 0.09, "heap": (6.6, 17.5)}),
        ((-9.4, -0.3, -2.6), {"own": 1.1, "late": 0.03, "heap": (5.2, 14.5)}),
        ((-7.6, -0.3, 0.2), {"own": 2.7, "late": 0.06, "heap": (3.4, 6.0)}),
        ((9.0, -0.3, -2.8), {"own": 5.2, "late": 0.03, "heap": (5.2, 15.0)}),
        ((14.8, -0.3, -4.3), {"own": 6.8, "late": 0.08, "heap": (6.6, 17.8)}),
        ((7.4, -0.3, 0.1), {"own": 3.9, "late": 0.07, "heap": (3.2, 5.4)}),
        # behind the giant too, so that it still hangs there when the picture is back on Madara
        ((-9.5, -0.3, -22.0), {"own": 8.3, "late": 0.12, "heap": (5.4, 7.5)}),
        ((8.5, -0.3, -24.0), {"own": 9.6, "late": 0.15, "heap": (6.0, 9.0)}),
    ]],
}


def text(value):
    if isinstance(value, tuple):
        return "Vector%d(%s)" % (len(value), ", ".join("%g" % v for v in value))
    return repr(float(value))


def scene(name, shader, size, numbers, seconds, sheets):
    out = ['[gd_scene format=3]', '', '[ext_resource type="Shader" path="%s/susanoo_%s.gdshader" id="shader"]' % (RES, shader), '',
           '[sub_resource type="ShaderMaterial" id="look"]', 'render_priority = %d' % (3 if shader == "cut" else 1), 'shader = ExtResource("shader")',
           'shader_parameter/size = %s' % text(size)]
    out += ['shader_parameter/%s = %s' % (key, text(value)) for key, value in numbers.items()]
    out += ['', '[sub_resource type="QuadMesh" id="sheet"]', 'material = SubResource("look")', 'size = %s' % text(size)]
    if shader != "cut":  # it stands on the floor
        out += ['center_offset = %s' % text((0, size[1] / 2, 0))]
    out += ['', '[sub_resource type="Animation" id="play"]', 'resource_name = "play"', 'length = %g' % seconds]
    for i in range(len(sheets)):
        out += ['tracks/%d/%s' % (i, line) for line in (
            'type = "value"', 'imported = false', 'enabled = true', 'path = NodePath("Sheet%d:instance_shader_parameters/age")' % i,
            'interp = 1', 'loop_wrap = false',
            'keys = {\n"times": PackedFloat32Array(0, %g),\n"transitions": PackedFloat32Array(1, 1),\n"update": 0,\n"values": [0.0, %s]\n}' % (seconds, text(seconds)))]
    out += ['', '[sub_resource type="AnimationLibrary" id="library"]', '_data = {\n&"play": SubResource("play")\n}', '',
            '[node name="%s" type="Node3D"]' % "".join(part.capitalize() for part in name.split("_")), 'metadata/warm_up = true']
    big = max(size)
    for i, (place, own) in enumerate(sheets):
        out += ['', '[node name="Sheet%d" type="MeshInstance3D" parent="."]' % i, 'transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, %g, %g, %g)' % place,
                'cast_shadow = 0', 'custom_aabb = AABB(%g, %g, %g, %g, %g, %g)' % (-big / 2, -big / 2, -big / 2, big, big * 1.5, big),
                'mesh = SubResource("sheet")', 'instance_shader_parameters/age = 0.0']
        out += ['instance_shader_parameters/%s = %s' % (key, text(value)) for key, value in own.items()]
    out += ['', '[node name="Player" type="AnimationPlayer" parent="."]', 'libraries = {\n&"": SubResource("library")\n}', 'autoplay = &"play"', '']
    with open(os.path.join(HERE, name + ".tscn"), "w") as file:
        file.write("\n".join(out))


for scene_name, parts in SCENES.items():
    scene(scene_name, *parts)
    print("wrote", scene_name)

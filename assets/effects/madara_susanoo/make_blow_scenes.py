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
    # walls to the left and the right, open in the middle: the giant and the enemy stay in the picture
    "blade_dust": ["dust", (16, 13), {}, 1.5, [
        ((-15.5, -0.3, -4.5), {"own": 0.3, "late": 0.09, "heap": (6.0, 12.5)}),
        ((-9.4, -0.3, -2.6), {"own": 1.1, "late": 0.03, "heap": (4.8, 11.0)}),
        ((-7.6, -0.3, 0.2), {"own": 2.7, "late": 0.06, "heap": (3.4, 5.0)}),
        ((9.0, -0.3, -2.8), {"own": 5.2, "late": 0.03, "heap": (4.8, 11.5)}),
        ((14.8, -0.3, -4.3), {"own": 6.8, "late": 0.08, "heap": (6.0, 12.8)}),
        ((7.4, -0.3, 0.1), {"own": 3.9, "late": 0.07, "heap": (3.2, 4.2)}),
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

"""Writes content/presentation/props/gintoki_{parfait,scooter,jump}.tscn and their toon preset.
Run: python3 pipeline/gintoki/props/write_scenes.py"""
import math

OUT = "content/presentation/props"
ASSETS = "res://assets/props/gintoki"
TOON = "res://assets/characters/gintoki/toon"
NEUTRAL = TOON + "/028_gintoki_body_cout_neutral"
METAL = TOON + "/028_gintoki_met_cout_metal"
# mesh name: (picture, shadow ramps, edge light, shine)
SURFACES = {
    "gintoki_scooter_metal": ("scooter_base", METAL, 0.2, True),
    "gintoki_scooter_paint": ("scooter_base", NEUTRAL, 0.2, False),
    "gintoki_parfait_glass": ("parfait_base", NEUTRAL, 0.2, False),
    "gintoki_parfait_spoon": ("parfait_base", METAL, 0.03, True),
    "gintoki_jump_front": ("jump_atlas", NEUTRAL, 0.03, False),
    "gintoki_jump_back": ("jump_atlas", NEUTRAL, 0.03, False),
}


def preset():
    ids, ext, subs = {}, [], []

    def tex(path):
        if path not in ids:
            ids[path] = "t%d" % len(ids)
            ext.append('[ext_resource type="Texture2D" path="%s" id="%s"]' % (path, ids[path]))
        return 'ExtResource("%s")' % ids[path]

    def floats(value):
        return "PackedFloat32Array(%s)" % ", ".join([str(value)] * 8)

    for i, (mesh, (picture, ramp, rim, shine)) in enumerate(SURFACES.items()):
        subs.append("\n".join([
            '[sub_resource type="Resource" id="s%d"]' % i, 'script = ExtResource("s_surface")',
            'mesh_name = "%s"' % mesh, "kind = 0", "base = " + tex("%s/%s.png" % (ASSETS, picture)),
            "light_map = " + tex(TOON + "/lightmap.png"), "ramp_warm = " + tex(ramp + "_warm.png"),
            "ramp_cool = " + tex(ramp + "_cool.png"), "spec_shininess = " + floats(10),
            "spec_roughness = " + floats(0.3 if shine else 0.02), "spec_strength = " + floats(0.15 if shine else 0),
            "rim_strength = %s" % rim, "outline_width = 1.0", "outline_color = Color(0.09, 0.07, 0.1, 1)"]))
    head = ['[gd_resource type="Resource" script_class="ToonPreset" format=3]', "",
            '[ext_resource type="Script" path="res://game/content_types/toon_preset.gd" id="s_preset"]',
            '[ext_resource type="Script" path="res://game/content_types/toon_surface.gd" id="s_surface"]']
    body = ["", "[resource]", 'script = ExtResource("s_preset")', 'id = "gintoki_props_toon"',
            "outline_enabled = true", "outline_width_px = 2.0", "outline_z_push = 0.004", "rim_width = 0.25",
            'surfaces = Array[ExtResource("s_surface")]([%s])'
            % ", ".join('SubResource("s%d")' % i for i in range(len(subs)))]
    with open(OUT + "/gintoki_props_toon.tres", "w") as f:
        f.write("\n".join(head + ext) + "\n\n" + "\n\n".join(subs) + "\n" + "\n".join(body) + "\n")


def scene(name, glb, extra_subs="", extra_nodes=""):
    text = """[gd_scene format=3]

[ext_resource type="Script" path="res://game/battle/prop_fx/prop_scene.gd" id="1_scene"]
[ext_resource type="Script" path="res://game/battle/toon_weapon.gd" id="2_toon"]
[ext_resource type="Resource" path="res://content/presentation/props/gintoki_props_toon.tres" id="3_preset"]
[ext_resource type="PackedScene" path="%s/%s.glb" id="4_glb"]
%s
[node name="%s" type="Node3D"]
script = ExtResource("1_scene")
turns_itself = true

[node name="Model" type="Node3D" parent="."]
script = ExtResource("2_toon")
preset = ExtResource("3_preset")

[node name="Mesh" parent="Model" instance=ExtResource("4_glb")]
%s""" % (ASSETS, glb, extra_subs, "".join(w.title() for w in name.split("_")), extra_nodes)
    with open("%s/%s.tscn" % (OUT, name), "w") as f:
        f.write(text)


def track(i, half, degrees):
    return """tracks/%d/type = "value"
tracks/%d/path = NodePath("Model/Mesh/gintoki_jump_%s:rotation")
tracks/%d/interp = 1
tracks/%d/keys = {
"times": PackedFloat32Array(0, 1),
"transitions": PackedFloat32Array(1, 1),
"update": 0,
"values": [Vector3(0, 0, 0), Vector3(0, %.6f, 0)]
}
""" % (i, i, half, i, i, math.radians(degrees))


preset()
scene("gintoki_parfait", "parfait")
scene("gintoki_scooter", "scooter")
# "open": the halves swing apart, the pages towards -Z (the reader), each 12 degrees short of flat.
scene("gintoki_jump", "jump",
      '\n[sub_resource type="Animation" id="open"]\nresource_name = "open"\nlength = 1.0\n' + track(0, "front", -12)
      + track(1, "back", -168) + '\n[sub_resource type="AnimationLibrary" id="lib"]\n_data = {\n&"open": SubResource("open")\n}\n',
      '\n[node name="AnimationPlayer" type="AnimationPlayer" parent="."]\nlibraries/ = SubResource("lib")\n')

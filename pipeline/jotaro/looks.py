#!/usr/bin/env python3
"""Writes Jotaro's two looks: the default (Part 3 body) and jotaro_part4 (the Part 4 body), both playing the real
game clips. Run once: it starts from the old default look."""
import os
import re

os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))


def sub(text, old, new):
    assert old in text, old
    return text.replace(old, new)


text = open("content/skins/jotaro_default.tres", encoding="utf-8").read()
text = sub(text, '&"imported/Idle_Calm"', '&"imported/Storm_Idle"')
text = sub(text, '&"custom/Jotaro_Basic_Punch"\nanim_hit = &"imported/Shared_mydei_light_hit"',
           '&"imported/Storm_Basic"\nanim_hit = &"imported/Storm_Hit"')
for move, old in (("basic", "Jotaro_Basic_Punch"), ("light", "Jotaro_Light_Ora"),
                  ("heavy", "Jotaro_Heavy_OraUppercut"), ("ultimate", "Jotaro_Ultimate_TheWorld")):
    text = sub(text, '&"jotaro_%s": [&"custom/%s"]' % (move, old), '&"jotaro_%s": [&"imported/Storm_%s"]' % (move, move.capitalize()))
text = sub(text, '&"stagger_loop": &"imported/Shared_mydei_stagger_loop"', '&"stagger_loop": &"imported/Storm_Stagger"')
text = sub(text, '&"victory": &"imported/Shared_mydei_victory"', '&"victory": &"imported/Storm_Victory"')

part4 = sub(text, 'id = &"jotaro_default"', 'id = &"jotaro_part4"')
part4 = sub(part4, 'display_name = "Jotaro (Default)"', 'display_name = "Jotaro (Part 4)"')
open("content/skins/jotaro_part4.tres", "w", encoding="utf-8").write(part4)

new = sub(text, "res://assets/characters/jotaro/jotaro_model.tscn",
          "res://assets/characters/jotaro/skins/part3/jotaro_part3_model.tscn")
new = sub(new, "res://content/presentation/toon/jotaro_toon.tres", "res://content/presentation/toon/jotaro_part3_toon.tres")
# the coat physics are set up for the Part 4 coat's bones
new = re.sub(r'\[ext_resource [^\n]*jotaro_cloth\.tres[^\n]*\n', "", new)
new = sub(new, 'skirt_physics = ExtResource("cloth")\n', "")
open("content/skins/jotaro_default.tres", "w", encoding="utf-8").write(new)

path = "content/characters/jotaro.tres"
char = open(path, encoding="utf-8").read()
char = sub(char, 'id="skin"]\n', 'id="skin"]\n[ext_resource type="Resource" path="res://content/skins/jotaro_part4.tres" id="skin_part4"]\n')
char = sub(char, 'skins = Array[ExtResource("skin_type")]([ExtResource("skin")])',
           'skins = Array[ExtResource("skin_type")]([ExtResource("skin"), ExtResource("skin_part4")])')
open(path, "w", encoding="utf-8").write(char)

path = "content/presentation/companions/star_platinum.tres"
look = open(path, encoding="utf-8").read()
open(path, "w", encoding="utf-8").write(sub(look, 'idle_clip = &"Idle_FoldArms"', 'idle_clip = &"Storm_Idle"'))

path = "content/clip_marks/jotaro.tres"
marks = open(path, encoding="utf-8").read()
# seconds into each clip at which its blows land
marks = sub(marks, "marks = {\n", 'marks = {\n"imported/Storm_Basic": PackedFloat32Array(0.2),\n'
            '"imported/Storm_Heavy": PackedFloat32Array(0.133),\n"imported/Storm_Light": PackedFloat32Array(0.533),\n'
            '"imported/Storm_Ultimate": PackedFloat32Array(1.167),\n')
open(path, "w", encoding="utf-8").write(marks)

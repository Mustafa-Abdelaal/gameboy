#!/usr/bin/env python3
"""Writes Himeko's first kit (31 December 2026): seven moves, her burn, her weapon and her character file under content/.

Run once to make the files; after that the .tres files are the truth and are edited by hand. It refuses to overwrite.
The kit written here is the first one, copied from Welt; do not use --force, the .tres files now follow the kit spec.
Usage: python3 -I pipeline/himeko/write_kit.py [--force]
"""
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
FORCE = "--force" in sys.argv
T = "res://game/content_types/"

MOVE = """[gd_resource type="Resource" script_class="MoveData" format=3]

[ext_resource type="Script" path="{t}effect_data.gd" id="effect_data"]
[ext_resource type="Script" path="{t}move_data.gd" id="move_data"]
[ext_resource type="Script" path="{t}{eff}.gd" id="{eff}"]
{ext}
[sub_resource type="Resource" id="eff_0"]
script = ExtResource("{eff}")
{body}

[resource]
script = ExtResource("move_data")
id = &"himeko_{slot}"
display_name = "{name}"
{short}description = "{desc}"
kind = {kind}
skill_point_change = {sp}
energy_gain = {gain}
energy_cost = {cost}
pick = {pick}
{anim}effects = Array[ExtResource("effect_data")]([SubResource("eff_0"){more}])
"""
BURN = '[ext_resource type="Resource" path="res://content/statuses/himeko_burn.tres" id="st_burn"]\n'


def write(path, text):
    full = os.path.join(ROOT, path)
    if os.path.exists(full) and not FORCE:
        print("kept   " + path)
        return
    with open(full, "w") as f:
        f.write(text)
    print("wrote  " + path)


def move(slot, name, desc, kind, sp, gain, cost, pick, mult, hits, target, short="", weights="", impact=0, delivery=0, burn=False):
    body = "multiplier = %s\nhits = %d\n%starget = %d\ntiming = 0" % (mult, hits, "hit_weights = Array[float](%s)\n" % weights if weights else "", target)
    anim = ("impact = %d\n" % impact if impact else "") + ("delivery = %d\n" % delivery if delivery else "")
    write("content/moves/himeko_%s.tres" % slot, MOVE.format(
        t=T, eff="damage_effect", ext=BURN if burn else "", body=body, slot=slot, name=name, desc=desc, kind=kind, sp=sp, gain=gain,
        cost=cost, pick=pick, short='short_name = "%s"\n' % short if short else "", anim=anim, more=', ExtResource("st_burn")' if burn else ""))


write("content/statuses/himeko_burn.tres", """[gd_resource type="Resource" script_class="DamageOverTimeEffect" format=3]

[ext_resource type="Script" path="res://game/content_types/damage_over_time_effect.gd" id="1"]

[resource]
script = ExtResource("1")
id = &"himeko_burn"
display_name = "Burn"
short_label = "BURN"
pop_text = "Burn"
target = 0
timing = 1
good = false
duration = 2
max_stacks = 1
needs_damage = true
multiplier = 0.15
""")

move("basic", "Sawblade Tuning", "One swing of her saw at one enemy. Earns 1 skill point.", 0, 1, 22, 0, 1, "1.0", 1, 0, short="Sawblade", impact=10)
move("light", "Molten Detonation", "Three fiery hits on one enemy, the last by far the hardest. Leaves it burning for 2 turns.", 1, -1, 28, 0, 1, "1.56", 3, 0,
     short="Detonation", weights="[1.0, 1.0, 3.0]", impact=5, burn=True)
move("heavy", "Victory Rush", "She calls a shot from orbit: one blast that hits every enemy at once.", 2, -1, 30, 0, 0, "2.0", 1, 1, impact=30, delivery=1)
move("ultimate", "Heavenly Flare", "The orbital cannon fires at full power, straight down on every enemy.", 3, 0, 5, 108, 0, "2.34", 1, 1,
     short="Flare", impact=45, delivery=2)
move("assist", "Incomplete Combustion", "A small burst of fire on one enemy.", 4, 0, 15, 0, 1, "0.42", 1, 0)
move("signature", "Trailblaze!", "Signature: three heavy hits on one enemy.", 6, -2, 35, 0, 1, "3.0", 3, 0)
write("content/moves/himeko_support.tres", MOVE.format(
    t=T, eff="support_buff_effect", ext="", body="stat = 0\nshare = 0.11\ntarget = 3\ntiming = 1", slot="support", name="Benchmark",
    short="", desc="Permanent attack bonus for the squad.", kind=5, sp=0, gain=0, cost=0, pick=0, anim="", more=""))

write("content/weapons/himeko_weapon.tres", """[gd_resource type="Resource" script_class="WeaponData" format=3]

[ext_resource type="Script" path="res://game/content_types/weapon_data.gd" id="1"]
[ext_resource type="Script" path="res://game/content_types/status_effect.gd" id="2"]
[ext_resource type="Resource" path="res://content/moves/himeko_signature.tres" id="m"]
[ext_resource type="Resource" path="res://content/statuses/weapon_attack_up.tres" id="e0"]

[resource]
script = ExtResource("1")
id = &"himeko_weapon"
display_name = "Night on the Milky Way"
description = "The signature weapon of Himeko. Class: catalyst."
weapon_class = &"catalyst"
rarity = 2
max_hp = 40
attack = 12
defense = 4
speed = 0
normal_effects = Array[ExtResource("2")]([ExtResource("e0")])
signature_owner = &"himeko"
signature_move = ExtResource("m")
""")

SLOTS = ("basic", "light", "heavy", "ultimate", "assist", "support")
write("content/characters/himeko.tres", """[gd_resource type="Resource" script_class="CharacterData" format=3]

[ext_resource type="Script" path="res://game/content_types/character_data.gd" id="script"]
[ext_resource type="Script" path="res://game/content_types/skin_data.gd" id="skin_type"]
[ext_resource type="Resource" path="res://content/skins/himeko_default.tres" id="skin"]
""" + "".join('[ext_resource type="Resource" path="res://content/moves/himeko_%s.tres" id="%s"]\n' % (s, s) for s in SLOTS) + """
[resource]
script = ExtResource("script")
id = &"himeko"
elements = Array[StringName]([&"fire"])
combat_class = &"caster"
combat_type = &"magical"
tags = Array[StringName]([&"trailblazer"])
weapon_class = &"catalyst"
display_name = "Himeko"
description = "The navigator who repaired the Astral Express. Coffee in one hand, an orbital cannon in the other: she burns one enemy with her saw, or all of them from the sky."
max_hp = 900
attack = 150
defense = 55
speed = 100
max_energy = 120
basic = ExtResource("basic")
light = ExtResource("light")
heavy = ExtResource("heavy")
ultimate = ExtResource("ultimate")
assist = ExtResource("assist")
support_skill = ExtResource("support")
default_skin = ExtResource("skin")
skins = Array[ExtResource("skin_type")]([ExtResource("skin")])
""")

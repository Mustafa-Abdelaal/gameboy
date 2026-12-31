#!/usr/bin/env python3
"""Writes a Storm hero's kit files from pipeline/<id>/kit.json, and adds a finished hero to the run.

    python3 tools/storm/make_kit.py <id>           character, seven moves (hidden: pending_roster = true)
    python3 tools/storm/make_kit.py <id> --join    signature weapon, run row (or its new numbers), squad pick, head picture; no longer hidden

Run the first form BEFORE `tools/pipeline.sh character` (docs/pipeline/storm-import.md, section 3), the second when all
checks passed. Shared files (content/run/run.tres, content/meta/meta.tres) only get this hero's lines added.
"""
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
os.chdir(ROOT)
T = "res://game/content_types/"
SLOTS = ("basic", "light", "heavy", "ultimate", "assist", "support")
KIND = {"basic": 0, "light": 1, "heavy": 2, "ultimate": 3, "assist": 4, "support": 5, "signature": 6}
POINTS = {"basic": 1, "light": -1, "heavy": -1, "signature": -2}
q = lambda s: json.dumps(s, ensure_ascii=False)
names = lambda xs: "Array[StringName]([%s])" % ", ".join('&"%s"' % x for x in xs)


def write(path, text):
    with open(path, "w", encoding="utf-8") as f:
        f.write(text)
    print("wrote", path)


def move(hero, slot, m):
    support = slot == "support"
    kind = "support_buff_effect" if support else "damage_effect"
    out = ['[gd_resource type="Resource" script_class="MoveData" format=3]', "",
           '[ext_resource type="Script" path="%seffect_data.gd" id="effect_data"]' % T,
           '[ext_resource type="Script" path="%smove_data.gd" id="move_data"]' % T,
           '[ext_resource type="Script" path="%s%s.gd" id="%s"]' % (T, kind, kind)]
    effects = ['SubResource("eff_0")']
    for i, status in enumerate(m.get("statuses", [])):
        out.append('[ext_resource type="Resource" path="res://content/statuses/%s.tres" id="st_%d"]' % (status, i))
        effects.append('ExtResource("st_%d")' % i)
    out += ["", '[sub_resource type="Resource" id="eff_0"]', 'script = ExtResource("%s")' % kind]
    everyone = m.get("target") == "all"
    if support:
        out += ["stat = %d" % m["stat"], "share = %s" % m["share"], "target = 3", "timing = 1"]
    else:
        out += ["multiplier = %s" % m["multiplier"], "hits = %d" % m["hits"]]
        if m.get("weights"):
            out.append("hit_weights = Array[float](%s)" % m["weights"])
        out += ["target = %d" % (1 if everyone else 0), "timing = 0"]
    out += ["", "[resource]", 'script = ExtResource("move_data")', 'id = &"%s_%s"' % (hero, slot),
            "display_name = %s" % q(m["name"])]
    if m.get("short"):
        out.append("short_name = %s" % q(m["short"]))
    out += ["description = %s" % q(m["text"]), "kind = %d" % KIND[slot],
            "skill_point_change = %d" % POINTS.get(slot, 0), "energy_gain = %d" % m.get("gain", 0),
            "energy_cost = %d" % m.get("cost", 0), "pick = %d" % (0 if everyone or support else 1),
            'effects = Array[ExtResource("effect_data")]([%s])' % ", ".join(effects), ""]
    write("content/moves/%s_%s.tres" % (hero, slot), "\n".join(out))


def kit(hero, k):
    for slot in SLOTS:
        move(hero, slot, k["moves"][slot])
    out = ['[gd_resource type="Resource" script_class="CharacterData" format=3]', "",
           '[ext_resource type="Script" path="%scharacter_data.gd" id="script"]' % T,
           '[ext_resource type="Script" path="%sskin_data.gd" id="skin_type"]' % T,
           '[ext_resource type="Resource" path="res://content/skins/%s_default.tres" id="skin"]' % hero]
    out += ['[ext_resource type="Resource" path="res://content/moves/%s_%s.tres" id="%s"]' % (hero, s, s) for s in SLOTS]
    out += ["", "[resource]", 'script = ExtResource("script")', 'id = &"%s"' % hero,
            "elements = " + names(k["elements"]), 'combat_class = &"%s"' % k["class"], 'combat_type = &"%s"' % k["type"],
            "tags = " + names(k["tags"]), "pending_roster = true", "display_name = " + q(k["name"]),
            "description = " + q(k["text"]), 'weapon_class = &"%s"' % k["weapon"]["class"]]
    out += ["%s = %d" % (s, k["stats"][s]) for s in ("max_hp", "attack", "defense", "speed", "max_energy")]
    out += ['%s = ExtResource("%s")' % (f, s) for f, s in (("basic", "basic"), ("light", "light"), ("heavy", "heavy"),
            ("ultimate", "ultimate"), ("assist", "assist"), ("support_skill", "support"))]
    out += ['default_skin = ExtResource("skin")', 'skins = Array[ExtResource("skin_type")]([ExtResource("skin")])', ""]
    write("content/characters/%s.tres" % hero, "\n".join(out))


def add_line(text, line, before):
    return text if line in text else text.replace(before, line + "\n" + before, 1)


def add_to_list(text, field, item):
    m = re.search(r"^%s = .*\]\)$" % field, text, re.M)
    if not m:
        sys.exit("make_kit: no list '%s'" % field)
    return text if item in m[0] else text[:m.end() - 2] + ", " + item + text[m.end() - 2:]


def join(hero, k):
    w = k["weapon"]
    move(hero, "signature", w["signature"])
    write("content/weapons/%s_weapon.tres" % hero, "\n".join([
        '[gd_resource type="Resource" script_class="WeaponData" format=3]', "",
        '[ext_resource type="Script" path="%sweapon_data.gd" id="1"]' % T,
        '[ext_resource type="Script" path="%sstatus_effect.gd" id="2"]' % T,
        '[ext_resource type="Resource" path="res://content/moves/%s_signature.tres" id="m"]' % hero,
        '[ext_resource type="Resource" path="res://content/statuses/%s.tres" id="e0"]' % w["status"], "",
        "[resource]", 'script = ExtResource("1")', 'id = &"%s_weapon"' % hero, "display_name = " + q(w["name"]),
        "description = " + q(w["text"]), 'weapon_class = &"%s"' % w["class"], "rarity = 1",
        "max_hp = %d" % w["max_hp"], "attack = %d" % w["attack"], "defense = %d" % w["defense"], "speed = %d" % w["speed"],
        'normal_effects = Array[ExtResource("2")]([ExtResource("e0")])',
        'signature_owner = &"%s"' % hero, 'signature_move = ExtResource("m")', ""]))

    path = "content/run/run.tres"
    s = open(path, encoding="utf-8").read()
    if 'id="rc_%s"' % hero not in s:
        s = add_line(s, '[ext_resource type="Resource" path="res://content/characters/%s.tres" id="c_%s"]' % (hero, hero),
                     '[ext_resource type="Resource" path="res://content/enemies/')
        s = add_line(s, '[ext_resource type="Resource" path="res://content/weapons/%s_weapon.tres" id="w_%s"]' % (hero, hero),
                     '[ext_resource type="Script" path="res://game/content_types/weapon_data.gd" id="weaponS"]')
        row = ['[sub_resource type="Resource" id="rc_%s"]' % hero, 'script = ExtResource("crowS")',
               'character = ExtResource("c_%s")' % hero, "rarity = %d" % k["run"]["rarity"], "price = %d" % k["run"]["price"]]
        row += ["%s = %d" % (n, k["stats"][n]) for n in ("max_hp", "attack", "defense", "speed", "max_energy")]
        last = [m for m in re.finditer(r'^\[sub_resource type="Resource" id="rc_\w+"\]\n(?:[^\[\n].*\n)+', s, re.M)][-1]
        s = s[:last.end()] + "\n" + "\n".join(row) + "\n" + s[last.end():]
        for field, item in (("roster", 'ExtResource("c_%s")'), ("characters", 'SubResource("rc_%s")'), ("weapons", 'ExtResource("w_%s")')):
            s = add_to_list(s, field, item % hero)
    else:   # already there: bring the numbers up to date
        for n, v in [*k["run"].items(), *((n, k["stats"][n]) for n in ("max_hp", "attack", "defense", "speed", "max_energy"))]:
            s = re.sub(r'(id="rc_%s"\]\n(?:[^\[\n].*\n)*?%s = )\d+' % (hero, n), lambda f: f[1] + str(v), s, count=1)
    write(path, s)
    path = "content/meta/meta.tres"
    s = open(path, encoding="utf-8").read()
    s = add_line(s, '[ext_resource type="Resource" path="res://content/characters/%s.tres" id="h_%s"]' % (hero, hero), "\n[resource]")
    write(path, add_to_list(s, "starting_roster", 'ExtResource("h_%s")' % hero))
    face = "assets/icons/skins/%s_default.png" % hero
    path = "content/skins/%s_default.tres" % hero
    s = open(path, encoding="utf-8").read()
    if not os.path.exists(face):
        print("make_kit: NOTE no %s yet: make the head picture (tools/make_icons.gd), then run --join again" % face)
    elif "\nportrait = " not in s:
        s = add_line(s, '[ext_resource type="Texture2D" path="res://%s" id="portrait"]' % face, "\n[resource]")
        write(path, s.rstrip("\n") + '\nportrait = ExtResource("portrait")\nportrait_face = Rect2(0.25, 0.25, 0.5, 0.5)\n')
    path = "content/characters/%s.tres" % hero
    s = open(path, encoding="utf-8").read()
    write(path, s.replace("pending_roster = true\n", ""))


hero = sys.argv[1]
data = json.load(open("pipeline/%s/kit.json" % hero, encoding="utf-8"))
join(hero, data) if "--join" in sys.argv else kit(hero, data)

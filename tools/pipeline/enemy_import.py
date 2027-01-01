#!/usr/bin/env python3
"""Bring exported Star Rail enemies into the game, in one go (model, clips, toon look, content files).

  python3 tools/pipeline/enemy_import.py <id> [<id> ...] [--only model|content]

The enemies are listed in tools/pipeline/enemy_table.json; each export is read from
/mnt/f/Projects/gameboy/inbox/hsr_enemies_run/<id>/hsr_export. Stats come from the entry's own "stats", or are
copied from the enemy named in "stats_from" (starting numbers, to be tuned); run under tools/heavy.sh (Godot and Blender).
The steps are those of docs/pipeline/aml-minion03-journey.md.
"""
import json, os, re, shutil, subprocess, sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
INBOX = "/mnt/f/Projects/gameboy/inbox/hsr_enemies_run"
TABLE = os.path.join(ROOT, "tools/pipeline/enemy_table.json")
WANTED = ["StandBy", "Standby", "Appear", "Skill01", "Skill02", "Skill03", "Hit_HF", "Hit_HB", "Die", "die", "Die_Fly",
          "Hit_Break", "Break_Occur", "Break_Loop", "Break_Recover"]


def sh(*cmd):
    print("$", " ".join(cmd), flush=True)
    r = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True)
    out = r.stdout + r.stderr
    bad = [l for l in out.splitlines() if "SCRIPT ERROR" in l]
    if r.returncode or bad:
        print(out[-2500:])
        print("\n".join(bad[:5]))
    return r.returncode, out


def must(*cmd):
    code, out = sh(*cmd)
    if code:
        raise RuntimeError("step failed: " + " ".join(cmd[:3]))
    return out


def clip_names(anim_dir):
    """Ani_X name -> file, for the clips of this export."""
    found = {}
    for f in sorted(os.listdir(anim_dir)):
        m = re.match(r"^Monster_.+?_(Ani_.+)\.anim$", f)
        if m:
            found[m.group(1)] = f
    return found


def pick_clips(anim_dir):
    have = clip_names(anim_dir)
    clips = [c for c in ("Ani_" + w for w in WANTED) if c in have and "Skill" not in c]
    # the first three attacks there are (some monsters skip numbers or split them into parts)
    skills = sorted(c for c in have if re.match(r"Ani_Skill\d\d(_\d\d)?$", c))[:3]
    clips += skills
    return clips, skills


def glb_nodes(path):
    import struct
    with open(path, "rb") as f:
        f.read(12)
        n = struct.unpack("<I", f.read(4))[0]
        f.read(4)
        js = json.loads(f.read(n))
    return {x.get("name", "") for x in js["nodes"]}


def texture_args(glb, tex, entry):
    """--map for the weapon meshes (Axe -> .._Weapon_Axe_Color.png, else the one Weapon texture), --hide for the
    table's "hide" meshes (a second weapon the game would leave lying on the floor)."""
    weapon = {}
    for f in sorted(os.listdir(tex)):
        m = re.search(r"_\d+_(Weapon[A-Za-z0-9_]*?)_Color(_[A-Za-z])*\.png$", f)
        if m:
            weapon[m.group(1)] = f
    args = []
    hide = entry.get("hide", [])
    for name in mesh_names(glb):
        if name in hide:
            args += ["--hide", name]
        elif not re.match(r"(Body|Face|Hair)", name):
            pick = weapon.get("Weapon_" + name) or (weapon.get("Weapon") if len(weapon) == 1 else None)
            if pick:
                args += ["--map", "%s=%s" % (name, pick)]
    return args


def mesh_names(path):
    import struct
    with open(path, "rb") as f:
        f.read(12)
        n = struct.unpack("<I", f.read(4))[0]
        f.read(4)
        js = json.loads(f.read(n))
    return [x.get("name", "") for x in js["nodes"] if "mesh" in x]


def model(cid, entry):
    src = os.path.join(INBOX, cid, "hsr_export")
    fbx = [f for f in os.listdir(os.path.join(src, "model")) if f.lower().endswith("_model.fbx")]
    if not fbx:
        raise RuntimeError("no model FBX in " + src)
    tex = os.path.join(src, "textures")
    pdir = os.path.join(ROOT, "pipeline", cid)
    if not os.path.exists(os.path.join(pdir, "manifest.json")):
        must("tools/pipeline.sh", "init", cid, os.path.join(src, "model", fbx[0]))
    must("tools/pipeline.sh", "inspect", cid)
    must("tools/pipeline.sh", "convert", cid)
    rigged = os.path.join(pdir, "work", cid + "_rigged.glb")
    must("python3", "-I", "tools/pipeline/apply_textures.py", rigged, tex, *texture_args(rigged, tex, entry))
    split = entry.get("body_split")  # [[first triangle, texture], ...]: see split_body.py
    if split:
        must("python3", "-I", "tools/pipeline/split_body.py", rigged, tex, "Body", *("%d:%s" % tuple(run) for run in split))
    must("python3", "-I", "tools/pipeline/rescale_mesh.py", rigged, "100")
    bm = json.load(open(os.path.join(ROOT, "pipeline/welt/bonemap.json")))
    nodes = glb_nodes(rigged)
    missing = [h for h, b in bm["map"].items() if b not in nodes]
    bm["map"] = {h: b for h, b in bm["map"].items() if b in nodes}
    if "Neck" not in bm["map"] and "Neck1_M" in nodes:  # the Borisin have two neck bones
        bm["map"]["Neck"] = "Neck1_M"
    if "Chest" not in bm["map"] and "UpperChest" in bm["map"]:  # a two-bone spine (the Trampler)
        bm["map"]["Chest"] = bm["map"].pop("UpperChest")
    bm.update(name=cid, checked=True, about="Welt's map (same Star Rail bone names), only the bones this model has.")
    for need in ("Hips", "LeftUpperArm", "RightUpperArm", "LeftUpperLeg", "RightUpperLeg"):
        if need not in bm["map"]:
            raise RuntimeError("%s: not a two-legged skeleton (no %s); missing %s" % (cid, need, missing))
    print("bones not in this model:", missing)
    json.dump(bm, open(os.path.join(pdir, "bonemap.json"), "w"), indent=2)
    clips, _ = pick_clips(os.path.join(src, "anim"))
    man_path = os.path.join(pdir, "manifest.json")
    man = json.load(open(man_path))
    man.update(display_name=entry["name"], deterministic=True, hips_in_metres=True,
               in_place=[c for c in clips if "Skill" in c or "Break_Occur" in c or "Break_Recover" in c],
               root_motion={c: True for c in clips if "die" in c.lower()},
               trim={c: "0.05,99" for c in clips if c.endswith(("Die", "die", "Hit_HF", "Hit_HB"))})
    json.dump(man, open(man_path, "w"), indent=2)
    must("tools/pipeline.sh", "import", cid)
    must("tools/pipeline.sh", "model", cid)
    sh("tools/anim/port_pack.sh", cid, os.path.join(src, "anim"), "--only", ",".join(clips), "--bonemap",
         "pipeline/%s/bonemap.json" % cid, "--loop-auto", "--fingers", "--fps", "60", "--no-clearance",
         "--no-overview", "--out-dir", "reports/port_pack/" + cid)
    # port_pack ends with an error when one clip fails its number check; the library is still written
    if not os.path.exists(os.path.join(ROOT, "assets/characters/%s/%s_imported.res" % (cid, cid))):
        raise RuntimeError("no clip library for " + cid)
    must("tools/godot.sh", "headless", "--script", "res://tools/anim/make_reset.gd", "--", "--character=" + cid)
    must("tools/pipeline.sh", "model", cid)
    if split:  # the toon preset knows one texture per mesh, so a split body keeps the plain colour look
        pass
    elif sh("python3", "-I", "tools/pipeline/toon_setup.py", cid, tex, "--weapon", "Weapon")[0]:
        # the older monsters ship no light map or material table: they keep the plain colour look
        sh("python3", "-I", "tools/pipeline/toon_setup.py", cid, tex)
    must("tools/godot.sh", "import")


def stat(text, key, default=None):
    m = re.search(r"^%s = (.+)$" % key, text, re.M)
    return m.group(1) if m else default


def write(path, text):
    with open(os.path.join(ROOT, path), "w") as f:
        f.write(text)
    print("wrote", path)


def move_tres(mid, name, clip, kind, mult, hits, impact):
    return '''[gd_resource type="Resource" script_class="MoveData" format=3]

[ext_resource type="Script" path="res://game/content_types/effect_data.gd" id="1"]
[ext_resource type="Script" path="res://game/content_types/move_data.gd" id="2"]
[ext_resource type="Script" path="res://game/content_types/damage_effect.gd" id="3"]

[sub_resource type="Resource" id="eff_0"]
script = ExtResource("3")
multiplier = %s
hits = %d

[resource]
script = ExtResource("2")
id = &"%s"
display_name = "%s"
description = "%s"
kind = %d
pick = 1
impact = %d
delivery = 0
effects = Array[ExtResource("1")]([SubResource("eff_0")])
''' % (mult, hits, mid, name,
       "Hits one hero." if str(hits) == "1" else "Hits one hero %s times." % hits, kind, impact)


def content(cid, entry):
    src = os.path.join(INBOX, cid, "hsr_export")
    clips, skills = pick_clips(os.path.join(src, "anim"))
    lib = "res://assets/characters/%s/%s_imported.res" % (cid, cid)
    scene = "res://assets/characters/%s/%s_model.tscn" % (cid, cid)
    marks = {}
    for c in skills:
        out = must("tools/anim/detect_hits.sh", scene, "imported/" + c, "--lib=" + lib, "--hits=2", "--write",
                   "--character=" + cid)
    marks_text = open(os.path.join(ROOT, "content/clip_marks/%s.tres" % cid)).read() \
        if os.path.exists(os.path.join(ROOT, "content/clip_marks/%s.tres" % cid)) else ""
    for c in skills:
        m = re.search(r'"imported/%s": PackedFloat32Array\(([^)]*)\)' % c, marks_text)
        marks[c] = len(m.group(1).split(",")) if m else 1
    if "stats" in entry:
        old = "[resource]\n" + "\n".join("%s = %s" % (k, v) for k, v in entry["stats"].items()) + "\n"
    else:
        old = open(os.path.join(ROOT, "content/enemies/%s.tres" % entry["stats_from"])).read()
    s1, s2 = skills[0], skills[min(1, len(skills) - 1)]
    s3 = skills[min(2, len(skills) - 1)]
    moves = [("basic", s1, 0, 0.6, 10, 3.0), ("heavy", s2, 2, 1.2, 40, 2.0)]
    if len(skills) > 2:
        moves.append(("special", s3, 2, 1.0, 30, 1.5))
    for suffix, clip, kind, mult, impact, _w in moves:
        mid = "%s_%s" % (cid, suffix)
        hits = marks[clip]
        write("content/moves/%s.tres" % mid, move_tres(mid, entry["moves"][suffix], clip, kind,
                                                       round(mult * 2 / hits, 2), hits, impact))
    # skin
    def clip(n, fallback=None):
        return "Ani_" + n if "Ani_" + n in clips else fallback
    idle, defeat, hit = clip("StandBy", clip("Standby")), clip("Die", clip("die")), clip("Hit_HF", clip("Hit_Break"))
    if not (idle and defeat and hit):
        raise RuntimeError("%s lacks a waiting, hurt or defeat clip: %s" % (cid, clips))
    moments = {"entrance": clip("Appear"), "light_hit": hit, "heavy_hit": clip("Hit_HB", hit),
               "stagger_start": clip("Break_Occur"), "stagger_loop": clip("Break_Loop"),
               "stagger_recover": clip("Break_Recover"), "defeat_heavy": clip("Die_Fly")}
    anims = {"basic": s1, "light": s1, "heavy": s2, "special": s3, "ultimate": s3}
    portrait = "res://assets/icons/hsr/enemies/%s.png" % cid
    has_icon = os.path.exists(os.path.join(ROOT, portrait[6:]))
    skin = ['[gd_resource type="Resource" script_class="SkinData" format=3]', '',
            '[ext_resource type="Script" path="res://game/content_types/skin_data.gd" id="script"]',
            '[ext_resource type="PackedScene" path="%s" id="m"]' % scene]
    toon = os.path.exists(os.path.join(ROOT, "content/presentation/toon/%s_toon.tres" % cid))
    if toon:
        skin.append('[ext_resource type="Resource" path="res://content/presentation/toon/%s_toon.tres" id="toon"]' % cid)
    if has_icon:
        skin.append('[ext_resource type="Texture2D" path="%s" id="portrait_tex"]' % portrait)
    skin += ['', '[resource]', 'script = ExtResource("script")', 'id = &"%s_default"' % cid]
    if has_icon:
        skin.append('portrait = ExtResource("portrait_tex")')
    skin += ['display_name = "%s"' % entry["name"], 'model_scene = ExtResource("m")', 'tint_model = false',
             'anim_idle = &"imported/%s"' % idle,
             'anim_attack = &"imported/%s"' % s1, 'anim_ultimate = &"imported/%s"' % s3,
             'anim_hit = &"imported/%s"' % hit, 'anim_defeat = &"imported/%s"' % defeat]
    if toon:
        skin.append('toon_preset = ExtResource("toon")')
    if entry.get("model_scale"):
        skin.append("model_scale = %s" % entry["model_scale"])
    skin.append("moments = {\n" + ",\n".join('&"%s": &"imported/%s"' % (k, v) for k, v in moments.items() if v) + "\n}")
    skin.append("move_anims = {\n" + ",\n".join('&"%s_%s": [&"imported/%s"]' % (cid, k, v) for k, v in anims.items()) + "\n}")
    # the hit, hurt and death sounds of the Legion fighters (real Star Rail sounds), until the enemy has its own
    skin += ['defeat_sound = &"m2_die"', 'hurt_sound = &"minion02_hurt"', 'hurt_heavy_sound = &"minion02_hurt_heavy"',
             'move_hit_sounds = {\n' + ",\n".join('&"%s_%s": &"m2_hit_%s"' % (cid, k, "slash" if k in ("basic", "light") else "rend") for k in anims) + "\n}"]
    write("content/skins/%s_default.tres" % cid, "\n".join(skin) + "\n")
    # enemy
    lines = ['[gd_resource type="Resource" script_class="EnemyData" format=3]', '',
             '[ext_resource type="Script" path="res://game/content_types/enemy_data.gd" id="1"]',
             '[ext_resource type="Resource" path="res://content/skins/%s_default.tres" id="sk"]' % cid,
             '[ext_resource type="Script" path="res://game/content_types/enemy_move_entry.gd" id="er"]']
    for suffix, *_ in moves:
        lines.append('[ext_resource type="Resource" path="res://content/moves/%s_%s.tres" id="mv_%s"]' % (cid, suffix, suffix))
    for suffix, _c, _k, _m, _i, weight in moves:
        lines += ['', '[sub_resource type="Resource" id="row_%s"]' % suffix, 'script = ExtResource("er")',
                  'move = ExtResource("mv_%s")' % suffix, 'weight = %s' % weight, 'target_rule = 0']
    lines += ['', '[resource]', 'script = ExtResource("1")', 'id = &"%s"' % cid,
              'weaknesses = Array[StringName]([%s])' % ", ".join('&"%s"' % w for w in entry["weak"]),
              'combat_class = &"%s"' % entry["class"], 'combat_type = &"%s"' % entry["type"],
              'display_name = "%s"' % entry["name"]]
    for key in ("max_hp", "shield_layers", "attack", "defense", "speed", "flat_damage_cut", "poise", "size_class"):
        v = stat(old, key)
        if key == "size_class" and entry.get("huge"):
            v = '&"huge"'
        if v is not None:
            lines.append("%s = %s" % (key, v))
    if entry.get("boss"):  # one later phase: the same moves, the big ones more often, a bit stronger and faster
        head = next(i for i, l in enumerate(lines) if l == '[resource]')
        ids = ", ".join('SubResource("row_%s")' % m[0] for m in moves)
        lines.insert(3, '[ext_resource type="Script" path="res://game/content_types/boss_phase.gd" id="ph"]')
        lines[head:head] = ['[sub_resource type="Resource" id="phase_2"]', 'script = ExtResource("ph")',
                            'display_name = "%s"' % entry["phase"], 'hp_threshold = 50.0',
                            'moves = Array[ExtResource("er")]([%s])' % ids, 'attack_mult = 1.2', 'speed_mult = 1.15', '']
        lines.append('phases = Array[ExtResource("ph")]([SubResource("phase_2")])')
    lines += ['moves = Array[ExtResource("er")]([%s])' % ", ".join('SubResource("row_%s")' % m[0] for m in moves),
              'skin = ExtResource("sk")']
    write("content/enemies/%s.tres" % cid, "\n".join(lines) + "\n")


def main():
    args = sys.argv[1:]
    only = args[args.index("--only") + 1] if "--only" in args else None
    ids = [a for a in args if not a.startswith("--") and a != only]
    table = json.load(open(TABLE))
    failed = []
    for cid in ids:
        print("=====", cid, flush=True)
        try:
            if only != "content":
                model(cid, table[cid])
            if only != "model":
                content(cid, table[cid])
        except Exception as e:  # one bad enemy must not stop the batch
            print("FAILED %s: %s" % (cid, e))
            failed.append(cid)
    print("done; failed:", failed)


if __name__ == "__main__":
    main()

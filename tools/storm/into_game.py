#!/usr/bin/env python3
"""Puts a Storm hero's own clips into the game (docs/pipeline/storm-import.md, section 3).

    python3 tools/storm/into_game.py <id>            every Godot start waits in the heavy-program line
    ... into_game.py <id> --inside                   no waiting: for tools/storm/hero.sh, which already holds a place there

Run after `tools/pipeline.sh character` finished (it writes the skin with borrowed moves). Reads the .glb in
pipeline/<id>/source/, imports each clip (the import capitalizes the name: idle becomes imported/Idle), points content/skins/<id>_default.tres at them and reads the hit
moments again. Needs GODOT_BIN; every Godot start goes through tools/heavy.sh.
"""
import json
import os
import re
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
os.chdir(ROOT)
CLIPS = ["idle", "basic", "light", "heavy", "ultimate", "hit", "stagger", "victory"]
# Defeat stays the shared one: the Storm "dow" clips keep him upright here (the game lays the body down itself).
QUEUE = [] if "--inside" in sys.argv else ["tools/heavy.sh"]


def run(*cmd):
    r = subprocess.run([*QUEUE, *cmd], capture_output=True, text=True)
    print("\n".join((r.stdout + r.stderr).strip().splitlines()[-4:]), flush=True)
    if r.returncode or "SCRIPT ERROR" in r.stdout + r.stderr:
        sys.exit("into_game: failed (exit %d): %s" % (r.returncode, " ".join(cmd)))


hero = sys.argv[1]
# The exported .glb carries its own clips, so Godot gives the model a second AnimationPlayer that the battle
# finds first: he stands in the rest pose in every move. Turn that import off (our clips live in the .res files).
imp = "assets/characters/%s/%s.glb.import" % (hero, hero)
s = open(imp, encoding="utf-8").read()
if "animation/import=true" in s:
    open(imp, "w", encoding="utf-8").write(s.replace("animation/import=true", "animation/import=false"))
    run("tools/godot.sh", "headless", "--import")
# Some Storm bodies come without an idle, hit or victory. pipeline/<id>/kit.json may say "borrow": {"idle": "shisui"}:
# that clip is then taken from the other hero's .glb (all Storm skeletons share one bone map).
kit = "pipeline/%s/kit.json" % hero
borrow = json.load(open(kit, encoding="utf-8")).get("borrow", {}) if os.path.exists(kit) else {}
for clip in CLIPS:
    glb = "pipeline/{0}/source/{0}.glb".format(borrow.get(clip, hero))
    run("tools/anim/import_clip.sh", hero, glb, "--anim", clip, "--name", clip,
        "--bonemap", "tools/anim/bonemaps/storm.json", *(["--loop"] if clip == "idle" else []))

path = "content/skins/%s_default.tres" % hero
s = open(path, encoding="utf-8").read()
for field, clip in (("anim_idle", "idle"), ("anim_attack", "basic"), ("anim_hit", "hit")):
    s = re.sub(r'^%s = .*$' % field, '%s = &"imported/%s"' % (field, clip.capitalize()), s, flags=re.M)
moves = ",\n".join('&"%s_%s": [&"imported/%s"]' % (hero, m, m.capitalize()) for m in ("basic", "light", "heavy", "ultimate"))
s = re.sub(r"^move_anims = \{.*?^\}", "move_anims = {\n%s\n}" % moves, s, flags=re.M | re.S)
for moment, clip in (("heavy_hit", "hit"), ("stagger_start", "stagger"), ("stagger_loop", "stagger"),
                     ("stagger_recover", "idle"), ("victory", "victory")):
    s = re.sub(r'^&"%s": &"[^"]*"' % moment, '&"%s": &"imported/%s"' % (moment, clip.capitalize()), s, flags=re.M)
open(path, "w", encoding="utf-8").write(s)
run("tools/pipeline.sh", "character", hero, "--only", "marks")

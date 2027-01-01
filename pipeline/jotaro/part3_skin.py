#!/usr/bin/env python3
"""Makes the Part 3 body (jotaro_part3_storm.glb) into a model scene that plays Jotaro's own clip libraries.

    python3 pipeline/jotaro/part3_skin.py      then: a Godot import through tools/heavy.sh. Needs nothing else.

Writes assets/characters/jotaro/skins/part3/ (model, import settings with the JoJo bone list, model scene) and the
drawn-look (toon) preset content/presentation/toon/jotaro_part3_toon.tres.
"""
import json
import os
import shutil
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
os.chdir(ROOT)
sys.path.insert(0, "tools/pipeline")
import pipeline

HERE = "assets/characters/jotaro/skins/part3"
NAME = "jotaro_part3"
glb = HERE + "/" + NAME + ".glb"
os.makedirs(HERE, exist_ok=True)
# style_fit.py works on hero ids: give it a passing id, then move what it made beside the skin (tools/storm/skin.sh)
os.makedirs("pipeline/%s/work" % NAME, exist_ok=True)
# one "Face" mesh with face shapes, and irises
subprocess.run([sys.executable, "pipeline/jotaro/part3_face.py", "pipeline/jotaro/source/jotaro_part3_storm.glb",
                "pipeline/%s/work/%s_rigged.glb" % (NAME, NAME)], check=True)
open("pipeline/%s/manifest.json" % NAME, "w").write('{"style": {"enabled": true}}')
subprocess.run([sys.executable, "tools/pipeline/style_fit.py", NAME, "--no-import"], check=True)
shutil.rmtree(HERE + "/toon", ignore_errors=True)
shutil.move("assets/characters/%s/toon" % NAME, HERE + "/toon")
preset = "content/presentation/toon/%s_toon.tres" % NAME
for path in [preset] + [HERE + "/toon/" + f for f in os.listdir(HERE + "/toon") if f.endswith(".import")]:
    text = open(path).read().replace("res://assets/characters/%s/toon" % NAME, "res://%s/toon" % HERE)
    open(path, "w").write(text)
shutil.copy("pipeline/%s/work/%s_styled.glb" % (NAME, NAME), glb)
shutil.rmtree("assets/characters/" + NAME)
shutil.rmtree("pipeline/" + NAME)
bonemap = json.load(open("tools/anim/bonemaps/storm.json"))["map"]
text = pipeline.import_template(glb, bonemap).replace("animation/import=true", "animation/import=false")
open(glb + ".import", "w").write(text)
scene = open("assets/characters/jotaro/jotaro_model.tscn").read()
scene = scene.replace("res://assets/characters/jotaro/jotaro.glb", "res://" + glb)
open(HERE + "/" + NAME + "_model.tscn", "w").write(scene)

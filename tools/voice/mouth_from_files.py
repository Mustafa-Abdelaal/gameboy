#!/usr/bin/env python3
"""Mouth timings for a hero whose lines are already sound files (from a game): every .wav in assets/audio/<hero>/voice.
Heroes with a voice made by voice.py use `tools/voice/voice.sh <hero> mouth` instead. Then `tools/godot.sh import`.
    python3 tools/voice/mouth_from_files.py <hero>"""
import glob, json, os, subprocess, sys, types

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import voice

hero = sys.argv[1]
folder = os.path.join(voice.REPO, "assets", "audio", hero, "voice")
files = sorted(glob.glob(os.path.join(folder, "*.wav")))
if not files:
    voice.stop("no .wav in %s" % folder)
r = voice.tool("measure", "sound.py", "mouth", "--step", str(voice.STEP), "--smooth", str(voice.SMOOTH), "--quiet", str(voice.QUIET),
               "--files", *files, stdout=subprocess.PIPE, text=True)
if r.returncode:
    voice.stop("the mouth timings failed, see above")
path = voice.mouth_path(hero)
h = types.SimpleNamespace(id=hero, res="res://assets/audio/%s/voice/" % hero)
text = voice.mouth_tres(h, json.loads(r.stdout)).replace("tools/voice/voice.sh %s mouth" % hero, "tools/voice/mouth_from_files.py %s" % hero)
open(path, "w", encoding="utf-8", newline="\n").write(text)
print("WROTE %s (%d lines)" % (os.path.relpath(path, voice.REPO), len(files)))

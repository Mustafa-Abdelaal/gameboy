#!/usr/bin/env python3
"""Cuts Sonic's (and Shadow's) voice lines from the recordings and writes his sound and subtitle files.
Run with the voice tools' "measure" environment, after pipeline/sonic/sounds.py (the effect sounds):
    $VOICE_HOME/envs/measure/bin/python pipeline/sonic/voice/build.py
Sources: inbox/Sonic/references/voice/ (rows in docs/assets.md). The cuts sit in the pauses; ears.py shows what
speech recognition hears there. Nobody has listened to any of them.
"""
import json
import os
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(HERE)))
sys.path.insert(0, os.path.dirname(HERE))
from sounds import SOUNDS  # noqa: E402

SOURCES = os.path.join(ROOT, "inbox", "Sonic", "references", "voice")
VOICE = "assets/audio/sonic/voice"
LOUD = -17.0  # LUFS, as the other heroes' lines

# (file name, key without "<who>_vo_", recording, start s, end s, priority, English subtitle)
LINES = [
]


def cut():
    plan = [{"from": os.path.join(SOURCES, source), "to": os.path.join(ROOT, VOICE, name + ".wav"), "cut": [a, b], "loud": LOUD, "longest": 6.0}
            for name, _key, source, a, b, _prio, _text in LINES]
    with tempfile.NamedTemporaryFile("w", suffix=".json", delete=False) as f:
        json.dump(plan, f)
    subprocess.run([sys.executable, "-B", os.path.join(ROOT, "tools", "voice", "sound.py"), "finish", "--plan", f.name], check=True)
    os.remove(f.name)


def loudness(paths):
    out = subprocess.run([sys.executable, "-B", os.path.join(ROOT, "tools", "voice", "sound.py"), "loud", *paths], check=True, capture_output=True, text=True).stdout
    return [float(line.split(" LUFS")[0].split()[-1]) for line in out.splitlines() if "LUFS" in line]


def write(path, kind, field, blocks):
    head = f'[gd_resource type="Resource" script_class="{kind}Map" format=3]\n\n'
    head += f'[ext_resource type="Script" path="res://game/content_types/{kind.lower()}_map.gd" id="1_map"]\n'
    head += f'[ext_resource type="Script" path="res://game/content_types/{kind.lower()}_entry.gd" id="2_ent"]\n\n'
    body = "".join(f'[sub_resource type="Resource" id="{i}"]\nscript = ExtResource("2_ent")\n{text}\n' for i, text in blocks)
    refs = ", ".join(f'SubResource("{i}")' for i, _ in blocks)
    with open(os.path.join(ROOT, path), "w") as f:
        f.write(head + body + f'[resource]\nscript = ExtResource("1_map")\nid = &"sonic"\n{field} = Array[ExtResource("2_ent")]([{refs}])\n')


def data():
    sounds, subtitles, voices = [], [], {}
    for name, key, _source, _a, _b, priority, text in LINES:
        who = name.split("_vo_")[0]
        voices.setdefault((who, key), [priority, []])[1].append((name, text))
    for (who, key), (priority, takes) in voices.items():
        full = f"{who}_vo_{key}"
        block = f'key = &"{full}"\npath = "res://{VOICE}/{takes[0][0]}.wav"\nvolume_db = -2.0\n'
        if len(takes) > 1:
            block += "variants = Array[String]([%s])\n" % ", ".join(f'"res://{VOICE}/{n}.wav"' for n, _ in takes[1:])
        sounds.append((full, block + f'priority = {priority}\nbus = &"Voice"\n'))
        lines = ",\n".join(f'"{n}": "{t}"' for n, t in takes)
        speaker = "Sonic" if who == "sonic" else "Shadow"
        color = "Color(0.35, 0.6, 1, 1)" if who == "sonic" else "Color(1, 0.3, 0.3, 1)"
        subtitles.append((full, f'key = &"{full}"\nspeaker = "{speaker}"\ncolor = {color}\nlines = {{\n{lines}\n}}\n'))
    files = [os.path.join(ROOT, "assets/audio/sonic/sfx", f"sonic_{n}.wav") for n in SOUNDS]
    for (name, (_tail, _speed, level, extra)), now in zip(SOUNDS.items(), loudness(files)):
        block = f'key = &"sonic_{name}"\npath = "res://assets/audio/sonic/sfx/sonic_{name}.wav"\nvolume_db = {round(min(level - now, 6.0), 1)}\n'
        if "layers" in extra:
            block += f'layers = Array[StringName]([&"{extra["layers"]}"])\n'
        if "duck_seconds" in extra:
            block += f'duck_seconds = {extra["duck_seconds"]}\n'
        sounds.append((f"sonic_{name}", block))
    write("content/audio/sounds/sonic.tres", "Audio", "sounds", sounds)
    write("content/audio/subtitles/sonic.tres", "Subtitle", "entries", subtitles)


if __name__ == "__main__":
    cut()
    data()

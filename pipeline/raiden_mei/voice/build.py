#!/usr/bin/env python3
"""Cuts Raiden Mei's (Herrscher of Thunder) voice lines and writes her sound and subtitle files.
Run from the repo with the voice tools' environments, each step through tools/heavy.sh:
    measure: build.py raw <work folder>                          # the cuts, as wav, under <work>/raw
    demucs:  separate.py htdemucs_ft <work>/voice <noisy wavs>   # only the lines marked True below
    measure: build.py finish <work folder>                       # trim, -17 LUFS, the .wav and .tres files
Sources: inbox/raiden_mei/references/clips/ (rows in docs/assets.md). Nobody has listened to any cut.
"""
import json
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(HERE)))
sys.path.insert(0, os.path.join(ROOT, "pipeline", "sonic", "voice"))

# the films are only in the main folder; inbox/ is not copied into the helpers' folders
SOURCES = os.environ.get("MEI_SOURCES", "/mnt/f/Projects/gameboy/inbox/raiden_mei/references/clips")
VOICE = "assets/audio/raiden_mei/voice"
LOUD = -17.0  # LUFS, as the other heroes' lines

# (key without "raiden_mei_vo_", recording, start s, end s, has music or game noise under it, priority, English subtitle)
LINES = [
]


def name(key):
    return "raiden_mei_vo_" + key


def raw(work):
    import soundfile as sf
    from ears import load

    loaded = {}
    os.makedirs(os.path.join(work, "raw"), exist_ok=True)
    for key, source, a, b, _noisy, _priority, _text in LINES:
        if source not in loaded:
            loaded[source] = load(os.path.join(SOURCES, source), 48000)
        sf.write(os.path.join(work, "raw", name(key) + ".wav"), loaded[source][int(a * 48000):int(b * 48000)], 48000, subtype="FLOAT")


def finish(work):
    plan = [{"from": os.path.join(work, "voice" if noisy else "raw", name(key) + ".wav"), "to": os.path.join(ROOT, VOICE, name(key) + ".wav"), "loud": LOUD, "longest": 10.0}
            for key, _source, _a, _b, noisy, _priority, _text in LINES]
    plan_file = os.path.join(work, "plan.json")
    with open(plan_file, "w") as f:
        json.dump(plan, f)
    subprocess.run([sys.executable, "-B", os.path.join(ROOT, "tools", "voice", "sound.py"), "finish", "--plan", plan_file], check=True)


def write(path, kind, field, blocks):
    head = f'[gd_resource type="Resource" script_class="{kind}Map" format=3]\n\n'
    head += f'[ext_resource type="Script" path="res://game/content_types/{kind.lower()}_map.gd" id="1_map"]\n'
    head += f'[ext_resource type="Script" path="res://game/content_types/{kind.lower()}_entry.gd" id="2_ent"]\n\n'
    body = "".join(f'[sub_resource type="Resource" id="{i}"]\nscript = ExtResource("2_ent")\n{text}\n' for i, text in blocks)
    refs = ", ".join(f'SubResource("{i}")' for i, _ in blocks)
    with open(os.path.join(ROOT, path), "w") as f:
        f.write(head + body + f'[resource]\nscript = ExtResource("1_map")\nid = &"raiden_mei"\n{field} = Array[ExtResource("2_ent")]([{refs}])\n')


def data():
    sounds, subtitles = [], []
    for key, _source, _a, _b, _noisy, priority, text in LINES:
        full = name(key)
        sounds.append((full, f'key = &"{full}"\npath = "res://{VOICE}/{full}.wav"\nvolume_db = -2.0\npriority = {priority}\nbus = &"Voice"\n'))
        subtitles.append((full, f'key = &"{full}"\nspeaker = "Raiden Mei"\ncolor = Color(0.72, 0.5, 1, 1)\nlines = {{\n"{full}": "{text}"\n}}\n'))
    write("content/audio/sounds/raiden_mei.tres", "Audio", "sounds", sounds)
    write("content/audio/subtitles/raiden_mei.tres", "Subtitle", "entries", subtitles)


if __name__ == "__main__":
    step, folder = sys.argv[1], sys.argv[2]
    if step == "raw":
        raw(folder)
    else:
        finish(folder)
        data()

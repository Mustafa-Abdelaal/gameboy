#!/usr/bin/env python3
"""Cuts Raiden Mei's (Herrscher of Thunder) voice lines and writes her sound and subtitle files.
Run from the repo with the voice tools' environments, each step through tools/heavy.sh:
    measure: build.py raw <work folder>                          # the cuts, as wav, under <work>/raw
    demucs:  separate.py htdemucs_ft <work>/voice <noisy wavs>   # only the lines marked True below
    measure: build.py finish <work folder>                       # trim, -17 LUFS, the .wav and .tres files
    then:    python3 tools/voice/mouth_from_files.py raiden_mei   # how far her mouth opens, per frame
Sources: inbox/raiden_mei/references/clips/ (rows in docs/assets/raiden_mei.md). Nobody has listened to any cut.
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

# (key without "raiden_mei_vo_", recording, window start s, window end s (None = its end), has music or game noise under it,
#  part of the window to keep (None = all), priority, English subtitle)
LINES = [
    ("battle_start", "hot_bridge_nobgm_jp.m4a", 223.25, 228.00, False, None, 2, "Stay on your guard. You never know when danger will come."),
    ("turn_start", "hot_battle_voice_jp.webm", 111.10, 112.65, True, None, 1, "Commencing action."),
    ("turn_start_2", "hot_battle_voice_jp.webm", 113.60, 114.70, True, None, 1, "Let's go."),
    ("ultimate_ready", "hot_showcase.mp4", 0.00, None, True, (33.80, 35.30), 1, "The thunder is coming..."),
    ("heavy", "hot_ult_lines_jp.m4a", 0.00, None, True, (8.42, 10.20), 2, "Cut in two with one stroke!"),
    ("ult_wind", "hot_ult_lines_jp.m4a", 0.00, None, True, (3.10, 6.45), 3, "Strong wind, obey me."),
    ("ult_kurikara", "hot_ult_lines_jp.m4a", 0.00, None, True, (0.25, 2.80), 3, "Roar, Kurikara."),
    ("ult_chidori", "hot_ult_lines_jp.m4a", 0.00, None, True, (6.45, 8.42), 3, "Chidori, draw!"),
    ("battle_won", "mei_bridge_jp.mp4", 48.75, 51.20, True, None, 2, "What would you like for dinner tonight?"),
    ("idle_food", "mei_bridge_jp.mp4", 161.50, 165.55, True, None, 1, "The food budget is gone on Kiana's share alone."),
    ("kiana_safe", "hot_bridge_nobgm_jp.m4a", 110.35, 114.60, False, None, 2, "As long as Kiana is safe, I don't care what becomes of me."),
    ("idle_sunlight", "hot_motions_voice_jp.mp4", 255.00, 267.80, True, (4.30, 12.80), 1, "The sunlight is warm. May she always be able to bask in sun like this."),
]


def name(key):
    return "raiden_mei_vo_" + key


def raw(work):
    import soundfile as sf
    from ears import load

    loaded = {}
    os.makedirs(os.path.join(work, "raw"), exist_ok=True)
    for key, source, a, b, _noisy, _keep, _priority, _text in LINES:
        if source not in loaded:
            loaded[source] = load(os.path.join(SOURCES, source), 48000)
        sf.write(os.path.join(work, "raw", name(key) + ".wav"), loaded[source][int(a * 48000):None if b is None else int(b * 48000)], 48000, subtype="FLOAT")


def finish(work):
    plan = [{"from": os.path.join(work, "voice" if noisy else "raw", name(key) + ".wav"), "to": os.path.join(ROOT, VOICE, name(key) + ".wav"), "loud": LOUD, "longest": 10.0, "cut": keep}
            for key, _source, _a, _b, noisy, keep, _priority, _text in LINES]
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
    for key, _source, _a, _b, _noisy, _keep, priority, text in LINES:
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

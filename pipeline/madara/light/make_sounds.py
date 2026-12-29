"""Cuts the sounds of Madara's light out of the real Naruto Storm 1 effects in assets/audio/madara/sfx/, played slower (deeper) and laid
over each other, like pipeline/madara/ultimate/make_sounds.py. Nothing is generated. From the repo's top folder:
uv run --no-project --with numpy --with soundfile python pipeline/madara/light/make_sounds.py"""
import numpy as np
import soundfile as sf

FOLDER = "assets/audio/madara/sfx/"
RATE = 44100
# name: (seconds, fade in, fade out, [(source, starts at second, pace: 0.5 = half as fast and an octave lower, loudness)])
SOUNDS = {
    "light_stream": (1.0, 0.03, 0.5, [("nuns1_battle_12", 0.0, 0.9, 1.0), ("nuns1_battle_63", 0.0, 0.8, 0.6), ("nuns1_hugebtl_31", 0.12, 1.0, 0.8)]),
    "light_run": (1.2, 0.9, 0.04, [("nuns1_hugebtl", 0.0, 0.8, 1.0), ("nuns1_hugebtl_27", 0.1, 0.8, 0.8), ("nuns1_battle_63", 0.0, 0.6, 0.8)]),
    "light_hit": (2.4, 0.0, 1.3, [("nuns1_hugebtl_21", 0.0, 0.6, 1.0), ("nuns1_hugebtl_31", 0.0, 0.8, 0.7), ("nuns1_battle_125", 0.03, 0.6, 0.8), ("nuns1_hugebtl_21", 0.0, 0.35, 1.0)]),
    # Deep and long, under the hit and the burning wall.
    "light_rumble": (3.0, 0.02, 1.6, [("nuns1_hugebtl", 0.0, 0.42, 1.0), ("nuns1_hugebtl_27", 0.2, 0.4, 0.8), ("nuns1_battle_63", 0.0, 0.4, 0.9), ("nuns1_battle_12", 0.9, 0.45, 0.6)]),
    "light_last": (1.8, 0.0, 1.0, [("nuns1_battle_125", 0.0, 0.75, 1.0), ("nuns1_hugebtl_3", 0.0, 0.8, 0.6)]),
    "light_out": (1.6, 0.1, 1.1, [("nuns1_hugebtl_32", 0.0, 0.75, 0.6), ("nuns1_hugebtl_5", 0.1, 0.7, 1.0), ("nuns1_battle_63", 0.0, 0.5, 0.35)]),
}

for name, (seconds, fade_in, fade_out, parts) in SOUNDS.items():
    mix = np.zeros(int(seconds * RATE))
    for source, start, pace, loud in parts:
        a, rate = sf.read(FOLDER + source + ".ogg", always_2d=True)
        a = np.interp(np.arange(0, len(a) - 1, pace * rate / RATE), np.arange(len(a)), a.mean(1))
        at = int(start * RATE)
        n = min(len(a), len(mix) - at)
        tail = min(n, int(0.3 * RATE))
        a = a[:n].copy()
        if n < len(mix) - at:
            a[-tail:] *= np.linspace(1, 0, tail)
        mix[at:at + n] += a * loud
    t = np.arange(len(mix)) / RATE
    if fade_in:
        mix *= np.clip(t / fade_in, 0, 1) ** 1.5
    mix *= np.clip((seconds - t) / fade_out, 0, 1)
    mix = np.tanh(mix / np.abs(mix).max() * 1.6)
    sf.write(FOLDER + name + ".ogg", mix / np.abs(mix).max() * 0.71, RATE)

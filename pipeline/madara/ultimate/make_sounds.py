"""Cuts the sounds of Madara's ultimate out of the real Naruto Storm 1 effects already in assets/audio/madara/sfx/:
played slower, so they are deeper and longer (a mountain, not a fireball), and laid over each other. Nothing is generated.
Run from the repo's top folder: uv run --no-project --with numpy --with soundfile python pipeline/madara/ultimate/make_sounds.py"""
import numpy as np
import soundfile as sf

FOLDER = "assets/audio/madara/sfx/"
RATE = 44100
# name: (seconds, fade in, fade out, [(source file, starts at second, pace: 0.5 = half as fast and an octave lower, loudness)])
SOUNDS = {
    "ult_dark": (3.6, 0.35, 1.6, [("nuns1_hugebtl_21", 0.0, 0.6, 1.0), ("nuns1_battle_63", 0.4, 0.7, 0.5)]),
    "ult_sink": (4.6, 2.0, 0.2, [("nuns1_battle_63", 0.0, 0.62, 1.0), ("nuns1_battle_12", 0.6, 0.45, 0.16), ("nuns1_hugebtl_5", 1.5, 0.6, 0.25), ("nuns1_battle_63", 2.2, 0.5, 1.0)]),
    "ult_close": (3.0, 1.8, 0.12, [("nuns1_battle_63", 0.0, 0.55, 1.0), ("nuns1_battle_12", 0.3, 0.45, 0.2)]),
    "ult_land": (3.6, 0.0, 1.8, [("nuns1_battle_125", 0.0, 0.72, 1.0), ("nuns1_battle_127", 0.0, 0.62, 0.7), ("nuns1_battle_63", 0.5, 0.6, 0.55), ("nuns1_hugebtl_5", 1.1, 0.6, 0.3)]),
    "ult_touch": (0.45, 0.0, 0.2, [("nuns1_hugebtl_31", 0.0, 0.9, 1.0), ("nuns1_battle_127", 0.0, 0.8, 0.5)]),
    "ult_crash": (5.2, 0.0, 2.6, [("nuns1_hugebtl_17", 0.0, 0.7, 1.0), ("nuns1_hugebtl_21", 0.0, 0.55, 0.9), ("nuns1_hugebtl_3", 0.05, 0.7, 0.6),
                                   ("nuns1_battle_125", 0.7, 0.6, 0.7), ("nuns1_battle_127", 0.9, 0.55, 0.55), ("nuns1_battle_63", 1.4, 0.55, 0.6), ("nuns1_hugebtl_5", 2.0, 0.55, 0.3)]),
    "ult_crumbs": (2.4, 0.05, 1.2, [("nuns1_hugebtl_5", 0.0, 0.7, 1.0), ("nuns1_battle_127", 0.3, 0.5, 0.35)]),
}


def slowed(name, pace):
    a, rate = sf.read(FOLDER + name + ".ogg", always_2d=True)
    a = a.mean(1)
    return np.interp(np.arange(0, len(a) - 1, pace * rate / RATE), np.arange(len(a)), a)


for name, (seconds, fade_in, fade_out, parts) in SOUNDS.items():
    mix = np.zeros(int(seconds * RATE))
    for source, start, pace, loud in parts:
        a, at = slowed(source, pace), int(start * RATE)
        n = min(len(a), len(mix) - at)
        a = a[:n].copy()
        tail = min(n, int(0.3 * RATE))
        a[-tail:] *= np.linspace(1, 0, tail)
        mix[at:at + n] += a * loud
    t = np.arange(len(mix)) / RATE
    if fade_in:
        mix *= np.clip(t / fade_in, 0, 1) ** 1.5
    mix *= np.clip((seconds - t) / fade_out, 0, 1)
    mix = np.tanh(mix / np.abs(mix).max() * 1.6)
    sf.write(FOLDER + name + ".ogg", mix / np.abs(mix).max() * 0.71, RATE)

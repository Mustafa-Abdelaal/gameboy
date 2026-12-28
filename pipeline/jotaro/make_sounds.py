"""Makes the sounds of Jotaro's moves: own synthesis, two punch layers from Kenney (CC0). Deterministic (fixed seeds).
Run from the repo root: ~/.cache/gameboy-study-scratch/voice/envs/measure/bin/python pipeline/jotaro/make_sounds.py
Writes assets/audio/jotaro/sfx/*.wav (48 kHz, 16-bit, mono)."""
import os

import numpy as np
import soundfile as sf
from scipy.signal import butter, resample_poly, sosfilt

RATE = 48000
OUT = "assets/audio/jotaro/sfx"
KENNEY = "assets/audio/sfx/kenney/"


def times(seconds):
    return np.arange(int(seconds * RATE)) / RATE


def noise(seed, n):
    return np.random.default_rng(seed).uniform(-1, 1, n)


def band(x, lo, hi):
    return sosfilt(butter(2, [lo, hi], "bandpass", fs=RATE, output="sos"), x)


def low(x, hi):
    return sosfilt(butter(4, hi, "lowpass", fs=RATE, output="sos"), x)


def glide(f0, f1, seconds):
    """A sine whose pitch slides from f0 to f1."""
    f = f0 * (f1 / f0) ** (times(seconds) / seconds)
    return np.sin(2 * np.pi * np.cumsum(f) / RATE)


def shape(x, attack, power):
    t = np.linspace(0, 1, len(x))
    return x * np.where(t < attack, t / max(attack, 1e-9), ((1 - t) / (1 - attack)) ** power)


def kenney(name, pitch):
    """A Kenney punch, played lower (pitch under 1 makes it deeper and longer)."""
    x, rate = sf.read(KENNEY + name + ".ogg")
    x = x.mean(axis=1) if x.ndim > 1 else x
    x = resample_poly(x, RATE, int(round(rate * pitch)))
    return x / np.abs(x).max()


def mix(*parts):
    """parts: (samples, gain, start seconds)."""
    n = max(int(s * RATE) + len(x) for x, _, s in parts)
    out = np.zeros(n)
    for x, gain, start in parts:
        i = int(start * RATE)
        out[i:i + len(x)] += x * gain
    return out


def save(name, x, peak):
    x = x / np.abs(x).max() * peak
    fade = int(0.004 * RATE)
    x[:fade] *= np.linspace(0, 1, fade)
    x[-fade * 4:] *= np.linspace(1, 0, fade * 4)
    sf.write("%s/%s.wav" % (OUT, name), x, RATE, subtype="PCM_16")
    print("%-24s %.2f s" % (name, len(x) / RATE))


def unit(x):
    return x / np.abs(x).max()


def main():
    os.makedirs(OUT, exist_ok=True)
    # The stand appearing: a low swell, a slow ghostly beat between two near tones, air rising.
    n = len(times(0.9))
    swell = shape(unit(glide(48, 96, 0.9) + 0.7 * glide(51, 101, 0.9) + 0.25 * glide(145, 290, 0.9)), 0.6, 1.6)
    air = shape(unit(band(noise(1, n), 250, 1400)), 0.65, 2.0)
    appear = mix((swell, 1.0, 0), (air, 0.35, 0))
    save("stand_appear", appear, 0.7)
    # Leaving: the same, backwards and twice as fast.
    save("stand_leave", resample_poly(appear[::-1], 1, 2), 0.55)
    # Three punches, each deeper than the one before. The third ends with a short sharp accent.
    for i, (kick, hit, pitch) in enumerate([(92, "impactPunch_heavy_000", 0.85), (72, "impactPunch_heavy_001", 0.7), (56, "impactPunch_heavy_002", 0.57)]):
        seconds = 0.28 + 0.08 * i
        thump = shape(glide(kick * 1.9, kick * 0.6, seconds), 0.01, 2.6)
        parts = [(kenney(hit, pitch), 0.9, 0), (thump, 0.8 + 0.15 * i, 0)]
        if i == 2:
            crack = shape(unit(band(noise(3, len(times(0.07))), 1800, 7000)), 0.02, 3.0)
            parts += [(crack, 0.55, 0), (kenney("impactPlate_heavy_001", 0.8), 0.3, 0.02)]
        save("punch_%d" % (i + 1), mix(*parts), 0.8 + 0.06 * i)
    # An arm moving: a short whoosh.
    save("arm_move", shape(unit(band(noise(4, len(times(0.18))), 500, 2400)), 0.55, 2.0), 0.45)
    # Time stop, building up: a low tone climbing and trembling faster.
    t = times(1.2)
    climb = unit(glide(55, 220, 1.2) + 0.5 * glide(82, 330, 1.2))
    tremble = 0.7 + 0.3 * np.sin(2 * np.pi * np.cumsum(3 + 14 * t / 1.2) / RATE)
    save("time_stop_build", shape(climb * tremble + 0.25 * unit(band(noise(5, len(t)), 600, 3000)) * (t / 1.2) ** 2, 0.93, 1.5), 0.6)
    # Time stops: one deep hit that falls away, with a glassy ring fading under it.
    t = times(1.8)
    boom = shape(glide(120, 28, 1.8), 0.004, 2.4)
    ring = shape(unit(sum(np.sin(2 * np.pi * f * t) for f in (523.0, 787.0, 1181.0))), 0.01, 4.0)
    thud = shape(unit(low(noise(6, len(times(0.35))), 300)), 0.02, 3.0)
    save("time_stop_hit", mix((boom, 1.0, 0), (thud, 0.7, 0), (ring, 0.18, 0.01)), 0.9)
    # The stopped world: a very quiet low hum (quiet by its peak here, the game can turn it down further).
    t = times(4.0)
    hum = sum(a * np.sin(2 * np.pi * f * t) for f, a in ((55.0, 1.0), (82.5, 0.5), (110.25, 0.3)))
    hum = unit(hum + 0.6 * unit(low(noise(7, len(t)), 220)))
    edge = int(0.5 * RATE)
    hum[:edge] *= np.linspace(0, 1, edge)
    hum[-edge:] *= np.linspace(1, 0, edge)
    save("stopped_world_tone", hum, 0.16)
    # Time runs again: the hit backwards rushing up, then a snap.
    rush = resample_poly(mix((boom, 1.0, 0), (thud, 0.7, 0))[::-1], 2, 5)
    snap = shape(unit(band(noise(8, len(times(0.3))), 300, 5000)), 0.01, 3.5)
    save("time_resume", mix((shape(rush, 0.97, 1.0), 0.8, 0), (snap, 0.8, len(rush) / RATE - 0.03)), 0.8)


if __name__ == "__main__":
    main()

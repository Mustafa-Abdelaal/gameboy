#!/usr/bin/env python3
"""Loudness of the WAVs tools/measure_mix.gd records (no numpy needed).
Max momentary loudness (400 ms, BS.1770 K-weighting) and true peak (4x oversampled around the peaks)."""
import array, glob, math, os, sys, wave

# BS.1770 K-weighting at 48 kHz; other rates are close enough through the same filters.
STAGES = [((1.53512485958697, -2.69169618940638, 1.19839281085285), (-1.69065929318241, 0.73248077421585)),
          ((1.0, -2.0, 1.0), (-1.99004745483398, 0.99007225036621))]
TAPS = [[(math.sin(math.pi * (k - f)) / (math.pi * (k - f))) * (0.5 + 0.5 * math.cos(math.pi * (k - f) / 8))
         for k in range(-7, 9)] for f in (0.25, 0.5, 0.75)]


def db(x):
    return 20 * math.log10(x + 1e-12)


def measure(path):
    with wave.open(path) as w:
        ch, rate = w.getnchannels(), w.getframerate()
        assert w.getsampwidth() == 2
        data = array.array("h", w.readframes(w.getnframes()))
    hop = rate // 10
    energy, peak = None, 0.0
    for c in range(ch):
        x = [v / 32768 for v in data[c::ch]]
        sp = max(map(abs, x), default=0.0)
        peak = max(peak, sp)
        for i in range(7, len(x) - 8):
            if abs(x[i]) > 0.6 * sp and sp > 0.1:
                for t in TAPS:
                    peak = max(peak, abs(sum(a * b for a, b in zip(t, x[i - 7:i + 9]))))
        for (b0, b1, b2), (a1, a2) in STAGES:
            z1 = z2 = 0.0
            for i, v in enumerate(x):
                y = b0 * v + z1
                z1 = b1 * v - a1 * y + z2
                z2 = b2 * v - a2 * y
                x[i] = y
        sq = [sum(v * v for v in x[i:i + hop]) for i in range(0, len(x), hop)]
        energy = sq if energy is None else [a + b for a, b in zip(energy, sq)]
    win = [sum(energy[i:i + 4]) / (4 * hop) for i in range(max(len(energy) - 3, 1))]
    return -0.691 + 10 * math.log10(max(win) + 1e-20), db(peak)


got = {}
for p in glob.glob(os.path.join(sys.argv[1], "*.wav")):
    got.setdefault(os.path.basename(p).split(".")[0], []).append(measure(p))
music = got["music"][0][0]
print("%-16s %18s %8s %9s" % ("sound", "LUFS (min..max)", "vs music", "peak dBTP"))
for k in sorted(got, key=lambda k: min(v[0] for v in got[k])):
    lo, hi = min(v[0] for v in got[k]), max(v[0] for v in got[k])
    print("%-16s %8.1f .. %6.1f %+8.1f %9.1f" % (k, lo, hi, lo - music, max(v[1] for v in got[k])))

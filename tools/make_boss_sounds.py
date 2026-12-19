"""Makes the boss's sounds (fire roar, crackle, low dread tones, impacts) from noise and sine waves.
Own synthesis, deterministic (fixed seeds). Run from the repo root: python3 -I tools/make_boss_sounds.py
Writes assets/audio/sfx/flame_reaver/*.wav (44.1 kHz, 16-bit, mono)."""
import math, os, random, struct, wave

RATE = 44100
OUT = "assets/audio/sfx/flame_reaver"


def lowpass(x, f0, f1):
    out, y, n = [], 0.0, len(x)
    for i, v in enumerate(x):
        f = f0 * (f1 / f0) ** (i / n)
        a = 1.0 - math.exp(-2 * math.pi * f / RATE)
        y += a * (v - y)
        out.append(y)
    return out


def noise(rnd, n):
    return [rnd.uniform(-1, 1) for _ in range(n)]


def env(n, attack, power):
    a = max(int(attack * RATE), 1)
    return [(i / a) ** 2 if i < a else (1.0 - (i - a) / max(n - a, 1)) ** power for i in range(n)]


def roar(rnd, n, f0, f1, flutter):
    """Filtered noise whose loudness wavers like a fire."""
    body = lowpass(lowpass(noise(rnd, n), f0, f1), f0 * 1.5, f1 * 1.5)
    wob = lowpass(noise(rnd, n), flutter, flutter)
    top = max(abs(v) for v in wob) or 1.0
    return [b * (1.0 + 0.8 * w / top) for b, w in zip(body, wob)]


def crackle(rnd, n, per_second):
    out = [0.0] * n
    for _ in range(int(per_second * n / RATE)):
        at = rnd.randrange(n)
        size = rnd.uniform(0.3, 1.0)
        length = int(rnd.uniform(0.001, 0.008) * RATE)
        for i in range(min(length, n - at)):
            out[at + i] += rnd.uniform(-1, 1) * size * (1.0 - i / length) ** 3
    return out


def tone(n, f0, f1, harmonics=(1.0,), tremble=0.0):
    out, phase = [], 0.0
    for i in range(n):
        t = i / n
        f = f0 * (f1 / f0) ** t * (1.0 + tremble * math.sin(2 * math.pi * 5.5 * i / RATE))
        phase += 2 * math.pi * f / RATE
        out.append(sum(a * math.sin(phase * (k + 1)) for k, a in enumerate(harmonics)))
    return out


def norm(x):
    top = max(abs(v) for v in x) or 1.0
    return [v / top for v in x]


def mix(n, *parts):
    """parts: (samples, envelope, gain, start seconds)"""
    out = [0.0] * n
    for samples, e, gain, start in parts:
        at = int(start * RATE)
        for i, (s, k) in enumerate(zip(norm(samples), e)):
            if at + i < n:
                out[at + i] += s * k * gain
    return out


def save(name, samples, peak):
    os.makedirs(OUT, exist_ok=True)
    samples = [v * peak for v in norm([math.tanh(1.4 * v) for v in samples])]
    fade = int(0.02 * RATE)
    for i in range(fade):
        samples[-1 - i] *= i / fade
    with wave.open("%s/%s.wav" % (OUT, name), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, v)) * 32767)) for v in samples))


def part(rnd, seconds, kind, gain, start=0.0, attack=0.01, power=2.0):
    n = int(seconds * RATE)
    kind_name, args = kind[0], kind[1:]
    if kind_name == "roar":
        s = roar(rnd, n, *args)
    elif kind_name == "crackle":
        s = crackle(rnd, n, *args)
    else:
        s = tone(n, *args)
    return (s, env(n, attack, power), gain, start)


def make(name, seed, seconds, peak, parts):
    rnd = random.Random(seed)
    save(name, mix(int(seconds * RATE), *[part(rnd, *p) for p in parts]), peak)


GROWL = (1.0, 0.6, 0.45, 0.3, 0.2)
BELL = (1.0, 0.0, 0.5, 0.0, 0.25, 0.15)

def main():
    # Casts: a rising breath of fire as the move starts.
    make("cast_reap", 101, 1.1, 0.75, [(1.0, ("roar", 250, 2600, 18), 0.8, 0.0, 0.55, 1.5), (0.9, ("tone", 70, 130, GROWL, 0.04), 0.45, 0.0, 0.5, 1.5), (0.9, ("crackle", 55), 0.3, 0.15, 0.4, 1.0)])
    make("cast_sweep", 102, 1.0, 0.75, [(0.95, ("roar", 3200, 500, 24), 0.85, 0.0, 0.45, 1.8), (0.8, ("tone", 180, 75, GROWL, 0.05), 0.4, 0.0, 0.3, 1.5), (0.8, ("crackle", 90), 0.3, 0.1, 0.3, 1.0)])
    make("cast_fall", 103, 1.6, 0.85, [(1.5, ("roar", 150, 1800, 14), 0.8, 0.0, 1.1, 2.0), (1.5, ("tone", 40, 160, GROWL, 0.03), 0.6, 0.0, 1.1, 2.0), (1.4, ("crackle", 80), 0.35, 0.1, 0.9, 1.0), (1.2, ("tone", 392, 415, BELL), 0.2, 0.3, 0.8, 1.5)])
    make("cast_dirge", 104, 1.8, 0.8, [(1.7, ("tone", 110, 104, GROWL, 0.012), 0.55, 0.0, 0.5, 1.2), (1.7, ("tone", 155.6, 147, GROWL, 0.014), 0.4, 0.05, 0.6, 1.2), (1.5, ("tone", 466, 440, BELL, 0.006), 0.22, 0.15, 0.02, 2.5), (1.6, ("roar", 400, 1500, 9), 0.4, 0.1, 1.0, 1.5), (1.5, ("crackle", 40), 0.25, 0.2, 0.8, 1.0)])
    make("cast_hour", 105, 2.0, 0.9, [(1.9, ("tone", 55, 52, GROWL, 0.01), 0.6, 0.0, 0.9, 1.2), (1.9, ("roar", 120, 2400, 16), 0.75, 0.0, 1.5, 2.0), (1.6, ("tone", 233, 247, BELL), 0.3, 0.0, 0.02, 2.0), (1.6, ("tone", 330, 349, BELL), 0.22, 0.45, 0.02, 2.0), (1.8, ("crackle", 100), 0.35, 0.15, 1.3, 1.0)])

    # Hits: what lands on the hero.
    for i, tag in enumerate("ab"):
        make("hit_reap_" + tag, 201 + i, 0.55, 0.85, [(0.14, ("roar", 6000, 900, 30), 0.8, 0.0, 0.004, 2.5), (0.3, ("tone", 160 + i * 14, 48, GROWL), 0.8, 0.0, 0.004, 2.5), (0.5, ("roar", 2200, 350, 22), 0.55, 0.02, 0.02, 2.2), (0.45, ("crackle", 130), 0.4, 0.04, 0.005, 1.5), (0.35, ("tone", 2350 + i * 170, 2300, BELL), 0.12, 0.0, 0.002, 3.0)])
        make("hit_sweep_" + tag, 211 + i, 0.6, 0.8, [(0.3, ("roar", 900, 4200 - i * 500, 30), 0.8, 0.0, 0.08, 2.5), (0.3, ("tone", 120, 60, GROWL), 0.5, 0.05, 0.004, 2.5), (0.5, ("roar", 1600, 300, 25), 0.6, 0.08, 0.02, 2.0), (0.5, ("crackle", 150), 0.45, 0.07, 0.005, 1.4)])
    make("hit_fall", 221, 1.5, 0.97, [(0.2, ("roar", 8000, 700, 30), 0.85, 0.0, 0.003, 2.0), (0.9, ("tone", 110, 28, (1.0, 0.4, 0.2)), 1.0, 0.0, 0.004, 1.8), (1.3, ("roar", 1800, 120, 17), 0.8, 0.03, 0.04, 1.8), (1.3, ("crackle", 160), 0.45, 0.1, 0.01, 1.3), (1.0, ("tone", 294, 277, BELL), 0.18, 0.02, 0.003, 2.5)])
    make("hit_dirge", 222, 1.0, 0.85, [(0.9, ("roar", 500, 3200, 26), 0.75, 0.0, 0.12, 2.0), (0.5, ("tone", 90, 45, GROWL), 0.6, 0.0, 0.01, 2.0), (0.9, ("crackle", 180), 0.5, 0.05, 0.02, 1.3), (0.7, ("tone", 622, 587, BELL), 0.14, 0.0, 0.01, 2.5)])
    make("hit_hour", 223, 1.9, 0.98, [(0.25, ("roar", 9000, 900, 30), 0.9, 0.0, 0.003, 2.0), (1.2, ("tone", 95, 24, (1.0, 0.5, 0.25)), 1.0, 0.0, 0.004, 1.6), (1.8, ("roar", 3000, 110, 15), 0.85, 0.02, 0.05, 1.6), (1.7, ("crackle", 200), 0.5, 0.12, 0.01, 1.2), (1.5, ("tone", 220, 208, BELL), 0.25, 0.0, 0.003, 2.0)])

    # Taking a blow and going out.
    make("hurt", 301, 0.45, 0.6, [(0.4, ("tone", 140, 90, GROWL, 0.08), 0.7, 0.0, 0.02, 2.0), (0.4, ("roar", 2500, 500, 35), 0.6, 0.0, 0.01, 2.0)])
    make("die", 302, 2.6, 0.9, [(2.5, ("tone", 160, 34, GROWL, 0.05), 0.65, 0.0, 0.08, 1.4), (2.5, ("roar", 2800, 90, 13), 0.8, 0.0, 0.3, 1.4), (2.2, ("crackle", 70), 0.4, 0.3, 0.1, 1.5)])
    print("wrote", OUT)


if __name__ == "__main__":
    main()

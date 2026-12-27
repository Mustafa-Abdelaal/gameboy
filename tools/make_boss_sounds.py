"""Makes two fire sounds (cast_sweep, hit_fall) from noise and sine waves. They were made for the Flame Reaver,
who now has his Star Rail sounds; Madara's light move still plays these two.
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
    make("cast_sweep", 102, 1.0, 0.75, [(0.95, ("roar", 3200, 500, 24), 0.85, 0.0, 0.45, 1.8), (0.8, ("tone", 180, 75, GROWL, 0.05), 0.4, 0.0, 0.3, 1.5), (0.8, ("crackle", 90), 0.3, 0.1, 0.3, 1.0)])
    make("hit_fall", 221, 1.5, 0.97, [(0.2, ("roar", 8000, 700, 30), 0.85, 0.0, 0.003, 2.0), (0.9, ("tone", 110, 28, (1.0, 0.4, 0.2)), 1.0, 0.0, 0.004, 1.8), (1.3, ("roar", 1800, 120, 17), 0.8, 0.03, 0.04, 1.8), (1.3, ("crackle", 160), 0.45, 0.1, 0.01, 1.3), (1.0, ("tone", 294, 277, BELL), 0.18, 0.02, 0.003, 2.5)])
    print("wrote", OUT)


if __name__ == "__main__":
    main()

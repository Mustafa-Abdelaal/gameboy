"""Makes the whoosh and slash sounds (noise through a sweeping band-pass filter, a soft body, a touch of air).
Own synthesis, deterministic (fixed seeds). Run from the repo root: python3 -I tools/make_swoosh_sounds.py
Writes assets/audio/sfx/swoosh/*.wav (44.1 kHz, 16-bit, mono)."""
import math, os, random, struct, wave

RATE = 44100
OUT = "assets/audio/sfx/swoosh"


def svf_sweep(noise, f0, f1, q, peak_at):
    """Band-pass the noise with a centre frequency moving f0 -> peak -> f1."""
    n = len(noise)
    low = band = 0.0
    out = []
    for i, x in enumerate(noise):
        t = i / n
        k = t / peak_at if t < peak_at else 1.0 - (t - peak_at) / (1.0 - peak_at)
        k = math.sin(k * math.pi / 2)
        f = f0 + (f1 - f0) * k
        g = 2.0 * math.sin(math.pi * f / RATE)
        high = x - low - band / q
        band += g * high
        low += g * band
        out.append(band)
    return out


def make(seed, length, f0, f1, q, peak_at, gain, shing=0.0):
    rnd = random.Random(seed)
    n = int(length * RATE)
    noise = [rnd.uniform(-1, 1) for _ in range(n)]
    body = svf_sweep(noise, f0, f1, q, peak_at)
    air = svf_sweep(noise, f0 * 2.2, f1 * 2.2, q * 0.6, peak_at)
    out = []
    for i in range(n):
        t = i / n
        env = (t / peak_at) ** 1.6 if t < peak_at else (1.0 - (t - peak_at) / (1.0 - peak_at)) ** 2.2
        s = (body[i] * 0.8 + air[i] * 0.35) * env
        if shing > 0.0:  # metallic ring on a slash: a few inharmonic partials that die fast
            ring = sum(math.sin(2 * math.pi * f * i / RATE) for f in (3150, 4720, 6310)) / 3.0
            s += ring * shing * math.exp(-t * 9.0) * min(1.0, t * 30.0)
        out.append(s)
    peak = max(abs(v) for v in out) or 1.0
    return [v / peak * gain for v in out]


def save(name, samples):
    os.makedirs(OUT, exist_ok=True)
    with wave.open("%s/%s.wav" % (OUT, name), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, v)) * 32767)) for v in samples))


for i, tag in enumerate("abc"):
    save("swing_light_" + tag, make(10 + i, 0.22 + i * 0.015, 700 + i * 120, 2600 + i * 300, 2.2, 0.45, 0.7))
    save("swing_heavy_" + tag, make(20 + i, 0.42 + i * 0.03, 220 + i * 40, 1500 + i * 150, 1.6, 0.55, 0.85))
    save("slash_" + tag, make(30 + i, 0.30 + i * 0.02, 1200 + i * 150, 4200 + i * 400, 3.0, 0.35, 0.7, shing=0.22))
print("wrote", OUT)

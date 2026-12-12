#!/usr/bin/env python3
"""Synthesizes placeholder sound effects and music loops (pure stdlib, deterministic).
Run from the repo root: python3 -I tools/make_placeholder_sounds.py
Writes into assets/audio/sfx and assets/audio/music."""
import math, os, random, struct, wave

SR = 44100
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "audio")
rng = random.Random(1234)
TAU = 2 * math.pi

def n(dur, sr=SR): return int(dur * sr)

def noise(dur, sr=SR): return [rng.uniform(-1, 1) for _ in range(n(dur, sr))]

def env(x, attack=0.002, decay=0.1, sr=SR):
    """Exponential decay (time constant decay) with a short attack."""
    out = []
    for i, v in enumerate(x):
        t = i / sr
        a = min(1.0, t / attack) if attack > 0 else 1.0
        out.append(v * a * math.exp(-t / decay))
    return out

def tone(f, dur, sr=SR, shape="sin", f_end=None, vib=0.0):
    out, ph = [], 0.0
    total = n(dur, sr)
    for i in range(total):
        fr = f if f_end is None else f + (f_end - f) * i / total
        if vib: fr *= 1 + vib * math.sin(TAU * 30 * i / sr)
        ph += TAU * fr / sr
        if shape == "sin": v = math.sin(ph)
        elif shape == "tri": v = 2 / math.pi * math.asin(math.sin(ph))
        elif shape == "sq": v = 1.0 if math.sin(ph) >= 0 else -1.0
        elif shape == "saw": v = ((ph / TAU) % 1.0) * 2 - 1
        else: v = math.sin(ph)
        out.append(v)
    return out

def lowpass(x, cutoff, sr=SR):
    a = 1 - math.exp(-TAU * cutoff / sr)
    y, out = 0.0, []
    for v in x:
        y += a * (v - y); out.append(y)
    return out

def highpass(x, cutoff, sr=SR):
    lp = lowpass(x, cutoff, sr)
    return [v - l for v, l in zip(x, lp)]

def sweep_lp(x, c0, c1, sr=SR):
    y, out, total = 0.0, [], len(x)
    for i, v in enumerate(x):
        c = c0 + (c1 - c0) * i / total
        y += (1 - math.exp(-TAU * c / sr)) * (v - y); out.append(y)
    return out

def mix(*parts):
    """Each part is (samples, gain, offset_seconds) or just samples."""
    ps = [(p, 1.0, 0.0) if isinstance(p, list) else p for p in parts]
    length = max(n(o) + len(s) for s, g, o in ps)
    out = [0.0] * length
    for s, g, o in ps:
        k = n(o)
        for i, v in enumerate(s): out[k + i] += v * g
    return out

def shape_fade(x, k=1.0):
    return [v * k for v in x]

def note(f, dur, decay=0.15, shape="sin", sr=SR, gain=1.0):
    return [v * gain for v in env(tone(f, dur, sr, shape), 0.003, decay, sr)]

def midi(m): return 440.0 * 2 ** ((m - 69) / 12)

def normalize(x, db):
    peak = max(abs(v) for v in x) or 1.0
    k = 10 ** (db / 20) / peak
    return [v * k for v in x]

def fade_ends(x, sr=SR, ms=2):
    k = max(1, int(sr * ms / 1000))
    x = list(x)
    for i in range(min(k, len(x))):
        g = i / k
        x[i] *= g; x[-1 - i] *= g
    return x

def save(path, x, sr=SR):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with wave.open(path, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(sr)
        w.writeframes(b"".join(struct.pack("<h", max(-32767, min(32767, int(v * 32767)))) for v in x))

def sfx(name, x):
    save(os.path.join(ROOT, "sfx", name + ".wav"), fade_ends(normalize(x, -3)))

# ---------------- one-shots ----------------
def thump(f0=120, f1=40, dur=0.3, decay=0.08):
    return env(tone(f0, dur, f_end=f1), 0.001, decay)

def crack(dur=0.2, decay=0.03, hp=1500):
    return env(highpass(noise(dur), hp), 0.0005, decay)

sfx("pistol_shot", mix((crack(0.25, 0.04, 800), 1.0, 0), (thump(150, 50, 0.25, 0.07), 1.2, 0)))
click = lambda: mix((env(highpass(noise(0.03), 2500), 0.0003, 0.006), 1.0, 0), (env(tone(1800, 0.03), 0.0003, 0.008), 0.5, 0))
sfx("pistol_reload", mix((click(), 1.0, 0.0), (click(), 1.2, 0.22), (thump(200, 100, 0.08, 0.02), 0.5, 0.22)))
sfx("hit_light", mix((thump(180, 70, 0.15, 0.04), 1.0, 0), (crack(0.1, 0.015, 2000), 0.4, 0)))
sfx("hit_heavy", mix((thump(140, 40, 0.4, 0.1), 1.3, 0), (crack(0.25, 0.04, 800), 0.8, 0), (env(lowpass(noise(0.3), 900), 0.002, 0.07), 0.8, 0.02)))
sfx("hit_crit", mix((thump(160, 50, 0.3, 0.07), 1.0, 0), (crack(0.2, 0.03, 1200), 0.6, 0),
                    (note(1760, 0.5, 0.12), 0.5, 0.0), (note(2637, 0.5, 0.15), 0.35, 0.0)))
sfx("hit_shield", mix(*[(note(f, 0.7, 0.15 + 0.03 * i), 0.7 / (i + 1), 0) for i, f in enumerate([523, 1177, 1805, 2641, 3320])],
                      (crack(0.05, 0.01, 3000), 0.6, 0)))
sfx("swing", env([v * (0.5 - 0.5 * math.cos(TAU * i / n(0.3))) for i, v in enumerate(sweep_lp(noise(0.3), 400, 4000))], 0.001, 10.0))
sfx("slash", mix((env(highpass(sweep_lp(noise(0.25), 800, 6000), 1000), 0.001, 0.06), 1.0, 0), (note(2200, 0.15, 0.03, "tri"), 0.2, 0)))
sfx("ultimate_charge", [v * (i / n(0.8)) ** 1.5 for i, v in enumerate(mix(
    (tone(200, 0.8, f_end=1600, shape="saw"), 0.4, 0), (tone(400, 0.8, f_end=3200), 0.5, 0), (lowpass(noise(0.8), 1500), 0.15, 0)))])
sfx("ultimate_blast", mix((thump(100, 25, 1.2, 0.35), 1.5, 0), (env(lowpass(noise(1.2), 1200), 0.002, 0.3), 1.0, 0),
                          (crack(0.4, 0.08, 500), 0.7, 0), (env(sweep_lp(noise(1.2), 3000, 200), 0.01, 0.5), 0.5, 0)))
sfx("heal", mix(*[(note(midi(m), 0.6, 0.18, "sin"), 0.7, 0.09 * i) for i, m in enumerate([72, 76, 79, 84])]))
sfx("buff_up", mix((note(midi(72), 0.3, 0.1, "tri"), 1.0, 0), (note(midi(79), 0.45, 0.14, "tri"), 1.0, 0.12)))
sfx("debuff_down", mix((note(midi(67), 0.3, 0.1, "sq", gain=0.5), 1.0, 0), (note(midi(60), 0.45, 0.14, "sq", gain=0.5), 1.0, 0.12)))
sfx("bleed_tick", mix((env(tone(900, 0.12, f_end=250), 0.001, 0.025), 1.0, 0), (env(lowpass(noise(0.1), 1500), 0.001, 0.015), 0.4, 0.0),
                      (env(tone(300, 0.1, f_end=120), 0.001, 0.03), 0.5, 0.08)))
sfx("status_apply", mix((note(midi(76), 0.25, 0.08, "tri"), 0.8, 0), (env(sweep_lp(noise(0.25), 5000, 500), 0.01, 0.1), 0.3, 0), (note(midi(81), 0.3, 0.1, "sin"), 0.6, 0.05)))
sfx("enemy_spit", mix(*[(env(tone(300 + 400 * rng.random(), 0.1, f_end=900 + 300 * i), 0.002, 0.025), 0.6, 0.03 * i) for i in range(5)],
                      (env(lowpass(noise(0.25), 2500), 0.002, 0.06), 0.8, 0.12)))
sfx("enemy_stomp", mix((thump(90, 30, 0.6, 0.15), 1.5, 0), (env(lowpass(noise(0.7), 200), 0.01, 0.25), 1.0, 0), (crack(0.1, 0.02, 600), 0.3, 0)))
sfx("enemy_bite", mix((crack(0.08, 0.012, 2500), 1.0, 0), (env(tone(500, 0.08, f_end=200, shape="sq"), 0.001, 0.02), 0.3, 0), (crack(0.08, 0.012, 2000), 0.8, 0.1)))
sfx("enemy_growl", [v for v in env(mix((tone(70, 0.9, shape="saw", vib=0.08), 0.6, 0), (lowpass(noise(0.9), 400), 0.6, 0)), 0.05, 0.6)])
sfx("enemy_defeat", mix((env(sweep_lp(noise(0.9), 3000, 150), 0.005, 0.3), 1.0, 0),
                        *[(env(highpass(noise(0.05), 800), 0.0005, 0.012), 0.5, 0.15 * i + rng.random() * 0.05) for i in range(5)],
                        (env(tone(200, 0.9, f_end=50, shape="saw"), 0.01, 0.35), 0.4, 0)))
sfx("hero_defeat", mix((env(tone(440, 0.8, f_end=110, shape="tri"), 0.01, 0.4), 1.0, 0), (thump(100, 35, 0.5, 0.12), 1.2, 0.5)))
sfx("ui_click", mix((note(1200, 0.06, 0.015, "sq", gain=0.4), 1.0, 0), (note(800, 0.05, 0.012, "sin"), 0.6, 0)))
sfx("ui_hover", note(1500, 0.05, 0.012, "sin"))
sfx("ui_back", mix((note(900, 0.06, 0.015, "sq", gain=0.4), 1.0, 0), (note(600, 0.08, 0.02, "sq", gain=0.4), 1.0, 0.05)))
sfx("turn_start", mix((note(700, 0.07, 0.015, "tri"), 1.0, 0), (env(highpass(noise(0.02), 3000), 0.0003, 0.004), 0.3, 0)))
sfx("swap", mix((env([v * (0.5 - 0.5 * math.cos(TAU * i / n(0.2))) for i, v in enumerate(sweep_lp(noise(0.2), 500, 3500))], 0.001, 10.0), 0.8, 0), (click(), 0.8, 0.18)))
sfx("skill_point", mix((note(midi(83), 0.12, 0.04, "sq", gain=0.3), 1.0, 0), (note(midi(88), 0.4, 0.12, "sin"), 1.0, 0.07)))
fan = lambda m, d, t, g=1.0: (note(midi(m), d, t, "tri", gain=0.6), g, 0)
def phrase(notes, step, dur, decay, shape="tri"):
    return mix(*[(note(midi(m), dur, decay, shape), 0.8, step * i) for i, m in enumerate(notes)])
sfx("victory", mix(phrase([67, 72, 76, 79], 0.14, 0.4, 0.15), (mix(*[(note(midi(m), 1.0, 0.5, "tri"), 0.5, 0) for m in (72, 76, 79, 84)]), 1.0, 0.6)))
sfx("defeat", mix(phrase([67, 63, 60, 58], 0.28, 0.6, 0.3), (mix(*[(note(midi(m), 0.9, 0.5, "tri"), 0.5, 0) for m in (55, 58, 62)]), 1.0, 0.9)))
sfx("wave_start", mix((env(tone(110, 0.8, f_end=80, shape="saw"), 0.01, 0.3), 0.5, 0), (thump(100, 40, 0.5, 0.15), 1.0, 0),
                      (note(midi(67), 0.5, 0.2, "tri"), 0.5, 0.15), (note(midi(74), 0.6, 0.25, "tri"), 0.5, 0.3)))

# ---------------- music (22.05 kHz mono, seamless loops) ----------------
MSR = 22050

def music(name, bpm, bars, chords, arp_pat, tense, db=-8):
    beat = 60.0 / bpm
    step = beat / 2  # eighth notes
    total = n(bars * 4 * beat, MSR)
    buf = [0.0] * (total + n(2, MSR))
    def put(s, t, g):
        k = int(t * MSR)
        for i, v in enumerate(s):
            j = (k + i) % total  # wrap tails so the loop is seamless
            if j < len(buf): buf[j if k + i < total else j] += v * g
    for b in range(bars):
        root, quality = chords[b % len(chords)]
        tones = [root, root + (3 if quality == "m" else 4), root + 7, root + 12]
        t0 = b * 4 * beat
        put(note(midi(root - 24), beat * 3.8, beat * 1.2, "tri", MSR), t0, 0.7)
        if tense: put(note(midi(root - 24), beat * 1.8, beat * 0.6, "tri", MSR), t0 + beat * 2, 0.5)
        for s in range(8):
            ix = arp_pat[s % len(arp_pat)]
            put(note(midi(tones[ix] + 12), step * 1.5, step * 0.7, "sq" if tense else "tri", MSR, 0.22 if tense else 0.35), t0 + s * step, 0.5)
        for bt in range(4):
            if tense or bt % 2 == 0:
                put(env(tone(110, 0.15, MSR, f_end=45), 0.001, 0.04, MSR), t0 + bt * beat, 0.9)
            if tense and bt % 2 == 1:
                put(env(highpass(noise(0.1, MSR), 2000, MSR), 0.001, 0.025, MSR), t0 + bt * beat, 0.4)
        if tense:
            for s in range(8):
                put(env(highpass(noise(0.05, MSR), 6000, MSR), 0.0005, 0.01, MSR), t0 + s * step + step / 2 * 0, 0.12)
        else:
            put(note(midi(tones[2] + 12), beat * 4, beat * 2, "sin", MSR, 0.25), t0, 0.5)
    out = buf[:total]
    out = normalize(out, db)
    return out

battle = music("battle_loop", 120, 15, [(45, "m"), (41, "M"), (48, "M"), (43, "M")], [0, 2, 1, 2, 3, 2, 1, 2], True)
save(os.path.join(ROOT, "music", "battle_loop.wav"), battle, MSR)
menu = music("menu_loop", 80, 8, [(48, "M"), (45, "m"), (41, "M"), (43, "M")], [0, 1, 2, 3, 2, 1, 2, 1], False)
save(os.path.join(ROOT, "music", "menu_loop.wav"), menu, MSR)
print("done")

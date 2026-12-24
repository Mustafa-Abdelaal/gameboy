#!/usr/bin/env python3
"""voice_to_mouth.py: turns any voice file into mouth keys. Needs: pip install numpy scipy soundfile

  python voice_to_mouth.py attack_01.ogg                       writes attack_01.mouth.json
  python voice_to_mouth.py --lang ja voice/*.wav               many files; the kind comes from the file name
  python voice_to_mouth.py --kind cry scream.wav               or say it: talk, shout, cry (no words), whisper
  python voice_to_mouth.py --check voice/*.wav                 checks the .mouth.json files, exit code 1 = a fail
"""
import argparse, json, math, pathlib, sys
import numpy as np
import soundfile as sf
from scipy.signal import butter, resample_poly, sosfiltfilt

FPS = 60
RATE = 16000                      # the sound is brought to this many samples a second first
WINDOW = 0.033                    # seconds of sound measured for each frame (2 frames)
OPEN_DB, SHUT_DB = -20.0, -26.0   # mouth starts / stops, in dB under the file's own normal loud level
FLOOR_DB = -55.0                  # a file that never gets louder than this counts as empty
FILL, DROP = 6, 3                 # pauses up to 6 frames are bridged; sounds under 3 frames are ignored
STEP = 5                          # frames each mouth pose is held (12 poses a second)
SHUT_BELOW, WIDE_ABOVE = -15.0, -7.0   # vowel-band level that picks closed / half / wide inside speech
STILL_LOUD = -16.0                # a second closed pose in a row is not allowed while the voice is above this
LEAD = 2                          # the mouth starts this many frames before the sound
IN_OPEN, IN_SHUT = 2, 4           # frames to reach a bigger pose / a smaller pose
KINDS = {"talk": (0.35, 0.7), "shout": (0.5, 1.0), "cry": (0.5, 1.0), "whisper": (0.2, 0.35)}   # weights of half, wide
NAMES = {"cry": ("_hit_", "_die_"), "shout": ("_atk_", "_skill_", "_ultra_")}   # parts of the file name that pick the kind


def kind_of(path):
    return next((k for k, parts in NAMES.items() if any(p in pathlib.Path(path).name.lower() for p in parts)), "talk")


def load(path):
    x, rate = sf.read(path, dtype="float64", always_2d=True)
    x = x.mean(axis=1)
    g = math.gcd(rate, RATE)
    x = resample_poly(x, RATE // g, rate // g) if rate != RATE else x
    return x if len(x) >= RATE // FPS else np.zeros(RATE // FPS)      # an empty file becomes one silent frame


def level(x, low=None, high=None, window=WINDOW):
    """Loudness in dB for every game frame, the window centred on the frame."""
    if low:
        x = sosfiltfilt(butter(2, (low, high), "bandpass", fs=RATE, output="sos"), x)
    total = np.concatenate(([0.0], np.cumsum(x * x)))
    frames = np.arange(math.ceil(len(x) / RATE * FPS)) * RATE / FPS
    half = window * RATE / 2
    a = np.clip(frames - half, 0, len(x)).astype(int)
    b = np.clip(frames + half, 0, len(x)).astype(int)
    return 10 * np.log10((total[b] - total[a]) / (window * RATE) + 1e-12)


def normal_loud(db):
    """The file's own loud level: 9 of 10 sounding frames are quieter than this."""
    return np.percentile(db[db > db.max() - 30], 90)


def runs(on):
    edge = np.flatnonzero(np.diff(np.concatenate(([0], on.astype(int), [0]))))
    return list(zip(edge[::2], edge[1::2]))


def speaking(db):
    """List of (first frame, frame after the last) where somebody makes sound."""
    if len(db) == 0 or db.max() < FLOOR_DB:
        return []
    ref, on, out = normal_loud(db), False, np.zeros(len(db), bool)
    for i, v in enumerate(db):
        on = v > ref + (SHUT_DB if on else OPEN_DB)
        out[i] = on
    spans = []
    for a, b in runs(out):
        if spans and a - spans[-1][1] <= FILL:
            spans[-1][1] = b
        else:
            spans.append([a, b])
    return [(int(a), int(b)) for a, b in spans if b - a >= DROP]


def make_keys(path, kind="auto", lang=""):
    kind = kind_of(path) if kind == "auto" else kind
    x = load(path)
    whole = level(x)
    vowel = level(x, 500, 3000)            # this band is strong in vowels and weak in m, b, p, s, t, k
    spans = speaking(whole)
    if spans:
        whole = whole - normal_loud(whole)
        vowel = vowel - normal_loud(vowel)
    half, wide = KINDS[kind]
    keys = [{"f": 0, "shape": "closed", "w": 0.0, "in": 0}]

    def add(f, w):
        old = keys[-1]
        if w == old["w"]:
            return
        key = {"f": max(0, int(f)), "shape": "A" if w else "closed", "w": w, "in": IN_OPEN if w > old["w"] else IN_SHUT}
        if key["f"] <= old["f"]:
            key["f"] = old["f"]
            keys.pop()
        keys.append(key)

    for a, b in spans:
        steps = range(a, b, STEP)
        last_wide = max((i for i in steps if np.median(vowel[i:min(b, i + STEP)]) > WIDE_ABOVE), default=a)
        for i in steps:
            if i > a and b - i < 3:        # a tail of 1 or 2 frames keeps the pose before it
                break
            j = min(b, i + STEP)
            v = np.median(vowel[i:j])
            stuck = i > a and w == 0 and whole[i:j].max() > STILL_LOUD
            w = wide if v > WIDE_ABOVE else half if v > SHUT_BELOW or i == a or stuck else 0.0
            if kind == "cry":              # a cry is one mouth: wide until its last loud pose, then half, no flapping
                w = wide if i <= last_wide else half
            add(i - LEAD, w)
        add(b, 0.0)
    return {"line": pathlib.Path(path).name, "language": lang, "fps": FPS, "length": len(vowel), "kind": kind,
            "mouth": keys, "speaking": [list(s) for s in spans], "keep_from_expression": []}


def curve(data):
    """Mouth weight on every frame, the way the game must play the keys."""
    n = data["length"] + 10
    out, w, keys = np.zeros(n), 0.0, data["mouth"]
    for k, nxt in zip(keys, keys[1:] + [{"f": n}]):
        start = w
        for f in range(k["f"], min(n, nxt["f"])):
            t = 1.0 if k["in"] == 0 else min(1.0, (f - k["f"]) / k["in"])
            w = out[f] = start + (k["w"] - start) * t
    return out


def check(path, data, late=3, tail=8):
    """Problems found, measured with another ruler than the maker: 10 ms peaks against the file's highest peak."""
    x = np.abs(load(path))
    hop = RATE / FPS
    n = data["length"]
    peak = np.array([x[max(0, int(i * hop) - 80): int(i * hop) + 80].max(initial=0) for i in range(n)])
    db = 20 * np.log10(peak / max(x.max(), 1e-9) + 1e-9)
    w, bad = curve(data), []
    for a, b in runs(db < -35):                      # silence: 35 dB under the peak, 12 frames or longer
        if b - a >= 12 and w[a + tail: b - LEAD - 1].max(initial=0) > 0.02:
            bad.append(f"open in silence, frames {a + tail} to {b}")
    loud = db > -12
    for a, _ in runs(loud):                          # a loud start after 6 frames without loud sound
        if not loud[max(0, a - 6): a].any() and w[a: a + late + 1].max(initial=0) < 0.15:
            bad.append(f"still shut {late} frames after the loud start at frame {a}")
    if any(k2["f"] - k1["f"] < 2 for k1, k2 in zip(data["mouth"][1:], data["mouth"][2:])):
        bad.append("two keys less than 2 frames apart")
    if w.max() > 1:
        bad.append("weight above 1")
    if w[-1] != 0:
        bad.append("mouth not closed at the end")
    return bad


def main():
    p = argparse.ArgumentParser()
    p.add_argument("files", nargs="+")
    p.add_argument("--kind", choices=["auto", *KINDS], default="auto")
    p.add_argument("--lang", default="")
    p.add_argument("--check", action="store_true")
    a = p.parse_args()
    fails = 0
    for name in a.files:
        out = pathlib.Path(name).with_suffix(".mouth.json")
        if a.check:
            bad = check(name, json.loads(out.read_text(encoding="utf-8")))
            fails += bool(bad)
            print("FAIL" if bad else "ok  ", name, "; ".join(bad))
        else:
            data = make_keys(name, a.kind, a.lang)
            out.write_text(json.dumps(data, ensure_ascii=False, indent=1), encoding="utf-8")
            print(out, len(data["mouth"]), "keys")
    sys.exit(1 if fails else 0)


if __name__ == "__main__":
    main()

"""Cut, level and read sound files. Runs in the `measure` environment (tools/voice/voice.sh starts it).
  sound.py finish --plan <plan.json>    plan: [{"from": take.wav, "to": out.wav, "cut": [start s, end s] or null, "longest": 1.8, "loud": -17.0}, ...]
      takes the piece, trims the silence, shortens the pauses between words if it is longer than "longest", sets the loudness, fades both ends, writes 48 kHz mono 16 bit
  sound.py loud <files...>              prints seconds and loudness of files: the yardstick for "loud"
  sound.py mouth --files <a.wav ...> --step 0.0333 --smooth 0.04 --quiet 26
      prints JSON {file name: [how far the mouth is open at every step, 0 to 1]}"""
import argparse
import json
import os
import re
import sys

import librosa
import numpy as np
import pyloudnorm
import soundfile as sf
from scipy.ndimage import gaussian_filter1d
from scipy.signal import butter, sosfiltfilt

RATE = 48000


def read(path, rate=RATE):
    return librosa.load(path, sr=rate, mono=True)[0].astype(np.float64)


def loudness(x):
    """The loudest 0.4 s as the ear hears it (LUFS). A whole-file average would punish a short word for its silence."""
    meter = pyloudnorm.Meter(RATE, block_size=0.4)
    pad = np.zeros(int(0.2 * RATE))
    x = np.concatenate([pad, x, pad])
    n, hop = int(0.4 * RATE), int(0.05 * RATE)
    y = x.copy()
    for f in meter._filters.values():
        y = f.apply_filter(y)
    return max(-0.691 + 10 * np.log10(np.mean(y[i:i + n] ** 2) + 1e-12) for i in range(0, max(len(y) - n, 1), hop))


def ends(x, under=38, lead=0.015, tail=0.05):
    """First and last sample worth keeping."""
    level = librosa.feature.rms(y=x.astype(np.float32), frame_length=960, hop_length=240)[0]
    loud = np.flatnonzero(level > level.max() * 10 ** (-under / 20))
    return max(int(loud[0] * 240 - lead * RATE), 0), min(int(loud[-1] * 240 + tail * RATE), len(x))


def tighten(x, longest, keep=0.14):
    """Take silence out of the middle of the pauses until the line fits, never more than leaves `keep` seconds of each."""
    level = librosa.feature.rms(y=x.astype(np.float32), frame_length=960, hop_length=240)[0]
    quiet = "".join("1" if v > level.max() * 0.02 else "0" for v in level)
    gaps = [[m.start() / 200, m.end() / 200] for m in re.finditer("0+", quiet) if (m.end() - m.start()) / 200 > keep]
    over, spare = len(x) / RATE - longest, sum(b - a - keep for a, b in gaps)
    if over <= 0 or not gaps:
        return x
    share, blend = min(over / spare, 1), int(0.01 * RATE)
    for a, b in reversed(gaps):
        drop, mid = (b - a - keep) * share, (a + b) / 2
        i, j = int((mid - drop / 2) * RATE), int((mid + drop / 2) * RATE)
        if j - i < 2 * blend:
            continue
        ramp = np.linspace(0, 1, blend)
        x = np.concatenate([x[:i - blend], x[i - blend:i] * (1 - ramp) + x[j - blend:j] * ramp, x[j:]])
    return x


def finish(plan):
    for job in plan:
        x = read(job["from"])
        if job.get("cut"):
            a, b = job["cut"]
            x = x[max(int(a * RATE), 0):int(b * RATE)]
        x = sosfiltfilt(butter(2, 70, "highpass", fs=RATE, output="sos"), x)     # rumble below any voice
        a, b = ends(x)
        x = tighten(x[a:b], job.get("longest", 99))
        up, down = int(0.006 * RATE), min(int(0.04 * RATE), len(x) // 4)
        x[:up] *= np.linspace(0, 1, up)
        x[-down:] *= np.cos(np.linspace(0, np.pi / 2, down))
        x *= 10 ** ((job["loud"] - loudness(x)) / 20)
        peak, top = np.abs(x).max(), 0.89
        if peak > top:      # round off the few highest peaks; the word keeps its loudness
            knee = 0.6
            over = np.abs(x) > knee
            x[over] = np.sign(x[over]) * (knee + (top - knee) * np.tanh((np.abs(x[over]) - knee) / (top - knee)))
        os.makedirs(os.path.dirname(job["to"]), exist_ok=True)
        sf.write(job["to"], x, RATE, subtype="PCM_16")
        print("%-24s %.2f s  %.1f LUFS  peak %.2f%s" % (os.path.basename(job["to"]), len(x) / RATE, loudness(x), np.abs(x).max(), "  (peaks rounded from %.2f)" % peak if peak > top else ""))


def mouth(path, step, smooth, quiet):
    """The mouth follows how loud the VOWELS are: the band from 150 to 3000 Hz, so an s or f does not open it, and an m, p or b closes it."""
    x = read(path, 16000)
    x = sosfiltfilt(butter(4, [150, 3000], "bandpass", fs=16000, output="sos"), x)
    fine = 80                                       # 5 ms
    level = librosa.feature.rms(y=x.astype(np.float32), frame_length=480, hop_length=fine)[0]
    db = 20 * np.log10(level + 1e-7)
    open_ = np.clip((db - (np.percentile(db, 97) - quiet)) / quiet, 0, 1) ** 1.5
    open_ = gaussian_filter1d(open_, smooth / 0.005, mode="constant")
    seconds = len(x) / 16000
    n = int(np.ceil(seconds / step)) + 1
    out = np.interp(np.arange(n) * step + 0.02, np.arange(len(open_)) * 0.005, open_, right=0)      # lips open a blink before the sound
    out = np.clip(out / max(out.max(), 1e-6), 0, 1)
    out[out < 0.06] = 0                             # breath is not speech
    out[0] = out[-1] = 0
    return [round(float(v), 2) for v in out]


p = argparse.ArgumentParser()
p.add_argument("what", choices=["finish", "loud", "mouth"])
p.add_argument("--plan")
p.add_argument("--files", nargs="*", default=[])
p.add_argument("--step", type=float)
p.add_argument("--smooth", type=float)
p.add_argument("--quiet", type=float)
a, more = p.parse_known_args()
if a.what == "finish":
    finish(json.load(open(a.plan, encoding="utf-8")))
elif a.what == "loud":
    for f in a.files + more:
        x = read(f)
        print("%-50s %.2f s  %.1f LUFS  peak %.2f" % (os.path.basename(f), len(x) / RATE, loudness(x), np.abs(x).max()))
else:
    json.dump({os.path.basename(f)[:-4]: mouth(f, a.step, a.smooth, a.quiet) for f in a.files}, sys.stdout)

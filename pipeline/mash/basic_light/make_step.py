"""Cuts Mash's footstep out of a real Star Rail sound (Clara's robot landing a blow): its first 0.2 s, dulled and faded out.
  UV_OFFLINE=1 uv run -q --no-project --with numpy python pipeline/mash/basic_light/make_step.py <Ev_sfx_avatar_skill_cast_hit_clara_02.wav>"""
import sys
import wave
from pathlib import Path

import numpy as np

SECONDS, FADE, DULL_ABOVE = 0.2, 0.14, 1800.0
OUT = Path(__file__).resolve().parents[3] / "assets/audio/mash/sfx/mash_step.wav"

with wave.open(sys.argv[1]) as f:
    rate, channels = f.getframerate(), f.getnchannels()
    x = np.frombuffer(f.readframes(f.getnframes()), "<i2").reshape(-1, channels).mean(1) / 32768
loud = np.flatnonzero(np.abs(x) > 0.25 * np.abs(x).max())[0]
x = x[max(0, loud - int(0.004 * rate)):][: int(SECONDS * rate)]
spectrum = np.fft.rfft(x)
hz = np.fft.rfftfreq(len(x), 1 / rate)
x = np.fft.irfft(spectrum / (1 + (hz / DULL_ABOVE) ** 4), len(x))
fade = int(FADE * rate)
x[-fade:] *= np.linspace(1, 0, fade) ** 2
x *= 0.8 / np.abs(x).max()
OUT.parent.mkdir(parents=True, exist_ok=True)
with wave.open(str(OUT), "wb") as f:
    f.setnchannels(1), f.setsampwidth(2), f.setframerate(rate)
    f.writeframes((x * 32767).astype("<i2").tobytes())
print("wrote", OUT, round(len(x) / rate, 3), "s")

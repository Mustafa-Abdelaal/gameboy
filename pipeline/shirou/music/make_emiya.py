"""Makes assets/audio/music/emiya_ubw_extended.ogg from the downloaded m4a, and prints the loudness numbers.

The file is cut at LOOP_END: the game plays it once from the start and then repeats LOOP_FROM..end
(`loop_from_seconds` in content/audio/audio.tres). Both points are from inbox/shirou/references/NOTES.md, section 7.

Run from the repo root:
  uv run --quiet --no-project --with av --with numpy --with pyloudnorm --with soundfile python -I pipeline/shirou/music/make_emiya.py \
    <emiya_ubw_extended.m4a> assets/audio/music/emiya_ubw_extended.ogg assets/audio/music/hsr_battle_amphoreus.wav
"""
import sys

import av
import numpy as np
import pyloudnorm
import soundfile

LOOP_FROM = 100.640
LOOP_END = 167.307
SEAM = 0.01  # seconds blended at the loop point


def read(path):
    with av.open(path) as box:
        rate = box.streams.audio[0].codec_context.sample_rate
        to_float = av.AudioResampler(format="fltp", layout="stereo", rate=rate)
        parts = [out.to_ndarray() for frame in box.decode(audio=0) for out in to_float.resample(frame)]
    return np.concatenate(parts, axis=1).T, rate


def write(path, sound, rate):
    # libsndfile's Vorbis (PyAV's wheels have no Vorbis encoder), in blocks: one huge write can crash it.
    with soundfile.SoundFile(path, "w", samplerate=rate, channels=2, format="OGG", subtype="VORBIS") as out:
        for at in range(0, len(sound), 4096):
            out.write(sound[at:at + 4096])


def loudness(sound, rate):
    return pyloudnorm.Meter(rate).integrated_loudness(sound)


source, target, battle = sys.argv[1:4]
sound, rate = read(source)
end, start = round(LOOP_END * rate), round(LOOP_FROM * rate)
out = sound[:end].copy()
n = round(SEAM * rate)
ramp = np.linspace(0.0, 1.0, n, dtype=np.float32)[:, None]
out[-n:] = out[-n:] * (1.0 - ramp) + sound[start - n:start] * ramp
write(target, out.astype(np.float32), rate)

back, back_rate = read(target)
print("source seconds %.3f rate %d, written seconds %.3f" % (len(sound) / rate, rate, len(back) / back_rate))
print("level by second, dBFS rms:", " ".join("%.0f" % (10 * np.log10(np.mean(back[i * back_rate:(i + 1) * back_rate] ** 2) + 1e-10)) for i in range(12)))
for name, data, r in [("theme", back, back_rate), ("theme loop part", back[start:], back_rate), ("theme first 20 s", back[:20 * back_rate], back_rate)] + [("battle", *read(battle))]:
    print("%s: %.2f LUFS, peak %.2f dBFS" % (name, loudness(data, r), 20 * np.log10(np.abs(data).max() + 1e-10)))

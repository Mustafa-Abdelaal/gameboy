"""Makes Alice's swell from Saber's: the first 5.55 s, faded to silence between 4.95 s and 5.5 s (squared
cosine), so the held breath before the seal falls, and her last line, are quiet. Same rate and format.
Run from the repo root: python3 -I tools/make_alice_swell.py
Writes assets/audio/alice/sfx/alice_storybook_swell.wav."""
import array, math, os, wave

SRC = "assets/audio/saber/sfx/Ev_sfx_avatar_Saber_Skill03_01.wav"
OUT = "assets/audio/alice/sfx/alice_storybook_swell.wav"
FADE_FROM, SILENT_AT, LENGTH = 4.95, 5.5, 5.55  # seconds

with wave.open(SRC) as w:
    params = w.getparams()
    assert params.sampwidth == 2
    data = array.array("h", w.readframes(int(LENGTH * params.framerate)))
ch, rate = params.nchannels, params.framerate
for i in range(len(data) // ch):
    k = min(max((i / rate - FADE_FROM) / (SILENT_AT - FADE_FROM), 0.0), 1.0)
    if k > 0.0:
        gain = math.cos(k * math.pi / 2) ** 2 if k < 1.0 else 0.0
        for c in range(ch):
            data[i * ch + c] = round(data[i * ch + c] * gain)
os.makedirs(os.path.dirname(OUT), exist_ok=True)
with wave.open(OUT, "wb") as w:
    w.setparams(params)
    w.writeframes(data.tobytes())
print(OUT, len(data) // ch / rate, "s")

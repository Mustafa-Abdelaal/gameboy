#!/usr/bin/env python3
"""Lists a clean recording line by line: splits it at the silences and transcribes each piece alone.
Catches lines that hear.py swallows into a long sentence. Run with the voice tools' "measure" environment:
    lines.py <out folder> <file>...
"""
import os
import sys

import librosa
from faster_whisper import WhisperModel

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "../../sonic/voice"))
import ears

out, files = sys.argv[1], sys.argv[2:]
os.makedirs(out, exist_ok=True)
home = os.environ.get("VOICE_HOME", os.path.expanduser("~/.cache/gameboy-study-scratch/voice"))
model = WhisperModel("large-v3-turbo", device="cpu", compute_type="int8", download_root=os.path.join(home, "models", "whisper"))
for path in files:
    x = ears.load(path, 16000)
    spans = []
    for a, b in librosa.effects.split(x, top_db=35):
        if spans and a - spans[-1][1] < 0.7 * 16000:
            spans[-1][1] = b
        else:
            spans.append([a, b])
    with open(os.path.join(out, os.path.basename(path) + ".txt"), "w") as f:
        for a, b in spans:
            if b - a < 0.4 * 16000:
                continue
            start = max(a - 2400, 0)
            got, _ = model.transcribe(x[start:b + 2400], language="ja", condition_on_previous_text=False, word_timestamps=True)
            got = list(got)
            print(f"{a / 16000:.2f} {b / 16000:.2f} {''.join(s.text for s in got)}", file=f, flush=True)
            if b - a > 15 * 16000:  # music fills the pauses, so the words' own times are the only guide
                for w in (w for s in got for w in s.words):
                    print(f"  w {start / 16000 + w.start:.2f} {start / 16000 + w.end:.2f} {w.word}", file=f, flush=True)

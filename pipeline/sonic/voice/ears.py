#!/usr/bin/env python3
"""What speech recognition hears in a stretch of a recording, with word times. Run with the voice tools' "measure" environment:
    $VOICE_HOME/envs/measure/bin/python pipeline/sonic/voice/ears.py <file[@start-end]>...
"""
import os
import sys

import librosa
from faster_whisper import WhisperModel

home = os.environ.get("VOICE_HOME", os.path.expanduser("~/.cache/gameboy-study-scratch/voice"))
ears = WhisperModel("large-v3-turbo", device="cpu", compute_type="int8", download_root=os.path.join(home, "models", "whisper"))
for arg in sys.argv[1:]:
    path, _, span = arg.partition("@")
    x = librosa.load(path, sr=16000, mono=True)[0]
    start, end = (float(v) for v in span.split("-")) if span else (0.0, len(x) / 16000)
    piece = x[int(start * 16000):int(end * 16000)]
    segments, _info = ears.transcribe(piece, language="ja", beam_size=5, word_timestamps=True, condition_on_previous_text=False)
    words = [w for s in segments for w in s.words]
    print("%-52s %7.2f-%-7.2f %s" % (os.path.basename(path), start, end, "".join(w.word for w in words)))
    print("    " + " ".join("%s[%.2f-%.2f]" % (w.word, start + w.start, start + w.end) for w in words))

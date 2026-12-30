#!/usr/bin/env python3
"""What speech recognition hears in a stretch of a recording, with word times. Run with the voice tools' "measure" environment:
    $VOICE_HOME/envs/measure/bin/python pipeline/sonic/voice/ears.py <file[@start-end]>...
"""
import os
import sys

import av
import numpy as np


def load(path, rate):
    """Mono sound at `rate` from any file PyAV reads (this PC has no ffmpeg program, and librosa can't open m4a)."""
    with av.open(path) as box:
        to = av.AudioResampler(format="flt", layout="mono", rate=rate)
        frames = [out for frame in box.decode(audio=0) for out in to.resample(frame)] + to.resample(None)
    return np.concatenate([f.to_ndarray()[0] for f in frames])


def pauses(x, rate, shortest=0.12, under=30):
    """Quiet stretches of at least `shortest` seconds, `under` dB below the loudest 20 ms: where a line can be cut."""
    step = rate // 100
    level = np.array([np.sqrt(np.mean(x[i:i + step * 2] ** 2)) for i in range(0, len(x) - step * 2, step)])
    quiet = level < level.max() * 10 ** (-under / 20)
    edges = np.flatnonzero(np.diff(np.concatenate([[0], quiet.astype(int), [0]])))
    return [(a / 100, b / 100) for a, b in zip(edges[::2], edges[1::2]) if (b - a) / 100 >= shortest]


def main():
    from faster_whisper import WhisperModel

    home = os.environ.get("VOICE_HOME", os.path.expanduser("~/.cache/gameboy-study-scratch/voice"))
    ears = WhisperModel("large-v3-turbo", device="cpu", compute_type="int8", download_root=os.path.join(home, "models", "whisper"))
    for arg in sys.argv[1:]:
        path, _, span = arg.partition("@")
        x = load(path, 16000)
        start, end = (float(v) for v in span.split("-")) if span else (0.0, len(x) / 16000)
        piece = x[int(start * 16000):int(end * 16000)]
        segments, _info = ears.transcribe(piece, language="ja", beam_size=5, word_timestamps=True, condition_on_previous_text=False)
        words = [w for s in segments for w in s.words]
        print("%-52s %7.2f-%-7.2f %s" % (os.path.basename(path), start, end, "".join(w.word for w in words)))
        print("    quiet: " + " ".join("%.2f-%.2f" % (start + a, start + b) for a, b in pauses(piece, 16000)))
        print("    " + " ".join("%s[%.2f-%.2f]" % (w.word, start + w.start, start + w.end) for w in words))


if __name__ == "__main__":
    main()

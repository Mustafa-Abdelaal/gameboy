#!/usr/bin/env python3
"""Speech-to-text for finding lines in long recordings, and for checking the finished cuts. It only helps to FIND a line:
the wording comes from the plan, the wiki and on-screen captions. Run with the voice tools' "measure" environment:
    $VOICE_HOME/envs/measure/bin/python pipeline/raiden_mei/voice/hear.py <out folder> <file>...
Writes <out folder>/<file name>.txt, one "start end text" row per sentence.
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(HERE)), "sonic", "voice"))
from ears import load  # noqa: E402


def main():
    from faster_whisper import WhisperModel

    out, files = sys.argv[1], sys.argv[2:]
    os.makedirs(out, exist_ok=True)
    home = os.environ.get("VOICE_HOME", os.path.expanduser("~/.cache/gameboy-study-scratch/voice"))
    ears = WhisperModel("large-v3-turbo", device="cpu", compute_type="int8", download_root=os.path.join(home, "models", "whisper"))
    for path in files:
        x = load(path, 16000)
        segments, _info = ears.transcribe(x, language="ja", beam_size=5, word_timestamps=True, condition_on_previous_text=False,
                                          vad_filter=len(x) > 16000 * 20, vad_parameters={"min_silence_duration_ms": 400})
        with open(os.path.join(out, os.path.basename(path) + ".txt"), "w") as f:
            for s in segments:
                words = s.words or []
                a, b = (words[0].start, words[-1].end) if words else (s.start, s.end)
                f.write("%7.2f %7.2f %s\n" % (a, b, s.text.strip()))
                f.flush()
        print("done", os.path.basename(path), flush=True)


if __name__ == "__main__":
    main()

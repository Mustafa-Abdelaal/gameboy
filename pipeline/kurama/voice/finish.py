"""Rebuild Kurama's voice files. Run with the voice tools' `measure` python from the repo root:
  <python> pipeline/kurama/voice/finish.py <demucs output folder htdemucs/> [main folder]
Lines with music behind them take the voice-only track demucs split off; clean ones take the cut as it is."""
import json
import os
import subprocess
import sys
import tempfile

split = sys.argv[1]
cuts = os.path.join(sys.argv[2] if len(sys.argv) > 2 else "/mnt/f/Projects/gameboy", "inbox/kurama/references/voice")
LINES = [  # game file, cut, has music behind it
    ("battle_start", "i_am_the_nine_tails", False),
    ("ultimate_ready", "mass_of_hatred", False),
    ("weakness_break", "dont_get_cocky", True),
    ("healed", "not_lonely_short", False),
    ("battle_won", "that_is_you", True),
    ("ult", "damned_seal", True),
    ("vs_madara", "better_than_madara", False),
]
plan = [{"from": os.path.join(split, c, "vocals.wav") if music and os.path.isdir(split) else os.path.join(cuts, c + ".wav"),
         "to": os.path.abspath("assets/audio/kurama/voice/kurama_%s.wav" % n), "loud": -17.0} for n, c, music in LINES]
with tempfile.NamedTemporaryFile("w", suffix=".json", delete=False) as f:
    json.dump(plan, f)
subprocess.run([sys.executable, "-I", os.path.abspath("tools/voice/sound.py"), "finish", "--plan", f.name], check=True)
os.remove(f.name)

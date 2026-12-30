#!/usr/bin/env bash
# The heavy steps still to do, from the repo root:  HEAVY_WAIT=3000 HEAVY_MB=4000 tools/heavy.sh pipeline/kurama/voice/finish.sh
# split voice from music, transcribe the cuts, rebuild the game files and mouth, import, content check, audio tests.
set -e
V=$HOME/.cache/gameboy-study-scratch/voice
OUT=$(mktemp -d)
HF_HUB_OFFLINE=1 HF_HOME=$V/models/hf TORCH_HOME=$V/models/torch $V/envs/demucs/bin/python -I -m demucs --two-stems=vocals -n htdemucs -o $OUT /mnt/f/Projects/gameboy/inbox/kurama/references/voice/*.wav
HF_HUB_OFFLINE=1 $V/envs/measure/bin/python -I pipeline/kurama/voice/hear.py $V/models/whisper $OUT
$V/envs/measure/bin/python pipeline/kurama/voice/finish.py $OUT/htdemucs
rm content/audio/mouth/kurama.tres
tools/voice/moments.py kurama
tools/godot.sh import
tools/godot.sh headless --script res://tools/validate_content.gd
tools/test.sh res://tests/unit/audio
rm -rf "$OUT"

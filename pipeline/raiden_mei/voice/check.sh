#!/usr/bin/env bash
# The heavy checks for her voice files, in one go:
#   GODOT_BIN=<godot> HEAVY_WAIT=3000 tools/heavy.sh pipeline/raiden_mei/voice/check.sh
cd "$(dirname "$0")/../../.." || exit 1
tools/godot.sh import > /tmp/raiden_mei_voice_import.log 2>&1; echo "import exit $?"
tools/godot.sh headless --script res://tools/validate_content.gd > /tmp/raiden_mei_voice_content.log 2>&1; echo "content check exit $?"; tail -5 /tmp/raiden_mei_voice_content.log
tools/test.sh res://tests/unit/audio > /tmp/raiden_mei_voice_tests.log 2>&1; echo "audio tests exit $?"; tail -15 /tmp/raiden_mei_voice_tests.log
grep -c "SCRIPT ERROR" /tmp/raiden_mei_voice_import.log /tmp/raiden_mei_voice_content.log /tmp/raiden_mei_voice_tests.log
~/.cache/gameboy-study-scratch/voice/envs/measure/bin/python pipeline/raiden_mei/voice/hear.py /tmp/raiden_mei_voice_heard assets/audio/raiden_mei/voice/*.wav > /tmp/raiden_mei_voice_heard.log 2>&1; echo "speech-to-text exit $?"; tail -n +1 /tmp/raiden_mei_voice_heard/*
git status --short assets/audio/raiden_mei content/audio

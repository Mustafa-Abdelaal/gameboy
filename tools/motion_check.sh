#!/usr/bin/env bash
# Asks Gemini (gemini-4-hydrogen, video sampled at 24 frames a second) what is wrong with the motion in ONE clip.
# Usage: tools/motion_check.sh <clip.mp4> [--raw]
# Prints a JSON list of {"fault", "second", "body_part"}; [] means nothing found. Second = seconds in the video.
# Send only clips rendered from our own game. Make a clip with tools/motion_test/render_clip.sh (slowed 4x: the
# model sees at most 24 frames a second, so a fast move must be slowed). Free limit about 20 calls a day.
# Key: GEMINI_API_KEY in ~/.config/offload/keys.env (read by the helper, never printed). Exam: tools/motion_test/results.md.
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
exec python3 -I "$HERE/motion_check.py" "$@"

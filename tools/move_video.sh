#!/usr/bin/env bash
# Saves one move as a slowed-down video, using Godot's own movie writer (no ffmpeg on this PC).
# Invisible (xvfb), deterministic (fixed 30 frames per second, seed 1). The output is an AVI
# (MJPEG video, 30 fps) that Windows Media Player / VLC play; WAV audio goes next to it.
#
# Usage: tools/move_video.sh <out.avi> [hero] [move] [slow] [seconds]
#   hero     rehearsal hero id (default welt)
#   move     basic | light | heavy | ultimate (default basic)
#   slow     game speed, 0.25 = a quarter speed (default 0.25)
#   seconds  length of the VIDEO in seconds (default 12 = 3 s of game time at 0.25)
# Example: tools/move_video.sh /tmp/ashbrand_heavy.avi ashbrand heavy 0.25 12
# Slow: every video frame is drawn by the software renderer (about 1-2 s each), so 12 s = 360
# frames = several minutes. For a quick look use tools/move_strip.sh.
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
if [[ $# -lt 1 || "$1" == -* ]]; then sed -n '2,15p' "${BASH_SOURCE[0]}" >&2; exit 2; fi
OUT="$1"; HERO="${2:-welt}"; MOVE="${3:-basic}"; SLOW="${4:-0.25}"; SECS="${5:-12}"
mkdir -p "$(dirname "$OUT")"
OUT_ABS="$(cd "$(dirname "$OUT")" && pwd)/$(basename "$OUT")"
FRAMES=$(( SECS * 30 ))
# shellcheck source=tools/lib_capture.sh
source "$ROOT/tools/lib_capture.sh"
GAME_ROOT="$("$ROOT/tools/capture_mirror.sh")"
capture_run "$GAME_ROOT" "--fixed-fps 30 --write-movie $OUT_ABS --quit-after $FRAMES" -- \
  "--movie=$SLOW" "--scene=res://game/battle/battle.tscn" "--rehearse=$HERO" "--rehearse-move=$MOVE"
RC=$?
[[ -s "$OUT_ABS" ]] && echo "video: saved $OUT_ABS" || { echo "video: no file written" >&2; exit 1; }
exit $RC

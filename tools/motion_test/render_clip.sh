#!/usr/bin/env bash
# One exam clip: tools/motion_test/render_clip.sh <out.avi> <hero> <move> [fault] [extra script args]
# Invisible (xvfb), 960x540, fixed 30 fps, game slowed 4x (Engine.time_scale 0.25), 2 game seconds = 8 s of video.
# fault: snap | slide | arm | nohome | coat | wrist | none. See render_clip.gd.
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
OUT="$1"; HERO="$2"; MOVE="$3"; FAULT="${4:-none}"; shift 3; [[ $# -gt 0 ]] && shift
mkdir -p "$(dirname "$OUT")"; OUT_ABS="$(cd "$(dirname "$OUT")" && pwd)/$(basename "$OUT")"
# shellcheck source=tools/lib_capture.sh
source "$ROOT/tools/lib_capture.sh"
GAME_ROOT="$("$ROOT/tools/capture_mirror.sh")"
F=(); [[ "$FAULT" != "none" ]] && F=("--fault=$FAULT")
ALLOW_SOFTWARE_FILM=1 capture_run "$GAME_ROOT" "--fixed-fps 30 --write-movie $OUT_ABS --script res://tools/motion_test/render_clip.gd" -- \
  "--rehearse=$HERO" "--move=$MOVE" "${F[@]}" "$@"

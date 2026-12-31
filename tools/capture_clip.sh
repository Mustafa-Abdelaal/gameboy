#!/usr/bin/env bash
# Records one moment of the battle and saves ONE numbered contact sheet PNG (a grid of
# frames) for judging motion in a single look. Invisible: no window on the desktop.
#
# Usage: tools/capture_clip.sh <sheet.png> [action] [cells] [extra user args...]
#   sheet.png  where to save the grid
#   action     which action of the autoplay battle to record (default 1). Earlier actions
#              play fast and are not recorded; this one plays at normal speed, from the
#              moment it starts until it ends (or 180 game frames).
#   cells      frames in the grid (default 16, laid out 4 wide)
#   extra      more game args, e.g. --step=2 (keep every 2nd game frame, default 3),
#              --maxframes=240 --cols=4 --cellw=480
# Frames are deterministic: fixed 30 game frames per second. The label list (cell number to
# game frame and seconds) is printed at the end.
# Example: tools/capture_clip.sh /tmp/a3.png 3
# Needs the Linux Godot under ~/.local/opt/godot (see tools/screenshot.sh). Slow (software
# rendering, about a minute and a half) but looks like the real game.
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
if [[ $# -lt 1 || "$1" == -* ]]; then sed -n '2,17p' "${BASH_SOURCE[0]}" >&2; exit 2; fi
OUT="$1"; ACTION="${2:-1}"; CELLS="${3:-16}"
mkdir -p "$(dirname "$OUT")"
OUT_ABS="$(cd "$(dirname "$OUT")" && pwd)/$(basename "$OUT")"
# shellcheck source=tools/lib_capture.sh
source "$ROOT/tools/lib_capture.sh"
GAME_ROOT="$("$ROOT/tools/capture_mirror.sh")"  # fast copy of the project (see that script)
rm -f "$OUT_ABS"  # an old sheet must not pass for a new one
capture_run "$GAME_ROOT" "--fixed-fps 30" -- "--clip=$OUT_ABS" "--scene=res://game/battle/battle.tscn" \
  "--autoplay=$ACTION" "--cells=$CELLS" "--fps=30" "${@:4}"
code=$?
# Godot can end with exit 0 without writing anything.
[[ -s "$OUT_ABS" ]] || { echo "capture_clip.sh: FAILED: no sheet was written at $OUT_ABS (exit $code)" >&2; exit $(( code ? code : 1 )); }
exit $code

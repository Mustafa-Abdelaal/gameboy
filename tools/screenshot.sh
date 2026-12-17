#!/usr/bin/env bash
# Takes a screenshot of one scene for visual checks. INVISIBLE by default: no window
# appears on the desktop (it renders in a virtual display, so it never steals focus).
#
# Usage: tools/screenshot.sh [--windowed] <output.png> [res://scene.tscn] [frames] [extra user args...]
#   --windowed  old route: the Windows Godot.exe opens a real window (steals focus; avoid)
#   output.png  where to save the PNG (a Linux path)
#   scene       scene to open (default: the main scene, the main menu)
#   frames      frames to wait before capturing (default 10)
#   extra       passed on to the game, e.g. --autoplay=6 makes the battle
#               play 6 actions by itself before the screenshot is taken
# Example: tools/screenshot.sh /tmp/mid.png res://game/battle/battle.tscn 2 --autoplay=6
#
# Invisible route: the Linux Godot ($GODOT_CAPTURE_BIN, else ~/.local/opt/godot/Godot_v4.8-stable_linux.x86_64)
# under xvfb-run, Forward+ on mesa's software Vulkan (lavapipe). Same look as the windowed
# game, but slow (about 50 s per shot). Output is 1920x1080 (the design resolution).
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

WINDOWED=0
if [[ "${1:-}" == "--windowed" ]]; then WINDOWED=1; shift; fi

if [[ $# -lt 1 ]]; then
  sed -n '2,16p' "${BASH_SOURCE[0]}" >&2
  exit 2
fi

OUT="$1"
SCENE="${2:-}"
FRAMES="${3:-10}"

mkdir -p "$(dirname "$OUT")"
OUT_ABS="$(cd "$(dirname "$OUT")" && pwd)/$(basename "$OUT")"

if [[ $WINDOWED -eq 1 ]]; then
  if [[ "${GODOT_BIN:-}" == *.exe ]] && grep -qi microsoft /proc/version 2>/dev/null; then
    OUT_ABS="$(wslpath -w "$OUT_ABS")"
  fi
  ARGS=(-- "--screenshot=$OUT_ABS" "--frames=$FRAMES")
  [[ -n "$SCENE" ]] && ARGS+=("--scene=$SCENE")
  [[ $# -gt 3 ]] && ARGS+=("${@:4}")
  "$ROOT/tools/godot.sh" run "${ARGS[@]}"
  exit $?
fi

# shellcheck source=tools/lib_capture.sh
source "$ROOT/tools/lib_capture.sh"
ARGS=(-- "--screenshot=$OUT_ABS" "--frames=$FRAMES")
[[ -n "$SCENE" ]] && ARGS+=("--scene=$SCENE")
[[ $# -gt 3 ]] && ARGS+=("${@:4}")
GAME_ROOT="$("$ROOT/tools/capture_mirror.sh")"  # fast copy of the project (see that script)
capture_run "$GAME_ROOT" "--fixed-fps 30" "${ARGS[@]}"
exit $?

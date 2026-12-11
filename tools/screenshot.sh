#!/usr/bin/env bash
# Takes a screenshot of one scene for visual checks.
#
# Usage: tools/screenshot.sh <output.png> [res://scene.tscn] [frames] [extra user args...]
#   output.png  where to save the PNG (a Linux path; converted on WSL)
#   scene       scene to open (default: the main scene, the main menu)
#   frames      frames to wait before capturing (default 10)
#   extra       passed on to the game, e.g. --autoplay=6 makes the battle
#               play 6 actions by itself before the screenshot is taken
# Example: tools/screenshot.sh /tmp/mid.png res://game/battle/battle.tscn 2 --autoplay=6
#
# Needs a real display: headless mode cannot render. On WSL2 the Windows
# Godot.exe opens a normal window on the Windows desktop.
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

if [[ $# -lt 1 ]]; then
  echo "Usage: tools/screenshot.sh <output.png> [res://scene.tscn] [frames]" >&2
  exit 2
fi

OUT="$1"
SCENE="${2:-}"
FRAMES="${3:-10}"

mkdir -p "$(dirname "$OUT")"
OUT_ABS="$(cd "$(dirname "$OUT")" && pwd)/$(basename "$OUT")"
if [[ "${GODOT_BIN:-}" == *.exe ]] && grep -qi microsoft /proc/version 2>/dev/null; then
  OUT_ABS="$(wslpath -w "$OUT_ABS")"
fi

ARGS=(-- "--screenshot=$OUT_ABS" "--frames=$FRAMES")
[[ -n "$SCENE" ]] && ARGS+=("--scene=$SCENE")
[[ $# -gt 3 ]] && ARGS+=("${@:4}")

"$ROOT/tools/godot.sh" run "${ARGS[@]}"
exit $?

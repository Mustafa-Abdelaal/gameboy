#!/usr/bin/env bash
# Counts shader pipeline compiles frame by frame in a battle, to check that the first hit doesn't
# stall (B08). INVISIBLE: Linux Godot under xvfb (see tools/lib_capture.sh). The counts are
# reliable on the software renderer; the milliseconds are not, so only counts are printed.
#
# Usage: tools/pipeline_probe.sh [frames] [extra user args...]
#   frames  how many frames to watch after the battle is in (default 240, 8 s at 30 fps)
#   extra   passed on to the game, e.g. --rehearse=welt --rehearse-move=basic (the default)
# Prints one line per frame where a compile count rose, and the frames where an effect appeared
# (SceneFx:<look id> marks a scene hit effect such as Welt's basic hit).
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
FRAMES="${1:-240}"
shift || true
EXTRA=("$@")
[[ ${#EXTRA[@]} -eq 0 ]] && EXTRA=(--rehearse=welt --rehearse-move=basic)
# shellcheck source=tools/lib_capture.sh
source "$ROOT/tools/lib_capture.sh"
capture_run "$ROOT" "--fixed-fps 30" -- "--pipelines=$FRAMES" "--scene=res://game/battle/battle.tscn" "${EXTRA[@]}" \
  | grep "^pipelines:"

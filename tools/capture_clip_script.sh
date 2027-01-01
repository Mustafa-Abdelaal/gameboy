#!/usr/bin/env bash
# Films with YOUR OWN film script (a .gd that extends SceneTree) on a fast copy of the project, without a window.
# Use it when capture_clip.sh, move_strip.sh and screenshot.sh can't show the moment you need.
#
# Usage: tools/heavy.sh tools/capture_clip_script.sh <script.gd> [user args for the script...]
#   Start it exactly like that, so it films with the graphics card (time: see docs/testing.md). Starting capture_run from
#   a wrapper of your own films on the processor: one such film took over 18 minutes on 27 Dec 2026.
#   Paths in the args must be absolute, written as --name=/path (they are translated for Windows).
# Example: tools/heavy.sh tools/capture_clip_script.sh /tmp/x/moves.gd --golden --out=/tmp/x/film
# The script must call quit() itself.
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
if [[ $# -lt 1 || ! -f "$1" ]]; then sed -n '2,12p' "${BASH_SOURCE[0]}" >&2; exit 2; fi
SCRIPT="$1"; shift
# shellcheck source=tools/lib_capture.sh
source "$ROOT/tools/lib_capture.sh"
GAME_ROOT="$("$ROOT/tools/capture_mirror.sh")" || exit 1
cp "$SCRIPT" "$GAME_ROOT/film_script_tmp.gd" || exit 1  # inside the copy: Godot opens res:// paths on both routes
capture_run "$GAME_ROOT" "--fixed-fps 30 --script res://film_script_tmp.gd" -- "$@"
code=$?
rm -f "$GAME_ROOT/film_script_tmp.gd" "$GAME_ROOT/film_script_tmp.gd.uid"
exit $code

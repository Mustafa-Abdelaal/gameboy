#!/usr/bin/env bash
# Still pictures of one hero on a transparent background, for splash cards. Invisible (virtual display).
# Usage: tools/anim/render_splash.sh <hero> <shots.json>
#   hero       the skin is content/skins/<hero>_default.tres
#   shots.json see the head of tools/anim/render_splash.gd ("out" paths must be absolute);
#              the two used for the cards are tools/splash/<hero>.json, finished by tools/splash/paint.py
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
[[ $# -eq 2 ]] || { sed -n '2,6p' "${BASH_SOURCE[0]}"; exit 2; }
SHOTS="$(cd "$(dirname "$2")" && pwd)/$(basename "$2")"
# shellcheck source=tools/lib_capture.sh
source "$ROOT/tools/lib_capture.sh"
GAME_ROOT="$("$ROOT/tools/capture_mirror.sh")"
capture_run "$GAME_ROOT" "--script res://tools/anim/render_splash.gd" -- "--skin=res://content/skins/$1_default.tres" "--shots=$SHOTS"

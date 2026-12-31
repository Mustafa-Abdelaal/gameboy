#!/usr/bin/env bash
# The contact sheets of tools/anim/clip_index.sh: tools/anim/clip_stills.sh <jobs.json, absolute path>
# Invisible (virtual display, tools/lib_capture.sh), no window on the desktop. Start it through tools/heavy.sh.
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
# shellcheck source=tools/lib_capture.sh
source "$ROOT/tools/lib_capture.sh"
CAPTURE_GPU=0 CAPTURE_RES=320x240 capture_run "$ROOT" "--script res://tools/anim/clip_index_stills.gd" -- "--spec=$1" 2>&1 \
  | grep --line-buffered -E "^CLIPSTILLS |SCRIPT ERROR|Parse Error"
exit "${PIPESTATUS[0]}"

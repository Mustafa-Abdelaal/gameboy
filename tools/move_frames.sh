#!/usr/bin/env bash
# Fallback to tools/move_video.sh: one move as a numbered PNG sequence (full size, every Nth game frame).
# Usage: tools/move_frames.sh <out_dir> [hero] [move] [game_frames] [step]
# Example: tools/move_frames.sh /tmp/seq ashbrand heavy 90 2   -> /tmp/seq/frame_0000.png, frame_0002.png ...
# Also writes the usual contact sheet as <out_dir>/sheet.png. Play it back with any image viewer.
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
if [[ $# -lt 1 || "$1" == -* ]]; then sed -n '2,5p' "${BASH_SOURCE[0]}" >&2; exit 2; fi
DIR="$1"; HERO="${2:-welt}"; MOVE="${3:-basic}"; FRAMES="${4:-90}"; STEP="${5:-2}"
mkdir -p "$DIR"; DIR_ABS="$(cd "$DIR" && pwd)"
exec "$ROOT/tools/capture_clip.sh" "$DIR_ABS/sheet.png" 1 12 "--rehearse=$HERO" "--rehearse-move=$MOVE" \
  "--maxframes=$FRAMES" "--step=$STEP" "--sync-hit=0" "--seqdir=$DIR_ABS"

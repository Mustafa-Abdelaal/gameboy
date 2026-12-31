#!/usr/bin/env bash
# Builds the one index of every animation clip (pipeline/clip_index.json) and its page with pictures
# (reports/clip_index/index.html in the main folder). Run again whenever a hero or a pack arrives: only new pictures are made.
# Usage: tools/anim/clip_index.sh [--no-pictures] [--no-raw-pictures]
#   --no-raw-pictures  skip the pictures of raw Star Rail files that are not in the game (the slow part: they are converted first)
# GAMEBOY_MAIN = the folder with inbox/ and reports/ (default /mnt/f/Projects/gameboy). Takes its turn through tools/heavy.sh.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT"
# Always the Linux Godot: the shell often points GODOT_BIN at the Windows one, which hangs on a work folder.
[[ "${GODOT_BIN:-}" == *linux* ]] || GODOT_BIN="$HOME/.local/opt/godot/Godot_v4.8-stable_linux.x86_64"
export GODOT_BIN HEAVY_WAIT="${HEAVY_WAIT:-3000}"
WORK="${CLIP_INDEX_WORK:-$HOME/.cache/gameboy-clip-index}"
mkdir -p "$WORK/img"
PICTURES=1; RAW=1
for a in "$@"; do case "$a" in --no-pictures) PICTURES=0 ;; --no-raw-pictures) RAW=0 ;; *) echo "unknown: $a" >&2; exit 2 ;; esac; done
python3 tools/anim/clip_index.py spec "$WORK"
HEAVY_ALONE=0 tools/heavy.sh tools/godot.sh headless --script res://tools/anim/clip_index_scan.gd -- "--spec=$WORK/spec.json" "--out=$WORK/scan.json" \
  | grep -E "CLIPSCAN|SCRIPT ERROR|Parse Error" || true
python3 tools/anim/clip_index.py build "$WORK"
if [[ $PICTURES == 1 ]]; then
  if [[ $RAW == 1 ]]; then python3 tools/anim/clip_index.py raw "$WORK"; fi
  HEAVY_MB="${HEAVY_MB:-4200}" HEAVY_MAX="${HEAVY_MAX:-3600}" HEAVY_ALONE=0 tools/heavy.sh tools/anim/clip_stills.sh "$WORK/jobs.json"
fi
python3 tools/anim/clip_index.py page "$WORK"

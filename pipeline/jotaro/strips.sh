#!/bin/bash
# Battle strips of Jotaro's idle and moves: pipeline/jotaro/strips.sh <before|after> [names...]
# Each picture is its own heavy job. Pictures go to the owner's morning folder with names that differ only in the ending.
cd "$(dirname "${BASH_SOURCE[0]}")/../.." || exit 1
tag="$1"; shift
out=/mnt/f/Projects/gameboy/reports/morning/2026-12-31-day/jotaro
mkdir -p "$out"
export HEAVY_WAIT=3000
rc=0
for n in ${@:-idle basic light heavy ultimate}; do
  f="$out/jotaro_${n}_$tag.png"
  case $n in
    idle) tools/heavy.sh tools/capture_clip.sh "$f" 1 8 --rehearse=jotaro --closeup=party_0 --maxframes=96 --step=12 --cols=4 ;;
    basic) tools/heavy.sh tools/move_strip.sh "$f" jotaro basic 72 ;;
    light) tools/heavy.sh tools/move_strip.sh "$f" jotaro light 96 ;;
    heavy) tools/heavy.sh tools/move_strip.sh "$f" jotaro heavy 96 ;;
    ultimate) tools/heavy.sh tools/move_strip.sh "$f" jotaro ultimate 300 ;;
  esac || rc=1
done
exit $rc

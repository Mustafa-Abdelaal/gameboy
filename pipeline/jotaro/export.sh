#!/usr/bin/env bash
# Converts Part 3 Jotaro and Star Platinum from the game files: plans.py first, then this (names to export, default both).
cd "$(dirname "$0")/../.." || exit 1
export BLENDER_BIN="${BLENDER_BIN:-$HOME/.local/opt/blender-linux/blender}"
P="/mnt/f/Projects/gameboy/inbox/Jotaro Pack-1071-1-1-1720293566/data_win32/spc"
for n in ${@:-jotaro_part3 star_platinum}; do
  case $n in jotaro_part3) c="$P/3jtr01col0.xfbin";; *) c="$P/3stp01col0.xfbin";; esac
  tools/storm/blender.sh ../../pipeline/jotaro/with_colours.py export.py "$c" "$PWD/pipeline/jotaro/work/$n.json" || exit 1
done

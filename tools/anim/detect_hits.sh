#!/usr/bin/env bash
# Finds where an attack clip lands its blows (hit marks), headless.
# Usage: tools/anim/detect_hits.sh <model_scene> <clip[,clip2]> [--lib=<library.res>] [--hits=N] [--write --character=<id>]
#   model_scene  res://.../x.tscn (or a path inside the project)
#   clip         the clip name as the skin uses it (Sword_Attack, imported/Ani_Attack, stock/...)
#   --hits=N     keep only the N strongest candidates
#   --write      store the result in content/clip_marks/<character>.tres (stock/ clips: _stock.tres)
# Prints each candidate time with a score (0..1, the slowdown as a share of the clip's top speed).
# Check the times by eye with tools/anim/sheet.sh (--from/--to) before trusting them.
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
if [[ $# -lt 2 ]]; then sed -n '2,9p' "${BASH_SOURCE[0]}"; exit 2; fi
res_path() { case "$1" in res://*) echo "$1";; *) echo "res://${1#"$ROOT"/}";; esac; }
MODEL="$(res_path "$1")"; CLIP="$2"; EXTRA=("${@:3}")
LIBARGS=()
for a in "${EXTRA[@]}"; do case "$a" in --lib=*) LIBARGS+=("--lib=$(res_path "${a#--lib=}")");; *) LIBARGS+=("$a");; esac; done
"$ROOT/tools/godot.sh" headless --script res://tools/anim/detect_hits.gd -- "--model=$MODEL" "--clip=$CLIP" "${LIBARGS[@]}"

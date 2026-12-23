#!/usr/bin/env bash
# Contact sheet of one clip. Renders in a virtual display (tools/lib_capture.sh), never on the desktop.
# Usage: tools/anim/sheet.sh <model_scene> <library.res> <clip> <out.png> [frames] [views]
#   model_scene  res://assets/.../x.tscn (or .glb), or a path inside the project
#   library.res  an AnimationLibrary saved by tools/anim/build_library.gd
#   clip         the clip name in the library, e.g. Slash (or custom/Slash)
#   frames       columns, default 8        views  front,side,sideL,back,three,battle (default front,side)
# Extra args like --from=0.2 --to=0.6 --zoom=1.5 may follow; --out2=<absolute png> --from2= --to2= --frames2= makes a second
# sheet in the same run; --out3= --from3= --to3= --focus3=RightHand a close-up of one bone. A model in assets/ is loaded from the fast copy of the project (tools/capture_mirror.sh).
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
if [[ $# -lt 4 ]]; then
  sed -n '2,8p' "${BASH_SOURCE[0]}"; exit 2
fi
res_path() { case "$1" in res://*) echo "$1";; *) echo "res://${1#"$ROOT"/}";; esac; }
MODEL="$(res_path "$1")"; LIB="$(res_path "$2")"; CLIP="$3"; OUT="$4"
FRAMES="${5:-8}"; VIEWS="${6:-front,side}"; EXTRA=("${@:7}")
OUT="${OUT#res://}"; [[ "$OUT" = /* ]] || OUT="$PWD/$OUT"
mkdir -p "$(dirname "$OUT")"
OUT_ABS="$(cd "$(dirname "$OUT")" && pwd)/$(basename "$OUT")"
# Invisible route (virtual display), so no window ever opens on the desktop.
# shellcheck source=tools/lib_capture.sh
source "$ROOT/tools/lib_capture.sh"
GAME_ROOT="$ROOT"
if [[ "$MODEL" == res://assets/* ]]; then
  GAME_ROOT="$("$ROOT/tools/capture_mirror.sh")"
  # the copy has no pipeline/ folder, where move.sh keeps its tries
  [[ "$LIB" == res://assets/* ]] || LIB="$ROOT/${LIB#res://}"
fi
capture_run "$GAME_ROOT" "--script res://tools/anim/sheet.gd" -- "--model=$MODEL" "--lib=$LIB" "--clip=$CLIP" "--out=$OUT_ABS" "--frames=$FRAMES" "--views=$VIEWS" "${EXTRA[@]}"

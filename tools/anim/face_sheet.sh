#!/usr/bin/env bash
# Close-up strip of a face library's expressions. Renders in a virtual display (tools/lib_capture.sh), never on the desktop.
# Usage: tools/anim/face_sheet.sh <model_scene> <face_library.res> <clip[@sec],clip,...> <out.png> [views] [zoom] [look]
# Speaking mouth: MOUTH=<skin id> SAY=<voice file> in front, and columns "<expression>/<share open>".
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
if [[ $# -lt 4 ]]; then sed -n '2,5p' "${BASH_SOURCE[0]}"; exit 2; fi
res_path() { case "$1" in res://*) echo "$1";; *) echo "res://${1#"$ROOT"/}";; esac; }
MODEL="$(res_path "$1")"; LIB="$(res_path "$2")"; CLIPS="$3"; OUT="$4"
VIEWS="${5:-front,three}"; ZOOM="${6:-1}"; LOOK="${7:-0.07}"
mkdir -p "$(dirname "$OUT")"
OUT_ABS="$(cd "$(dirname "$OUT")" && pwd)/$(basename "$OUT")"
# shellcheck source=tools/lib_capture.sh
source "$ROOT/tools/lib_capture.sh"
capture_run "$ROOT" "--script res://tools/anim/face_sheet.gd" -- "--model=$MODEL" "--lib=$LIB" "--clips=$CLIPS" "--out=$OUT_ABS" "--views=$VIEWS" "--zoom=$ZOOM" "--look=$LOOK" ${MOUTH:+"--mouth=$MOUTH" "--say=$SAY"}

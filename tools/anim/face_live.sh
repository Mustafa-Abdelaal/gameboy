#!/usr/bin/env bash
# Runs FacePlayer next to a playing body clip and takes a close-up per battle moment (invisible capture, never a window).
# Usage: tools/anim/face_live.sh <model_scene> <skin id> <moment@frames,...> <out.png> [body clip]
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
if [[ $# -lt 4 ]]; then sed -n '2,4p' "${BASH_SOURCE[0]}"; exit 2; fi
res_path() { case "$1" in res://*) echo "$1";; *) echo "res://${1#"$ROOT"/}";; esac; }
MODEL="$(res_path "$1")"; SKIN="$2"; STEPS="$3"; OUT="$4"; BODY="${5:-imported/Ani_StandBy}"
mkdir -p "$(dirname "$OUT")"
OUT_ABS="$(cd "$(dirname "$OUT")" && pwd)/$(basename "$OUT")"
# shellcheck source=tools/lib_capture.sh
source "$ROOT/tools/lib_capture.sh"
capture_run "$ROOT" "--script res://tools/anim/face_live.gd" -- "--model=$MODEL" "--skin=$SKIN" "--steps=$STEPS" "--out=$OUT_ABS" "--body=$BODY"

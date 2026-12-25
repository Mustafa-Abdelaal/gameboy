#!/usr/bin/env bash
# Runs FacePlayer next to a playing body clip and takes a close-up per battle moment (invisible capture, never a window).
# Usage: tools/anim/face_live.sh <model_scene> <skin id> <moment@frames,...> <out.png> [body clip]
# A strip of changes instead: give --changes=big_grin,surprised as the third argument (every 3 frames, from neutral).
# A strip of the eyes instead: --gaze=neutral:ahead,neutral:left,neutral:right,neutral:down,neutral:camera,surprised:ahead,neutral:glance
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
if [[ $# -lt 4 ]]; then sed -n '2,4p' "${BASH_SOURCE[0]}"; exit 2; fi
res_path() { case "$1" in res://*) echo "$1";; *) echo "res://${1#"$ROOT"/}";; esac; }
MODEL="$(res_path "$1")"; SKIN="$2"; STEPS="$3"; OUT="$4"; BODY="${5:-imported/Ani_StandBy}"
if [[ "$STEPS" == --changes=* || "$STEPS" == --gaze=* ]]; then STEPS_ARG="$STEPS"; else STEPS_ARG="--steps=$STEPS"; fi
mkdir -p "$(dirname "$OUT")"
OUT_ABS="$(cd "$(dirname "$OUT")" && pwd)/$(basename "$OUT")"
# shellcheck source=tools/lib_capture.sh
source "$ROOT/tools/lib_capture.sh"
capture_run "$ROOT" "--script res://tools/anim/face_live.gd" -- "--model=$MODEL" "--skin=$SKIN" "$STEPS_ARG" "--zoom=${ZOOM:-1}" "--out=$OUT_ABS" "--body=$BODY"

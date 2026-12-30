#!/usr/bin/env bash
# Invisible close-ups of Sonic's face: pipeline/sonic/face_shots.sh <out folder> <skin id>[,<skin id>]
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
mkdir -p "$1"; OUT="$(cd "$1" && pwd)"
# shellcheck source=tools/lib_capture.sh
export CAPTURE_MIRROR=off  # the mirror leaves pipeline/ out
source "$ROOT/tools/lib_capture.sh"
capture_run "$("$ROOT/tools/capture_mirror.sh")" "--script res://pipeline/sonic/face_shots.gd" -- "$OUT" "$2"

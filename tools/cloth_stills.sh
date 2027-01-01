#!/usr/bin/env bash
# Pictures of a hero's cloth, without and with its physics, drawn by the processor in one Godot start. Many heroes fit in one call.
# Usage: HEAVY_MB=4200 tools/heavy.sh tools/cloth_stills.sh --stills=<folder> --heroes=joseph,shisui [--shots=idle:2.5,basic:0.4] [--old=<folder>]
#   Writes <hero>_<shot>_before.png and _after.png. The options are explained in game/dev/cloth_bench.gd.
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=tools/lib_capture.sh
source "$ROOT/tools/lib_capture.sh"
LOG="$(mktemp)"
trap 'rm -f "$LOG"' EXIT
CAPTURE_GPU=0 CAPTURE_RES="${CAPTURE_RES:-1280x720}" capture_run "$ROOT" "--fixed-fps 60 res://game/dev/cloth_bench.tscn" -- "$@" > "$LOG" 2>&1
grep -aE "ERROR|cloth_bench:" "$LOG"
grep -aq "cloth_bench: RESULT ok" "$LOG"

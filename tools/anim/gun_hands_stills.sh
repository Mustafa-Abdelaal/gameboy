#!/usr/bin/env bash
# Usage: tools/anim/gun_hands_stills.sh <out folder> <skin id> <hero> <before|after> <attack clip> [check.png]
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
mkdir -p "$1"; OUT="$(cd "$1" && pwd)"
source "$ROOT/tools/lib_capture.sh"
capture_run "$("$ROOT/tools/capture_mirror.sh")" "--script res://tools/anim/gun_hands_stills.gd" -- "--out=$OUT" "--skin=$2" "--name=$3" "--tag=$4" "--attack=$5" ${6:+"--check=$6"}

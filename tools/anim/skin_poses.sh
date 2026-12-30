#!/usr/bin/env bash
# Pictures of skins in the poses that show a bad skeleton (arms up, deep crouch, one clip, close-ups), for a new model.
# Usage: tools/anim/skin_poses.sh <out folder> <skin id>[,<skin id>] [--clip=custom/X] [--at=0.45]
# Invisible (virtual display). Import new files first: tools/godot.sh headless --import
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
if [[ $# -lt 2 ]]; then sed -n '2,4p' "${BASH_SOURCE[0]}" >&2; exit 2; fi
mkdir -p "$1"; OUT="$(cd "$1" && pwd)"
# shellcheck source=tools/lib_capture.sh
source "$ROOT/tools/lib_capture.sh"
capture_run "$("$ROOT/tools/capture_mirror.sh")" "--script res://tools/anim/skin_poses.gd" -- "--skins=$2" "--out=$OUT" "${@:3}"

#!/usr/bin/env bash
# Builds a character's face library from its face shapes (blend shapes), listed in pipeline/<id>/face_shapes.json.
# Usage: tools/anim/face_shapes.sh <character_id>     (docs/pipeline/face-expressions.md)
# Headless, never opens a window. Then look: tools/anim/face_sheet.sh
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
if [[ $# -lt 1 || "$1" == -* ]]; then sed -n '2,4p' "${BASH_SOURCE[0]}"; exit 2; fi
exec timeout 300 "$ROOT/tools/godot.sh" headless --script res://tools/anim/face_shapes.gd -- "--character=$1" "${@:2}"

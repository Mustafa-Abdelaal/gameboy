#!/usr/bin/env bash
# Builds a character's face library from converted Star Rail face clips (docs/pipeline/face-expressions.md).
# Usage: tools/anim/face_import.sh [res://pipeline/<id>/face_clips.json]
# Headless, never opens a window.
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
MAP="${1:-res://pipeline/welt/face_clips.json}"
exec timeout 300 "$ROOT/tools/godot.sh" headless --script res://tools/anim/face_import.gd -- "--map=$MAP"

#!/usr/bin/env bash
# Prints how high each skin's soles stand above the floor in the first frame of its idle clip.
# Usage: tools/anim/measure_soles.sh [--skins=a,b] [--offsets=file.json] [--write=1]
# --write=1 stores floor_offset in content/body_profiles/<id>.tres. See docs/pipeline/body-profiles.md.
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT" || exit 1
tools/godot.sh headless --script res://tools/anim/measure_soles.gd -- "$@" 2>&1 | tr -d '\r' | grep -av "^Godot Engine\|^$"
exit "${PIPESTATUS[0]}"

#!/usr/bin/env bash
# Measure every character's body (rest pose) and write content/body_profiles/<id>.tres.
# Usage: tools/anim/measure_bodies.sh [id ...] [--dry-run]
# Without ids: every pipeline/<id> folder that has a model scene. See docs/pipeline/body-profiles.md.
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT" || exit 1
ARGS=()
IDS=()
for a in "$@"; do
  case "$a" in
    --dry-run) ARGS+=("--dry-run=1");;
    -*) echo "measure_bodies: unknown option $a" >&2; exit 2;;
    *) IDS+=("$a");;
  esac
done
[[ ${#IDS[@]} -gt 0 ]] && ARGS+=("--characters=$(IFS=,; echo "${IDS[*]}")")
tools/godot.sh headless --script res://tools/anim/measure_bodies.gd -- "${ARGS[@]}" 2>&1 | tr -d '\r' | grep -av "^Godot Engine\|^$"
exit "${PIPESTATUS[0]}"

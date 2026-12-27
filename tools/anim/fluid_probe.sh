#!/usr/bin/env bash
# Plays one battle move of one hero (headless) and records body, weapon and camera 60 times a second.
# Usage: tools/heavy.sh tools/anim/fluid_probe.sh <hero> <basic|light|heavy|ultimate> <out.json>
# Then:  python3 tools/anim/fluid_probe.py <out.json> [<before.json>]     How to read it: docs/animation/fluidity.md
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/../.."
[[ $# -eq 3 ]] || { sed -n '2,4p' "${BASH_SOURCE[0]}"; exit 2; }
LOG="$(mktemp)"
tools/godot.sh headless --fixed-fps 60 --script res://tools/anim/fluid_probe.gd -- "--rehearse=$1" "--move=$2" "--out=$3" >"$LOG" 2>&1 || true
grep -a "fluid_probe\|SCRIPT ERROR\|Parse Error" -A3 "$LOG" | head -20
grep -aq "fluid_probe:.*written" "$LOG" || { tail -15 "$LOG"; exit 1; }

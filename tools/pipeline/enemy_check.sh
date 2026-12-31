#!/usr/bin/env bash
# Checks after wiring enemies: content, the run check, the run tests. Run under tools/heavy.sh.
cd "$(dirname "${BASH_SOURCE[0]}")/../.." || exit 1
tools/godot.sh headless --script res://tools/validate_content.gd 2>&1 | tail -15
tools/godot.sh headless --script res://tools/check_run.gd 2>&1 | tail -15
tools/test.sh res://tests/unit/run 2>&1 | grep -E "SCRIPT ERROR|FAILED|Overall|Statistics|Exit" | tail -20
echo CHECKDONE

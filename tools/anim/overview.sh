#!/usr/bin/env bash
# Makes the overview pictures described by a spec file (see the top of tools/anim/overview.gd).
# Invisible: Linux Godot under xvfb with software Vulkan (tools/lib_capture.sh), no window on the desktop.
# Usage: tools/anim/overview.sh <spec.json inside the project, as res:// or a repo path>
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
[[ $# -ge 1 ]] || { sed -n '2,5p' "${BASH_SOURCE[0]}"; exit 2; }
SPEC="$1"; case "$SPEC" in res://*) ;; *) SPEC="res://${SPEC#"$ROOT"/}";; esac
# shellcheck source=tools/lib_capture.sh
source "$ROOT/tools/lib_capture.sh"
capture_run "$ROOT" "--script res://tools/anim/overview.gd" -- "--spec=$SPEC" 2>&1 | grep -E "^OVERVIEW |SCRIPT ERROR|Parse Error|overview:|ERROR:" | grep -v "ObjectDB\|still in use"
exit "${PIPESTATUS[0]}"

#!/usr/bin/env bash
# line.sh [--windows] [--json] [--watch <seconds>]: who runs and who waits for heavy programs (Godot, Blender, films), on one screen.
# Read-only: it never starts, stops or changes anything. Doc: docs/research/2026-12-31/sprint/line-view.md
exec python3 -I "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/line.py" "$@"

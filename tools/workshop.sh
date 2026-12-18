#!/usr/bin/env bash
# The workshop: every character and enemy with how many battle moments are filled, and each moment
# playing on the model. Opens a window (the owner uses this one).
# Usage: tools/workshop.sh [--select=<skin id>:<moment id>] [--speed=<0.1..2>]
#   e.g. tools/workshop.sh --select=welt_default:heavy_hit
# For a picture without a window use tools/screenshot.sh, see docs/pipeline/viewer.md.
cd "$(dirname "${BASH_SOURCE[0]}")/.." || exit 1
exec tools/godot.sh run res://tools/viewer/workshop.tscn -- "$@"

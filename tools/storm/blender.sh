#!/bin/bash
# Runs a tools/storm script in the Linux Blender, in the background, through the heavy-program queue.
# usage: tools/storm/blender.sh <script.py> [args...]
here="$(cd "$(dirname "$0")" && pwd)"
script="$1"; shift
HEAVY_POOL=wsl exec "$here/../heavy.sh" "${BLENDER_BIN:-$HOME/.local/opt/blender-linux/blender}" -b --factory-startup \
  --python-exit-code 1 --python "$here/$script" -- "$@"

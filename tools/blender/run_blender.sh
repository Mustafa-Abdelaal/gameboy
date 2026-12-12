#!/usr/bin/env bash
# Run a Blender script headless from the repo root and pass its exit code on.
# Usage: tools/blender/run_blender.sh <script.py> [args after --]
# Blender is found via $BLENDER_BIN, else /mnt/f/DevTools/Blender/blender.exe, else `blender` on PATH.
# Use RELATIVE paths in the args (the Windows exe mangles absolute Linux paths).
set -u
if [ $# -lt 1 ]; then echo "usage: $0 <script.py> [args...]" >&2; exit 2; fi
script="$1"; shift
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
if [ -n "${BLENDER_BIN:-}" ] && [ -x "$BLENDER_BIN" ]; then bin="$BLENDER_BIN"
elif [ -x /mnt/f/DevTools/Blender/blender.exe ]; then bin=/mnt/f/DevTools/Blender/blender.exe
elif command -v blender >/dev/null 2>&1; then bin=blender
else
  echo "ERROR: Blender not found. Set BLENDER_BIN, or install it at /mnt/f/DevTools/Blender/blender.exe, or put 'blender' on PATH." >&2
  exit 127
fi
cd "$root" || exit 1
[ -f "$script" ] || { echo "ERROR: script not found: $script" >&2; exit 2; }
"$bin" -b --python "$script" -- "$@" 2>&1 | tr -d '\r' \
  | grep -v -E '^([0-9:]+ \| INFO|glTF|Info: (Imported|Exported)|Read |Fra:|Blender quit|Blender [0-9]|\s*$)'
exit "${PIPESTATUS[0]}"

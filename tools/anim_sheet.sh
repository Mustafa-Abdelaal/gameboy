#!/usr/bin/env bash
# Contact sheet of one Kiana clip. Usage: tools/anim_sheet.sh <clip> <out.png> [frames] [views]
# clip e.g. Idle (stock) or custom/Kiana_Idle. views: front,side,sideL,back,three
# Needs a display (headless cannot render).
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CLIP="$1"; OUT="$2"; FRAMES="${3:-8}"; VIEWS="${4:-front,side}"; EXTRA=("${@:5}")
mkdir -p "$(dirname "$OUT")"
OUT_ABS="$(cd "$(dirname "$OUT")" && pwd)/$(basename "$OUT")"
if [[ "${GODOT_BIN:-}" == *.exe ]] && grep -qi microsoft /proc/version 2>/dev/null; then
  OUT_ABS="$(wslpath -w "$OUT_ABS")"
fi
"$ROOT/tools/godot.sh" run --script res://tools/anim_sheet.gd -- "--clip=$CLIP" "--out=$OUT_ABS" "--frames=$FRAMES" "--views=$VIEWS" "${EXTRA[@]}"

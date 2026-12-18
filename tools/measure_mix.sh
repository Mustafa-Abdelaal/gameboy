#!/usr/bin/env bash
# Measures the sound mix through the real buses: music, hits by weight, a pile-up, the music dip.
# Usage: tools/measure_mix.sh   (about 1 minute, no window)
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT="$ROOT/reports/mix"
rm -rf "$OUT" && mkdir -p "$OUT"
GOUT="$OUT"
if [[ "${GODOT_BIN:-}" == *.exe ]]; then GOUT="$(wslpath -m "$OUT")"; fi
timeout 120 "$ROOT/tools/godot.sh" headless res://tools/measure_mix.tscn -- "--out=$GOUT" | grep -aE '^duck|ERROR' || true
python3 -I "$ROOT/tools/measure_mix.py" "$OUT"

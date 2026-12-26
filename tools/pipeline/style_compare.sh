#!/usr/bin/env bash
# Invisible pictures for style_fit (docs/plans/style-fit.md).
# Usage: tools/pipeline/style_compare.sh <id> original|compare [--stage=<id>] [--yaw=<degrees>]
#   original: run before style_fit.py, keeps pictures of the untouched hero.
#   compare:  writes reports/style/<id>_compare.png: original, styled, Welt; full body above, head below.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
[[ $# -ge 2 ]] || { sed -n '2,5p' "${BASH_SOURCE[0]}" >&2; exit 2; }
id="$1"; mode="$2"; shift 2
mkdir -p "$ROOT/reports/style/parts"
# without them the scene stops on an error before it closes, and Godot runs on forever
if [[ "$mode" == compare ]]; then
  for part in full head; do
    [[ -s "$ROOT/reports/style/parts/${id}_original_$part.png" ]] || { echo "style_compare: no picture of the untouched $id. Run first, before style_fit.py: tools/pipeline/style_compare.sh $id original" >&2; exit 2; }
  done
fi
# shellcheck source=tools/lib_capture.sh
source "$ROOT/tools/lib_capture.sh"
# a mirror of its own: the default one belongs to the main checkout
export CAPTURE_MIRROR_DIR="${CAPTURE_MIRROR_DIR:-$HOME/.cache/gameboy-style-capture}"
GAME_ROOT="$("$ROOT/tools/capture_mirror.sh")"
capture_run "$GAME_ROOT" "--fixed-fps 30 res://tools/pipeline/style_compare.tscn" -- "--id=$id" "--mode=$mode" \
  "--parts=$ROOT/reports/style/parts" "--out=$ROOT/reports/style/${id}_compare.png" "$@"

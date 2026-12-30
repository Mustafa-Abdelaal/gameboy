#!/usr/bin/env bash
# Films a hero's hair and cloth in a plain room, front and back side by side: standing, head turn, sudden stop, body turn.
# No effects, no display, invisible, the same every time. The scene is game/dev/cloth_bench.tscn.
#
# Usage: tools/cloth_film.sh <out.avi> [--hero=madara] [--fps=30|60] [--seconds=20] [--cloth=<other settings .tres>]
#                            [--parts=idle,head,stop,turn,travel] [--clips=<clip>,<clip>] [--slow=0.25] [--breath=0]
#        tools/cloth_film.sh --table=<out.csv> [--rate=30|60|live|jitter] [the same options]
#   The film also becomes a small MP4 beside it. The table (no picture, a few seconds) holds how far every chain swings;
#   rate "live" is the real clock, "jitter" uneven pictures. tools/cloth_table.py compares tables.
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT=""; FPS=60; SECS=20; RATE=60; TABLE=""; EXTRA=()
for arg in "$@"; do
  case "$arg" in
    --fps=*) FPS="${arg#*=}" ;;
    --seconds=*) SECS="${arg#*=}" ;;
    --rate=*) RATE="${arg#*=}" ;;
    --table=*) TABLE="${arg#*=}" ;;
    --*) EXTRA+=("$arg") ;;
    *) OUT="$arg" ;;
  esac
done
if [[ -n "$TABLE" ]]; then
  CLOCK=(--fixed-fps "$RATE")
  case "$RATE" in
    live) CLOCK=(--max-fps 144) ;;
    jitter) CLOCK=(--fixed-fps 60); EXTRA+=(--jitter=1) ;;
  esac
  LOG="$TABLE.log"
  "${GODOT_BIN:?set GODOT_BIN}" --headless --path "$ROOT" "${CLOCK[@]}" res://game/dev/cloth_bench.tscn -- "--table=$TABLE" "${EXTRA[@]}" >"$LOG" 2>&1
  grep -aE "SCRIPT ERROR|Parse Error" -A2 "$LOG" | head -n 12
  grep -a "^cloth_bench: RESULT ok" "$LOG" && exit 0
  echo "cloth_film: did not finish; see $LOG"; exit 1
fi
[[ -n "$OUT" ]] || { sed -n '2,12p' "${BASH_SOURCE[0]}" >&2; exit 2; }
mkdir -p "$(dirname "$OUT")"
OUT="$(cd "$(dirname "$OUT")" && pwd)/$(basename "$OUT")"
# shellcheck source=tools/lib_capture.sh
source "$ROOT/tools/lib_capture.sh"
export CAPTURE_RES="${CAPTURE_RES:-1280x720}"
capture_run "$("$ROOT/tools/capture_mirror.sh")" "--fixed-fps $FPS --write-movie $OUT --quit-after $((SECS * FPS)) res://game/dev/cloth_bench.tscn" -- "${EXTRA[@]}"
[[ -s "$OUT" ]] || { echo "cloth_film: no film written" >&2; exit 1; }
"$ROOT/tools/watch_film.sh" shrink "$OUT" "${OUT%.*}.mp4" && echo "cloth_film: saved ${OUT%.*}.mp4"

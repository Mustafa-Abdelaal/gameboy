#!/usr/bin/env bash
# Films a hero's move, or a boss's move, with Godot's own movie writer. Invisible (xvfb or a hidden Windows desktop),
# same random seed every time. Writes an AVI (MJPEG video, WAV sound) and a small MP4 beside it (same name).
#
# Usage: tools/move_video.sh <out.avi> [hero] [move] [slow] [seconds] [options]
#        tools/move_video.sh <out.avi> --boss=<move id> [slow] [seconds] [options]
#   hero     hero id (default welt)
#   move     basic | light | heavy | ultimate (default basic)
#   slow     game speed, 0.25 = a quarter speed (default 0.25; 1.0 with --boss)
#   seconds  length of the VIDEO in seconds (default 12; 16 with --boss)
# Options:
#   --enemy=<id>[,<id>]  real enemies from content/enemies/ instead of the training dummy: their real HP and
#                        shield layers, so they react, break and fall as in a battle. They never act.
#   --boss=<move id>     the golden battle's boss uses this move (e.g. flame_reaver_heavy)
#   --fps=30|60          pictures a second (default 30; 60 with --enemy or --boss, unless FILM_SIZE=small)
#   --plain              the body alone: still camera, no effects, no bars or text, no shake (tools/capture/film_review.gd)
#   --moments            also writes <out>.moments.json: the pictures where the move starts, hits and ends
#   any other --x[=y]    passed to the game, e.g. --enemyhp=1 (next hit defeats), --enemylayers=1 (next hit breaks)
# Examples: tools/move_video.sh /tmp/a.avi archer heavy 1.0 8 --enemy=aml_minion02
#           tools/move_video.sh /tmp/b.avi --boss=flame_reaver_heavy
# Review rounds: FILM_SIZE=small in front = 960x540, 30 pictures a second. The owner's final film: without it.
# For a quick look use tools/move_strip.sh.
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
usage() { sed -n '2,25p' "${BASH_SOURCE[0]}" >&2; exit 2; }
ENEMY=""; BOSS=""; FPS=""; EXTRA=(); POS=(); MOMENTS=0
for arg in "$@"; do
  case "$arg" in
    --enemy=*) ENEMY="${arg#*=}" ;;
    --boss=*) BOSS="${arg#*=}" ;;
    --fps=*) FPS="${arg#*=}" ;;
    -h|--help) usage ;;
    --plain) EXTRA+=("--plain=1") ;;
    --moments) MOMENTS=1 ;;
    --*) EXTRA+=("$arg") ;;
    *) POS+=("$arg") ;;
  esac
done
[[ ${#POS[@]} -ge 1 ]] || usage
[[ "${FILM_SIZE:-}" == small ]] && FPS="${FPS:-30}"
OUT="${POS[0]}"
if [[ -n "$BOSS" ]]; then
  [[ -z "$ENEMY" && -f "$ROOT/content/moves/$BOSS.tres" ]] || { echo "video: --boss needs a move id from content/moves/, without --enemy" >&2; exit 2; }
  SLOW="${POS[1]:-1.0}"; SECS="${POS[2]:-16}"; FPS="${FPS:-60}"
  GAME=("--golden" "--bossmove=$BOSS" "--autoplay=1")
else
  SLOW="${POS[3]:-0.25}"; SECS="${POS[4]:-12}"
  GAME=("--rehearse=${POS[1]:-welt}" "--rehearse-move=${POS[2]:-basic}")
  if [[ -n "$ENEMY" ]]; then
    for id in ${ENEMY//,/ }; do
      [[ -f "$ROOT/content/enemies/$id.tres" ]] || { echo "video: no enemy '$id' in content/enemies/" >&2; exit 2; }
    done
    FPS="${FPS:-60}"; GAME+=("--enemy=$ENEMY")
  fi
  FPS="${FPS:-30}"
fi
[[ "$FPS" == 30 || "$FPS" == 60 ]] || { echo "video: --fps is 30 or 60" >&2; exit 2; }
mkdir -p "$(dirname "$OUT")"
OUT_ABS="$(cd "$(dirname "$OUT")" && pwd)/$(basename "$OUT")"
if [[ $MOMENTS == 1 ]]; then EXTRA+=("--moments=${OUT_ABS%.*}.moments.json" "--filmfps=$FPS"); rm -f "${OUT_ABS%.*}.moments.json"; fi
FRAMES=$(( SECS * FPS ))
# shellcheck source=tools/lib_capture.sh
source "$ROOT/tools/lib_capture.sh"
GAME_ROOT="$("$ROOT/tools/capture_mirror.sh")"
capture_run "$GAME_ROOT" "--fixed-fps $FPS --write-movie $OUT_ABS --quit-after $FRAMES" -- \
  "--movie=$SLOW" "--scene=res://game/battle/battle.tscn" "${GAME[@]}" ${EXTRA[@]+"${EXTRA[@]}"}
RC=$?
[[ $RC == 2 ]] && exit 2  # refused: don't report an older film at this path as new
[[ -s "$OUT_ABS" ]] && echo "video: saved $OUT_ABS" || { echo "video: no file written" >&2; exit 1; }
MP4="${OUT_ABS%.*}.mp4"
"$ROOT/tools/watch_film.sh" shrink "$OUT_ABS" "$MP4" && echo "video: saved $MP4" || echo "video: could not make $MP4 (the AVI is fine)" >&2
exit $RC

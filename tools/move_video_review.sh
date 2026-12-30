#!/usr/bin/env bash
# Everything needed to review a move, in one job: the clean film, the plain film (body alone) and the contact sheet.
# The name starts with move_video on purpose: tools/heavy.sh counts it as a film.
#
# Usage: tools/heavy.sh tools/move_video_review.sh <out_dir> <hero> <move> [<hero> <move> ...] [options]
#   options are those of tools/move_video.sh: --enemy=<id>, --fps=30|60 (default 60), --enemyhp=1, --plain-yaw=<deg>,
#   --plain-zoom=<x> (the last two change only the plain film). FILM_SIZE=small in front: 960x540, default 30 (review rounds).
# Writes <out_dir>/<hero>_<move>_{clean,plain}.{mp4,moments.json} and <hero>_<move>_sheet.png.
# Before and after a change (no Godot, run it directly):
#   tools/move_sheet.sh compare <before>.mp4 <after>.mp4 <out>.mp4
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
usage() { sed -n '2,11p' "${BASH_SOURCE[0]}" >&2; exit 2; }
POS=(); OPTS=(); FPS="--fps=60"
[[ "${FILM_SIZE:-}" == small ]] && FPS="--fps=30"
for arg in "$@"; do
  case "$arg" in
    --fps=*) FPS="$arg" ;;
    -h|--help) usage ;;
    --*) OPTS+=("$arg") ;;
    *) POS+=("$arg") ;;
  esac
done
[[ ${#POS[@]} -ge 3 && $(( (${#POS[@]} - 1) % 2 )) == 0 ]] || usage
DIR="${POS[0]}"; mkdir -p "$DIR"; DIR="$(cd "$DIR" && pwd)"
FAILED=0
for (( i = 1; i < ${#POS[@]}; i += 2 )); do
  HERO="${POS[i]}"; MOVE="${POS[i+1]}"; NAME="$DIR/${HERO}_$MOVE"
  # 40 s is only the upper limit: the film ends 0.8 s after the move does (--stopafter).
  for kind in clean plain; do
    # The clean film comes first: it notes where the hero went, and the plain film's still camera frames that.
    MODE=(); [[ $kind == plain ]] && MODE=(--plain "--frame-from=${NAME}_clean.moments.json")
    "$ROOT/tools/move_video.sh" "${NAME}_$kind.avi" "$HERO" "$MOVE" 1.0 40 "$FPS" --moments --stopafter=0.8 \
      ${MODE[@]+"${MODE[@]}"} ${OPTS[@]+"${OPTS[@]}"} || FAILED=1
    [[ -s "${NAME}_$kind.mp4" ]] && rm -f "${NAME}_$kind.avi"  # hundreds of MB, and the MP4 is what gets watched
  done
  "$ROOT/tools/move_sheet.sh" sheet "${NAME}_sheet.png" "${NAME}_clean.mp4" "${NAME}_plain.mp4" || FAILED=1
done
exit $FAILED

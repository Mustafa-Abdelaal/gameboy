#!/usr/bin/env bash
# One move as a strip: 12 numbered frames in ONE PNG (a hero practising alone against the training
# dummy, rehearsal mode). Invisible, deterministic (fixed 30 game frames per second, seed 1).
#
# Usage: tools/move_strip.sh <out.png> [hero] [move] [game_frames] [extra user args...]
#   hero         rehearsal hero id (default welt)
#   move         basic | light | heavy | ultimate (default basic)
#   game_frames  how long a stretch of the move to cover, from the start (default 180 = 6 s);
#                the 12 frames are evenly spread over it
#   extra        e.g. --closeup=party_0 --from=30 --cols=6 --cellw=640
# Example: tools/move_strip.sh /tmp/ashbrand_heavy.png ashbrand heavy 120
# The cell number to game frame and seconds list is printed at the end.
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
if [[ $# -lt 1 || "$1" == -* ]]; then sed -n '2,13p' "${BASH_SOURCE[0]}" >&2; exit 2; fi
OUT="$1"; HERO="${2:-welt}"; MOVE="${3:-basic}"; FRAMES="${4:-180}"
STEP=$(( (FRAMES + 11) / 12 )); [[ $STEP -lt 1 ]] && STEP=1
exec "$ROOT/tools/capture_clip.sh" "$OUT" 1 12 "--rehearse=$HERO" "--rehearse-move=$MOVE" \
  "--maxframes=$FRAMES" "--step=$STEP" "--sync-hit=0" "--cols=4" "${@:5}"

#!/usr/bin/env bash
# "Effects cover the pose" check (B24): plays one rehearsal move in the invisible capture route (xvfb + lavapipe,
# no window on the desktop), freezes samples of the move and counts how much of the fighters the effects wash out
# (game/battle/pose_cover.gd, limits in content/presentation/pose_cover.tres). Prints one line per sample and a
# verdict. Exit code 0 = passed, 1 = failed, 2 = bad usage, 124 = timed out, anything else = Godot could not run.
# Not part of tools/verify.sh (headless cannot render); the maths is covered there by tests/unit/battle/test_pose_cover.gd.
#
# Usage: tools/check_pose_cover.sh [--wash] [hero] [move]
#   hero   rehearsal hero id (default ashbrand)
#   move   basic, light, heavy or ultimate (default basic)
#   --wash adds a deliberately washed-out effect; the check MUST then fail (proves the check can fail)
# Set CHECK_POSE_COVER_DUMP=<folder> to also save the three pictures of every sample there as PNG (all, base, mask).
# Time limit: CHECK_POSE_COVER_TIMEOUT seconds (default 900). About 4 minutes with the shipped numbers.
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WASH=0
if [[ "${1:-}" == "--wash" ]]; then WASH=1; shift; fi
if [[ "${1:-}" == -* ]]; then sed -n '2,15p' "${BASH_SOURCE[0]}" >&2; exit 2; fi
HERO="${1:-ashbrand}"; MOVE="${2:-basic}"
LIMIT="${CHECK_POSE_COVER_TIMEOUT:-900}"
LOG="$(mktemp)"
ARGS=(-- "--cover=1" "--scene=res://game/battle/battle.tscn" "--rehearse=$HERO" "--rehearse-move=$MOVE")
[[ $WASH -eq 1 ]] && ARGS+=("--cover-wash=1")
[[ -n "${CHECK_POSE_COVER_DUMP:-}" ]] && ARGS+=("--cover-dump=$CHECK_POSE_COVER_DUMP")
timeout "$LIMIT" bash -c 'source "$1/tools/lib_capture.sh"; shift; root="$1"; shift; capture_run "$root" "--fixed-fps 30" "$@"' _ "$ROOT" "$ROOT" "${ARGS[@]}" >"$LOG" 2>&1
CODE=$?
grep -a "^pose_cover:" "$LOG"
if [[ $CODE -eq 124 ]]; then echo "pose_cover: timed out after ${LIMIT}s"; fi
if grep -aE "SCRIPT ERROR|Parse Error" "$LOG" >/dev/null; then
  grep -aE "SCRIPT ERROR|Parse Error" "$LOG" | head -n 10 | cut -c1-300
  [[ $CODE -eq 0 ]] && CODE=1
fi
if ! grep -aq "^pose_cover: RESULT" "$LOG"; then
  echo "pose_cover: no verdict (the run did not finish); last lines of $LOG:"; tail -n 15 "$LOG" | cut -c1-300
  [[ $CODE -eq 0 ]] && CODE=1
fi
exit $CODE

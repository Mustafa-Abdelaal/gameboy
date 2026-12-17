#!/usr/bin/env bash
# Plays one battle move of one hero (headless, no window) and prints measured motion faults:
# bone snaps, sliding feet, hands in the body, not back home, dead bones. Exit 0 = no fault, 1 = a fault, 2 = could not run.
# Usage: tools/anim/motion_meter.sh <hero id> [basic|light|heavy|ultimate] [extra args for the script, e.g. --inject-snap=Hips:60:0.5]
# Limits: content/clip_marks/motion_limits.tres. Details: docs/pipeline/motion-meter.md. About 20 s per move.
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT" || exit 1
if [[ $# -lt 1 || "$1" == -* ]]; then sed -n '2,5p' "${BASH_SOURCE[0]}"; exit 2; fi
HERO="$1"; MOVE="${2:-basic}"; shift; [[ $# -gt 0 ]] && shift
LOG="$(mktemp)"
FPS="$(sed -n 's/^fps = //p' content/clip_marks/motion_limits.tres)"
"$ROOT/tools/godot.sh" headless --fixed-fps "${FPS:-30}" --script res://tools/anim/motion_meter.gd -- "--rehearse=$HERO" "--move=$MOVE" "$@" >"$LOG" 2>&1
CODE=$?
grep -a "^motion_meter:\|^measure \|^bone jump\|^foot slide\|^hands in body\|^home \|^dead bones\|^run \|^ *- " "$LOG" | tr -d '\r'
if grep -aE "SCRIPT ERROR|Parse Error" "$LOG" >/dev/null; then
  grep -aE "SCRIPT ERROR|Parse Error" "$LOG" | head -n 10 | cut -c1-300
  [[ $CODE -eq 0 ]] && CODE=2
fi
if ! grep -aq "motion_meter: RESULT" "$LOG"; then
  echo "motion_meter: no verdict (the run did not finish); last lines of $LOG:"; tail -n 15 "$LOG" | cut -c1-300
  [[ $CODE -eq 0 ]] && CODE=2
fi
exit $CODE

#!/usr/bin/env bash
# Starts the night shift (the `night` skill) in a fresh conversation.
# Normally called by night.cmd (double-click it in Windows), which calls this again when Linux dies.
# Nothing is resumed after a crash: the queue (docs/queue.md) says what was running, and a fresh conversation costs less.
#   tools/night.sh        use at most 12 points of the weekly limit
#   tools/night.sh 20     use at most 20
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
keep="$HOME/.cache/gameboy-night"; mkdir -p "$keep"
points="${1:-12}"; [[ "$points" =~ ^[0-9]+$ ]] || { echo "usage: tools/night.sh [weekly points, for example 20]" >&2; exit 0; }
echo "$(date '+%F %T') started, $points points" >> "$keep/starts.log"
exec claude -n "Night shift" --model opus --effort medium --permission-mode auto "Run the night shift now: use the night skill with the argument $points. If the queue shows items as RUNNING, the last session stopped half way: carry them on."

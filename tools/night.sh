#!/usr/bin/env bash
# Starts the night shift (the `night` skill) in a fresh conversation.
# Normally called by night.cmd (double-click it in Windows), which calls this again when Linux dies.
# Nothing is resumed after a crash: the queue (docs/queue.md) says what was running, and a fresh conversation costs less.
#   tools/night.sh        use at most 30 points of the weekly limit (owner, 28 December: work must not stop early)
#   tools/night.sh 20     use at most 20
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
keep="$HOME/.cache/gameboy-night"; mkdir -p "$keep"
points="${1:-30}"; [[ "$points" =~ ^[0-9]+$ ]] || { echo "usage: tools/night.sh [weekly points, for example 20]" >&2; exit 0; }
echo "$(date '+%F %T') started, $points points" >> "$keep/starts.log"
# --autocompact: squash the conversation at this size. On 27 December it grew to 366,000 tokens, and that was 70 of the 80 dollars it cost.
exec claude -n "Night shift" --model opus --effort medium --permission-mode auto --autocompact 300000 "Run the night shift now: use the night skill with the argument $points. If the queue shows items as RUNNING, the last session stopped half way: carry them on."

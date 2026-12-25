#!/usr/bin/env bash
# Starts the long unattended session, or brings the same conversation back after a crash.
# Normally called by night.cmd (double-click it in Windows), which calls this again when Linux dies.
#   tools/night.sh          start, or carry on with the conversation that was running
#   tools/night.sh --new    forget the old conversation and start a fresh one
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
keep="$HOME/.cache/gameboy-night"; mkdir -p "$keep"; idfile="$keep/session-id"
handoff="docs/handoffs/2026-12-26-mega/START.md"
[ "${1:-}" = --new ] && rm -f "$idfile"
opts=(--model opus --effort high --permission-mode auto)
if [ -s "$idfile" ] && ls "$HOME"/.claude/projects/*/"$(cat "$idfile")".jsonl >/dev/null 2>&1; then
  echo "$(date '+%F %T') carried on" >> "$keep/starts.log"
  exec claude --resume "$(cat "$idfile")" "${opts[@]}" "The session stopped (Linux or the program went down) and was started again by tools/night.sh. Helpers and background jobs are gone. Do the section 'After a crash' of $handoff, then carry on."
fi
cat /proc/sys/kernel/random/uuid > "$idfile"
echo "$(date '+%F %T') started" >> "$keep/starts.log"
exec claude --session-id "$(cat "$idfile")" -n "Mega session" "${opts[@]}" "Read $handoff in full and do what it says, starting with its first section. Work on your own until the queue is empty."

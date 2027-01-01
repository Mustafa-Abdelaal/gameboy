#!/usr/bin/env bash
# Headless balance simulator (no display, not part of verify.sh). Plays many battles with a bot.
# Usage: tools/balance_sim.sh --mode=endless --runs=20 --seed=1 [--max-waves=30]
#        tools/balance_sim.sh --mode=run --runs=20 --seed=1 --difficulty=short|normal|long [--back=N]
# Needs GODOT_BIN.
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOG="$(mktemp)"
trap 'rm -f "$LOG"' EXIT
timeout "${SIM_TIMEOUT:-540}" "$ROOT/tools/godot.sh" headless --script res://tools/balance_sim.gd -- "$@" >"$LOG" 2>&1
CODE=$?
sed -i '/still in use at exit/d' "$LOG"
if grep -aqE 'SCRIPT ERROR|Parse Error|ERROR:' "$LOG"; then grep -aE 'SCRIPT ERROR|Parse Error|ERROR:' "$LOG"; echo "balance_sim: FAILED"; exit 1; fi
grep -avE '^Godot Engine|^$' "$LOG" | tr -d '\r'
exit $CODE

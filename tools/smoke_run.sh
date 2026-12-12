#!/usr/bin/env bash
# Headless smoke test of the node-map run: picks Short, walks the map, buys, fights with the
# battle's autoplay, and must reach the run-over screen ("RUNPLAY: reached run-over").
# Usage: tools/smoke_run.sh      (needs GODOT_BIN)
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOG="$(mktemp)"
trap 'rm -f "$LOG"' EXIT
timeout "${SMOKE_TIMEOUT:-300}" "$ROOT/tools/godot.sh" headless res://game/run_ui/run_difficulty.tscn -- --runplay --autoplay=100000 >"$LOG" 2>&1
# The shutdown notice about sounds still playing at quit is not a script error.
sed -i '/still in use at exit/d' "$LOG"
grep -a "RUNPLAY" "$LOG"
if grep -aqE 'SCRIPT ERROR|Parse Error|ERROR:' "$LOG"; then grep -aE 'SCRIPT ERROR|Parse Error|ERROR:' "$LOG"; echo "smoke_run: FAILED"; exit 1; fi
grep -aq "RUNPLAY: reached run-over" "$LOG" && echo "smoke_run: OK" || { echo "smoke_run: FAILED (run-over not reached)"; tail -20 "$LOG"; exit 1; }

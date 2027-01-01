#!/usr/bin/env bash
# Headless smoke test of the node-map run: picks Short, walks the map, buys, fights with the
# battle's autoplay, and must reach the run-over screen ("RUNPLAY: reached run-over").
# The run-over screen deletes the saved run, so the game gets its own save folder here, never the owner's.
# Linux Godot only: a Windows Godot.exe would not get that folder, so it is refused.
# Usage: tools/smoke_run.sh      (needs GODOT_BIN, a Linux Godot)
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BIN="${GODOT_BIN:-$(command -v godot || command -v godot4)}"
REAL="$(readlink -f "$BIN")"
if [[ "${BIN,,}" == *.exe || "${REAL,,}" == *.exe ]]; then
  echo "smoke_run: REFUSED: a Windows Godot.exe would use the real save folder; set GODOT_BIN to a Linux Godot." >&2
  exit 2
fi
export XDG_DATA_HOME="$HOME/.cache/gameboy-smoke-userdata"
mkdir -p "$XDG_DATA_HOME" || exit 1
LOG="$(mktemp)"
trap 'rm -f "$LOG"' EXIT
timeout "${SMOKE_TIMEOUT:-300}" "$ROOT/tools/godot.sh" headless res://game/run_ui/run_difficulty.tscn -- --runplay --autoplay=100000 >"$LOG" 2>&1
# The shutdown notice about sounds still playing at quit is not a script error.
sed -i '/still in use at exit/d' "$LOG"
grep -a "RUNPLAY" "$LOG"
if grep -aqE 'SCRIPT ERROR|Parse Error|ERROR:' "$LOG"; then grep -aE 'SCRIPT ERROR|Parse Error|ERROR:' "$LOG"; echo "smoke_run: FAILED"; exit 1; fi
grep -aq "RUNPLAY: reached run-over" "$LOG" && echo "smoke_run: OK" || { echo "smoke_run: FAILED (run-over not reached)"; tail -20 "$LOG"; exit 1; }

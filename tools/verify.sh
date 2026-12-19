#!/usr/bin/env bash
# Runs every automated check. Exits non-zero if any step fails.
#   1. import     headless import of the whole project
#   2. scripts    load every .gd script and .tscn scene (parse errors, broken references)
#   3. content    validate the gameplay data in content/
#   4. numbers    no gameplay numbers in combat code (tools/check_magic_numbers.sh)
#   5. tests      the GdUnit4 test suite
#
# Godot often exits 0 even when a script has errors, so each step's output is
# also scanned for "SCRIPT ERROR", "Parse Error" and "ERROR:".
# Usage: tools/verify.sh        (set GODOT_BIN first, see tools/godot.sh)
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# Logs of every step are kept here (path printed at the end). A passing run prints only the
# summary and the result line; a failing step prints only its error lines and the last few
# lines of output, plus the path of its full log (so a failure stays under about 5 KB).
LOG_DIR="$(mktemp -d)"

# Godot can hang instead of exiting (seen when a script reloads itself), so
# every step gets a time limit. Override with VERIFY_STEP_TIMEOUT=<seconds>.
STEP_TIMEOUT="${VERIFY_STEP_TIMEOUT:-1800}"
ERROR_PATTERN='SCRIPT ERROR|Parse Error|ERROR:'
declare -a SUMMARY=()
FAILED=0

run_step() {
  local name="$1"; shift
  local log="$LOG_DIR/$name.log"
  if command -v timeout >/dev/null 2>&1; then
    timeout "$STEP_TIMEOUT" "$@" >"$log" 2>&1
  else
    "$@" >"$log" 2>&1
  fi
  local code=$?
  [[ $code -eq 124 ]] && echo "$name: timed out after ${STEP_TIMEOUT}s" >>"$log"
  local errors
  # "resources still in use at exit" is a harmless engine note about scripts that refer to each
  # other (EnemyData <-> BossPhase); it appears only while the editor is closing.
  errors="$(grep -aE "$ERROR_PATTERN" "$log" | grep -av "still in use at exit" || true)"
  if [[ $code -ne 0 || -n "$errors" ]]; then
    FAILED=1
    SUMMARY+=("FAIL  $name (exit code $code)")
    echo "== $name: $*"
    if [[ -n "$errors" ]]; then
      echo "Error lines found in output (first 20):"
      echo "$errors" | cut -c1-300 | head -n 20
    fi
    echo "---- last 20 lines of $name ----"
    tail -n 20 "$log" | cut -c1-300
    echo "---- full log: $log ----"
  else
    SUMMARY+=("PASS  $name")
  fi
}

run_step import  "$ROOT/tools/godot.sh" import
run_step scripts "$ROOT/tools/godot.sh" headless --script res://tools/check_scripts.gd
run_step content "$ROOT/tools/godot.sh" headless --script res://tools/validate_content.gd
run_step run     "$ROOT/tools/godot.sh" headless --script res://tools/check_run.gd
run_step boss    "$ROOT/tools/godot.sh" headless --script res://tools/check_boss.gd
run_step roster  "$ROOT/tools/godot.sh" headless --script res://tools/check_roster.gd
run_step numbers "$ROOT/tools/check_magic_numbers.sh"
run_step tests   "$ROOT/tools/test.sh"

echo "Full logs: $LOG_DIR"
echo "==== verify summary ===="
printf '%s\n' "${SUMMARY[@]}"
if [[ $FAILED -ne 0 ]]; then
  echo "RESULT: FAILED"
  exit 1
fi
echo "RESULT: PASSED"

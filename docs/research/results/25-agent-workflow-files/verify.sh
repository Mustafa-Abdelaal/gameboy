#!/usr/bin/env bash
# Runs every automated check. Exits non-zero if any step fails.
#   import   headless import of the whole project
#   scripts  load every .gd script and .tscn scene (parse errors, broken references)
#   content  validate the gameplay data in content/
#   run, boss, roster   headless battle checks
#   numbers  no gameplay numbers in combat code (tools/check_magic_numbers.sh)
#   tests    the GdUnit4 test suite
#
# Godot often exits 0 even when a script has errors, so each step's output is
# also scanned for "SCRIPT ERROR", "Parse Error" and "ERROR:".
#
# Output is kept short on purpose, because an agent reads it: one line per step,
# and for a failing step only its first error lines. Full logs go to
# reports/verify/<step>.log (git-ignored). The last line is always
# "verify: PASS" or "verify: FAIL (<steps>)".
#
# Usage: tools/verify.sh                 every step
#        tools/verify.sh --fast          import, scripts, content (the quick ones)
#        tools/verify.sh --only tests    named steps, comma-separated
#        VERIFY_VERBOSE=1 tools/verify.sh   also print the whole log of a failing step
# (set GODOT_BIN first, see tools/godot.sh)
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOG_DIR="$ROOT/reports/verify"
mkdir -p "$LOG_DIR"

STEP_TIMEOUT="${VERIFY_STEP_TIMEOUT:-600}"
EXCERPT_LINES="${VERIFY_EXCERPT_LINES:-12}"
ERROR_PATTERN='SCRIPT ERROR|Parse Error|ERROR:'
ONLY=""
case "${1:-}" in
  --fast) ONLY="import,scripts,content" ;;
  --only) ONLY="${2:-}" ;;
  "") ;;
  *) echo "Usage: tools/verify.sh [--fast | --only step,step]" >&2; exit 2 ;;
esac
declare -a FAILED_STEPS=()

wanted() { [[ -z "$ONLY" || ",$ONLY," == *",$1,"* ]]; }

run_step() {
  local name="$1"; shift
  wanted "$name" || return 0
  local log="$LOG_DIR/$name.log" start=$SECONDS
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
    FAILED_STEPS+=("$name")
    echo "FAIL  $name (exit $code, $((SECONDS - start))s)  log: reports/verify/$name.log"
    # Strip colour codes and keep the lines that explain the failure: each engine error with the
    # "at:" line under it, and each GdUnit4 FAILED line with its report (up to the blank line).
    local explain total
    explain="$(sed -E 's/\x1b\[[0-9;]*m//g' "$log" | grep -av "still in use at exit" | awk -v pat="$ERROR_PATTERN" '
      $0 ~ pat      { print; ctx = 1; next }
      /FAILED/      { print; ctx = 6; next }
      ctx > 0 && NF { print; ctx--; next }
      { ctx = 0 }')"
    if [[ -z "$explain" ]]; then explain="$(tail -n 5 "$log")"; fi
    total=$(printf '%s\n' "$explain" | wc -l)
    printf '%s\n' "$explain" | head -n "$EXCERPT_LINES" | cut -c1-300 | sed 's/^/    /'
    (( total > EXCERPT_LINES )) && echo "    ... $((total - EXCERPT_LINES)) more lines in the log"
    [[ "${VERIFY_VERBOSE:-0}" == 1 ]] && cat "$log"
  else
    echo "PASS  $name ($((SECONDS - start))s)"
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

if [[ ${#FAILED_STEPS[@]} -ne 0 ]]; then
  echo "verify: FAIL ($(IFS=,; echo "${FAILED_STEPS[*]}"))"
  exit 1
fi
# Remember what passed, so the Stop hook can skip a check that already passed on these files.
stamp="$LOG_DIR/last-pass-${ONLY:-all}"
"$ROOT/tools/changed_fingerprint.sh" >"$stamp" 2>/dev/null || rm -f "$stamp"
echo "verify: PASS"

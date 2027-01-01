#!/usr/bin/env bash
# Runs every automated check. Exits non-zero if any step fails.
#   0. quickdata  the quick data check that needs no Godot (tools/check_content_fast.py, a few seconds);
#                 if it fails, the run stops here, before the slow import
#   1. import     headless import of the whole project
#   2. scripts    load every .gd script and .tscn scene (parse errors, broken references)
#   3. content    validate the gameplay data in content/
#   4. numbers    no gameplay numbers in game/combat, content_types, battle, run, meta (tools/check_magic_numbers.sh)
#   5. lint       the recipe checker's own tests (tools/anim/_test/test_lint_recipe.py)
#   6. sounds     no hit sound is heard late (tools/check_sound_onsets.py; skipped without a decoder)
#   7. tests      the GdUnit4 test suite
#
# Godot often exits 0 even when a script has errors, so each step's output is
# also scanned for "SCRIPT ERROR", "Parse Error" and "ERROR:".
# Usage: tools/verify.sh        (set GODOT_BIN first, see tools/godot.sh)
#        VERIFY_TIER=fast tools/verify.sh   same steps, but step 7 runs only the quick files (tools/test.sh --fast)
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

run_step quickdata python3 -I "$ROOT/tools/check_content_fast.py"
if [[ $FAILED -ne 0 ]]; then
  echo "==== verify summary ===="
  printf '%s\n' "${SUMMARY[@]}"
  echo "RESULT: FAILED (the quick data check found errors, so the Godot steps were not run)"
  exit 1
fi
run_step import  "$ROOT/tools/godot.sh" import
# These only read the project, so they run side by side, three at a time (inside what tools/heavy.sh keeps
# free for a full check: 7000 MB on the Windows Godot, 5500 on the Linux one). Each one reports into its own files, shown in order afterwards.
side_step() {
  FAILED=0; SUMMARY=()
  run_step "$@" >"$LOG_DIR/$1.report"
  printf '%s\n' "${SUMMARY[@]}" >"$LOG_DIR/$1.summary"
}
SIDE=(scripts content run boss roster numbers)
declare -A SIDE_CMD=(
  [scripts]=check_scripts.gd [content]=validate_content.gd [run]=check_run.gd [boss]=check_boss.gd [roster]=check_roster.gd)
for name in "${SIDE[@]}"; do
  while (( $(jobs -rp | wc -l) >= 3 )); do wait -n; done
  if [[ $name == numbers ]]; then side_step numbers "$ROOT/tools/check_magic_numbers.sh" &
  else side_step "$name" "$ROOT/tools/godot.sh" headless --script "res://tools/${SIDE_CMD[$name]}" & fi
done
wait
for name in "${SIDE[@]}"; do
  cat "$LOG_DIR/$name.report"
  line="$(cat "$LOG_DIR/$name.summary" 2>/dev/null)"
  # No summary means the step died before it could report: that is a failure, never a pass.
  [[ $line == PASS* ]] || FAILED=1
  SUMMARY+=("${line:-FAIL  $name (no result)}")
done
run_step lint    python3 "$ROOT/tools/anim/_test/test_lint_recipe.py"
run_step sounds  python3 -I "$ROOT/tools/check_sound_onsets.py" --strict-hits
grep -a "^SKIPPED:" "$LOG_DIR/sounds.log" || true   # a passing step prints nothing, so say it was skipped
TIER_NOTE=""
if [[ "${VERIFY_TIER:-}" == fast ]]; then
  TIER_NOTE=" (fast tier: the files in tools/test_slow.txt were not run)"
  run_step tests "$ROOT/tools/test.sh" --fast
else
  run_step tests "$ROOT/tools/test.sh"
fi

echo "Full logs: $LOG_DIR"
echo "==== verify summary ===="
printf '%s\n' "${SUMMARY[@]}"
if [[ $FAILED -ne 0 ]]; then
  echo "RESULT: FAILED"
  exit 1
fi
echo "RESULT: PASSED$TIER_NOTE"

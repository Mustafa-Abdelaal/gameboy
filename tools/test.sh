#!/usr/bin/env bash
# Runs the GdUnit4 test suite headless. Exits non-zero if any test fails.
#
# Usage:
#   tools/test.sh                      run everything under res://tests, in a few Godot
#                                      processes at once (tools/test_parallel.py)
#   tools/test.sh res://tests/unit     run one folder or one test file, in one process
#
# GdUnit4 exit codes: 0 pass, 100 test failures, 101 warnings (orphan nodes
# or flaky tests, counted as a failure here), 105 a test script has errors.
# HTML and XML reports go to reports/ (git-ignored).
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

[[ $# -eq 0 ]] && exec python3 "$ROOT/tools/test_parallel.py"
TARGET="$1"
# Not using -d (debug): with a parse error it would drop into an interactive
# `debug>` prompt and hang. Without it, GdUnit4 reports exit code 105 instead.
# The full output goes to a log file. A passing run prints only the summary lines; a failing
# run prints the failing lines (capped) and the log path, so a failure stays under about 5 KB.
LOG="$(mktemp --suffix=.log)"
"$ROOT/tools/godot.sh" headless -s res://addons/gdUnit4/bin/GdUnitCmdTool.gd \
  --ignoreHeadlessMode -rc 5 -a "$TARGET" >"$LOG" 2>&1
code=$?
# Same text without colour codes and Windows line endings (Godot.exe), so the filters below match.
CLEAN="$(sed 's/\x1b\[[0-9;]*m//g; s/\r$//' "$LOG")"
if [[ $code -eq 0 ]]; then
  grep -aE '^(Overall Summary|Executed test)' <<<"$CLEAN"
else
  # Drop passed and started lines, passing suites' headers and statistics, and blank lines;
  # cut long lines; keep at most 60 lines.
  grep -avE ' (PASSED|STARTED)( [0-9ms ]+)?$|^Run Test Suite:|^Statistics:.* 0 failures.* PASSED|^\s*$' <<<"$CLEAN" | cut -c1-300 | head -n 60
  echo "Full log: $LOG"
fi
echo "tools/test.sh: GdUnit4 exit code $code"
exit $code

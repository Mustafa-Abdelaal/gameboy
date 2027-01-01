#!/usr/bin/env bash
# Runs the GdUnit4 test suite headless. Exits non-zero if any test fails.
#
# Usage:
#   tools/test.sh                      run everything under res://tests, in a few Godot
#                                      processes at once (tools/test_parallel.py)
#   tools/test.sh res://tests/unit     run one folder or one test file, in one process
#   tools/test.sh res://a.gd res://b.gd  run several files or folders, one after another in one process
#                                      (one Godot start and one place in the queue instead of several)
#   tools/test.sh --fast               every test file except the ones in tools/test_slow.txt, in one process
#
# GdUnit4 exit codes: 0 pass, 100 test failures, 101 warnings (orphan nodes
# or flaky tests, counted as a failure here), 105 a test script has errors.
# HTML and XML reports go to reports/ (git-ignored).
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

[[ $# -eq 0 ]] && exec python3 "$ROOT/tools/test_parallel.py"
if [[ "$1" == "--fast" ]]; then
  [[ $# -eq 1 ]] || { echo "tools/test.sh: --fast takes no other arguments. Nothing was run." >&2; exit 2; }
  SLOW="$ROOT/tools/test_slow.txt"
  # Without the list, --fast would quietly be the full run.
  [[ -f "$SLOW" ]] || { echo "tools/test.sh: no tools/test_slow.txt. Nothing was run." >&2; exit 2; }
  mapfile -t FAST < <(cd "$ROOT" && find tests -name 'test_*.gd' | sed 's|^|res://|' |
    grep -vxFf <(sed 's/[[:space:]]*#.*//; s/[[:space:]]*$//; /^$/d' "$SLOW") | LC_ALL=C sort)
  [[ ${#FAST[@]} -gt 0 ]] || { echo "tools/test.sh: --fast found no test file. Nothing was run." >&2; exit 3; }
  echo "tools/test.sh --fast: ${#FAST[@]} test files"
  set -- "${FAST[@]}"
fi
# GdUnit4 only logs a file that isn't there and runs the rest, so a typing mistake among several files would pass unseen.
TARGETS=()
for target in "$@"; do
  if [[ -z "$target" || ! ( -e "$ROOT/${target#res://}" || -e "$target" ) ]]; then
    echo "tools/test.sh: no such test file or folder: '$target'. Nothing was run." >&2; exit 2
  fi
  # GdUnit4 only finds res:// paths: given a Linux path the Windows Godot ran zero tests and still passed.
  if [[ "$target" != res://* ]]; then
    full="$target"; [[ -e "$full" ]] || full="$ROOT/$target"
    full="$(realpath "$full")"; top="$(realpath "$ROOT")"
    [[ "$full" == "$top"/* ]] || { echo "tools/test.sh: '$target' is outside this project ($top). Nothing was run." >&2; exit 2; }
    target="res://${full#"$top"/}"
  fi
  TARGETS+=(-a "$target")
done
# GdUnit4 stops at the first failure. With several files, -c makes it go on, so that one failure does not hide the other files.
[[ $# -gt 1 ]] && TARGETS+=(-c)
# Not using -d (debug): with a parse error it would drop into an interactive
# `debug>` prompt and hang. Without it, GdUnit4 reports exit code 105 instead.
# The full output goes to a log file. A passing run prints only the summary lines; a failing
# run prints the failing lines (capped) and the log path, so a failure stays under about 5 KB.
LOG="$(mktemp --suffix=.log)"
"$ROOT/tools/godot.sh" headless -s res://addons/gdUnit4/bin/GdUnitCmdTool.gd \
  --ignoreHeadlessMode -rc 5 "${TARGETS[@]}" >"$LOG" 2>&1
code=$?
# Same text without colour codes and Windows line endings (Godot.exe), so the filters below match.
CLEAN="$(sed 's/\x1b\[[0-9;]*m//g; s/\r$//' "$LOG")"
if [[ $code -eq 0 ]]; then
  grep -aE '^(Overall Summary|Executed test)' <<<"$CLEAN"
  # Zero tests is never a pass.
  if ! grep -qaE '^Overall Summary: *[1-9][0-9]* test cases' <<<"$CLEAN"; then
    echo "tools/test.sh: no test ran (no test count above zero in the output). Full log: $LOG" >&2
    code=3
  fi
else
  # Drop passed and started lines, passing suites' headers and statistics, and blank lines;
  # cut long lines; keep at most 60 lines.
  FAILED="$(grep -avE ' (PASSED|STARTED)( [0-9ms ]+)?$|^Run Test Suite:|^Statistics:.* 0 failures.* PASSED|^\s*$' <<<"$CLEAN" | cut -c1-300)"
  head -n 60 <<<"$FAILED"
  # With several files the cap could hide that a later file failed too, so name every failed test (at most 20).
  if [[ $# -gt 1 && $(wc -l <<<"$FAILED") -gt 60 ]]; then
    echo "... cut off after 60 lines. The failed tests:"
    grep -aE '^\s*res://.* FAILED' <<<"$FAILED" | sort -u | head -n 20
    grep -a '^Overall Summary' <<<"$FAILED"
  fi
  echo "Full log: $LOG"
fi
echo "tools/test.sh: GdUnit4 exit code $code"
exit $code

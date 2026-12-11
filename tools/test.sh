#!/usr/bin/env bash
# Runs the GdUnit4 test suite headless. Exits non-zero if any test fails.
#
# Usage:
#   tools/test.sh                      run everything under res://tests
#   tools/test.sh res://tests/unit     run one folder or one test file
#
# GdUnit4 exit codes: 0 pass, 100 test failures, 101 warnings (orphan nodes
# or flaky tests, counted as a failure here), 105 a test script has errors.
# HTML and XML reports go to reports/ (git-ignored).
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

TARGET="${1:-res://tests}"
# Not using -d (debug): with a parse error it would drop into an interactive
# `debug>` prompt and hang. Without it, GdUnit4 reports exit code 105 instead.
"$ROOT/tools/godot.sh" headless -s res://addons/gdUnit4/bin/GdUnitCmdTool.gd \
  --ignoreHeadlessMode -rc 5 -a "$TARGET"
code=$?
echo "tools/test.sh: GdUnit4 exit code $code"
exit $code

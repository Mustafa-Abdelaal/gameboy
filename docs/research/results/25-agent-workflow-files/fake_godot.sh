#!/usr/bin/env bash
# SIMULATION ONLY: stands in for Godot so verify.sh and the hooks can be tested without Godot.
# FAKE_FAIL names the steps that should fail: import, scripts, content, run, boss, roster, tests.
fail() { [[ ",${FAKE_FAIL:-}," == *",$1,"* ]]; }
esc=$'\e'
echo "Godot Engine v4.8.stable.official.abc1234 - https://godotengine.org"
echo ""
args="$*"
if [[ "$args" == *"--import"* ]]; then
  for i in $(seq 1 400); do echo "[  $((i/4))% ] first_scan_filesystem | Scanning file structure..."; done
  for i in $(seq 1 600); do echo "[  $((i/6))% ] loading_editor_layout | res://assets/characters/char_$i.glb"; done
  fail import && echo "ERROR: Cannot open file 'res://assets/characters/welt/welt.glb'." && echo "   at: _load (core/io/resource_loader.cpp:298)"
  exit 0
fi
case "$args" in
  *check_scripts.gd*)
    for i in $(seq 1 260); do echo "ok  res://game/file_$i.gd"; done
    if fail scripts; then
      echo "SCRIPT ERROR: Parse Error: Identifier \"damage_mult\" not declared in the current scope."
      echo "          at: GDScript::reload (res://game/combat/damage.gd:41)"
      echo "ERROR: Failed to load script \"res://game/combat/damage.gd\" with error \"Parse error\"."
      echo "check_scripts: 1 of 260 failed"; exit 1
    fi
    echo "check_scripts: 260 of 260 loaded"; exit 0 ;;
  *validate_content.gd*)
    for i in $(seq 1 180); do echo "ok  res://content/moves/move_$i.tres"; done
    if fail content; then echo "ERROR: content/moves/fire_slash.tres: power is -5 (must be > 0)"; exit 1; fi
    echo "content: 180 files valid"; exit 0 ;;
  *GdUnitCmdTool.gd*)
    n=0
    for s in $(seq 1 44); do
      echo "${esc}[38;2;0;206;209mRun Test Suite: ${esc}[0mres://tests/unit/test_suite_$s.gd"
      for t in $(seq 1 7); do
        n=$((n+1)); [[ $n -gt 278 ]] && break
        if fail tests && [[ $s -eq 17 && $t -eq 3 ]]; then
          echo "  ${esc}[38;2;102;204;255mtest_suite_$s${esc}[0m > ${esc}[38;2;255;180;100mtest_crit_damage_rounds_down${esc}[0m ${esc}[38;2;178;34;34m${esc}[1mFAILED${esc}[0m ${esc}[38;2;100;149;237m14ms${esc}[0m"
          echo "    Report:"
          echo "      line 23: Expecting:"
          echo "       '41'"
          echo "       but was"
          echo "       '42'"
          echo ""
        else
          echo "  ${esc}[38;2;102;204;255mtest_suite_$s${esc}[0m > ${esc}[38;2;255;180;100mtest_case_$t${esc}[0m ${esc}[38;2;34;139;34mPASSED${esc}[0m ${esc}[38;2;100;149;237m$((RANDOM%90))ms${esc}[0m"
        fi
      done
      echo "  Statistics: 7 test cases | 0 errors | 0 failures | 0 flaky | 0 skipped | 0 orphans |"
      echo ""
    done
    echo "Overall Summary: 278 test cases | 0 errors | $(fail tests && echo 1 || echo 0) failures | 0 flaky | 0 skipped | 0 orphans |"
    echo "Executed test suites: (44/44), 0 skipped"
    echo "Open Report at: file:///mnt/f/Projects/gameboy/reports/report_5/index.html"
    fail tests && exit 100; exit 0 ;;
  *check_run.gd*|*check_boss.gd*|*check_roster.gd*)
    step=run; [[ "$args" == *check_boss* ]] && step=boss; [[ "$args" == *check_roster* ]] && step=roster
    for i in $(seq 1 120); do echo "turn $i: hero uses move_$((i%9)) on enemy_$((i%3))"; done
    if fail "$step"; then echo "ERROR: $step: battle did not end after 120 turns"; exit 1; fi
    echo "$step: ok"; exit 0 ;;
esac
exit 0

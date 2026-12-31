#!/usr/bin/env bash
# Makes a new character from stock move templates (numbers rolled once, then baked into files).
# Usage: tools/make_character.sh --id=hero_id --name="Hero Name" --hp=900 --attack=140 --defense=55 --speed=108 \
#          --basic=basic_jab --light=light_flurry --heavy=heavy_crusher --ultimate=ult_sweep \
#          [--assist=assist_chip] [--support=support_attack_aura] [--energy=110] [--skin=<skin id>] \
#          [--seed=7] [--spec=file.json] [--force]
# Details: docs/pipeline/make-a-character.md. Needs GODOT_BIN.
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOG="$(mktemp)"
trap 'rm -f "$LOG"' EXIT
timeout "${MAKE_TIMEOUT:-120}" "$ROOT/tools/godot.sh" headless --script res://tools/make_character.gd -- "$@" >"$LOG" 2>&1
CODE=$?
sed -i '/still in use at exit/d' "$LOG"
if grep -aqE 'SCRIPT ERROR|Parse Error|ERROR:' "$LOG" && ! grep -aq '^make_character:' "$LOG"; then grep -aE 'SCRIPT ERROR|Parse Error|ERROR:' "$LOG"; echo "make_character: FAILED"; exit 1; fi
grep -avE '^Godot Engine|^$' "$LOG" | tr -d '\r'
exit $CODE

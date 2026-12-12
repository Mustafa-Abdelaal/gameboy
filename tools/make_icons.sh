#!/usr/bin/env bash
# Renders assets/icons/<character_id>.png for every character (head and shoulders of the
# default skin), then imports them. Optional: character ids to redo only those.
# Usage: tools/make_icons.sh [id ...]
# Needs a real display (like tools/screenshot.sh). After new icons exist, set `icon` in
# the character's .tres (or leave it: CharacterIcon also looks for assets/icons/<id>.png).
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
"$ROOT/tools/godot.sh" run --script res://tools/make_icons.gd -- "$@" || exit $?
"$ROOT/tools/godot.sh" import

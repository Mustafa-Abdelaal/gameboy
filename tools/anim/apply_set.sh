#!/usr/bin/env bash
# Give a character a stock animation set (9 clips named Set_Idle, Set_Hit, Set_Defeat, Set_Attack,
# Set_Light, Set_Heavy, Set_Block, Set_Victory, Set_Cast) in its "imported" library.
# Usage: tools/anim/apply_set.sh <character_id> [--set <set_id>] [--gender male|female|neutral] [--seed N]
#        tools/anim/apply_set.sh --list
#   gender: from "gender" in pipeline/<id>/manifest.json (default neutral) unless --gender is given.
#   no --set: a set matching the gender (neutral sets fit everyone) is picked, the same one every time
#             for the same character id (change it with --seed N).
#   Running again replaces the old Set_* clips (all 9 names are overwritten); other clips are untouched.
#   The choice is saved in pipeline/<id>/stock_set.json. Sets live in tools/anim/sets/stock_sets.json.
# This does NOT bind clips to moves or edit skins.
cd "$(dirname "${BASH_SOURCE[0]}")/../.." || exit 1
if [[ "${1:-}" == "--list" ]]; then exec python3 -I tools/anim/apply_set.py x --list; fi
[[ $# -ge 1 ]] || { sed -n '2,11p' "${BASH_SOURCE[0]}"; exit 2; }
exec python3 -I tools/anim/apply_set.py "$@"

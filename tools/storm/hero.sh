#!/bin/bash
# One Storm hero from .glb to playable, as ONE job in the heavy-program line (docs/pipeline/storm-import.md, section 3).
# usage: HEAVY_POOL=wsl HEAVY_MB=2400 tools/heavy.sh tools/storm/hero.sh <id>
# Needs pipeline/<id>/source/<id>.glb, pipeline/<id>/bonemap.json and pipeline/<id>/kit.json. Stops at the first failing step.
set -eo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/../.."
id="$1"
touch "pipeline/$id/source/.gdignore"
python3 tools/storm/make_kit.py "$id"
echo "== $(date +%T) pipeline"
tools/pipeline.sh character "pipeline/$id/source/$id.glb" --id "$id" --answer drop=none --answer weapon=none
glow=$(python3 -c "import json,sys; print(*json.load(open(sys.argv[1])).get('glow', []))" "pipeline/$id/kit.json")
if [ -n "$glow" ]; then echo "== $(date +%T) glow"; tools/storm/glow.sh "$id" $glow; fi   # chakra-mode body
echo "== $(date +%T) own clips"
python3 tools/storm/into_game.py "$id" --inside
echo "== $(date +%T) checks"
tools/godot.sh headless --script res://tools/validate_content.gd
python3 tools/anim/ready_check.py "$id" --no-overview --no-rehearsal || true
echo "== $(date +%T) done"

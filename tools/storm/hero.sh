#!/bin/bash
# One Storm hero from .glb to playable (docs/pipeline/storm-import.md, section 3).
# usage: tools/storm/hero.sh <id>      in the background, WITHOUT tools/heavy.sh in front (in_line.sh says why)
#        FROM=clips tools/storm/hero.sh <id>      skip the pipeline steps (also: FROM=checks)
# Needs pipeline/<id>/source/<id>.glb, pipeline/<id>/bonemap.json and pipeline/<id>/kit.json. Stops at the first failing step.
set -eo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/../.."
id="$1" FROM="${FROM:-model}"
. tools/storm/in_line.sh
say() { echo "== $(date +%T) $*"; }
if [ "$FROM" = model ]; then
  touch "pipeline/$id/source/.gdignore"
  python3 tools/storm/make_kit.py "$id"
  # Left out on purpose: stock (into_game.py brings those clips in with one start, not 38), moves (a borrowed move set that our
  # own clips replace), data (make_kit.py wrote it), check (it judged the borrowed moves).
  target=("pipeline/$id/source/$id.glb" --id "$id" --answer drop=none --answer weapon=none)
  for step in inspect rig style import textures anims body cloth; do
    say "$step"; log="pipeline/$id/work/hero_$step.log"; mkdir -p "pipeline/$id/work"
    tools/pipeline.sh character "${target[@]}" --only $step > "$log" 2>&1 || { tail -15 "$log"; echo "hero.sh: step $step failed, see $log"; exit 1; }
    target=("$id")
  done
  glow=$(python3 -c "import json,sys; print(*json.load(open(sys.argv[1])).get('glow', []))" "pipeline/$id/kit.json")
  if [ -n "$glow" ]; then say glow; tools/storm/glow.sh "$id" $glow; fi   # chakra-mode body
fi
if [ "$FROM" != checks ]; then say "own clips"; python3 tools/storm/into_game.py "$id"; fi
say checks
tools/godot.sh headless --script res://tools/validate_content.gd | grep -v "guideline note" || echo "hero.sh: the content check found problems (above)"
python3 tools/anim/ready_check.py "$id" --no-overview --no-rehearsal || true
say done

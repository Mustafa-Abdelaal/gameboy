#!/bin/bash
# Joseph from pipeline/joseph/source/joseph.glb to a model the game can use: tools/storm/hero.sh without its kit step
# (his kit is written by hand in content/). Run by itself, without tools/heavy.sh in front. Needs GODOT_BIN.
# A fresh pipeline/joseph/source/joseph.glb from the converter first needs: python3 pipeline/joseph/hide_teeth.py it
# After it: python3 tools/storm/into_game.py joseph
set -eo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/../.."
. tools/storm/in_line.sh
touch pipeline/joseph/source/.gdignore
mkdir -p pipeline/joseph/work
target=(pipeline/joseph/source/joseph.glb --id joseph --answer drop=none --answer weapon=none)
for step in ${STEPS:-inspect rig style import textures anims body cloth}; do
  echo "== $(date +%T) $step"
  log="pipeline/joseph/work/hero_$step.log"
  tools/pipeline.sh character "${target[@]}" --only "$step" > "$log" 2>&1 || { tail -25 "$log"; echo "step $step failed"; exit 1; }
  target=(joseph)
done

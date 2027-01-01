#!/bin/bash
# Jolyne from pipeline/jolyne/source/jolyne.glb to a model the game can use: tools/storm/hero.sh without its kit step
# (her kit is written by hand in content/). Run by itself, without tools/heavy.sh in front. Needs GODOT_BIN.
set -eo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/../.."
. tools/storm/in_line.sh
touch pipeline/jolyne/source/.gdignore
mkdir -p pipeline/jolyne/work
target=(pipeline/jolyne/source/jolyne.glb --id jolyne --answer drop=none --answer weapon=none)
for step in ${STEPS:-inspect rig style import textures anims body cloth}; do
  echo "== $(date +%T) $step"
  log="pipeline/jolyne/work/hero_$step.log"
  tools/pipeline.sh character "${target[@]}" --only "$step" > "$log" 2>&1 || { tail -25 "$log"; echo "step $step failed"; exit 1; }
  target=(jolyne)
done

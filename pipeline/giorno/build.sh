#!/bin/bash
# Giorno from pipeline/giorno/source/giorno.glb to a model the game can use: tools/storm/hero.sh without its kit step
# (his kit is written by hand in content/). Run by itself, without tools/heavy.sh in front. Needs GODOT_BIN.
set -eo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/../.."
. tools/storm/in_line.sh
touch pipeline/giorno/source/.gdignore
mkdir -p pipeline/giorno/work
target=(pipeline/giorno/source/giorno.glb --id giorno --answer drop=none --answer weapon=none)
for step in ${STEPS:-inspect rig style import textures anims body cloth}; do
  echo "== $(date +%T) $step"
  log="pipeline/giorno/work/hero_$step.log"
  tools/pipeline.sh character "${target[@]}" --only "$step" > "$log" 2>&1 || { tail -25 "$log"; echo "step $step failed"; exit 1; }
  target=(giorno)
done
~/.cache/compare-venv/bin/python -I pipeline/giorno/iris.py

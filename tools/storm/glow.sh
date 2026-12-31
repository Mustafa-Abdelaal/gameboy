#!/bin/bash
# The whole glow step for a chakra-mode body: bakes the golden textures (chakra.py), then writes the glow lines (glow.py).
# usage: HEAVY_POOL=wsl tools/heavy.sh tools/storm/glow.sh <id> <body hex> <hair hex>      (hero.sh calls it by itself)
# Needs pipeline/<id>/glow/body.png and gradient.png (the pack's falloff00); coat.png too when the coat has its own texture.
set -eo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/../.."
id="$1" body="$2" hair="$3" src="$PWD/pipeline/$1/glow" out="$PWD/assets/characters/$1/toon"
jobs=(chakra.py "$src" body.png gradient.png "$body" "$out" "$id" "$hair")
coat=()
if [ -f "$src/coat.png" ]; then
  jobs+=(+ chakra.py "$src" coat.png gradient.png "$body" "$out" "${id}_coat" "$hair"); coat=("jacket=${id}_coat")
fi
"${BLENDER_BIN:-$HOME/.local/opt/blender-linux/blender}" -b --factory-startup --python-exit-code 1 \
  --python tools/storm/batch.py -- "${jobs[@]}" | grep -E "CHAKRA|FAILED|Error"
rm -f "$out/${id}_coat_chakra_hair.png" "$out/${id}_coat_chakra_warm.png" "$out/${id}_coat_chakra_cool.png"
tools/godot.sh headless --import > /dev/null 2>&1
python3 tools/storm/glow.py "$id" "$body" "$hair" "${coat[@]}"

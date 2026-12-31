#!/usr/bin/env bash
# H40: Sonic's clips from Super Shadow's animations (Sonic World DX, super.b3d; table in ../moves_h40.md).
# Usage (through tools/heavy.sh): pipeline/sonic/h40/import.sh [folder with super.b3d]
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/../../.."
SRC="${1:-/mnt/f/Projects/gameboy/inbox/sonic/shadow_candidates/sonic_world_dx/model}"
GLB=pipeline/sonic/work/imports/shadow_anims.glb
mkdir -p pipeline/sonic/work/imports
python3 -I pipeline/sonic/shadow_b3d.py "$SRC" --anims "$GLB" pipeline/sonic/h40/moves.json
for n in Idle Hit Defeat Basic Light Heavy Ultimate; do
  loop=(); [[ $n == Idle ]] && loop=(--loop)
  tools/anim/import_clip.sh sonic "$GLB" --bonemap pipeline/sonic/bonemap.json --anim "Shared_shadow_$n" \
    --name "Shared_shadow_$n" --in-place --no-clearance "${loop[@]}"
done

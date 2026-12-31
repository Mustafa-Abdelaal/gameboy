#!/usr/bin/env bash
# H40: brings the clips Sonic's new moves are cut from into his "imported" library. Then run h40/build.sh.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/../../.."
for c in "Flip Kick:Shared_stock_Flip_Kick" "Flying Kick:Shared_stock_Flying_Kick" "Butterfly Twirl:Shared_stock_Butterfly_Twirl" "Chapa-Giratoria:Shared_stock_Chapa_Giratoria"; do
  tools/anim/import_clip.sh sonic "assets/animations/stock/${c%%:*}.fbx" --name "${c##*:}" --no-root-motion --in-place --fit-body
done
for a in Roll Jump_Start Jump_Land Sprint_Loop; do
  tools/anim/import_clip.sh sonic assets/animations/ual1/UAL1_Standard.glb --name "Shared_ual1_$a" --bonemap tools/anim/bonemaps/ue_mannequin.json --anim "$a" --in-place --fit-body
done
C=imported/Shared_stock_Flip_Kick,imported/Shared_stock_Flying_Kick,imported/Shared_stock_Butterfly_Twirl,imported/Shared_stock_Chapa_Giratoria,imported/Shared_ual1_Roll,imported/Shared_ual1_Jump_Start,imported/Shared_ual1_Jump_Land,imported/Shared_ual1_Sprint_Loop
tools/godot.sh headless --script res://pipeline/kenshiro/h40/measure.gd -- --hero=sonic --clips=$C

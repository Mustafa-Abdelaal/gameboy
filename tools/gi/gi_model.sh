#!/usr/bin/env bash
# Model of one Genshin hero: copy the blocks her model needs, export the Animator from that folder, delete the copies.
#   HEAVY_POOL=win HEAVY_MB=4000 HEAVY_WAIT=3000 tools/heavy.sh tools/gi/gi_model.sh <raw dir under /mnt> <Avatar_..._Name>
# <raw dir>/maps/model_blocks.txt: one "00/12345678.blk" per line (docs/pipeline/genshin-import.md, step 5).
set -euo pipefail
R="$1"; NAME="$2"
G="/mnt/e/Games/Genshin Impact/Genshin Impact game/GenshinImpact_Data/StreamingAssets/AssetBundles/blocks"
A="/mnt/c/Users/Mustafa/Downloads/AnimeStudio-net10-76234e9f6f5a839504f41f9612719529fe2309a5"
mkdir -p "$R/blocks_model" "$R/model"
while read -r b || [ -n "$b" ]; do cp -n "$G/$b" "$R/blocks_model/"; done < "$R/maps/model_blocks.txt"
cd "$R"
"$A/AnimeStudio.CLI.exe" "$(wslpath -w "$R/blocks_model")" "$(wslpath -w "$R/model")" --game GI --names "^$NAME\$" \
  --types Animator --group_assets ByType | grep -v "ClassIDType\|Loading" | tail -12
# The Avatar (the table that turns muscle values into bone turns), from the same copied blocks.
mkdir -p "$R/avatar"
"$A/AnimeStudio.CLI.exe" "$(wslpath -w "$R/blocks_model")" "$(wslpath -w "$R/avatar")" --game GI \
  --types Avatar --export_type JSON --group_assets ByType | grep -v "ClassIDType\|Loading" | tail -12 || true
rm -rf "$R/blocks_model"
find "$R/model" "$R/avatar" -type f -printf '%s %P\n'

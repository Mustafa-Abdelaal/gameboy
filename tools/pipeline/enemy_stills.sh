#!/usr/bin/env bash
# Still sheets of each enemy's four clips (waiting, attack, hurt, defeat): enemy_stills.sh <id> [<id> ...]
# Clip names come from the enemy's skin file. Run it under tools/heavy.sh. One PNG per clip, five moments, front and side.
cd "$(dirname "${BASH_SOURCE[0]}")/../.." || exit 1
OUT=${OUT:-/mnt/f/Projects/gameboy/reports/morning/2026-12-31-demo/enemies}
for id in "$@"; do
  # a skin with its own model_scale is a huge model: stand the camera back so it fits the sheet
  zoom=1; grep -q "^model_scale" "content/skins/${id}_default.tres" && zoom=0.6
  for pair in waiting:anim_idle attack:anim_attack hurt:anim_hit defeat:anim_defeat; do
    clip=$(sed -n "s/^${pair#*:} = &\"\(.*\)\"$/\1/p" "content/skins/${id}_default.tres")
    echo "== $id ${pair%:*} $clip"
    tools/anim/sheet.sh "res://assets/characters/$id/${id}_model.tscn" "res://assets/characters/$id/${id}_imported.res" \
      "$clip" "$OUT/${id}_${pair%:*}.png" 5 front,side "--zoom=$zoom" 2>&1 | grep -E "ERROR|rror:" | head -3
  done
done
ls "$OUT"

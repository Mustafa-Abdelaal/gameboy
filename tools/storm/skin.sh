#!/bin/bash
# One Storm body as an extra look (skin) of a hero that is already in the game (docs/pipeline/storm-import.md, section 3).
# usage: tools/storm/skin.sh <hero id> <skin name> <body.glb> "<shown name>"      WITHOUT tools/heavy.sh in front (in_line.sh says why)
# The body comes from export.py with an empty "clips"; its main bones must match the hero's (it plays the hero's moves).
# It gets its own drawn-look pictures (toon preset), so it never wears the colours of the hero's default look.
set -eo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/../.."
. tools/storm/in_line.sh
id="$1"; name="$2"; glb="$3"; shown="$4"; both="${id}_$name"
here="assets/characters/$id/skins/$name"
# style_fit.py works on hero ids: give it a passing id, then move what it made beside the skin
mkdir -p "pipeline/$both/work"
cp "$glb" "pipeline/$both/work/${both}_rigged.glb"
echo '{"style": {"enabled": true}}' > "pipeline/$both/manifest.json"
python3 tools/pipeline/style_fit.py "$both" --no-import
rm -rf "$here/toon"; mkdir -p "$here"
mv "assets/characters/$both/toon" "$here/toon"
sed -i "s#res://assets/characters/$both/toon#res://$here/toon#" "content/presentation/toon/${both}_toon.tres"
sed -i "s#res://assets/characters/$both/toon#res://$here/toon#g" "$here"/toon/*.import
cp "pipeline/$both/work/${both}_styled.glb" "pipeline/$id/source/$name.glb"
rm -r "assets/characters/$both" "pipeline/$both"
tools/pipeline.sh add-skin "$id" "$name" "pipeline/$id/source/$name.glb" --display "$shown"
skin="content/skins/$both.tres"
if ! grep -q "^toon_preset" "$skin"; then
  sed -i "0,/^\[resource\]/s##[ext_resource type=\"Resource\" path=\"res://content/presentation/toon/${both}_toon.tres\" id=\"style_toon\"]\n\n[resource]#" "$skin"
  echo 'toon_preset = ExtResource("style_toon")' >> "$skin"
fi
tools/godot.sh import
tools/godot.sh headless --script res://tools/validate_content.gd

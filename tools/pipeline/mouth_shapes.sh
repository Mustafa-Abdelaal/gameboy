#!/usr/bin/env bash
# Gives a Star Rail hero the 17 mouth shapes (copied from Raiden Shogun) and the ink mask that keeps lines out of
# the open mouth. Writes assets/characters/<id>/<id>.glb; the untouched file is kept as
# pipeline/<id>/work/<id>_before_mouths.glb. Run again after every new export of the model
# (anything that rewrites assets/characters/<id>/<id>.glb, such as tools/pipeline.sh import/build).
# Usage: tools/pipeline/mouth_shapes.sh <id>      needs: uv (fetches numpy and scipy the first time)
# Numbers that keep the teeth out of sight: pipeline/mouth_source/teeth.json.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
if [[ $# -ne 1 || "$1" == -* ]]; then sed -n '2,6p' "${BASH_SOURCE[0]}"; exit 2; fi
ID="$1"
ASSET="$ROOT/assets/characters/$ID/$ID.glb"
KEEP="$ROOT/pipeline/$ID/work/${ID}_before_mouths.glb"
[[ -f "$ASSET" ]] || { echo "mouth_shapes: no $ASSET" >&2; exit 1; }
if ! grep -aq '"Mouth_A01"' "$ASSET"; then  # a fresh export: it is the new original
	mkdir -p "$(dirname "$KEEP")"
	cp "$ASSET" "$KEEP"
fi
[[ -f "$KEEP" ]] || { echo "mouth_shapes: $ASSET has shapes already and $KEEP is missing; export the model again" >&2; exit 1; }
shapes() { uv run "$@" --quiet --no-project --with numpy --with scipy python -I "$ROOT/tools/pipeline/mouth/transfer_shapes.py" \
	"$ROOT/pipeline/mouth_source/raiden_face.glb" "$KEEP" "$ASSET.new" --ink; }
shapes --offline || shapes  # the libraries already on this PC first, so it works without the internet
mv "$ASSET.new" "$ASSET"
echo "mouth_shapes: $ASSET written. Now import it: tools/godot.sh headless --import"

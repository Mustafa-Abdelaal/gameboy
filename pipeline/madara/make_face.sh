#!/usr/bin/env bash
# Gives Madara's model its face shapes (saved positions of lids, brows, lips and jaw): pipeline/madara/make_face.sh
# Run it again after anything that rewrites assets/characters/madara/madara.glb (tools/pipeline.sh style/import/build):
# that file then has no shapes, so it is kept as the new original in work/madara_before_face.glb and gets them again.
# Afterwards: tools/godot.sh headless --import, then tools/anim/face_shapes.sh madara (which expressions use the shapes).
# No Blender needed, takes a few seconds. Needs uv (fetches numpy, scipy and pillow the first time).
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/../.."
ASSET=assets/characters/madara/madara.glb
KEEP=pipeline/madara/work/madara_before_face.glb
if ! grep -aq '"Lid_Shut"' "$ASSET"; then mkdir -p "$(dirname "$KEEP")"; cp "$ASSET" "$KEEP"; fi
[[ -f "$KEEP" ]] || { echo "make_face: $ASSET has shapes already and $KEEP is missing; export the model again" >&2; exit 1; }
shapes() { PYTHONDONTWRITEBYTECODE=1 uv run "$@" --quiet --no-project --with numpy --with scipy --with pillow python pipeline/madara/make_face.py "$KEEP" "$ASSET.new"; }
shapes --offline || shapes  # the libraries already on this PC first, so it works without the internet
mv "$ASSET.new" "$ASSET"
echo "make_face: $ASSET written. Now import it: tools/godot.sh headless --import"

#!/usr/bin/env bash
# List the Mixamo clips in assets/animations/stock/ (root = neutral/male, female/, male/) and say which are in the catalog
# content/animation_catalog/stock_clips.json. The catalog is what counts now: every character gets every catalog clip in its
# own "stock" library with   tools/pipeline.sh stock <id|all>   (docs/pipeline/README.md, "Stock animations").
# Usage: tools/anim/import_stock_folder.sh [--character <id>]
#   --character <id>   also runs  tools/pipeline.sh stock <id>  (imports the whole catalog for that character)
# Sets (tools/anim/apply_set.sh) can still point at these files, or at a catalog id: {"catalog": "Stock_Flip_Kick"}.
# Note: these downloads are untrusted data, never run them.
cd "$(dirname "${BASH_SOURCE[0]}")/../.." || exit 1
CID=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --character) CID="$2"; shift 2;;
    *) sed -n '2,9p' "${BASH_SOURCE[0]}"; exit 2;;
  esac
done
CAT=content/animation_catalog/stock_clips.json
n=0; missing=0
while IFS= read -r f; do
  n=$((n+1))
  rel="${f#assets/animations/stock/}"
  if grep -q "\"file\": \"$rel\"" "$CAT" 2>/dev/null; then echo "[in catalog] $rel"; else echo "[NOT in catalog] $rel   <- add a row to $CAT"; missing=$((missing+1)); fi
done < <(find assets/animations/stock -type f \( -iname '*.fbx' -o -iname '*.glb' \) | sort)
echo "$n file(s), $missing not in the catalog yet."
[[ -z "$CID" ]] || exec tools/pipeline.sh stock "$CID"

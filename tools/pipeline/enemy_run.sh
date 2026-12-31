#!/usr/bin/env bash
# Import enemies and take their still sheets in one job: tools/heavy.sh tools/pipeline/enemy_run.sh <id> [...]
# CONTENT_ONLY="id id" names those whose model and clips are already in: only their content files are written.
cd "$(dirname "${BASH_SOURCE[0]}")/../.." || exit 1
for id in "$@"; do
  only=()
  [[ " ${CONTENT_ONLY:-} " == *" $id "* ]] && only=(--only content)
  python3 -u tools/pipeline/enemy_import.py "$id" "${only[@]}" || true
  [ -f "content/enemies/$id.tres" ] && tools/pipeline/enemy_stills.sh "$id"
done
echo RUNDONE

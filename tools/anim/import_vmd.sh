#!/usr/bin/env bash
# Put a MikuMikuDance dance (.vmd) or a shared clip (.json) on one of our characters.
#
# Usage: tools/anim/import_vmd.sh <character_id> <file.vmd | assets/animations/shared/x.json> [options]
#   --name ClipName     clip name (default: the name inside the shared clip, or the .vmd file name)
#   --arm-drop DEG      (.vmd only) how far below horizontal the dance's model holds its arms at rest (default 37)
#   --credit TEXT       (.vmd only) credit line stored in the shared clip
#   --loop              make it a looping clip
#   --keep-stage-turns  (.vmd only) keep the music video's shot staging (the dancer snaps to new facings at cuts)
#   --convert-only      (.vmd only) only write the shared clip, do not fit it to a character
# A .vmd is first turned into assets/animations/shared/<name>.json, so EVERY character gets the dance
# on its next `tools/pipeline.sh all <id>` or `tools/pipeline.sh shared <id|all>`.
# A .vmd that holds only a camera (no dancer) is refused. The clip goes into the "imported" library,
# like tools/anim/import_clip.sh. How the conversion works: docs/pipeline/README.md, "Dances from MikuMikuDance".
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT" || exit 1
if [[ $# -lt 2 || "$1" == -* ]]; then sed -n '2,15p' "${BASH_SOURCE[0]}"; exit 2; fi
CID="$1"; FILE="$2"; shift 2
NAME=""; PY_ARGS=(); CLIP_ARGS=(); CONVERT_ONLY=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --name) [[ $# -ge 2 ]] || { echo "import_vmd: --name needs a value" >&2; exit 2; }
            NAME="$2"; shift 2;;
    --arm-drop|--credit)
            [[ $# -ge 2 ]] || { echo "import_vmd: $1 needs a value" >&2; exit 2; }
            PY_ARGS+=("$1" "$2"); shift 2;;
    --loop|--no-attach|--no-record) CLIP_ARGS+=("$1"); shift;;
    --model|--out-lib|--clips-json)
            [[ $# -ge 2 ]] || { echo "import_vmd: $1 needs a value" >&2; exit 2; }
            CLIP_ARGS+=("$1" "$2"); shift 2;;
    --convert-only) CONVERT_ONLY=1; shift;;
    --keep-stage-turns) PY_ARGS+=("$1"); shift;;
    *) echo "import_vmd: unknown option '$1' (see the top of tools/anim/import_vmd.sh)" >&2; exit 2;;
  esac
done
[[ -f "$FILE" ]] || { echo "import_vmd: file not found: $FILE" >&2; exit 2; }
EXT="$(echo "${FILE##*.}" | tr 'A-Z' 'a-z')"
case "$EXT" in
  vmd)
    if [[ -z "$NAME" ]]; then NAME="$(basename "${FILE%.*}")"; fi
    # shared file name: Dance_SenteMais_1 -> sente_mais_1
    BASE="$(echo "${NAME#Dance_}" | sed -E 's/([a-z0-9])([A-Z])/\1_\2/g; s/[^A-Za-z0-9_]+/_/g' | tr 'A-Z' 'a-z')"
    SHARED="assets/animations/shared/$BASE.json"
    python3 -I tools/anim/vmd_to_shared.py "$FILE" "$SHARED" --name "$NAME" --source "$FILE" "${PY_ARGS[@]}" || exit $?
    FILE="$SHARED";;
  json) [[ ${#PY_ARGS[@]} -eq 0 ]] || echo "(note: --arm-drop and --credit only apply when converting a .vmd; ignored)";;
  *) echo "import_vmd: expects a .vmd dance or a shared clip .json, got .$EXT (for .glb/.fbx use tools/anim/import_clip.sh)" >&2; exit 2;;
esac
if [[ $CONVERT_ONLY -eq 1 ]]; then
  echo "Shared clip written: $FILE (every character gets it with: tools/pipeline.sh shared all)"
  exit 0
fi
[[ -n "$NAME" ]] && CLIP_ARGS+=(--name "$NAME")
exec tools/anim/import_clip.sh "$CID" "$FILE" "${CLIP_ARGS[@]}"

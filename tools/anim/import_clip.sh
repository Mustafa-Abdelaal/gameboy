#!/usr/bin/env bash
# Import an animation from a file you found (.glb, .gltf or .fbx with a skeleton AND an animation)
# (MikuMikuDance .vmd dances and shared clip .json files: see tools/anim/import_vmd.sh)
# as a clip for one of our characters. The clip goes into the character's "imported" library.
#
# Usage: tools/anim/import_clip.sh <character_id> <animation file> [options]
#   --name ClipName        name of the new clip (default: the file name)
#   --loop                 make it a looping clip (idle, walk)
#   --no-root-motion       remove forward/side travel of the hips (keeps height and sway)
#   --bonemap file.json    bone names of the file -> Godot humanoid names (only when they are not Mixamo style)
#   --trim start,end       keep only this part, in seconds (e.g. --trim 0.5,2.0)
#   --speed N              play the kept part N times as fast (--trim 0.5,2.0 --speed 1.5)
#   --segments LIST        instead of --trim/--speed: from-to@speed+hold pieces, comma separated, rising times
#                          (e.g. 0.1-0.7@1.5+0.1,1.4-2.25@2+0.5 : @ = speed, + = freeze in seconds; both optional)
#                          Sword states of the new clip: pipeline/<id>/clip_weapons.json (by --name)
#   --anim NAME            which animation of the file, if it has several (default: the longest)
#   --in-place             hips never move sideways at all (stronger than --no-root-motion: for clips that walk away and come back)
#   --no-clearance         do not push the arms out of the body and dress (body_clearance.gd)
#   --library NAME         put the clip in this library instead of "imported" (e.g. stock -> <id>_stock.res)
#   --fingers              also copy finger poses (off by default)
#   --source-turn-y DEG    turn the file's character by DEG degrees first (when it faces the wrong way)
#   --use-profile          fit the move to our body with the body profiles (docs/pipeline/body-profiles.md)
#   --fit-body             also keep planted feet still, two-handed grips together and hands out of the body
#                          (implies --use-profile; docs/pipeline/fit-body.md)
#   --source-profile ID    whose body the file's clip was made on (default: measure the file's body now)
# Short paths from the repo folder work best (long Windows paths get mangled).
# Then look at it:  tools/viewer.sh <id>   or   tools/anim/sheet.sh (see docs/pipeline/authoring-animations.md)
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT" || exit 1
if [[ $# -lt 2 || "$1" == -* ]]; then sed -n '2,26p' "${BASH_SOURCE[0]}"; exit 2; fi
CID="$1"; FILE="$2"; shift 2
ORIG_ARGS=("$@")
GD_ARGS=()
while [[ $# -gt 0 ]]; do
  case "$1" in
    --name|--bonemap|--trim|--speed|--segments|--anim|--source-turn-y|--model|--out-lib|--library|--clips-json|--source-label|--fps|--exclude-bones|--source-profile)
      [[ $# -ge 2 ]] || { echo "import_clip: $1 needs a value" >&2; exit 2; }
      GD_ARGS+=("$1=$2"); shift 2;;
    --loop|--no-root-motion|--in-place|--fingers|--no-attach|--no-record|--no-clearance|--use-profile|--fit-body)
      GD_ARGS+=("$1=1"); shift;;
    *) echo "import_clip: unknown option '$1' (see the top of tools/anim/import_clip.sh)" >&2; exit 2;;
  esac
done

[[ -f "$FILE" ]] || { echo "import_clip: file not found: $FILE" >&2; exit 2; }
EXT="$(echo "${FILE##*.}" | tr 'A-Z' 'a-z')"
case "$EXT" in
  glb|gltf|fbx) ;;
  json) ;;   # a shared clip (assets/animations/shared/*.json, made by tools/anim/vmd_to_shared.py)
  vmd) echo "This is a MikuMikuDance .vmd dance file: handing it to tools/anim/import_vmd.sh"
       exec tools/anim/import_vmd.sh "$CID" "$FILE" "${ORIG_ARGS[@]}";;
  vrma) echo "This is a .vrma (VRM Animation) file. It is a glTF file without a skeleton, so I cannot retarget it directly."
        echo "What to do: pick an .fbx or .glb that has the character in it, or open it in Blender with a VRM add-on and export .glb."
        exit 4;;
  bvh|blend)
    echo "This is a .$EXT file (Blender / motion-capture). Godot cannot read it, trying Blender to turn it into a .glb ..."
    mkdir -p pipeline/"$CID"/work/imports
    CONV="pipeline/$CID/work/imports/$(basename "${FILE%.*}").glb"
    LOCAL="pipeline/$CID/work/imports/$(basename "$FILE")"
    [[ "$(cd "$(dirname "$FILE")" && pwd)" == "$ROOT/pipeline/$CID/work/imports" ]] || cp -f "$FILE" "$LOCAL"
    rm -f "$CONV"
    tools/blender/run_blender.sh tools/blender/anim_to_glb.py "$LOCAL" "$CONV"
    if [[ ! -s "$CONV" ]]; then
      echo "Blender could not convert it. Open the file in Blender, then File > Export > glTF 2.0 (.glb) with 'Animation' ticked, and use the .glb." >&2
      exit 4
    fi
    FILE="$CONV"; EXT=glb
    echo "Converted to $FILE. Note: BVH bone names are often not Mixamo style; if the next step lists bones it cannot map, use --bonemap.";;
  zip|rar|7z|tar|gz)
    echo "This is an archive (.$EXT), not an animation. Extract it first (right-click > Extract All), then give me the .fbx or .glb inside."
    exit 4;;
  dae|anim|unitypackage|fbm|ma|mb|max|3ds|c4d)
    echo "I cannot read .$EXT animation files. Pick an .fbx or .glb, or convert it in Blender (File > Export > glTF 2.0)."
    exit 4;;
  *)
    echo "I do not know the file type .$EXT. I can read .glb, .gltf and .fbx files that contain a skeleton and an animation."
    exit 4;;
esac

# Godot (possibly the Windows .exe) must be able to open the file: files outside the repo are copied in.
SRC_LABEL="$FILE"
ABS="$(cd "$(dirname "$FILE")" && pwd)/$(basename "$FILE")"
case "$ABS" in
  "$ROOT"/*) GD_FILE="res://${ABS#"$ROOT"/}";;
  *) mkdir -p "pipeline/$CID/work/imports"
     cp -f "$ABS" "pipeline/$CID/work/imports/$(basename "$ABS")"
     [[ "$EXT" == gltf ]] && cp -n "$(dirname "$ABS")"/*.bin "pipeline/$CID/work/imports/" 2>/dev/null
     GD_FILE="res://pipeline/$CID/work/imports/$(basename "$ABS")"
     echo "(copied the file into the project: $GD_FILE)";;
esac
GD_ARGS+=("--source-label=$SRC_LABEL")
# bone map given with a relative path becomes a res:// path
for i in "${!GD_ARGS[@]}"; do
  case "${GD_ARGS[$i]}" in
    --bonemap=*) v="${GD_ARGS[$i]#--bonemap=}"; [[ -f "$v" ]] || { echo "import_clip: bone map not found: $v" >&2; exit 2; }
                 v="$(cd "$(dirname "$v")" && pwd)/$(basename "$v")"; GD_ARGS[$i]="--bonemap=res://${v#"$ROOT"/}";;
  esac
done

LOG="$(mktemp)"
run_godot() {
  tools/godot.sh headless --script res://tools/anim/import_clip.gd -- "--character=$CID" "--file=$GD_FILE" "${GD_ARGS[@]}" 2>&1 | tr -d '\r' | tee "$LOG"
  return "${PIPESTATUS[0]}"
}
run_godot; CODE=$?
if [[ $CODE -eq 5 ]]; then echo "(first Godot run after new files; trying once more)"; run_godot; CODE=$?; fi
if grep -q -E "SCRIPT ERROR|Parse Error" "$LOG"; then CODE=1; fi
if [[ $CODE -eq 0 ]] && ! grep -q "^IMPORTED OK" "$LOG"; then CODE=1; fi
if [[ $CODE -eq 3 && ( "$EXT" == glb || "$EXT" == gltf ) ]]; then
  PROP="pipeline/$CID/work/imports/$(basename "${FILE%.*}")_bonemap.json"
  mkdir -p "$(dirname "$PROP")"
  python3 -I tools/pipeline/propose_bonemap.py "$FILE" "$PROP" >/dev/null 2>&1 && {
    echo
    echo "I wrote a first guess of the bone map: $PROP"
    echo "Open it, check every line (left vs right, knee = LowerLeg, ankle = Foot), set \"checked\": true, then run again with:"
    echo "  tools/anim/import_clip.sh $CID \"$FILE\" --bonemap $PROP ${GD_ARGS[*]:-}" | sed 's/--source-label=[^ ]*//; s/--\([a-z-]*\)=1\( \|$\)/--\1\2/g; s/--\([a-z-]*\)=/--\1 /g'
  }
fi
rm -f "$LOG"
exit "$CODE"

#!/usr/bin/env bash
# One picture per outfit: her faces on the outfit (front, three quarters), the default beside it and the game's own art.
# Usage: tools/heavy.sh pipeline/mash/outfit_face_sheet.sh <out folder>    -> mash_faces_<outfit>.png
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
[[ $# -eq 1 ]] || { sed -n '2,3p' "${BASH_SOURCE[0]}"; exit 2; }
mkdir -p "$1"; OUT="$(cd "$1" && pwd)"
TMP="$(mktemp -d "$ROOT/.godot/mash_faces.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT
CLIPS="neutral,blink@0.09,open,focused,half_smile,smile,eyes_shut_happy,angry,shout,surprised,shy,hurt,hurt_heavy,sad,eyes_shut"
LIB=assets/characters/mash/mash_face.res
"$ROOT/tools/anim/face_sheet.sh" assets/characters/mash/mash_model.tscn "$LIB" "$CLIPS" "$TMP/default.png" || exit 1
for look in gauntlets full_armour ringmaster; do
	"$ROOT/tools/anim/face_sheet.sh" "assets/characters/mash/skins/$look/mash_${look}_model.tscn" "$LIB" "$CLIPS" "$TMP/$look.png" || exit 1
done
# shellcheck source=tools/lib_capture.sh
source "$ROOT/tools/lib_capture.sh"
capture_run "$ROOT" "--script res://pipeline/mash/outfit_face_sheet.gd" -- "--dir=$TMP" "--out=$OUT" "--clips=$CLIPS"

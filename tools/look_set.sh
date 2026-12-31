#!/usr/bin/env bash
# The benchmark pictures of docs/plans/look-and-feel.md (item 2.1): the same shots every time, so a look change is judged
# by flipping between a "before" and an "after" picture. Invisible capture, one shot after another, each through tools/heavy.sh.
#
# Usage: tools/look_set.sh [--dry-run] <item name> before|after [shot name ...]
#   item name   the work item, e.g. 2.3 or rim-light; pictures go to reports/look/<item name>/<shot>_before.png or _after.png
#   shot name   one or more names from the table below (default: all of them)
#   --dry-run   print the commands and output paths, start nothing
# Stills are 1920x1080; strips are 12 numbered frames in one PNG. Take "before" and "after" the same way: both on the
# graphics card (the default, set by tools/heavy.sh), or for stills both with CAPTURE_GPU=0 (strips need the card).
set -uo pipefail

# The shots, one per line: name | kind | arena (content/stages) | how the fight is set up | frames
#   still  set up = game args; frames = game frames to wait before the picture
#   strip  set up = hero:move (practising against the dummy); frames = game frames the strip covers, at 30 a second,
#          from the start (long enough for the whole move: a longer move in content/ needs a bigger number here)
SHOTS=(
  "idle_alice_dark | still | obsidian_duel | --rehearse=alice    | 90"
  "idle_team_bright| still | dirt_duel     | --encounter=golden  | 90"
  "idle_team_run   | still | marsh         | --encounter=golden  | 90"
  "light_archer    | strip | obsidian_duel | archer:light        | 75"
  "basic_welt      | strip | dirt_duel     | welt:basic          | 90"
  "heavy_archer    | strip | obsidian_duel | archer:heavy        | 165"
  "ultimate_madara | strip | obsidian_duel | madara:ultimate     | 540"
  "heavy_acheron   | strip | marsh         | acheron:heavy       | 150"
)

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
die() { echo "look_set: $*" >&2; exit 2; }
usage() { sed -n '2,11p' "${BASH_SOURCE[0]}" >&2; }
# field <table line> <column from 1>, spaces trimmed
field() { echo "$1" | cut -d'|' -f"$2" | xargs echo; }

DRY=0; ARGS=()
for a in "$@"; do
  case "$a" in
    --dry-run) DRY=1 ;;
    -h|--help) usage; exit 0 ;;
    -*) die "unknown option '$a'" ;;
    *) ARGS+=("$a") ;;
  esac
done
[[ ${#ARGS[@]} -ge 2 ]] || { usage; die "need an item name and before or after"; }
ITEM="${ARGS[0]}"; MODE="${ARGS[1]}"; WANTED=("${ARGS[@]:2}")
[[ "$ITEM" =~ ^[A-Za-z0-9][A-Za-z0-9._-]*$ ]] || die "bad item name '$ITEM' (letters, digits, '.', '_' and '-' only, no spaces or slashes)"
[[ "$MODE" == before || "$MODE" == after ]] || die "second argument must be 'before' or 'after', not '$MODE'"

NAMES=()
for line in "${SHOTS[@]}"; do NAMES+=("$(field "$line" 1)"); done
[[ ${#WANTED[@]} -gt 0 ]] || WANTED=("${NAMES[@]}")
PICKED=()  # every name is checked before anything starts
for want in "${WANTED[@]}"; do
  found=""
  for line in "${SHOTS[@]}"; do [[ "$(field "$line" 1)" == "$want" ]] && found="$line"; done
  [[ -n "$found" ]] || die "unknown shot '$want'. Shots: ${NAMES[*]}"
  PICKED+=("$found")
done

cd "$ROOT" || die "cannot enter $ROOT"
export HEAVY_WAIT="${HEAVY_WAIT:-3000}"
DIR="reports/look/$ITEM"
[[ $DRY -eq 1 ]] || mkdir -p "$DIR" || die "cannot make $DIR"

FAILED=()
for line in "${PICKED[@]}"; do
  name="$(field "$line" 1)"; kind="$(field "$line" 2)"; stage="$(field "$line" 3)"
  setup="$(field "$line" 4)"; frames="$(field "$line" 5)"
  out="$DIR/${name}_$MODE.png"
  # drawn under another name first: a failed run leaves an earlier picture alone and is never taken for a new one
  new="$DIR/${name}_$MODE.new.png"
  case "$kind" in
    still) cmd=(tools/heavy.sh tools/screenshot.sh "$new" res://game/battle/battle.tscn "$frames" "$setup" "--stage=$stage") ;;
    strip) cmd=(tools/heavy.sh tools/move_strip.sh "$new" "${setup%%:*}" "${setup#*:}" "$frames" "--stage=$stage") ;;
    *) die "shot '$name' has unknown kind '$kind' in the table" ;;
  esac
  echo "== $name -> $ROOT/$out"
  if [[ $DRY -eq 1 ]]; then echo "${cmd[*]}"; continue; fi
  rm -f "$new"
  "${cmd[@]}"; code=$?
  if [[ $code -eq 0 && -s "$new" ]] && mv -f "$new" "$out"; then
    echo "look_set: saved $out"
  else
    echo "look_set: FAILED $name (exit $code, $([[ -s "$new" ]] && echo "picture left at $new" || echo "no picture"))" >&2
    FAILED+=("$name")
  fi
done

[[ $DRY -eq 1 ]] && exit 0
WIN="F:\\Projects\\gameboy\\reports\\look\\$ITEM\\"
command -v wslpath >/dev/null 2>&1 && WIN="$(wslpath -w "$ROOT/$DIR")\\"
echo "Pictures: $WIN"
if [[ ${#FAILED[@]} -gt 0 ]]; then
  echo "look_set: ${#FAILED[@]} of ${#PICKED[@]} shots FAILED. Run again with: tools/look_set.sh $ITEM $MODE ${FAILED[*]}" >&2
  exit 1
fi

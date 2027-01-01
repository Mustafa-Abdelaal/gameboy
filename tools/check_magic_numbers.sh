#!/usr/bin/env bash
# Fails if gameplay code contains a number. Every gameplay number belongs in a
# .tres file under content/ (see CLAUDE.md), so the owner can rebalance by
# editing data only.
#
# Scans the .gd files in game/combat/, game/content_types/, game/battle/
# (the battle scene's presentation code), game/run/ (the run's rules) and
# game/meta/ (account-wide data) for number
# literals other than 0, 1, 0.0 and 1.0 (-1 counts as 1, the minus is an
# operator). Text inside "..." or '...' strings and after # comments is ignored.
# A line ending with the comment "# tune-ok" or "# tune-ok: why" is skipped: use it only for numbers
# that are not gameplay (an array index, a UI count).
#
# In game/battle/ it also flags named colors such as Color.BLACK: look colors
# belong in battle_presentation.tres. Color.TRANSPARENT is allowed (it means
# "no color", e.g. a hidden ring), and so is any line ending with "# tune-ok".
#
# Usage: tools/check_magic_numbers.sh [folder ...]   (default: the five above).
# game/run_ui/ (the run's screens) is not covered yet.
# Layout numbers (sizes, margins, font sizes) belong in the .tscn files; tweakable
# presentation numbers in content/presentation/battle_presentation.tres.
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT" || exit 1

if [[ $# -gt 0 ]]; then
  DIRS=("$@")
else
  DIRS=(game/combat game/content_types game/battle game/run game/meta)
fi

files=()
for dir in "${DIRS[@]}"; do
  [[ -d "$dir" ]] || continue
  while IFS= read -r f; do files+=("$f"); done < <(find "$dir" -name '*.gd' | sort)
done

if [[ ${#files[@]} -eq 0 ]]; then
  echo "check_magic_numbers: no .gd files found"
  exit 0
fi

found="$(awk '
  /#[[:space:]]*tune-ok[[:space:]]*(:.*)?$/ { next }
  {
    line = $0
    # Blank out string contents, then drop the comment.
    gsub(/"([^"\\]|\\.)*"/, "\"\"", line)
    gsub(/\x27([^\x27\\]|\\.)*\x27/, "\"\"", line)
    sub(/#.*/, "", line)
    bad = ""
    while (match(line, /0[xXbB][0-9A-Fa-f_]+|[0-9][0-9_]*(\.[0-9]*)?([eE][-+]?[0-9]+)?/)) {
      token = substr(line, RSTART, RLENGTH)
      before = (RSTART > 1) ? substr(line, RSTART - 1, 1) : ""
      line = substr(line, RSTART + RLENGTH)
      if (before ~ /[A-Za-z_]/) continue          # part of a name such as Vector3
      if (token ~ /^[01](\.0*)?$/) continue        # 0, 1, 0.0, 1.0
      bad = bad (bad == "" ? "" : ", ") token
    }
    if (FILENAME ~ /(^|\/)game\/battle\//) {
      rest = line
      while (match(rest, /Color\.[A-Z][A-Z0-9_]*/)) {
        token = substr(rest, RSTART, RLENGTH)
        rest = substr(rest, RSTART + RLENGTH)
        if (token == "Color.TRANSPARENT") continue
        bad = bad (bad == "" ? "" : ", ") token
      }
    }
    if (bad != "") printf "%s:%d: %s\n", FILENAME, FNR, bad
  }
' "${files[@]}")"

if [[ -n "$found" ]]; then
  echo "check_magic_numbers: numbers (or named colors in game/battle/) found in gameplay code."
  echo "Move them to a .tres file under content/, or end the line with '# tune-ok'"
  echo "if the number is not gameplay:"
  echo "$found"
  exit 1
fi
echo "check_magic_numbers: ${#files[@]} files checked in ${DIRS[*]}, no numbers found"

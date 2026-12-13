#!/usr/bin/env bash
# Character viewer: look at a 3D model and its animations in a window.
# Usage: tools/viewer.sh [character_id | path/to/model.glb]   (no argument = pick from a list)
# Extra options (for testing): --screenshot is spelled --shot=<out.png>; see docs/pipeline/viewer.md
cd "$(dirname "${BASH_SOURCE[0]}")/.." || exit 1
ARGS=()
if [[ $# -ge 1 && "$1" != --* ]]; then
  target="$1"; shift
  if [[ -e "$target" ]]; then
    target="$(realpath "$target")"
    if [[ "${GODOT_BIN:-}" == *.exe ]] && grep -qi microsoft /proc/version 2>/dev/null; then
      target="$(wslpath -w "$target")"
    fi
  fi
  ARGS+=("--model=$target")
fi
for a in "$@"; do
  if [[ "$a" == --shot=* ]]; then
    out="${a#--shot=}"; mkdir -p "$(dirname "$out")"; out="$(realpath "$out")"
    if [[ "${GODOT_BIN:-}" == *.exe ]] && grep -qi microsoft /proc/version 2>/dev/null; then
      out="$(wslpath -w "$out")"
    fi
    a="--shot=$out"
  elif [[ "$a" == --model=* && -e "${a#--model=}" ]]; then
    m="$(realpath "${a#--model=}")"
    if [[ "${GODOT_BIN:-}" == *.exe ]] && grep -qi microsoft /proc/version 2>/dev/null; then m="$(wslpath -w "$m")"; fi
    a="--model=$m"
  fi
  ARGS+=("$a")
done
exec tools/godot.sh run res://tools/viewer/viewer.tscn -- "${ARGS[@]}"

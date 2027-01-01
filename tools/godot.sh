#!/usr/bin/env bash
# Wrapper around the Godot binary. Works on Linux and on WSL2 with a Windows Godot.exe.
#
# Finds Godot in this order: $GODOT_BIN, then `godot` or `godot4` on PATH.
# On WSL with a .exe binary, the project path is converted with `wslpath -w`.
#
# Usage:
#   tools/godot.sh editor              open the editor on this project
#   tools/godot.sh run [args...]       run the game (extra args go to Godot); imports first if
#                                      game files changed since the last import
#   tools/godot.sh headless [args...]  run Godot headless on this project with the given args
#   tools/godot.sh import              import all assets headless, then quit
# Exits with Godot's exit code.
set -uo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

find_godot() {
  if [[ -n "${GODOT_BIN:-}" ]]; then
    if [[ -x "$GODOT_BIN" || -f "$GODOT_BIN" ]]; then
      echo "$GODOT_BIN"; return 0
    fi
    echo "godot.sh: GODOT_BIN is set to '$GODOT_BIN' but that file does not exist." >&2
    return 1
  fi
  local name
  for name in godot godot4; do
    if command -v "$name" >/dev/null 2>&1; then
      command -v "$name"; return 0
    fi
  done
  cat >&2 <<'MSG'
godot.sh: could not find Godot.
Set GODOT_BIN to the Godot binary, for example in ~/.bashrc:
  Linux: export GODOT_BIN="$HOME/bin/Godot_v4.8-stable_linux.x86_64"
  WSL:   export GODOT_BIN="/mnt/f/DevTools/Godot/Godot_v4.8-stable_win64_console.exe"
or put a `godot` or `godot4` command on your PATH.
MSG
  return 1
}

GODOT="$(find_godot)" || exit 127

# The plain Windows exe may not send its output back to WSL, and verify.sh needs
# that output to spot errors.
if [[ "$GODOT" == *.exe ]] && [[ "$(basename "$GODOT")" != *[Cc]onsole* ]]; then
  echo "godot.sh: warning: GODOT_BIN is not the console build; use Godot_v4.8-stable_win64_console.exe so output reaches WSL." >&2
fi

PROJECT_PATH="$PROJECT_DIR"
if [[ "$GODOT" == *.exe ]] && grep -qi microsoft /proc/version 2>/dev/null; then
  PROJECT_PATH="$(wslpath -w "$PROJECT_DIR")"
fi

cmd="${1:-}"
[[ $# -gt 0 ]] && shift

# "editor" and "run" open a window that steals the owner's keyboard. An agent has no real terminal, so it is refused.
if [[ ( "$cmd" == editor || "$cmd" == run ) && ! ( -t 0 && -t 1 ) && "${OWNER_AT_KEYBOARD:-}" != 1 ]]; then
  echo "godot.sh: REFUSED: '$cmd' opens a window on the owner's desktop and this is not a real terminal. Use tools/screenshot.sh (invisible). The owner can force it with OWNER_AT_KEYBOARD=1." >&2
  exit 2
fi

# Godot only rebuilds its list of named scripts (class_name) and its imported assets during an
# import. Without one, a run after a merge or a pull fails with "Could not find type ...".
STAMP="$PROJECT_DIR/.godot/last_import"

import_project() {
  "$GODOT" --headless --path "$PROJECT_PATH" --import "$@" || return
  touch "$STAMP"
}

needs_import() {
  [[ ! -f "$STAMP" ]] ||
    [[ -n "$(cd "$PROJECT_DIR" && find game content assets addons -newer "$STAMP" -print -quit)" ]]
}

case "$cmd" in
  editor)   "$GODOT" --path "$PROJECT_PATH" --editor "$@" ;;
  run)
    if needs_import; then
      echo "godot.sh: game files changed, importing first (about 1-2 minutes)..." >&2
      import_project || echo "godot.sh: the import failed, starting the game anyway." >&2
    fi
    "$GODOT" --path "$PROJECT_PATH" "$@" ;;
  headless) "$GODOT" --headless --path "$PROJECT_PATH" "$@" ;;
  import)   import_project "$@" ;;
  *)
    echo "Usage: tools/godot.sh {editor|run|headless|import} [args...]" >&2
    exit 2 ;;
esac
exit $?

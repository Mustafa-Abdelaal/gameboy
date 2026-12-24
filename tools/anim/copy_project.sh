#!/usr/bin/env bash
# Makes or refreshes a separate copy of the whole project, to try the move tools without touching the real files.
# Usage: tools/anim/copy_project.sh [folder]        (default: <the project folder>-build-copy, next to the project)
# The Windows Godot needs a Windows drive: under $HOME every Godot start takes minutes.
# Everything changed in the copy is lost at the next refresh. Left out: .git, inbox/, trash/ (so `bring` cannot fetch raw exports there).
# Two files differ in the copy: .gameboy-copy (the mark that this is a copy) and tools/capture_mirror.sh (films straight
# from the copy; the real project's fast film copy stays untouched).
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
DEST="$(realpath -m "${1:-$ROOT-build-copy}")"
stop() { echo "STOP  copy: $1" >&2; exit 2; }
[[ ! -e "$ROOT/.gameboy-copy" ]] || stop "this is a copy already. Next: run the script of the real project."
case "$DEST/" in "$ROOT"/* | /tmp/*) stop "$DEST is inside the project or in memory (/tmp). Next: choose another folder." ;; esac
case "$ROOT/" in "$DEST"/*) stop "$DEST holds the project itself. Next: choose another folder." ;; esac
if [[ -d "$DEST" && -n "$(ls -A "$DEST")" && ! -e "$DEST/.gameboy-copy" ]]; then stop "$DEST is not empty and not a copy made by this script. Next: choose another folder."; fi
mkdir -p "$DEST"
touch "$DEST/.gameboy-copy"
rsync -rlt --delete --exclude=/.git --exclude=/inbox --exclude=/trash --exclude=/.gameboy-copy "$ROOT/" "$DEST/"
sed -i 's/^set -uo pipefail$/&\nCAPTURE_MIRROR=off  # this project is a copy: never write into the real one'"'"'s film copy/' "$DEST/tools/capture_mirror.sh"
grep -q '^CAPTURE_MIRROR=off' "$DEST/tools/capture_mirror.sh" || stop "tools/capture_mirror.sh in the copy could not be changed. Next: do not film there; report this line."
echo "PASS  the copy is ready: $DEST"

#!/usr/bin/env bash
# Port a pack of animations onto one of our characters: bone map, import, check, overview picture.
# Usage: tools/anim/port_pack.sh <id> <file or folder> [--only A,B,C] [--share] [--loop-auto] [--library NAME]
#                                [--bonemap FILE] [--rig RIGGED.GLB] [--out-dir DIR] [--no-overview] [--rows N]
# Details: docs/pipeline/porting.md and the top of tools/anim/port_pack.py. Never opens a window.
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT" || exit 1
if [[ $# -lt 2 || "$1" == -* ]]; then sed -n '2,5p' "${BASH_SOURCE[0]}"; exit 2; fi
exec python3 -I "$ROOT/tools/anim/port_pack.py" "$@"

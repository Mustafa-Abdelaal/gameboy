#!/usr/bin/env bash
# Can this character go into the game? PASS/WARN/FAIL per check, plus one overview picture of its slot clips.
# Usage: tools/anim/ready_check.sh <id> [--no-overview] [--out-dir DIR]
# Details: docs/pipeline/porting.md. Never opens a window.
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT" || exit 1
if [[ $# -lt 1 || "$1" == -* ]]; then sed -n '2,5p' "${BASH_SOURCE[0]}"; exit 2; fi
exec python3 -I "$ROOT/tools/anim/ready_check.py" "$@"

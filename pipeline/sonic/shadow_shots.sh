#!/usr/bin/env bash
# Pictures of Sonic's Shadow skins (invisible capture). Usage: pipeline/sonic/shadow_shots.sh <out folder>
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
[[ $# -eq 1 ]] || { echo "usage: $0 <out folder>" >&2; exit 2; }
mkdir -p "$1"; OUT="$(cd "$1" && pwd)"
# shellcheck source=tools/lib_capture.sh
source "$ROOT/tools/lib_capture.sh"
# The quick copy the other captures use leaves pipeline/ out, so this one reads the folder itself.
capture_run "$ROOT" "--script res://pipeline/sonic/shadow_shots.gd" -- "--out=$OUT"

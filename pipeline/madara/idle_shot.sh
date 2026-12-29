#!/usr/bin/env bash
# Stills of one of Madara's idle variations in the real game figure (invisible), rows = seen from the front, half side, back.
# Usage: tools/heavy.sh pipeline/madara/idle_shot.sh <index> <seconds,seconds,...> <out.png> [--offset=x,y,z --rot=x,y,z --yaws=0,40,160 --near=<metres>]
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
V="$1"; TIMES="$2"; OUT="$3"; shift 3
source "$ROOT/tools/lib_capture.sh"
capture_run "$ROOT" "--script res://pipeline/madara/idle_shot.gd" -- "--v=$V" "--times=$TIMES" "--out=$OUT" "$@"

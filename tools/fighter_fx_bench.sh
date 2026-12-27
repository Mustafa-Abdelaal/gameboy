#!/usr/bin/env bash
# Fighters' effects bench: two real heroes, one real clip and ready-made effects in the golden battle's arena and light,
# drawn invisibly (no window) and saved as one strip of consecutive frames.
#
# Usage: tools/fighter_fx_bench.sh <out.png> --move=<absolute .res> --contact=<clip frame of the hit> --fx=<words>[|<words>...]
#   words      preset,size,at,direction,palette,weight[,bone]   e.g. slash_arc,M,contact,across_rl,steel,light
#   --play=<clip name> --schedule=<res://...tres> --schedule-lead=<60ths before the hit>   a clip the skin has, and a whole effect
#              schedule of a move (instead of --move and --fx), begun that long before the hit (default: --contact)
#   --hero= --target=      skins (default gintoki, phainon); --target-clip= --target-contact= a clip for the target
#   --from= --count= --step= --columns= --cell=520x430   which frames (0 = the hit) and how they are laid out
#   --gap= --distance= --yaw= --share= --up=   metres between the two, the camera, and where it looks (0 attacker, 1 target)
#   --hide=<from>:<to>  --run=<from>:<to>:<metres>  --throw=<from>:<to>:<up>:<far>   attacker unseen, attacker arrives, target thrown
# FIGHTER_FX_FPS = pictures a second (default 60). New pictures or scripts must be imported first: tools/godot.sh import
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
if [[ $# -lt 2 || "$1" == -* ]]; then sed -n '2,16p' "${BASH_SOURCE[0]}" >&2; exit 2; fi
OUT="$1"; shift
LOG="${FX_BENCH_OUT:-$HOME/.cache/gameboy-fx-bench}/fighter.log"
mkdir -p "$(dirname "$OUT")" "$(dirname "$LOG")"
RUN_ROOT="$("$ROOT/tools/capture_mirror.sh")"
CAPTURE_RES=1280x720 timeout 600 bash -c 'source "$1/tools/lib_capture.sh"; shift; capture_run "$@"' _ "$ROOT" \
  "$RUN_ROOT" "--fixed-fps ${FIGHTER_FX_FPS:-60} res://game/dev/fighter_fx_bench.tscn" -- "--out=$OUT" "$@" >"$LOG" 2>&1
CODE=$?
grep -aE "SCRIPT ERROR|SHADER ERROR|Parse Error|WARNING: fx schedule" -A2 "$LOG" | head -n 20 | cut -c1-300
grep -a "^fighter_fx_bench: RESULT ok" "$LOG" && exit 0
echo "fighter_fx_bench: did not finish (code $CODE); last lines of $LOG:"; tail -n 15 "$LOG" | cut -c1-300; exit 1

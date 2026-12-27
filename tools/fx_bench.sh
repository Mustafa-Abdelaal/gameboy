#!/usr/bin/env bash
# Effects bench: plays ready-made effects (content/presentation/fx_presets/) on one dummy, invisibly (no window),
# saves a sheet of 12 pictures per effect to docs/art/fx/<preset>.png and prints a score for each.
#
# Usage: tools/fx_bench.sh <preset[,preset...]|basic|all> [palette] [weight] [direction]
#   preset    a name from content/presentation/fx_presets/; `basic` = a whole light attack made of them
#   palette, weight, direction   words from content/presentation/fx_picks.tres (default: light light auto)
# A palette other than `light` or a weight other than `light` is added to the sheet's file name.
# Big effects are shown in the size they are made for (LARGE in game/dev/fx_bench.gd). FX_BENCH_SIZE = S, M, L, XL or XXL.
# FX_BENCH_WIDE=1 = from the battle's distance, whole body in the picture (added to the file name).
# FX_BENCH_STAGE=dirt_duel = in another arena (content/stages/), for effects that throw up the ground.
# FX_BENCH_BATTLE=1 = at the strength it has after an impact drawing or in an ultimate (the flash limiter says no).
# FX_BENCH_SCORE=0 = only the pictures, no score (much faster).
# New pictures or scripts must be imported first: tools/godot.sh import
# FX_BENCH_OUT = folder for the single frames (default ~/.cache/gameboy-fx-bench); FX_BENCH_SHEETS = folder for
# the sheets; FX_BENCH_TIMEOUT = seconds (default 600). Exit code 0 = ran (read the score lines), 1 = did not run.
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
if [[ $# -lt 1 || "$1" == -* ]]; then sed -n '2,18p' "${BASH_SOURCE[0]}" >&2; exit 2; fi
NAMES="$1"; PALETTE="${2:-light}"; WEIGHT="${3:-light}"; DIRECTION="${4:-auto}"
[[ "$NAMES" == all ]] && NAMES="glint,bolt_small,hit_burst,embers,dust_puff,blast,shock_floor,ground_slam,charge_gather,magic_circle,pillar,aftermath_smoke,mega_blast,soot_cloud,debris_rocks,ground_crack,ground_press,lump_burst,spark_shower,glitter,ember_drift,mote_gather,drops,air_streaks,lens_cinders,afterglow,paper_dust,body_trail,splinters,basic"
OUT="${FX_BENCH_OUT:-$HOME/.cache/gameboy-fx-bench}/$PALETTE-$WEIGHT"
SHEETS="${FX_BENCH_SHEETS:-$ROOT/docs/art/fx}"
SUFFIX=""; [[ "$PALETTE" != light ]] && SUFFIX="_$PALETTE"; [[ "$WEIGHT" != light ]] && SUFFIX="${SUFFIX}_$WEIGHT"
[[ -n "${FX_BENCH_WIDE:-}" ]] && SUFFIX="${SUFFIX}_wide"
mkdir -p "$OUT" "$SHEETS"
for n in ${NAMES//,/ }; do rm -rf "${OUT:?}/$n"; done
RUN_ROOT="$("$ROOT/tools/capture_mirror.sh")"
LOG="$OUT/log.txt"
CAPTURE_RES=960x540 timeout "${FX_BENCH_TIMEOUT:-600}" bash -c 'source "$1/tools/lib_capture.sh"; shift; capture_run "$@"' _ "$ROOT" \
  "$RUN_ROOT" "--fixed-fps 60 res://game/dev/fx_bench.tscn" -- "--bench=$NAMES" "--palette=$PALETTE" "--weight=$WEIGHT" "--direction=$DIRECTION" "--out=$OUT" ${FX_BENCH_SIZE:+"--size=$FX_BENCH_SIZE"} ${FX_BENCH_WIDE:+"--wide"} ${FX_BENCH_STAGE:+"--stage=$FX_BENCH_STAGE"} ${FX_BENCH_BATTLE:+"--battle"} >"$LOG" 2>&1
CODE=$?
grep -aE "SCRIPT ERROR|SHADER ERROR|Parse Error|WARNING: fx schedule" -A2 "$LOG" | head -n 20 | cut -c1-300
if ! grep -aq "^fx_bench: RESULT ok" "$LOG"; then
  echo "fx_bench: did not finish (code $CODE); last lines of $LOG:"; tail -n 15 "$LOG" | cut -c1-300; exit 1
fi
grep -a "^fx_bench: .* done" "$LOG"
for n in ${NAMES//,/ }; do
  cp "$OUT/$n/sheet.png" "$SHEETS/$n$SUFFIX.png" && echo "$n: $SHEETS/$n$SUFFIX.png"
  [[ "${FX_BENCH_SCORE:-1}" == 0 ]] && continue
  [[ -n "$(ls "$OUT/$n/frames" 2>/dev/null)" ]] || continue
  python3 -I "$ROOT/docs/research/animation/results/G03-scripts/fx_score.py" "$OUT/$n/frames" --bg "$OUT/$n/plate.png" --mask "$OUT/$n/mask.png" --down 2 >"$OUT/$n/score.txt" 2>&1
  grep -aE "FAIL|PASS" "$OUT/$n/score.txt" | sed "s/^/$n: /" || echo "$n: score failed, see $OUT/$n/score.txt"
done

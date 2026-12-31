#!/bin/bash
# Stands in for Blender while hero.sh or glow.sh runs: every single start asks tools/heavy.sh for its own turn, so the jobs of
# other helpers get theirs in between. REAL_BLENDER = the real program.
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
export BLENDER_BIN="${REAL_BLENDER:?set by tools/storm/in_line.sh}" HEAVY_POOL=wsl HEAVY_SINCE="$(date +%s)" HEAVY_WAIT="${HEAVY_WAIT:-3000}"
for try in 1 2 3; do   # 75 = the line was too long, the place is kept
  "$root/tools/heavy.sh" "$BLENDER_BIN" "$@"; code=$?
  [ $code = 75 ] || exit $code
done
exit 75

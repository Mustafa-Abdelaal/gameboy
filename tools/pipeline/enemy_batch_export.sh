#!/usr/bin/env bash
# Export a list of Star Rail monsters: enemy_batch_export.sh <FOLDER> <id> [<FOLDER> <id> ...]
cd "$(dirname "${BASH_SOURCE[0]}")/../.." || exit 1
ROOT=/mnt/f/Projects/gameboy/inbox/hsr_enemies_run
# the map's name in AnimeStudio; hsr_map is the one that loads, the scan supplies the block names
export HSR_MAP_NAME=${HSR_MAP_NAME:-hsr_map}
# a map built after a game update (hsr_map_build.sh) is scanned once for every monster, shared by the exports
NEW_MAP=$ROOT/_map_out/${SCAN_MAP:-hsr_map_1231}.map
SCAN=$ROOT/_scan_monsters.json
[ -f "$SCAN" ] || python3 -I tools/pipeline/hsr_monster_scan.py "$NEW_MAP" "$SCAN" | tail -2
while [ $# -ge 2 ]; do
  echo "=== $1 -> $2 $(date +%T)"
  python3 -I tools/pipeline/hsr_enemy_export.py "$1" --out "$ROOT/$2/hsr_export" --scan "$SCAN" 2>&1 | tail -8
  shift 2
done
echo ALLDONE

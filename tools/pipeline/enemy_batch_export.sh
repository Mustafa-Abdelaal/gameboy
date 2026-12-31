#!/usr/bin/env bash
# Export a list of Star Rail monsters: enemy_batch_export.sh <FOLDER> <id> [<FOLDER> <id> ...]
cd "$(dirname "${BASH_SOURCE[0]}")/../.." || exit 1
ROOT=/mnt/f/Projects/gameboy/inbox/hsr_enemies_run
while [ $# -ge 2 ]; do
  echo "=== $1 -> $2 $(date +%T)"
  python3 -I tools/pipeline/hsr_enemy_export.py "$1" --out "$ROOT/$2/hsr_export" 2>&1 | tail -8
  shift 2
done
echo ALLDONE

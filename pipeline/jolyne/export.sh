#!/usr/bin/env bash
# Converts Jolyne and Stone Free: plans.py first, then this with the names to export (default all four), then
# restand_both.py on the real exports. Each of the two real .glb files is restanded ONCE per export.
cd "$(dirname "$0")/../.." || exit 1
A="$PWD/inbox/Pucci and Jolyne Anime Pack-501-1-00-1677976853/data_win32/spc"; B="$PWD/inbox/jojo_all_animations/data_win32/spc"
for n in ${@:-jolyne stone_free jolyne_big stone_free_big}; do
  case $n in jolyne) c="$A/6jln01col0.xfbin";; stone_free) c="$A/6stf01col0.xfbin";; jolyne_big) c="$B/6jln01col0.xfbin";; *) c="$B/6stf01col0.xfbin";; esac
  tools/storm/blender.sh ../../pipeline/jolyne/with_colours.py export.py "$c" "$PWD/pipeline/jolyne/work/$n.json" || exit 1
done

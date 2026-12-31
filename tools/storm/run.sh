#!/bin/bash
# usage: run.sh <job id>...   renders each job in turn
B=/tmp/claude-1000/s/137916078249/scratchpad/batch
OUT='F:\Projects\gameboy\inbox\storm_preview\files'
ADDONS='C:\Users\Mustafa\AppData\Roaming\Blender Foundation\Blender\5.3\scripts\addons'
mkdir -p /mnt/f/Projects/gameboy/inbox/storm_preview/files "$B/logs"
cd "$B/scripts"
for i in "$@"; do
  timeout 900 /mnt/f/DevTools/Blender/blender.exe -b --factory-startup --python-exit-code 1 --python "$(wslpath -w "$B/scripts/render.py")" -- "$ADDONS" "$(wslpath -w "$B/work")" "$i" "$OUT" > "$B/logs/$i.log" 2>&1
  echo "job $i exit $? $(date +%T) $(ls -s /mnt/f/Projects/gameboy/inbox/storm_preview/files/$i.mp4 2>/dev/null | cut -d' ' -f1)KB"
  python3 -I "$B/scripts/page.py" "$B/work" /mnt/f/Projects/gameboy/inbox/storm_preview/files
done

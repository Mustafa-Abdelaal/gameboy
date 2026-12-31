#!/usr/bin/env python3
"""Run the hsr-export skill against the NEWEST game map.

  python3 -I tools/pipeline/hsr_export_run.py list|export <name> [skill options]

After a Star Rail update the old map names game files that no longer exist, so an export comes out with pieces missing
(AnimeStudio prints "System.IO.Directory.GetFiles" for each). Build a new map (tools/pipeline/hsr_map_build.sh hsr_map_<date>,
30+ minutes, about 2 GB on C:); this script then picks the newest Maps/hsr_map*.map and rescans a name whose cache is older.
The skill itself (in the home folder) is not edited.
"""
import glob
import importlib.util
import os
import subprocess
import sys
import time

SKILL = os.path.expanduser("~/.claude/skills/hsr-export")


def newest_map(maps_dir):
    # a map touched in the last two minutes may still be being written
    maps = [p for p in glob.glob(os.path.join(maps_dir, "hsr_map*.map")) if time.time() - os.path.getmtime(p) > 120]
    return max(maps, key=os.path.getmtime) if maps else None


def main(argv):
    spec = importlib.util.spec_from_file_location("hsr_export", os.path.join(SKILL, "hsr_export.py"))
    skill = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(skill)
    path = newest_map(os.path.join(skill.ANIME, "Maps"))
    if path and len(argv) >= 2:
        name = argv[1].lower()
        cache = os.path.expanduser("~/.cache/hsr-export/%s.json" % name)
        if not os.path.exists(cache) or os.path.getmtime(cache) < os.path.getmtime(path):
            print("scanning %s for %s (about 70 s)" % (os.path.basename(path), name), flush=True)
            os.makedirs(os.path.dirname(cache), exist_ok=True)
            subprocess.check_call([sys.executable, "-I", os.path.join(SKILL, "hsr_scan.py"), name, "--map", path, "--out", cache])
        map_name = os.path.basename(path)[:-4]
        real_run = subprocess.run

        def run_with_map(cmd, *a, **k):
            if "--map_name" in cmd:
                cmd = list(cmd)
                cmd[cmd.index("--map_name") + 1] = map_name
            return real_run(cmd, *a, **k)

        skill.subprocess.run = run_with_map
    sys.argv = ["hsr_export.py"] + argv
    skill.main()


if __name__ == "__main__":
    main(sys.argv[1:])

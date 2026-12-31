#!/usr/bin/env python3
"""Run the hsr-export skill against the NEWEST game map.

  python3 -I tools/pipeline/hsr_export_run.py list|export <name> [skill options]

After a Star Rail update the old map names game files that no longer exist, so an export comes out with pieces missing
(AnimeStudio prints "System.IO.Directory.GetFiles" for each). The fix is a newer map for the SCAN, which supplies the block
names. The newest hsr_map*.map wins, from AnimeStudio's Maps folder (C:), from EXTRA_MAPS (F:, C: is nearly full) or the
one file in HSR_MAP. AnimeStudio itself only reads maps from its own folder, and it exports fine with its old one.
The skill itself (in the home folder) is not edited.
"""
import glob
import importlib.util
import os
import subprocess
import sys
import time

SKILL = os.path.expanduser("~/.claude/skills/hsr-export")
# a map that must not be copied to C:
EXTRA_MAPS = ["/mnt/f/Projects/gameboy/inbox/hsr_enemies_run/_map_out"]


def newest_map(*maps_dirs):
    # a map touched in the last two minutes may still be being written
    maps = [p for d in maps_dirs for p in glob.glob(os.path.join(d, "hsr_map*.map")) if time.time() - os.path.getmtime(p) > 120]
    return max(maps, key=os.path.getmtime) if maps else None


def main(argv):
    spec = importlib.util.spec_from_file_location("hsr_export", os.path.join(SKILL, "hsr_export.py"))
    skill = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(skill)
    own = os.path.join(skill.ANIME, "Maps")
    path = os.environ.get("HSR_MAP") or newest_map(own, *EXTRA_MAPS)
    anime_map = newest_map(own)
    if path and len(argv) >= 2:
        name = argv[1].lower()
        cache = os.path.expanduser("~/.cache/hsr-export/%s.json" % name)
        # the note beside the cache says which map it was scanned from: a cache can be newer than a map and still be old
        note = cache + ".map"
        scanned_from = open(note).read() if os.path.exists(note) else ""
        if not os.path.exists(cache) or scanned_from != path or os.path.getmtime(cache) < os.path.getmtime(path):
            print("scanning %s for %s (1 to 3 minutes)" % (os.path.basename(path), name), flush=True)
            os.makedirs(os.path.dirname(cache), exist_ok=True)
            subprocess.check_call([sys.executable, "-I", os.path.join(SKILL, "hsr_scan.py"), name, "--map", path, "--out", cache])
            with open(note, "w") as f:
                f.write(path)
    if anime_map and len(argv) >= 2:
        map_name = os.path.basename(anime_map)[:-4]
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

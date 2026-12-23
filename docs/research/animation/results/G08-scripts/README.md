# G08 scripts

Research helpers for `../G08-description-to-animation.md`. Nothing here is used by the game.

| File | Does | Run |
|---|---|---|
| `check_form.py` | Checks a filled move form (fenced block that starts with `form`) | `python3 -I check_form.py ../G08-description-to-animation.md` |
| `find_clip.py` | Searches the index and prints the best clips with reasons | `python3 -I find_clip.py index/*.json --kind kick --limb R --way up --high overhead` |
| `index_clips.py` | Builds the index: `game` for characters in the repo, `bvh` for motion files. Needs numpy and `../E05-scripts/`; set `GAMEBOY_REPO` | see the top of the file |
| `check_sides.py` | Compares the measured limb with the Left or Right in ACCAD file names | `python3 -I check_sides.py index/accad_male2.json` |
| `index/` | Ready index: 185 Star Rail clips on 9 characters, 149 ACCAD clips, 24 CMU clips. Numbers and sentences only, no motion data | |

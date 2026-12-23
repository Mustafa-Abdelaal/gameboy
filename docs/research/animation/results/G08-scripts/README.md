# G08 scripts

Research helpers for `../G08-description-to-animation.md`. Nothing here is used by the game.

| File | Does | Run |
|---|---|---|
| `check_sides.py` | Compares the measured limb with the Left or Right in ACCAD file names | `python3 -I check_sides.py ../../../../../tools/anim/index/accad_male2.json` |

The form checker, the clip search and the ready index are tools now: `tools/anim/move.sh <id> form | find | plan | reindex`
(files `tools/anim/check_form.py`, `find_clip.py`, `index_clips.py` and `index/`).

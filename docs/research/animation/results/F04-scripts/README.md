# F04 scripts and data

Used by `../F04-screen-effects.md`. Python 3 standard library unless a line says otherwise. Run with `python3 -I`.

| File | What it does |
|---|---|
| `f04_tbgd.py <Config/ConfigAbility/Avatar> <out.json>` | Reads Star Rail's ability files (TurnBasedGameData, sparse clone of `Config/ConfigAbility/Avatar/`) and lists every radial blur, dim, colour grade, screen overlay, slow motion and damage step of each hero's basic, skill and ultimate on the clip clock. Output: `data/data_rows.json`. |
| `f04_stats.py <rows.json>` | The counts and medians in section 2.2. Output: `data/stats.json`. |
| `f04_frames.py <rows.json> <lens.json>` | The same steps in frames at 60 for heroes whose clips we have. Output: `data/frames.txt`. `data/lens.json` holds the clip lengths read from `assets/characters/<hero>/<hero>_imported.res`. |
| `f04_ult_post.py` | Run from the repo root. Lists the screen-effect clips (radial blur, colour split, grading, vignette, speed lines, shakes) of the four decoded Star Rail ultimate timelines in `docs/research/results/hsr-ult-timing/`, in frames at 60. Output: `data/ult_post.txt`. |
| `flash_check_frames.py <folder of PNG frames> [area]` | Rough photosensitivity check of a recording at 60 frames a second (Godot: `--fixed-fps 60 --write-movie out/f.png`). Prints frames where much of the screen changed and PASS or FAIL. Needs numpy and Pillow. Not a certified test. |
| `paper_lines_cover.py [cx cy]` | Share of the screen the impact frame's lines cover, with `feedback.tres` numbers. Needs numpy. |
| `godot_test/` | Throwaway Godot 4.8 project: `f04_screen.gdshader` (blur, drain, dim, invert, flash in one pass), `f04.gd` (test sequences), `main.gd` (stand-in battle picture; also runs the game's `vfx_overlay.gdshader`, which you copy in), `stack_test.gd` (two screen-reading shaders in one or two layers). |

Run the Godot tests (copy `game/battle/vfx_overlay.gdshader` into the folder first):

```
xvfb-run -a godot --path godot_test --rendering-driver opengl3 --fixed-fps 60 --quit-after 45 --write-movie out/blur/f.png -- --fx=blur
python3 -I flash_check_frames.py godot_test/out/blur
```

`--fx` takes `lines`, `ult_lines`, `blur`, `drain`, `dim`, `stack`, `spam`, `redhit`. `data/flash_check_results.txt` has the results of 2026-12-23.

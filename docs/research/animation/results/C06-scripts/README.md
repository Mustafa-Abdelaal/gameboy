# C06 scripts

Run from the repository root. They need Python 3 with numpy. No Godot.

| File | What it does |
|---|---|
| `measure.py` | Test T1. Reads the game's own clips for Saber, Phainon, Welt, Archer and Mydei and prints, per hit mark in `content/clip_marks/`, the stance width, hip drop, gap between the two fists, length of the fast part, top hand and blade-tip speed and how far the blade turns. Run `REPO=. python3 -I docs/research/animation/results/C06-scripts/measure.py .` |
| `fk.py`, `rsrc.py` | Helpers copied from the A08 research: they read Godot `.res` clip files and work out where each bone is on every frame. |
| `t1_weapon_clips.json` | The output of `measure.py` on 2026-12-23. |
| `mk_recipe.py` | Writes `C06_TwoHandCut.json`, the worked example. It places the left fist 0.10 m behind the right fist along the blade at every key. |
| `check_twohand.py` | Test T2. Prints, frame by frame, the hand speed, blade turn and gap between the fists of a recipe's hand keys (straight lines between keys, so only a rough guide to the built clip). |
| `t2_twohand.out` | The output of `check_twohand.py` on the example. |
| `C06_TwoHandCut.json` | The example recipe. It passes `tools/anim/lint_recipe.py --moment basic` with 0 FAIL and 0 WARN. It has not been built or watched in Godot. |

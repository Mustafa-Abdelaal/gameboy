# C03 scripts

Measurements and recipes for `../C03-hits-stagger-death.md`. Run from anywhere with `python3 -I <script>`; they find the repo two folders above `docs/` (or set `GAMEBOY_REPO`). They only read files.

- `rsrc.py`, `fk.py`: reader for Godot's binary clip files and frame-by-frame posing (from the A08 research).
- `list.py`: which hit, stagger, break, death and revive clips each model has.
- `measure.py`: measures those clips and the joins between them; writes `m1.json` (M1 in the report).
- `timeline.py <id> <step> <clip...>`: hips, lean, knees and speed every few frames (the death beats in section 2.8).
- `summarize.py`: medians and ranges from `m1.json`, and the five death beats per hero.
- `recipes/`: the four recipes of section 5 (stagger start, loop, recover, defeat). Lint: `python3 tools/anim/lint_recipe.py <recipe> --moment <moment>` (`--part` for the stagger start).

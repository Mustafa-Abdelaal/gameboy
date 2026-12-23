# C08 scripts

Run every command from the repo folder. Nothing here changes the game.

| File | What it does |
|---|---|
| `m1_clips.py` | Lists every Star Rail clip (`Ani_*`) in each character's `imported` library with its length in frames. Output: `m1_out.txt`, `m1_clips_out.json` (measurement M1) |
| `m2_distinct.py` | For six heroes: how far the basic attack's and the skill's first big pose are from the idle and from each other, and the same for the light and heavy hit (M2). Output: `m2_out.txt` |
| `persona_dials.py` | Makes a personality variant of an attack recipe with four dials: wind-up speed, hold, recovery speed, body size (M3) |
| `paper_check.py` | A05's paper check numbers (chest swing, hip turn, tilt, feet apart, sink) for a recipe, given its wind-up, contact and hold frames |
| `moveset_check.py` | Checks a filled-in moveset sheet before any clip is made (M4) |
| `C08*.json` | The tested recipes from sections 2.7 and 5.3 of the report |
| `example_moves.md` | The worked example sheet from section 5.1 of the report (an example, not the owner's words) |

```
python3 docs/research/animation/results/C08-scripts/m1_clips.py
python3 docs/research/animation/results/C08-scripts/m2_distinct.py
python3 docs/research/animation/results/C08-scripts/persona_dials.py <in.json> <out.json> --beats 16,22,26,33,48,76 --windup 0.7 --hold 6 --recover 1.4 --extent 1.0 --name <Name>
python3 tools/anim/lint_recipe.py <out.json> --moment basic
python3 docs/research/animation/results/C08-scripts/moveset_check.py pipeline/<id>/moves.md
```

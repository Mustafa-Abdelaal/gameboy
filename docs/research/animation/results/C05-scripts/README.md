# C05 test scripts

Scripts and recipes behind `../C05-entrance-victory-showcase.md` (M1 and M3). They need only Python 3 and this repository; no Godot and no model.

| File | What it does |
|---|---|
| `moments.py <lib.res> <clip> ...` | Measures entrance, victory, defeat and standby clips in an imported Godot animation library: length, when the body stops moving, the still end, holds in the middle, top speed, hair and cloth motion and chest drift in the end hold, hips height (60 frames a second) |
| `godot_res.py`, `b01measure.py` | Readers it uses, copied from `../B01-scripts/` (`b01measure.py` is B01's `measure.py`) |
| `make_recipes.py <out_dir>` | Writes `C05EntranceBold.json`, `C05VictoryCalm.json` and `C05VictoryCheerful.json` |
| `measure.py <lint_recipe.py> <recipe.json> ...` | Measures a recipe's beats with the recipe checker's curve maths: top arm speed, when the pose is reached, how long the end holds, and how much the hold drifts |
| `measurements.txt` | The output used in the report |

Run from the repository root, for example:

```
python3 -I docs/research/animation/results/C05-scripts/moments.py assets/characters/welt/welt_imported.res Ani_TeamStandBy Ani_Die
python3 -I docs/research/animation/results/C05-scripts/measure.py tools/anim/lint_recipe.py docs/research/animation/results/C05-scripts/C05VictoryCalm.json
python3 tools/anim/lint_recipe.py docs/research/animation/results/C05-scripts/C05VictoryCalm.json --moment victory
```

To use a recipe in the game, copy it to `tools/anim/recipes/` or `pipeline/<id>/recipes/` and build it as `docs/pipeline/authoring-animations.md` says.

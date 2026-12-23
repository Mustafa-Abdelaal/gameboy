# B10 test scripts

Scripts and recipes behind the tests in `../B10-persona-metaphor.md` (M1 to M3). They need only Python 3 and this repository's `tools/anim/lint_recipe.py`; no Godot and no model.

| File | What it does |
|---|---|
| `make_recipes.py <out_dir>` | Writes `B10Control.json` (A03's light slash timing) and `B10KimeBasic.json` (the same strike with a finishing pose) |
| `measure.py <lint_recipe.py> <recipe.json> ...` | Strike length, when the body is fully still after the strike, how long it stays still, the top speed of the move after the strike, and how far the back and neck turn toward the camera side |
| `ease_compare.py <lint_recipe.py>` | Tries five ease words on the finishing-pose key and prints how each one stops |
| `B10Control.json`, `B10KimeBasic.json` | The two recipes as `make_recipes.py` writes them |
| `B10CallPose.json` | A "call and pose" skill: the hero calls, flings an arm out and holds while an effect does the hit |

Run from the repository root, for example:

```
python3 -I docs/research/animation/results/B10-scripts/measure.py tools/anim/lint_recipe.py docs/research/animation/results/B10-scripts/B10KimeBasic.json
python3 tools/anim/lint_recipe.py docs/research/animation/results/B10-scripts/B10KimeBasic.json --moment basic
```

To use a recipe in the game, copy it to `tools/anim/recipes/` or `pipeline/<id>/recipes/` and build it as `docs/pipeline/authoring-animations.md` says.

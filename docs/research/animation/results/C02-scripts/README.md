# C02 scripts

Scripts and outputs for `../C02-skills-and-heavy-attacks.md`. Python 3 with numpy; no Godot needed.

- `godot_res.py` (from B01), `gdres.py`, `anims.py`, `glbskel.py`, `fk.py` (from B03): read Godot binary clip libraries and work out joint positions. `fk.py` has two small C02 changes: it uses the glb's own rest pose when a model has no `_reset.res`, and `C02_LIB=stock` picks another library.
- `c02_measure.py`: body measures per clip (M2). Writes `<out>.jsonl` and `<out>.jsonl.curves.json`.
  `GAMEBOY_REPO=<repo> python3 -I c02_measure.py all.jsonl welt archer saber mydei phainon gilgamesh flame_reaver aml_minion02 aml_minion03`
- `c02_compare.py`: basic against skill tables and ratios (M3). `python3 -I c02_compare.py all.jsonl` (needs the curves file from the line above). Output: `compare.md`.
- `c02_keyposes.py`: key poses of a clip (M4). `GAMEBOY_REPO=<repo> python3 -I c02_keyposes.py welt Ani_Skill01 Ani_Skill02`. Output: `keyposes.txt`.
- `c02_ready_and_ends.py`: ready poses and start or end poses against the idle (M5). Output: `ready_and_ends.txt`.
- `make_c02heavy.py A03Heavy.json C02SkillLunge.json` and `make_c02light.py C02LightFlurry.json`: write the worked-example recipes (M6). `A03Heavy.json` is A03's recipe copied from its report.
- `recipe_metrics.py <repo> <recipe.json> ...`: the same body measures read from a recipe's curves with lint's maths. Output: `recipe_metrics.txt`.
- `C02SpinSweep.json`: a warning example only (passes lint, would twist planted legs).

All recipes were checked with `python3 tools/anim/lint_recipe.py <recipe> --moment light|heavy` (0 FAIL, 0 WARN). None has been built on a model or watched.

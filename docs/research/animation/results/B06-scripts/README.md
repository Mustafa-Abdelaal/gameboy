# B06 scripts

Scripts behind `../B06-punishing-gray-raven.md`. They read two public copies of Punishing: Gray Raven's data files, cloned outside the repo:

- `git clone --filter=blob:none https://github.com/Kengxxiao/Punishing_GrayRaven_Tab` (early 2020 build; set `ROOT` in `pgrtab.py`)
- `git clone --filter=blob:none https://github.com/alt3ri/PGR_Data` (CN build 4.9; set the paths at the top of `b06_motion2026.py`, `b06_profiles.py`, `b06_misc.py`)

Order: `b06_attacks.py`, then `b06_chains.py`, then `b06_misc.py`; `b06_motion2026.py` and `b06_profiles.py` stand alone. Output paths are written at the top of each script (`/home/user/b06/...` in the research machine); change them to suit.

`curve_check.py <recipe.json> [channel]` prints how far a channel has travelled at each 3rd frame, using `tools/anim/lint_recipe.py`'s own easing maths (edit its `sys.path` line to point at `tools/anim`).

`B06HitLeft.json` is the tested recipe from section 5.2. Copy it to `tools/anim/recipes/` to use it.

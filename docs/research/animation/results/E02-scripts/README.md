# E02 scripts: polishing rough recipes by code

Scratch tests for `../E02-procedural-polish.md`. They read the repo's files and change nothing.
Godot is not needed: `fk.py`, `anims.py`, `glbskel.py`, `gdres.py`, `recipe.py` and `measure.py` are A06's
Python rebuild of the recipe maths and its measures (copied unchanged except the repo path). `polish.py`
holds the E02 passes. Needs Python 3 with numpy and scipy.

Run from this folder: `GAMEBOY_REPO=<path to the repo> python3 t4c_settle_no_torso.py` (and so on).
`out/` holds what each test printed (`*.txt`) and the polished recipes (`cli_*.json`).

`tool/polish_recipe.py` is the usable result: it needs no rig and only Python's standard library.

    python3 tool/polish_recipe.py <in.json> <out.json> [--driver R_UpperArm] [--no-stagger] [--no-settle]

Then run `tools/anim/lint_recipe.py` on the output, build it, look at the strip, and write the hit
marks again with `tools/anim/detect_hits.sh --write`. Tested on the slash, overhead chop, punch and cast
templates (0 lint failures) and on a mirrored left-handed slash (same keys, mirrored). It refuses
recipes without ease words. Not for hits, idles, loops or joined moves.

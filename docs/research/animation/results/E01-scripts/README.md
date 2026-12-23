# E01 scripts: checking poses that a language model writes

Scratch tests for `../E01-llm-writes-poses.md`. They read the repo's files and change nothing.
Godot is not needed. `fk.py`, `anims.py`, `glbskel.py`, `gdres.py` and `recipe.py` are A06's Python
rebuild of the recipe maths, copied unchanged from `../E02-scripts/` (upper body only: no legs, no hand
targets). `posewords.py` turns key poses into pose words. Needs Python 3 with numpy.

Run from this folder with `GAMEBOY_REPO=<path to the repo>` set:

- `python3 x1_plants.py`: test X1, plants nine kinds of mistake in the eight templates and asks the linter
  and the pose words which ones they notice (slow, a few minutes). Writes `x1_results.json`.
- `python3 x1_sweep.py`: test X1b, catches against false alarms for five margins (slow).
- `python3 x1_misses.py`: which planted mistakes the 1.5 margin misses (needs `x1_results.json`).
- `python3 x2_table.py`: test X2, checks the words-to-numbers table in the skill's `references/posing.md`.

`out/` holds what each test printed. `x1_misses_out.txt` starts with a second copy of the X1 table
(it was run before `x1_plants.py` had its `main()` guard). `out/slash.expect.json` is the pose card of
the slash template, used in section 6 of the report.

## The usable result: `tool/pose_words.py`

    python3 tool/pose_words.py <recipe.json>                          # pose words at every key
    python3 tool/pose_words.py <recipe.json> --write-expect <card.json> # save them as a pose card
    python3 tool/pose_words.py <recipe.json> --expect <card.json>      # FAIL where the pose is clearly off

It finds the repo by itself. It poses Saber unless `--rig <character folder>` names another rig.
It does not read `R_HandPos`, `R_Blade`, legs or fingers.

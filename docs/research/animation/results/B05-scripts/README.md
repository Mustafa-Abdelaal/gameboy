# B05 Wuthering Waves: scripts and test files

Report: `../B05-wuthering-waves.md`.

- `ww_frames.py`: `python3 -I ww_frames.py <WuWaSim clone>/data [Name ...]` prints the medians in section 2.3 (WuWaSim commit `cc34d74`). `frames_out.txt` is its output with `Sanhua Jiyan Encore Calcharo Yangyang`.
- `faces.py`: `python3 -I faces.py <WutheringWaves_Data clone>/BinData` counts face entries (commit `fb2fb23`).
- `make_recipe.py`: `python3 -I make_recipe.py <B02ClosingPose.json> <out.json>` builds the worked recipe by moving key times. B02's recipe is in the shared project files under `research/B02-genshin-impact/`.
- `speeds.py`: `python3 -I speeds.py <repo>/tools/anim/lint_recipe.py B05AfterHitHeavy.json` per-frame movement by phase.
- `B05AfterHitHeavy.json`: the worked recipe (lint: 0 FAIL, 0 WARN, heavy moment).

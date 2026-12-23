# C01 scripts and templates

Research scripts for `../C01-basic-attacks.md`. They only read files and print numbers; none of them changes the game.

## Templates (ready to copy)

`recipes/` holds the four basic-attack recipes. Each passes `python3 -I tools/anim/lint_recipe.py <file> --moment basic` with 0 FAIL and 0 WARN (checked 2026-12-23).

| File | Version | Length | Contact or shot frames |
|---|---|---|---|
| `C01BasicSword.json` | sword (A06's worked example, unchanged except the name) | 120 | 37 |
| `C01BasicFist.json` | fist | 96 | 26 |
| `C01BasicGun.json` | pistol, left hand (add `"mirror": true` for the right) | 120 | 30, 46 |
| `C01BasicMagic.json` | one-hand spell | 120 | release 39 to 40 |

To use one: copy it to `pipeline/<id>/recipes/`, change its `"name"`, then follow the `animate-moves` skill (`tools/anim/move.sh <id> try <Name> --moment basic`).

`make_c01.py <repo> <out>` rebuilds the fist and magic files from the skill's `punch` and `cast` templates; `make_gun.py <repo> <out>` rebuilds the gun from `tools/anim/recipes/Shoot.json` and `HeavyHeadshot.json`. Running both from the repo root writes files identical to the ones here.

## Measuring clips (M1, M3)

1. `c01_sample.gd` samples clips at 60 frames a second and writes bone positions and turns as JSON. It needs an imported project: copy the repo, run Godot once with `--headless --import`, copy this file to the project root, then

   ```
   godot --headless --path . -s res://c01_sample.gd -- --scene=res://assets/characters/saber/saber_model.tscn \
     --lib=res://assets/characters/saber/saber_imported.res --out=/abs/out.json [--clips=Ani_Skill01]
   ```

   For a clip file with its own animation player (Mixamo `.fbx`, Quaternius `.glb`) leave out `--lib`.
2. `phases2.py <sel.json> <out.json>` breaks each listed clip into phases (fastest strike, rise and fall, slow wait before it, still frames after it, travel). `sel.json` maps `"<file>::<clip>"` to a class name; `data/sel.json` is the list used for the report, with `DATA/` standing for the folder of step 1's outputs.
3. `curve.py <file> <clip> [step]` and `bones.py <file> <clip> <bones> [step]` print frame-by-frame speeds and turns.

`data/phases3.json` and `data/built_phases.json` are the results quoted in the report.

## Star Rail's own timing (M2)

`tbgd_basic.py <dir> <out.json>` reads Star Rail's ability files from Dimbreath's TurnBasedGameData (`Config/ConfigAbility/Avatar/`) and lists, for each hero's basic (`Skill01`), the normalized time of every damage step and of `SkillPerformFinish`. `tbgd_effects.py <repo> <out.json>` lists the basic's effect events. Get the data with a sparse clone (one download, no rate limit):

```
git clone --filter=blob:none --no-checkout --depth 1 https://gitlab.com/Dimbreath/turnbasedgamedata.git tbgd
cd tbgd && git sparse-checkout set --no-cone 'Config/ConfigAbility/Avatar/*' 'Config/ConfigAnimEvents/Avatar/*' && git checkout
```

The report used commit `9e0b4bdad9cb742669d712f1b89569db39614746` (game version 4.8.0). `data/tbgd_rows.json` is the result: one row per hero with `[name, damage times, finish time]`.

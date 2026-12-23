# D05 scripts and data

Research scripts for `../D05-trails-and-effects-with-motion.md`. They only read files and print numbers; none of them changes the game. Run Python with `-I`.

## The tool to use: `fx_timing.py`

From the repo root:

```
python3 -I docs/research/animation/results/D05-scripts/fx_timing.py saber Ani_Skill01
python3 -I docs/research/animation/results/D05-scripts/fx_timing.py aml_minion02 Ani_Skill01 --weapon-bone weapon_JNT
python3 -I docs/research/animation/results/D05-scripts/fx_timing.py <char> <clip> --mark 0.67
```

It reads `assets/characters/<char>/<char>_imported.res` and the hit mark in `content/clip_marks/<char>.tres` (or `--mark` seconds), finds the weapon hand's fast part (above a quarter of its top speed), the frames where each foot leaves or lands on the floor, and prints the timeline cue frames (30 a second, 0 = contact) for `trail_on`, the hit `vfx`, `trail_off` and dust, plus the shortest trail lifetime that still shows the whole fast part. It needs numpy. It cannot read a recipe JSON directly: build the clip first, or read the recipe's key times by hand (the worked example in the report shows how).

`fk.py`, `anims.py`, `glbskel.py` and `gdres.py` are copies of the A06 research's forward-kinematics reader (read Godot binary resources and glb skeletons as data, no Godot needed). Only `fk.py` changed: its repo path now comes from `GAMEBOY_REPO` or the current folder.

## Star Rail's own effect timing (T1)

`tbgd_d05.py <tbgd_root> <out.json>` joins Star Rail's animation effect events (`Config/ConfigAnimEvents/*/Effect/*_Effect_AnimEvent.json`) with the damage steps of the same move (`Config/ConfigAbility/Avatar/*_Ability.json`, `Config/ConfigAbility/Monster/*_Ability.json`) for every `Skill01` (basic) and `Skill02` (skill), and groups effects by their name (Trail/DG, Smoke/Dust/Ground, Weapon, Star/Shine/Light, Hit, ...). `analyse.py <out.json>` prints each group's start time minus the next damage step, in frames (normalized time x 146, the guess C01 used for clip length). Get the data with a sparse clone (one download):

```
git clone --filter=blob:none --no-checkout --depth 1 https://gitlab.com/Dimbreath/turnbasedgamedata.git tbgd
cd tbgd && git sparse-checkout init --no-cone
git sparse-checkout set '/Config/ConfigAnimEvents/' '/Config/ConfigAbility/Avatar/' '/Config/ConfigAbility/Monster/'
git checkout
```

Read at commit `9e0b4bdad9cb742669d712f1b89569db39614746` (OSPRODWin4.8.0, 2026-12-23).

## Body against effects (T2, T3)

- `body_vs_fx.py <char> <clip> <tbgd_d05.json> <row key> [bones]` prints hand, weapon, foot and hip speeds and heights frame by frame next to Star Rail's effect and damage times for one of the repo's Star Rail clips (set `EVERY=1` for every frame). Our copies were trimmed by 0.05 to 0.08 s at import (B01), so its frames can be 2 to 5 early.
- `trail_window.py` replays `weapon_trail.gd`'s rule (one slice per fighter frame, slices die after `lifetime`) on real strikes and prints how much of the fast part the ribbon shows at contact for each switch-on frame, and how much ribbon is drawn over the wind-up.

## Data

- `data/tbgd_d05_compact.json`: per move (`Avatar:<file>:Skill01` and so on) the damage times, every effect event (normalized time, type, prefab, group) and the damage steps' hit properties (`HitEffect`, `HitEffectHeight`, `HitTimeSlowType`, hit angles). 363 moves.
- `data/analyse_out.txt`: `analyse.py`'s tables, quoted in the report.
- `data/trail_offsets.txt`: every trail or blade-light effect against its next damage step.
- `data/trail_window.txt`: `trail_window.py`'s output.

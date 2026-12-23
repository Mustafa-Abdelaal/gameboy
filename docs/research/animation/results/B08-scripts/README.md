# B08 scripts

Measurements behind `../B08-arc-system-works.md`. Run each with `python3 -I`.

Strive script measurements need a clone of the fan repository with the decompiled scripts
(https://github.com/WistfulHopes/Guilty-Gear-Strive-Plus, commit 065ed98). Those game scripts are not copied here.
Pass the clone's folder as the first argument, for example `python3 -I stats2.py ~/Guilty-Gear-Strive-Plus`.

| Script | What it shows | Code in the report |
|---|---|---|
| `bbs.py` | Reads the scripts: poses, holds, hit and recovery markers | M1 |
| `stats2.py` | Holds by phase in ground attacks, idle pose rate | M2 |
| `hitreact.py` | Hurt-reaction hold lists for 20 fighters | M3 |
| `stats3.py` | Holds in entrances, wins, defeats, knockdowns, guards, dashes | M4 |
| `seq.py` | One move frame by frame: `seq.py <folder>/BBS_KYK.txt NmlAtk5CFar` | M5 |
| `check_dustloop.py` | Script start-up and active frames against Dustloop's numbers | M11 |
| `switch_fade.py` | This game's clip switch fade, share of the new pose per frame | M6 |
| `edge_widen.py` | How much wider a fighter looks at the screen edge in our battle camera | M7 |
| `depth_bias.py` | Depth-only push for the attacker (shader maths) | M8 |
| `bone_stretch.py` | Stretching a Godot bone and what the hand inherits | M9 |
| `make_hit.py` | Builds `B08HitLv3.json` from `tools/anim/recipes/Hit.json` | M10 |

`B08HitLv3.json` is a test recipe, not wired into any character. Check it with
`python3 tools/anim/lint_recipe.py docs/research/animation/results/B08-scripts/B08HitLv3.json --moment light_hit`.

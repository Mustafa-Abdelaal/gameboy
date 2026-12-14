# Lab scripts for research 20 (balance and simulation)

Scratch tools used for [`../20-balance-and-simulation.md`](../20-balance-and-simulation.md).
They are **not** part of the game. The `.gdignore` file in this folder makes Godot skip it,
so these scripts are never imported or loaded by `tools/check_scripts.gd`.

To run one, copy it into a scratch copy of the repo (never the real checkout) under
`tools/_scratch/`, then call it through the normal wrapper, for example:

```
cp docs/research/results/20-balance-lab/b20_lab.gd /path/to/scratch/gameboy/tools/_scratch/
cd /path/to/scratch/gameboy
tools/godot.sh headless --script res://tools/_scratch/b20_lab.gd -- --exp=bots --scenarios=hard,boss --seeds=200 --bots=first,random,greedy --fix-outliers
```

| File | What it does |
|---|---|
| `b20_lab.gd` | Bot lab on `BattleSim`. Bots: `first` (what `balance_sim.gd` does in battle today), `random`, `greedy` (a port of `balance_sim.gd`'s unused `_smart_turn`), `mcN` (flat Monte Carlo, N rollouts per move and target). Experiments: `--exp=bots`, `heroes` (win rate per hero over all 4-hero squads), `crn` (paired seeds), `speed`, `clonecheck` (checks the lab's battle copy against replay). Options: `--scenarios=sandbox,hard,boss`, `--boss-scale`, `--fix-outliers` (in memory only: Kiana attack 110, Ashbrand basic 1.0), `--defense-constant`, `--squad`, `--always=<hero>`, `--change-attack=<hero>:<factor>`, `--clone`. |
| `b20_dump.gd` | Prints every hero's and enemy's stats and moves as a table. |
| `b20_csv.gd` | CSV round trip test. `--mode=export --out=<file>` writes `file,field,value,note` rows for hero stats and move numbers. `--mode=import --in=<file> --via=text` patches only the changed `key = value` lines; `--via=saver` resaves with `ResourceSaver` (to show the diff noise). Keep the CSV **outside** `res://` (see the report, section 4). |
| `b20_formula.py` | Python 3, no Godot. Prints the damage-formula tables in section 3. |

Godot 4.8-stable, GDScript. Written and run on 2026-12-14.

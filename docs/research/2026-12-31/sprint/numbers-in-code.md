# Gameplay numbers written in code

> **Read this first.** A sweep of the scripts under `game/` for gameplay numbers that sit in code instead of in the data files under `content/` (31 December 2026, 23:43 to 23:54, reading only, nothing was run in Godot).
> **Verdict: the rule holds well.** The battle rules, the run and the data classes carry no balance numbers in code. What is left is (a) eight limits ("caps") that live in data but still cap things, one of them on stacking effects, which the owner asked to have none of, and (b) a blind spot: the automatic number check does not look at the run's code at all.
> **One next step:** decide what "no cap" means for a status that stacks (finding 1), then add `game/run` and `game/meta` to the folders that `tools/check_magic_numbers.sh` scans (finding 2).

## Words used here

- **Script**: a `.gd` file, the code. **Data file**: a `.tres` file under `content/`, a list of named values the owner can edit without touching code.
- **Status**: an effect that stays on a fighter for some turns (a slow, Shock, a shield). A status **stacks** when applying it again makes it stronger instead of only restarting its timer.
- **Cap**: an upper limit. **Floor**: a lower limit.
- **Validator**: the check that reads every data file and reports mistakes (`tools/validate_content.gd`, whose rules are in `game/content/content_validator.gd`).
- **`# tune-ok`**: a comment that marks a number in code as knowingly allowed.

## How it was checked

1. Ran the project's own number check, `tools/check_magic_numbers.sh`, on its usual three folders (`game/combat`, `game/content_types`, `game/battle`): "290 files checked, no numbers found".
2. Ran the same check on every other folder under `game/`, which it does not scan by default, and read each flagged line in `game/run`, `game/content`, `game/meta`, `game/main`, plus the lines in `game/run_ui` and `game/ui` that mention gold, price, level, rank, damage and the like.
3. Searched `game/combat` and `game/run` for every `clamp`, `min` and `max` call and read each one.
4. Searched for hero names written into code.
5. Compared the fields of the three big settings classes with their data files, to see whether any value is really set by a default in code.

## Findings, ranked by how much they gain

| # | Where | The line | What it controls | Where it should live | Size | Needs Godot to check |
|---|---|---|---|---|---|---|
| 1 | `game/content_types/status_effect.gd:23` and `:50` | `@export var max_stacks: int = 1` and `active.stacks = mini(active.stacks + 1, max_stacks)` | How many times one status can pile up on a fighter. The default written in code is 1, which means "does not stack at all". Of the status data files that set it, 21 say 1, 4 say 2, 3 say 3. Every status file that does not set it gets the code's 1. | Owner decision needed (see "Caps" below). Technically: let `max_stacks = 0` mean "no limit" in `StatusEffect.refresh()`, and set the wanted value in each status `.tres`. | Small code change, medium data pass | Yes: status tests and the content check |
| 2 | `tools/check_magic_numbers.sh` (the `DIRS=(game/combat game/content_types game/battle)` line) | The check scans three folders only | Nothing in the game by itself. But the run (shop, gold, levels, enemy scaling) is now the core mode and its code in `game/run/` is never scanned, so a number written there tomorrow would pass unseen. Today `game/run` is clean except three harmless lines (below). | Add `game/run` and `game/meta` to `DIRS`. | Small | No (a shell script, runs in seconds) |
| 3 | Same script, the `tune-ok` rule | `/#[[:space:]]*tune-ok[[:space:]]*$/ { next }` | The check only skips a line when `tune-ok` is the very end of the line. The run code writes a reason after it (`# tune-ok: the two rarity tiers`), which the check does not accept. This is why finding 2 cannot be switched on without also loosening this pattern, or it reports false alarms. | Accept `# tune-ok` followed by `:` and a reason. | Small | No |
| 4 | `game/combat/combatant.gd:301` | `share = maxf(share, shield.damage_reduction)` | When a fighter has several shields that reduce damage, only the strongest one counts. They do not add up. This is a hidden "no stacking" rule for damage reduction, written in code. | A switch in `content/balance/balance.tres` (class `BalanceConfig`), for example "shield reductions add up: yes/no". If they add up, 100% or more means immune, which may be exactly the wacky combo the owner likes, or a way to never die. | Small | Yes: combat tests |
| 5 | `game/run_ui/run_session.gd:149` | `first.rank = 2` (and `state.gold = 14  # tune-ok: demo only` at `:118` and `:140`, `level := 7` at `:137`) | Only the demo hub used for screenshots (started with `--hubdemo`). Not in a real run. Line 149 has no `tune-ok` mark, the others do. | Leave; add `# tune-ok: demo only` to line 149 for consistency. | Small | No |
| 6 | `game/main/main_menu.gd:418` | `var hero := registry.character(&"welt")` | The "rehearsal" button in the main menu always opens Welt. Not a combat rule, but a hero id written in code. | A field in the menu's settings data (not checked which file fits best). | Small | Yes: one menu screenshot |
| 7 | `game/run/run_state.gd:151`, `game/meta/meta_profile.gd:19` | `const SAVE_VERSION := 5`, `"version": 2` | The version number of the save file. Not gameplay. | Leave. Add `# tune-ok` when finding 2 is done. | Small | No |

**No hero-specific rule was found in the rules code.** A search of `game/combat`, `game/run`, `game/run_ui`, `game/main` and `game/content` for eleven hero ids found only the Welt line above. `game/battle/shader_warmup.gd` has one mention (not read; by its name it pre-loads visual effects so the first use does not stutter).

**No value hides in a code default for the three big settings classes.** Every field of `BalanceConfig`, `RunConfig` and `EndlessConfig` is set in its data file (`content/balance/balance.tres`, `content/run/run.tres`, `content/endless/endless.tres`): 21, 67 and 20 fields, none missing. `ClassTable` too.

## Every cap and limit found (the owner asked for no caps on stacking effects)

All of these read their number from a data file, so none breaks the "numbers live in content" rule. They are listed because they are limits.

### On stacking effects (these are the ones the owner's rule is about)

| Where | The line | What it caps | Value today | To remove |
|---|---|---|---|---|
| `game/content_types/status_effect.gd:50` | `active.stacks = mini(active.stacks + 1, max_stacks)` | Stacks of any one status (slows, Shock, Knot, damage over time) | per status: 1, 2 or 3 | Finding 1 |
| `game/combat/combatant.gd:301` | `share = maxf(share, shield.damage_reduction)` | Damage reduction from several shields: strongest only | no number, a rule | Finding 4 |
| `game/combat/battle_sim.gd:903-904` | `var room := balance.follow_up_chain_limit - _follow_chain` | Extra turns in a row earned by breaking an enemy's guard | `follow_up_chain_limit = 1` in `balance.tres` | Raise the number in the data file; no code change. Warning: with no limit a hero who breaks on every turn never stops acting. |
| `game/run/run_state.gd:313` | `rarity_boost = minf(rarity_boost + config.rarity_3_boost, config.rarity_3_boost_cap)` | How far the shop's chance of a rare hero can grow from rewards | `rarity_3_boost_cap = 40.0` in `run.tres` | Raise the number in the data file |

Stat changes themselves are **not** capped: `combatant.gd:261` adds `change.share * s.stacks` for every status with no upper limit. The only limits there are floors: a stat cannot go below 0 (`:262`) and speed cannot go below 1 (`:233`, marked `tune-ok`), which stops the turn order from dividing by zero. Keep those two.

### Other caps (not stacking effects; listed so the owner can see them)

| Where | What it caps | Value today |
|---|---|---|
| `game/combat/battle_sim.gd:105`, `:1034` | The shared skill-point pool | `skill_point_max = 10` |
| `game/combat/battle_sim.gd:394`, `:596` | How many actions can wait in the queue | `action_queue_max = 20` |
| `game/combat/effect_context.gd:244`, `combatant.gd:87` | Energy cannot pass the hero's `max_energy` | per hero |
| `game/combat/effect_context.gd:228`, `battle_sim.gd:1147` | Healing cannot pass max HP (no over-heal) | rule |
| `game/run/run_state.gd:79`, `:84` | Player level, and extra team slots bought | `bonus_team_slots_max = 2` |
| `game/run/run_state.gd:230`, `:242` | Hero rank and weapon rank when a save is loaded | `max_rank = 4`, `weapon_max_rank = 4` |
| `game/run/run_state.gd:694` | Enemies in one fight | `enemy_cap = 6` |
| `game/run/endless_run.gd:61` | Enemies in one endless wave | `wave_size_cap = 8` |
| `game/run/character_pool.gd:86` | Copies of one hero in the shop pool | `pool_copies = 27` |
| `game/content_types/weapon_data.gd:11` | `const MAX_RARITY := 3  # tune-ok`: number of weapon rarity tiers, in code | 3 |

`MAX_RARITY` is the only one of these whose number is in code. It is marked as structural (colours and prices are listed per tier), so moving it gains little.

## Does the validator enforce a cap the owner no longer wants?

Read briefly (searched for limit words, read the matching lines; the file is about 1,500 lines and was not read in full).

- **No check stops a status from stacking high.** The only rule is `status max_stacks must be at least 1` (`game/content_types/status_effect.gd:83-84`). If finding 1 is solved with "0 means no limit", this check must change to "at least 0", or the validator will reject it.
- **One soft limit on stacking buffs:** `game/content/content_validator.gd:1188-1192` warns when a hero's support buffs to one stat add up to more than `support_buff_warn_total` (0.5, so +50%, in `balance.tres`). It is a warning, not an error, and setting the value to 0 in the data file turns it off (`if ... support_buff_warn_total > 0.0`). If the owner wants wacky totals without warnings in the log, set it to 0.
- **Sensible limits, keep:** crit chance at most 1, which is 100% (`:1099`, `:1321`); sell price share at most 1, or selling pays more than buying (`:304`); a boss's break threshold between 0 and 1 (`:1232`); `rarity_3_boost_cap` only has to be 0 or more (`:306`); `enemy_cap` at least 1 (`:311`); `wave_size_cap` not below the starting size (`:536`).
- **Numbers written inside the validator itself** (`MAX_STAGE_MOTES := 600` at `:9`, camera pitch 20 to 89 degrees at `:1379`): these guard performance and the camera, not balance. `target_slow_factor` at most 1 (`:517`) is a look setting of the battle screen (how much the picture slows), not the slow status.

## Decision for the owner (finding 1)

A status that stacks today has a per-status limit in its data file, and most say 1.

- **Option A, leave the limits and raise them by hand** where a combo should go wild. No code change. Each status stays predictable.
- **Option B, "0 means no limit"**: one line of code, then set 0 on the statuses meant to pile up (slows, Shock, Knot). Statuses that should only restart their timer keep 1.
- **Option C, remove the limit everywhere.** Every status piles up on every application. Stuns and shields would behave very differently; risky a day before the demo.

My pick: **B**. It is what "no caps, I love wacky combos" asks for, it keeps the choice in the data files, and nothing changes until a file is edited. If no answer comes, nothing changes (today's behaviour is A).

## Not checked

- The 213 flagged lines in `game/run_ui`, 123 in `game/ui` and 169 in `game/dev` were only filtered by keyword (gold, price, level, rank, damage, HP and so on), not read one by one. The ones that matched were sizes, colours and the demo lines above.
- `game/battle/` beyond the automatic check (which passes) and the hero-id search. Its timing numbers were not compared with `content/presentation/`.
- `game/audio`, `game/gallery`, `game/animation_ui`, `game/boot` (the screenshot tool has many numbers; it is a tool, not the game).
- Which status data files leave `max_stacks` unset and so take the code's default of 1: only the 28 that set it were counted.
- Default values of `@export` fields in the other roughly 100 data classes under `game/content_types/` (only `BalanceConfig`, `RunConfig`, `EndlessConfig` and `ClassTable` were compared with their data files). `collection_config.gd` and `companion_config.gd` had no data file in the five folders looked at.
- Hard-coded ids of statuses (only hero ids were searched).
- `tools/validate_content.gd` itself was only searched, and `content_validator.gd` was read at the matching lines only.
- Nothing was run in Godot, and no git history was looked at.

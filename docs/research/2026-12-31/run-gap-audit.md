# What stands between today's game and a fun whole run (31 December 2026)

> **Read this first.** No dead end found by reading. The biggest risks today: enemies do not grow as your team grows, three heroes
> can only stand in the front row, and many runs never offer the weapon shop (where the extra team slots are sold).
> Nothing was played or run in Godot. Read at commit `65c3cef6`; the run's files had not changed on main when this was written.

**How sure each finding is**

- **Checked**: read in the code or data.
- **Worked out**: my arithmetic or a small script on top of checked numbers. Not measured in the game.
- **Suspected**: a guess that needs a look on screen.

**Words used here**

- A **node** is one place on the map (fight, reward, boss). A **stop** is a node you actually visit. Each column of the map is a
  **layer**, and you visit one node per layer. **Depth** is the layer number, starting at 1.
- **HP** is health. **XP** is the points that raise your player level.
- An **assist** is the move a back-row hero makes on their own turn. A **support skill** is what the hero in the support place does.
- The **balance bot** is a script (`tools/balance_sim.sh`) that plays many runs without pictures and prints win rates.

**Sizes and models.** Small is under an hour of agent work, medium a few hours, large more. Haiku is the cheapest model, Sonnet the
middle one, Opus the strongest of the three.

## 1. Could stop or spoil a play-through today

In order of how likely the owner is to notice.

| # | Finding | Evidence | Fix | Size, model |
|---|---|---|---|---|
| 1 | **Raiden Mei, Gintoki and Sonic can only stand in the front row.** They have no assist and no support skill, so the back row and support place refuse them. With the front full (4), a bought copy of them sits on the bench for good. Your rule says heroes move freely. | Checked. `game/run/board.gd:29-37`; no `assist` or `support_skill` in their three files in `content/characters/`. | Give each a placeholder assist copied from a similar hero (your "copied from a similar hero" rule for numbers). Or let the back row take anyone, with no turn of their own. | small, Sonnet |
| 2 | **Enemies stay the same size while your team triples.** An easy fight has 2 enemies and a hard one 3. The extra enemy arrives only every 15 layers, which a Short or Normal run never reaches. | Checked. `game/run/run_state.gd:694`; `content/run/run.tres` (`enemy_step_layers = 15`). | Section 3. | medium, Opus |
| 3 | **The weapon shop, and with it the two extra team slots, often never appears.** It sits in only half the reward nodes. About 29 in 100 Short maps have none at all (8 in 100 Normal, 1 in 100 Long). More runs than that miss it, because the one that exists is off the path taken. The "a reward every 5th layer" rule never happens on a Short map with 4 layers. | Checked: `run.tres:385`, `game/run/run_map.gd:37-40, 73-75`. Percentages worked out by re-running the map rule in a script 100,000 times. | `reward_item_shop_chance` 0.5 to 1.0, and `reward_every_layers` 5 to 3. Both are data. | small, Haiku |
| 4 | **Levels 8 to 10 are close to out of reach, and the boss's 50 gold can never be spent.** A Short run has 4 or 5 stops before the boss, about 60 to 70 gold and 10 XP from wins. Level 10 needs 180 XP (180 gold). Even putting everything into XP gives about level 6 (8 heroes) on Short, 8 to 9 on Normal, 9 to 10 on Long. | Checked: `run.tres:364-376`, `run_state.gd:741-766` (the run ends on the boss win). Totals worked out. | First guess: `xp_to_next` = 4, 6, 8, 10, 12, 14, 16, 18, 20 (108 in all). Set `gold_boss` to 0 or leave it. You judge by playing. | small, Haiku (the numbers are yours) |
| 5 | **The map counter and the length screen overstate the run.** "Nodes cleared: 3 / 12" counts every node on the map, but you walk one path of 5 or 6. The length screen says "Short (12 nodes)". | Checked. `game/run_ui/team_hub.gd:181`, `game/run_ui/run_screen.gd:144`, `game/run_ui/run_difficulty.gd:48`. The hub one is already item 2 of queue row R13 (seven faults); the other two lines are not named there. | Show stops out of layers, as the end screen already does. Say "about 5 stops" on the length screen. | small, Sonnet |
| 6 | **A merged hero looks no stronger** (rank 2 shows the rank 1 health and attack). Already queued: R13 item 1. Listed because a player will think merging is broken. | Checked. `game/run_ui/hub_hero_panel.gd:63`. | As R13 says. | small, Sonnet |
| 7 | **"Team full" gives advice that can be impossible.** It says to buy XP even at level 10, and never mentions the extra slot. The weapon shop, where the slot is sold, is also worth a check that it shows the team count. | Checked: `game/run_ui/team_hub.gd:12`. The weapon shop part is read in `item_shop_screen.gd`, which shows the slots bought but not the team size. | A second message for level 10; "Team 6/7" beside the slot button. | small, Haiku |
| 8 | **A full bench stops you buying the third copy that would merge at once.** This follows spec 04 as written, so it is not a bug. It may feel like one. | Checked. `game/run/run_state.gd:373`. | Allow the buy when it completes a merge. Your call. | small, Sonnet |
| 9 | **Late fights may drag.** Every back-row hero takes their own turn, with up to 10 of them. | Suspected. `game/combat/battle_sim.gd:172-174`; `assist_turn_delay = 0.3` in `content/presentation/battle_presentation.tres:124`. | Time one fight with a big back row. If slow, play assist turns faster or in groups. | medium, Opus |
| 10 | **The saved run is written straight over the old file.** A crash in the middle of writing would lose the run. Unlikely. | Checked. `game/run_ui` saves through `game/run/save_store.gd:212-217`. | Write a second file, then rename it over the first. | small, Sonnet |

**Looked at and fine (checked):** you cannot start a fight with an empty front row (the game says why); you cannot sell your last
hero; a saved run comes back on the map or in the weapon shop; the pause menu in a run fight says "Leave (run is saved)" and hides
"Restart battle"; a lost fight deletes the save.

**Not looked at by anyone yet:** the main menu to boss path clicked with real buttons (row R14), and a reward node or weapon shop
during the scripted run (row R10 met none).

## 2. Design gaps, most fun for their size first

| # | Gap | Kind | Fix | Size, model |
|---|---|---|---|---|
| 1 | Spec 04's last step, "play-test with the balance bot, tune", was never done. | promised, not done | Section 3. | medium, Sonnet then Opus |
| 2 | The bot cannot test the new rules: it never buys the extra slots and prints no level or team size. | needed by 1 | See "How to measure". | small, Sonnet |
| 3 | The team limit of 13 you wrote: the data gives 12 at level 10. | open question in spec 04 | One line: add 1 to one level in `team_limits`. | small, you decide |
| 4 | "Back row needs an assist, support needs a support skill" is in the code and in no spec. | built, not described | Write it into spec 04 or drop it (finding 1 above). | small, you decide |
| 5 | A squad pick screen with a Random button; spec 02 says the squad is random. | built, differs on purpose | Note it in spec 04. | small, Haiku |
| 6 | Longer runs stay locked until you win a shorter one (spec 03, mostly removed). | built, barely described | Nothing, unless the demo needs Long open. | none |
| 7 | A dropped weapon is lost when the bag (20) is full; spec 05 marks this as a guess. | your call | Sell it for gold instead. | small, Sonnet |
| 8 | Teamfight Tactics has bonuses for fielding heroes of one kind; no spec of ours promises it. With up to 12 heroes on the board it would be the biggest source of choices. | not promised | Only if you want it. It changes core combat rules. | large, you decide |

## 3. Enemy balance for teams of 3 to 12

**Scale by depth, not by your level.** If enemies follow your level, buying XP gains you nothing. Depth is the same however you spend.

**Team size I expect** if about half the gold goes to XP (worked out): 3 heroes at depth 1, 4 at 2, 5 at 3, 6 at 4 and 5, 7 at 6 and 7,
8 at 8 to 10, 9 at 11 to 13, 10 at 14.

**First guess.** A new per-depth table in `content/run/run.tres`, on top of the growth already there (health 1.035 and attack 1.025 per
layer, and the hard and boss multipliers). The idea: total enemy health grows a little slower than the team does.

| Depth | Easy enemies (today 2) | Hard enemies (today 3, at most 6) | Extra health per enemy | Extra attack per enemy | Extra boss health |
|---|---|---|---|---|---|
| 1 | 2 | 3 | x1.00 | x1.00 | not used |
| 2 | 2 | 3 | x1.25 | x1.00 | not used |
| 3 | 3 | 4 | x1.00 | x1.00 | not used |
| 4 to 5 | 3 | 4 | x1.15 | x1.00 | x1.3 |
| 6 to 7 | 4 | 5 | x1.00 | x1.10 | x1.5 |
| 8 to 10 | 4 | 5 | x1.10 | x1.10 | x1.7 |
| 11 and deeper | 5 | 6 | x1.00 | x1.15 | x1.9 |

- Only 5 enemies stand on the field; a sixth waits and steps in (`enemy_field_size = 5`).
- A helper was tuning the boss numbers while this was written (`helper-10`). Apply the boss column on top of what it lands, and
  only after one measurement.
- Code needed: `RunState.start_battle` reads the table; the table's fields go in `RunConfig` with a check in
  `tools/validate_content.gd`. Medium, Opus (run rules).

**How to measure**

What the script can do today: `--mode=run --runs=N --seed=S --difficulty=short|normal|long`, plus `--weapons=off`. It prints win rate,
boss kill rate, win rate and HP lost by fight kind, gold spent and left, and where lost runs died.

What it gets wrong for this job (checked, `tools/balance_sim.gd`):

- In run mode it takes the first move on the list each turn, not a good one. The better turn logic is used only for single fights.
- It buys XP only once it owns more heroes than the team may hold, and never buys the extra slots.
- It prints no level or team size.
- `--bot=simple` skips the shop altogether, so do not use it here.

So first (small, Sonnet): use the better turn logic in run mode, let it buy extra slots, add `--xp=off`, and print per depth the
average level, team size, win rate, HP lost and turns per fight. Then, through `tools/heavy.sh`, run 100 runs of each length before and
after the table, with the same seed. The script stops after 540 seconds unless `SIM_TIMEOUT` is set higher.

| Aim | Target |
|---|---|
| Easy fights won | 95 in 100 or more, losing 15 to 35 percent of team health |
| Hard fights won | 80 to 90 in 100, losing 35 to 60 percent |
| Boss killed by those who reach it | 50 to 70 in 100 |
| The same with `--xp=off` | clearly worse, or buying XP is pointless |

The bot is not the owner. Use it to catch a number that is far off, then judge by playing.

## 4. Docs that are now wrong

| File and line | The sentence or claim | What is true now |
|---|---|---|
| `docs/roadmap.md:7` | "new gameplay systems are frozen (run, shop, back row, support stay as they are)" | Nothing is frozen (owner, 31 December). |
| `docs/roadmap.md:23, 44, 45, 71-79` | "Unfreeze the node-map run"; "slot limits reach 5 front, 8 back, 3 support"; shop "to buy and upgrade", slot unlocks, shop and rest cards | 4 front, 10 back, 1 support; no rest nodes; no slot unlocks. |
| `docs/STATE.md:24` | "Frozen; the owner hasn't played the run, back row or support zone." | Not frozen. (The owner keeps unsaved edits in this file at times, so ask before editing.) |
| `docs/specs/02-run.md:9, 22-24` | Shops, rest stops with upgrade cards, a heal item, stars, "Fights use up to the front-row size" | Spec 04 and the level system replaced them. |
| `docs/specs/04-hub-and-shops.md:22` | "Every node you win pays **10 gold**" | Easy 10, hard 20, boss 50, reward 15. |
| `docs/specs/04-hub-and-shops.md:50` | "Later it also drops a weapon (spec 05)." | It does now. |
| `docs/specs/05-weapons.md:7` | "A character can equip any weapon of their class." | Anyone can equip any weapon; class only adds the normal effect (the same file, line 58). |
| `docs/plans/run-gaps.md` | "bench of 10" (line 64), "16 real heroes" (22), "15 weapons" (81), bosses "Hollow Tyrant, Time Eater" (60), "an empty front row is filled from the bench by itself" (73) | Bench 15; 18 heroes and 18 weapons; bosses are Flame Reaver, Cocolia and Voidranger: Overlord; the front row is not filled by itself. The level system is missing from the list. |
| `game/run/README.md:17, 46` | The save is "version 2"; the run layer is "Undecided" | Version 5 (`run_state.gd:151`); built. |
| `CONTEXT.md` (Run) and `docs/product/vision.md:21` | "The run starts with random starter characters"; "(later)" | You pick the squad; the run is built. |

Fix for all of them: small, Haiku, one helper.

## Queue rows to add

Paste under "### The run" in `docs/queue.md`. R13 and R14 already exist and are not repeated.

| Item | State | Model | Needs |
|---|---|---|---|
| R15 Every run hero can stand in the back row (Raiden Mei, Gintoki, Sonic cannot) | READY, ask the owner which way first | Sonnet | small. Placeholder assist moves, or open the back row to anyone. Done when each can be dropped there and a test covers it |
| R16 The weapon shop shows up in every run | READY | Haiku | small; `content/run/run.tres`: `reward_item_shop_chance` 1.0, `reward_every_layers` 3. Done when the run tests pass |
| R17 The balance bot plays the level rules | READY | Sonnet | small; `tools/balance_sim.gd`. Better turn logic in run mode, buys extra slots, `--xp=off`, prints level and team size per depth. R18 waits for it |
| R18 Enemies grow with the run, then measure | after R17 and `helper-10` | Opus | medium; the table and targets in `docs/research/2026-12-31/run-gap-audit.md` section 3. Done when the before and after numbers are on the morning page |
| R19 Levels are reachable | READY, the owner picks the numbers | Haiku | small; `xp_to_next` and `gold_boss` in `run.tres` |
| R20 Honest counters and messages | READY, after R13 | Sonnet | small; stop counter in `run_screen.gd:144`, "(12 nodes)" in `run_difficulty.gd:48`, the level 10 "Team full" message, team size in the weapon shop |
| R21 Docs match the level system | READY | Haiku | small; the list in section 4 of the audit |

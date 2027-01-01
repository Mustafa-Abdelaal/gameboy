# Review of today's run and battle changes, 31 December (22:00)

> **Read this first.** An Opus reviewer read today's changes in `game/run`, `game/run_ui`, `game/combat` and `game/battle`. It only read code: no Godot and no tests were run.
> It found nothing that crashes the game, traps the player, loses a save or makes free gold, beyond the faults already listed in `docs/plans/battle-end-safety.md`.
> Two real faults to fix: the hero panel on the team screen shows the wrong Health and Attack, and a run saved before today's heroes were added never offers those heroes. Tonight, start a NEW run.

## Finding 1. The team screen shows the wrong Health and Attack (medium)

**What the player sees.** On the team screen (the place between fights where you arrange heroes), clicking a hero opens a side panel with "Health" and "Attack". For some heroes these are not the numbers the fight uses:

| Hero, no merges, no weapon | Panel says | Fight uses |
|---|---|---|
| Kiana | 800 health, 1100 attack | 2000 health, 300 attack |
| Mash | 1300 health | 1000 health |
| Mydei | 940 health | 1000 health |

The other 16 heroes match while they are unmerged and hold no weapon. After that, every hero is wrong:
- **Merging** (three copies become one stronger hero) adds 30% per rank in the fight, but the panel does not change. The merge looks as if it did nothing.
- **A weapon's** extra health or attack is not counted either.

**Where.** `game/run_ui/hub_hero_panel.gd:63`, in the code that fills the side panel. The panel is new today.

**Why.** A hero's numbers are stored in two places: the hero's own file, and a separate table for the run in `content/run/run.tres`. The panel reads the first (`who.max_hp`, `who.attack`). The fight reads the second, then adds rank and weapon, in `make_combatant()` (`game/run/run_state.gd:640`), the function that turns an owned hero into a fighter. The shop window and the starting-squad screen already use the run's table, so the screens also disagree with each other.

**Smallest fix.** In the panel, call `_state.make_combatant(hero, 0, Board.Zone.FRONT)` and show that result's `max_hp` and `attack`. Rank and weapon are then included.

**How sure.** Certain about the wrong numbers: both sets of data were compared with a small script and both code paths were read. The suggested fix has not been run.

## Finding 2. A run saved before today's heroes were added never offers them (low to medium)

**What the player sees.** They press Continue on an older saved run. Himeko, Kafka and Acheron never appear in its shop, however often it is refreshed. There is no crash or message.
- Himeko is missing from runs started before about 13:39 today.
- Kafka and Acheron are missing from runs started before about 17:14 today.

**Where.** `game/run/character_pool.gd:86`, in `load_dict()`. It restores the "pool", the count of how many copies of each hero are left to buy.

**Why.** The old save has no entry for a hero that did not exist yet, and the code reads a missing entry as "0 copies left". The save version number is still 5, so the old save is accepted. The line itself is old; adding heroes to the run today is what exposed it. It will happen again with every new hero.

**Smallest fix.** Change `data.get(k, 0)` to `data.get(k, _config.pool_copies)`, so a missing hero starts with the full number of copies.

**How sure.** Certain from reading the code. No real old save was loaded.

## Small things, the owner's choice (not counted as findings)

- **"Nodes cleared: x / y" can't reach its total when a step offers a choice.** A node is one stop on the map. The team screen (`game/run_ui/team_hub.gd:201`) and `game/run_ui/run_screen.gd:144` count every stop, including the paths you didn't take. The run-over screen (`game/run_ui/run_over.gd:55`) counts steps instead. Using `state.map.layers.size()` in all three would make them agree.
- **A full bench blocks a purchase even when that copy would merge at once.** The owner already decided this should be allowed (work-list row EC2).

## Read, nothing found

- **Gold and XP:** gold is checked before spending; levels 1 and 10, team size limits and bonus team slots.
- **Heroes:** merging and selling. The last hero can't be sold, and the weapon goes back to the bag even when the bag is full.
- **Starting a fight:** a team with no front-row hero is refused, and the team screen says why.
- **Saves:** older saves with a shorter back row or no level still load; Continue inside an item shop works.
- **Screens:** hero shop, item shop, sell windows, weapon window, reward, difficulty, starting squad and run-over.
- **Battle screen:** today's changes to the wave banner, ready poses, voice lines and result panel.
- **Battle rules (`game/combat/`):** no changes in main today (the battle-rule fixes are still in a helper's folder and get their own review).
- **Numbers in code:** no gameplay number written into a script by today's changes.

**Bottom line:** two small fixes first, both handed to the helper already working on the run's faults.

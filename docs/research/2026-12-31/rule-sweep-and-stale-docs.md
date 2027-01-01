# Rule sweep and stale docs (31 December)

> **Read this first.** No serious breach of the three main rules was found: no gameplay number loose in the battle rules, rules never touch screens, nothing of the game is git-ignored today.
> The weak spots are a checker that never looks at the run's rules, two rules copied into screens, and "PLACEHOLDER" text a player can read.
> Many docs are old; the table in Sweep 2 has ready-to-paste fixes.

Words used here: the **checker** is `tools/check_magic_numbers.sh`, a script that fails when a gameplay number is typed into code. The **rules** are the code that decides what happens (`game/combat/` for battles, `game/run/` for the run, the node-map mode with a shop). The **screens** are the code that only shows it. `# tune-ok` is a comment that tells the checker "this number is allowed". Line numbers are from the copy `/home/mustafa/gameboy-work/check`.

## Sweep 1: the three main rules

### Certain (ranked by harm)

| # | Where | What it does now | Fix |
|---|---|---|---|
| C1 | `tools/check_magic_numbers.sh` (the list of default folders) | The checker looks only at `game/combat`, `game/content_types` and `game/battle`. The run's rules in `game/run` (now the core mode: levels, gold, shop) are never checked. I pointed it there: 3 hits, none a real breach today. | Add `game/run` and `game/meta` to the default folders. Mark `game/run/run_state.gd:151` (`SAVE_VERSION := 5`, the save file's format number), `game/run/weapon_merge.gd:10` and `game/meta/meta_profile.gd:17` `# tune-ok`. |
| C2 | `game/run_ui/hub_board_view.gd:350` (`can_merge`) | The hub screen works out by itself whether one more copy of a hero would merge them into a stronger one. The real rule is in `game/run/run_team.gd:127` (`_merge_one`). Two copies of one rule can drift apart. | Move the question into the rules (`RunTeam` or `RunState`) and have the screen ask. |
| C3 | `game/run_ui/weapon_text.gd:31` (`values`) | The screen multiplies each weapon stat by the rank factor and rounds it. `game/run/run_state.gd:662` (`_apply_weapon`) does the same sum when the hero fights. | One function in the rules returns the bonus; both call it. |
| C4 | `content/moves/kiana_basic.tres`, `_light`, `_heavy`, `_ultimate`, `_assist` | Kiana is a hero you can pick, and her move text reads "PLACEHOLDER, not designed yet." A player sees it in the hero info panel (`game/ui/character_panel.gd:137`), the battle button tooltip (`game/battle/action_button.gd:167`) and the gallery. | Replace each with a plain sentence of what the move does today. Text only; her kit stays the owner's to design. (Liora and Ashbrand show the same kind of text, but they are placeholder heroes already due for removal.) |
| C5 | move and upgrade `description` texts under `content/` | Texts repeat numbers ("11%", "3 turns", "+10%", "four hits"). I compared the ones with numbers for Mash, Shirou, Liora, Ashbrand, the run upgrades and the hit counts: all match today. Nothing would notice if a number changed and its text did not. | Teach `game/content/content_validator.gd` to compare each number in a description with the move's own data, or build that part of the text from the data. |

### Worth a look (may be fine)

| Where | What it does | Why look |
|---|---|---|
| `game/run/character_shop.gd:30` | `for rarity in [1, 3]`: only two hero rarity levels exist, written into the code (marked `# tune-ok`; the validator also allows only 1 or 3). | A third rarity would need a code edit. |
| `game/battle/hero_card.gd:200` | The hero card decides "ultimate ready" from health and energy (the ultimate is the hero's big move). The rules have `can_ultimate` (`game/combat/battle_sim.gd:315`), which also checks that the battle is on and a target exists. | The card can light up when the rules would refuse. Ask the rules. |
| `game/battle/battle.gd:2978` and `:2991` | The screen multiplies the two advantage factors (class and type) that `sim.matchup` returns. | Have `matchup` return the combined factor. |
| `game/battle/battle.gd:315` to `340` and `:721` | Test switches in the battle screen set a unit's health or energy directly, to set up a picture. | Screens writing rule state; harmless while only test switches reach it. |
| `game/content_types/audio_map.gd:21`, `:23`, `:37`; `aura_emitter.gd:13` (and more) | Sound and look classes give fields real values in code (`duck_db = -12.0`, how much music drops under a big moment) marked `# tune-ok`. | A value that a `.tres` does not override is being tuned from code. |
| `.gitignore` | Nothing of the game is hidden today (checked with `git status --ignored`: only scratch work folders, the engine cache, `inbox/` and Python caches). But `build/`, `builds/`, `export/`, `exports/`, `reports/`, `*.zip` and `*.pck` match **anywhere**, so a model folder or zipped pack with such a name would be silently left out. `inbox/` originals exist only on this PC, by design. | Put `/` in front of the folder names (`/build/`, `/reports/`, ...) so they only mean the top folder. |
| `assets/characters/flame_reaver/flame_reaver_imported.res` | A game file that remembers a path under the ignored `reports/` folder. | Probably a harmless leftover; re-save it once. |

Passed: no node or scene-tree use in `game/combat` or `game/run`; the default checker run is clean (290 files, no numbers found).

### What to teach the checker
1. Check `game/run` and `game/meta` too (C1).
2. Accept a reason after the mark: today only a line ending exactly in `# tune-ok` is skipped, so `# tune-ok: why` still fails.
3. A validator check that numbers in descriptions match the data (C5).
4. It never looks at screens (`game/run_ui`, `game/ui`, `game/main`), which hold hundreds of layout numbers, so copied rules there (C2, C3) can only be caught by review.

## Sweep 2: docs that no longer tell the truth

| Doc and line | It says | True now | Paste this |
|---|---|---|---|
| `CLAUDE.md:94` | `tools/verify.sh` checks import, scripts, content, tests | It also checks the run, the boss, the roster and the magic numbers | `Every check: import, scripts, content, run, boss, roster, no numbers in code, tests. Run before saying anything is done` |
| `CLAUDE.md:74` | each `game/` subfolder has a `README.md` | `game/main`, `game/meta`, `game/gallery`, `game/animation_ui` have none | Add the four short READMEs, or: `(most subfolders have a README.md)` |
| `docs/STATE.md:5`, `:18-20` | Last updated 20 December; "In progress (other sessions, 2026-12-17)" | Much has happened since | `Last updated: 2026-12-31.` and delete the "In progress" section. (This file may hold the owner's unsaved edits: check before editing.) |
| `docs/STATE.md:24` | "Frozen; the owner hasn't played the run, back row or support zone." | Nothing is frozen (the file's own "Freeze" section says so) | `- **Rules:** turn order, skill points, energy, damage, statuses, layers and breaking, boss, back row, support zone, and the node-map run with player levels 1 to 10 (team of 3 to 12, bench of 15, buying XP).` |
| `docs/STATE.md:33` | Welt's light and heavy use copies of the basic's timing | Welt's heavy has its own effects and camera | Delete the line, or check the light and keep only that. |
| `docs/STATE.md:7` onward | No word of Acheron or Kafka | Both are real heroes with kits | `- 2026-12-31: Acheron and Kafka are real heroes with their own kits and are in the run's hero pool.` |
| `docs/roadmap.md:3`, `:5-7` | The work is the golden battle; new systems wait | Four lines side by side, nothing frozen | `> **Read this first.** Since 2026-12-30 four lines of work run side by side toward a demo: the run, more heroes, polish of Welt, Madara, Archer and Alice, and game polish. Nothing is frozen. The queue is docs/queue.md. The sections below are history.` |
| `docs/roadmap.md:23` | "Unfreeze the node-map run" | Unfrozen | `The run: balance bot, economy, deeper combat, friend trial` |
| `docs/roadmap.md:44` | Slot limits reach 5 front, 8 back, 3 support | 4 front, 10 back, 1 support; team limit 3 to 12 | `Permanent-buff and charging supports; run limits are 4 front, 10 back, 1 support, and player levels grow the team from 3 to 12` |
| `docs/roadmap.md:75-79` | "Rest: the 3 cards" | Node kinds are easy fight, hard fight, reward, boss | Delete "Rest: the 3 cards." and "Shop and rest cards" becomes `Shop cards`. |
| `docs/roadmap.md:102` | Four proof characters vexa, garrow, zephyra, orrin | Placeholders being removed (queue row R11) | Delete the sentence when R11 is done. |
| `docs/architecture.md:29` | "capsules now, real characters later" | Real models are in | `Visuals can be swapped (models and skins) without touching rules.` |
| `docs/architecture.md:36-46` table | No rows for `game/dev`, `main`, `meta`, `gallery`, `animation_ui` | They exist | Add `\| game/dev/README.md \| Test benches, not part of the game \|`, and rows for the others once they have READMEs. |
| `docs/testing.md:11-12` | The number check covers "combat code or data classes"; static checks list stops at content | Also the battle screen; `verify.sh` also runs the run, boss and roster checks | `tools/check_run.gd, check_boss.gd and check_roster.gd check the run, the boss and the roster. tools/check_magic_numbers.sh fails if game/combat, game/content_types or game/battle contain gameplay numbers.` |
| `docs/workflows.md:178` | Steps should read `content/animation_catalog/shared_clips.json` | No such file; the shared moves are in `content/shared_moves/` | `The stock and shared steps should also read the shared move library (content/shared_moves/catalog.tres).` |
| `CONTEXT.md:155` | The run is "added later" and starts with random starters | Built; you pick the starting squad, random only if none is picked | `The roguelike mode and the game's core: a path over a node map, with fights and a shop where the player buys and upgrades characters and a player level that grows the team. A run starts with three heroes, picked on the squad screen (random if none are picked).` |
| `CONTEXT.md` (after `:23`) | No entry for the run's bench, and "bench" is listed as a word to avoid for Back row | The run has a bench of 15 | `**Bench**: In a run, the 15 places that hold heroes you own but have not put on the team. Not the back row.` |
| `game/run/README.md:16` and `:30` | Run save is version 2, then version 3 | It is 5 (`SAVE_VERSION`) | `The run save is version 5 (older saves are discarded).` in both places |
| `game/run/README.md:38-46` "Planned" | Real models planned; ultimates only on your own turn; run layer "Undecided" | All built; an ultimate can be used at any time without using a turn | Replace the section with: `## Planned` / `- **More effects**: crit changes and action-value pushes, as new EffectData subclasses.` |
| `game/run_ui/README.md:31-41` | An old battle display layout, "Not done: only the acting hero in the scene, back-row cards, support zone, energy ring art" | All done | Delete from "The older text below" to the end of that list. |
| `game/run_ui/README.md` | Does not name `hub_hero_panel`, `run_difficulty`, `run_over`, `run_reward`, `run_screen`, `run_squad_pick`, `weapon_glyph` | They are the hub panel and the other run screens | `Other screens: run_difficulty (run length), run_squad_pick (starters), run_reward, run_over; hub_hero_panel and weapon_glyph are parts of the hub; run_screen is the shared base.` |
| `game/combat/README.md:18` | Enemy AI picks a random usable skill and target | Each enemy move has a weight and a target rule | `Enemy AI: picks a move by weight (EnemyMoveEntry) and a target by that move's rule (random hero or lowest health), through the seeded generator.` |
| `game/boot/README.md` | Start opens the battle scene, Quit exits | The menu asks "Golden battle or Endless waves", and has a Run button and more | `game/main/main_menu.tscn: Battle asks which battle (golden or endless waves), Run opens the node-map run, plus gallery, animations and options.` |
| `game/boot/README.md` (checker bullet) | Matches the checker today | Will change with C1 | Add `game/run/` and `game/meta/` when C1 is done. |
| `game/content_types/README.md:7` | No data class holds a real default number | Several do (crit -1 meaning "use the global", multipliers 1.0, sound and look values) | `Gameplay values are set in content/; some fields have a neutral default (1.0, -1) or a look and sound default marked # tune-ok.` |
| `game/content_types/README.md:12` | Move kinds are BASIC, LIGHT, HEAVY, ULTIMATE | Also ASSIST, SUPPORT, SIGNATURE | `kind (BASIC, LIGHT, HEAVY, ULTIMATE, ASSIST, SUPPORT, SIGNATURE)` |
| `.claude/skills/content-authoring/SKILL.md:18`, `:28-37` | Moves live in `content/skills/` as `SkillData`, kinds BASIC, SKILL, ULTIMATE | `content/moves/`, class `MoveData`, kinds as above; the single-pick field is `pick` | `\| content/moves/ \| Moves (hero and enemy) \| MoveData \|` and `## Add a move: in content/moves/, a new MoveData saved as <owner>_<name>.tres. Set id, display_name, description, kind (BASIC, LIGHT, HEAVY, ULTIMATE, ASSIST, SUPPORT or SIGNATURE) and pick.` |
| same skill, "Add a character" | Three skills: `basic`, `skill`, `ultimate` | Four: `basic`, `light`, `heavy`, `ultimate`, plus assist/support where used | `Make its moves and at least one skin first ... drag the moves into basic, light, heavy and ultimate.` |
| same skill, "Add an enemy" | "one or more skills", target rules like SINGLE_ENEMY | `moves` is a list of `EnemyMoveEntry` (move, weight, RANDOM_HERO or LOWEST_HP_HERO) | `stats, a moves list (each entry: a move, a weight and whom it aims at) and a skin.` |
| `game/battle/README.md:20` | `turn_entry.tscn` | Only `turn_entry.gd` exists | `turn_entry.gd (one box of the turn-order strip)` |

Also checked: every script in the `CLAUDE.md` commands table exists; every `--flag` named in `.claude/skills/` that belongs to this repo exists. Not checked line by line: `docs/testing.md` after its first parts, `game/battle/README.md` and `game/ui/README.md` beyond file names (many newer files are not mentioned: `game/battle` 44, `game/ui` 10, `game/dev` 3 benches).

## Queue rows to add

| Item | State | Model | Needs |
|---|---|---|---|
| F12 The no-numbers check also covers the run's rules | READY | Sonnet | done when: `tools/check_magic_numbers.sh` checks `game/run` and `game/meta`, accepts `# tune-ok: why`, and passes. Details: `docs/research/2026-12-31/rule-sweep-and-stale-docs.md`, C1 |
| R15 The hub asks the run's rules about merging and weapon bonuses | READY | Sonnet | after R13 (same screens). Done when: `can_merge` and the weapon stat sum live only in `game/run`, with a test. C2 and C3 in the same file |
| P12 No "PLACEHOLDER" text on anything the player can read | READY | Haiku | done when: Kiana's move texts say what the moves do; text only, no kit design. C4 |
| F13 The content check compares numbers in descriptions with the data | READY, after the demo | Sonnet | done when: changing a duration without its text makes the check fail. C5 |
| L46 Fix the stale docs and skill listed in the rule sweep | READY | Sonnet | with L27 (which already covers `docs/STATE.md`); the Sweep 2 table has the sentences |

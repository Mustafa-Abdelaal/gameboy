# Audit of the shape of the code under `game/` (31 December 2026)

> **Read this first.** This checks whether the code still follows its own rule: battle rules apart from the battle screen, run rules apart from run screens, all gameplay data in `content/`.
> **Verdict:** the rules side is clean (no rules file touches the screen tree), but the battle screen's main script is 3,765 lines with one 304-line function, and the data classes point back at screen classes, so nothing can be loaded or tested small.
> **Next step:** split `game/battle/battle.gd` along the section banners it already has, starting with the practice mode and the debug switches (item 1).

Words used below, once:
- **Rules side**: `game/combat/` and `game/run/`. Plain script classes that work out what happens. They never draw anything.
- **Screen side**: `game/battle/`, `game/run_ui/`, `game/ui/`. They show what the rules side decided.
- **Node**: one object in a Godot scene (a model, a label, a camera). The rules side must not use any.
- **Autoload**: a script Godot loads once at start and makes reachable from everywhere by name.
- **Data class**: a script under `game/content_types/` that describes the fields of a `.tres` data file.

How this was made: a Python script counted the text of the 400 `.gd` files under `game/` (65,901 lines). Then a few spots were read. I had about 12 minutes and the disk was very slow, so several parts are measured but not read. Each is marked "not checked".

---

## 1. What was measured

### The twenty biggest scripts (lines)

| Lines | File |
|---|---|
| 3765 | `game/battle/battle.gd` |
| 2521 | `game/battle/combatant_view.gd` |
| 1725 | `game/battle/effects_player.gd` |
| 1530 | `game/content/content_validator.gd` |
| 1516 | `game/battle/cue_player.gd` |
| 1226 | `game/combat/battle_sim.gd` |
| 910 | `game/battle/camera_director.gd` |
| 812 | `game/main/team_select.gd` |
| 785 | `game/audio/audio_hub.gd` |
| 781 | `game/run/run_state.gd` |
| 719 | `game/battle/fx_schedule_player.gd` |
| 713 | `game/gallery/hero_page.gd` |
| 656 | `game/run_ui/team_hub.gd` |
| 650 | `game/ui/menu_place.gd` |
| 646 | `game/battle/madara_fire_tsunami.gd` |
| 645 | `game/battle/battle_hud.gd` |
| 557 | `game/run_ui/hub_board_view.gd` |
| 543 | `game/battle/face_player.gd` |
| 532 | `game/boot/screenshot_tool.gd` |
| 515 | `game/battle/tuning_panel.gd` |

### Functions longer than 80 lines (19 found)

| Lines | Where | Function |
|---|---|---|
| 304 | `game/battle/battle.gd:1827` | `_present(ev)`: plays one battle event on screen |
| 188 | `game/battle/hero_card.gd:198` | `_refresh()` |
| 173 | `game/content/content_validator.gd:19` | `validate(resources)` |
| 159 | `game/ui/roster_grid.gd:197` | `_on_focused(hero)` |
| 137 | `game/content_types/move_timeline.gd:143` | `_validate_bodies(out)` |
| 135 | `game/gallery/hero_page.gd:580` | `_hover_sound()` (likely the last function in the file with other code after it; not checked) |
| 131 | `game/battle/cue_player.gd:627` | `_fire(cue, ev, idx)` |
| 114 | `game/battle/boss_hud.gd:32` | `setup(...)` |
| 109 | `game/battle/battle.gd:1138` | `_start_wave()` |
| 107 | `game/ui/ui_style.gd:179` | `get_style()` |
| 100 | `game/boot/screenshot_tool.gd:407` | `_run_clip(args)` |
| 99 | `game/battle/shader_warmup.gd:34` | `run(battle)` |
| 90 | `game/content/content_validator.gd:1040` | `_check_character(...)` |
| 90 | `game/battle/move_watch_probe.gd:41` | `run(...)` |
| 87 | `game/ui/filter_chips.gd:227`, `game/battle/ult_watch_probe.gd:24`, `game/battle/battle.gd:173` (`_ready`) | |
| 83 | `game/content_types/workshop_look.gd:227`, `game/battle/fx_schedule_player.gd:261` | |

### Who depends on whom

Each cell is how many scripts in the row's folder name a class from the column's folder. The ones that break the intended direction are in **bold**.

| Folder | combat | battle | run | run_ui | content | content_types | ui |
|---|---|---|---|---|---|---|---|
| `combat` (rules) | - | **1** | 0 | 0 | 1 | 47 | 0 |
| `run` (rules) | 7 | 0 | - | 0 | 4 | 37 | 0 (but 1 to `main`) |
| `battle` (screen) | 43 | - | 19 | 2 | 3 | 303 | 28 |
| `run_ui` (screen) | 1 | 3 | 44 | - | 0 | 35 | 46 |
| `content_types` (data classes) | **21** | **71** | 2 | 0 | 3 | - | 6 |
| `content` (loader) | 0 | **3** | 0 | 0 | - | 113 | 1 |
| `ui` | 0 | 9 | 6 | 1 | 0 | 42 | - |

### Autoloads (from `project.godot`, read only)

| Name | Script | Who uses it |
|---|---|---|
| `Content` | `res://game/content/content.gd` | battle 46 uses, run_ui 28, main 22, ui 7, gallery 5, content_types 4, content 3, dev 3, animation_ui 2, boot 2, run 1. **combat: 0** (good) |
| `ScreenshotTool` | `res://game/boot/screenshot_tool.gd` | nobody calls it by name; it runs by itself from command-line switches |

---

## 2. Findings, ranked by gain

### Item 1. `battle.gd` is too big to change safely: split it along its own banners

**Evidence.** 3,765 lines, 220 functions, one script. Every hero job and most bug fixes open this file, and two helpers changing it at once collide when their work is joined. The file already marks its own parts with banner comments:

| Lines | Banner in the file | About |
|---|---|---|
| 1 to 639 | (none) | start-up and command-line debug switches |
| 640 to 1410 | `# --- Rehearsal mode (spec 07 job 2) ---` | practice mode, then wave start (`_start_wave` at 1138) |
| 1411 to 1651 | `# --- Building the stage ---` | 240 lines |
| 1652 to 2870 | `# --- Playing events back ---` | 1,219 lines, holds the 304-line `_present` |
| 2871 to 3003 | `# --- The 2D HUD ---` | 133 lines |
| 3004 to 3251 | `# --- The player's choice ---` | 248 lines |
| 3252 to 3289 | `# --- Replacement ---` | 38 lines |
| 3290 to 3566 | `# --- Screens and helpers ---` | 277 lines |
| 3567 to 3765 | `# --- HSR-style staging ... ---` | 199 lines |

**The change, one helper per step, no behaviour change in any of them.** Each step moves functions as they are into a new script in `game/battle/` that holds a reference back to the battle scene, the same pattern `shader_warmup.gd:34` (`func run(battle: Node)`) already uses.
1. Debug switches (lines about 300 to 460: `--bossphase=`, `--endnow=`, `--enemyhp=`, the telegraph preview) into `game/battle/battle_debug_args.gd`. About 300 lines. Lowest risk: only runs when a switch is passed.
2. Rehearsal mode (640 to about 1137) into `game/battle/battle_rehearsal.gd`. About 500 lines. Low risk: it is one mode.
3. The staging block at the end (3567 to 3765) into `game/battle/actor_staging.gd`. About 200 lines.
4. "The player's choice" plus "Replacement" (3004 to 3289) into `game/battle/battle_input.gd`. About 290 lines. Medium risk: input order matters.
5. `_present` (1827 to 2130): turn its one big `match ev.type:` (line 1831) into one small function per event type, still inside `battle.gd`. Then, as a separate step, move those functions into `game/battle/event_presenter.gd`. Medium risk: this is the heart of playback.

**Size.** Steps 1 to 3 small, steps 4 and 5 medium. **Risk.** Low to medium; the danger is a moved function that still reads a private variable of `battle.gd`. **Needs Godot to check:** yes.
**Done-check.** `battle.gd` under 2,000 lines after steps 1 to 4; no function over 80 lines in it after step 5; `tests/` for the battle scene pass with no `SCRIPT ERROR` in the log; one filmed battle looks the same before and after.

I did not read sections 1411 to 3566 line by line, so the exact cut lines are the banners, not verified function by function.

### Item 2. The screen writes straight into the rules' state (debug and practice code)

The rule is that the screen "never works out gameplay". These lines in `game/battle/battle.gd` set the rules' numbers directly:

- `battle.gd:315` `unit.hp = int(unit.max_hp * enemy.phases[n - 1].hp_threshold / 100.0) + 1  # tune-ok` and `:316` `unit.phases_started = n - 1` (the `--bossphase=` switch)
- `battle.gd:336` `sim.party[i].hp = 0` and `:338` `unit.hp = 1` (the `--endnow=` switch)
- `battle.gd:371` `unit.hp = arg.trim_prefix("--enemyhp=").to_int()`
- `battle.gd:427` `var threshold := int(_boss.max_hp * 0.12)  # tune-ok` and `:449` `hit.amount = int(threshold * 0.6)  # tune-ok`: the screen builds fake battle events with its own numbers (0.12 and 0.6 are written in code)
- `battle.gd:669-673` copies an enemy and overwrites `max_hp`, `attack`, `speed`, `moves`, `phases` for practice mode
- `battle.gd:721` `actor.energy = actor.max_energy` (practice: force the ultimate ready)

**Why it matters.** None of this runs in a normal battle, so players are not affected. But it is the reason a rules change can break a capture script without any test noticing, and it is 400-odd lines of rules knowledge living in the screen.
**The change.** Add a small rules-side class `game/combat/battle_debug.gd` with named functions (`set_boss_phase(sim, n)`, `end_now(sim, living)`, `fill_energy(unit)`, `practice_enemy(real, dummy)`), tested without a screen. `battle.gd` calls them. Do it in the same job as item 1 step 1 and 2.
**Size.** Small. **Risk.** Low. **Needs Godot:** yes (tests). **Done-check.** A search of `game/battle/` for `\.hp = `, `\.energy = `, `\.max_hp = ` finds nothing.

### Item 3. Data classes point back at screen classes, so loading data loads the screen

**Evidence.** 71 scripts under `game/content_types/` name a class from `game/battle/` (most named: `TracedWeapons` 4 files, `CameraDirector` 4, `CuePlayer` 4, `CameraPose` 3, `CreatureProp` 3, `FacePlayer` 3, `FlashLimiter` 3, `SceneFx` 3) and 21 name a class from `game/combat/`. The loader does too (`game/content/` names 3 battle classes). And the rules side has one line that reaches into the screen folder:

- `game/combat/effect_context.gd:183` `ev.hit_tier = AnimationResolver.tier_for(move.impact if move != null else 0, target.poise, hit_bands)`; `AnimationResolver` lives in `game/battle/animation_resolver.gd`.

**Why it matters.** In Godot, a script that names another class makes that class load too. So a headless rules test that loads one character file drags in camera, effects and face scripts. That is load time on every test and every helper run, and it is why "rules can be tested in milliseconds" (the promise in `docs/architecture.md`) is no longer quite true.
**The change.** (a) Move the pure function `tier_for` out of the screen class into `game/combat/` (or into the `HitTierBands` data class it reads) and let `AnimationResolver` call it. Small, low risk. (b) For the 71 files: I did not read them, so I do not know how many are real needs (a validate function calling a screen helper) and how many are only a constant or an enum (a named list of choices). The usual fix is to move the shared enum or helper down into `game/content_types/`. First job: a list of the 71 with the exact line each, sorted by class. Small. The moves themselves: medium.
**Needs Godot:** yes. **Done-check.** The dependency script (kept at the scratch path in "Not checked" below; worth copying into `tools/`) reports `combat -> battle: 0` and `content_types -> battle` falling at each step.

### Item 4. Everything is loaded up front by `load_all()`

**Evidence.** `game/content/content_registry.gd:40` `func load_all(cache_mode ...)` walks every file under `res://content` and at line 47 calls `ResourceLoader.load(path, "", cache_mode)` on each. `Content` is an autoload, so this happens at every start of the game, every test run and every capture. Because of item 3 each loaded file can pull in screen scripts, models and textures it refers to.
**Not checked:** how many `.tres` files there are, how long the load takes, and whether a file's id always equals its file name (my counting script hung on the slow disk and I stopped it).
**A lazy-loading design** (lazy = load a file the first time someone asks for it):
1. At start, only list the paths (`ResourceLoader.list_directory`, already used at line 342) and build a table "type folder + file name -> path". No file is opened.
2. `find(type, id)` (line 106) loads that one file on first use and keeps it.
3. `all_of(type)` (line 111) loads just that type's folder on first use.
4. `load_all()` stays for the content check and for `reload()` (line 66), which do need everything.
5. This only works if id and type can be known from the path. If they cannot, write a small index file at import time (one line per file: type, id, path) and have the content check fail when it is stale.
**Size.** Medium. **Risk.** Medium: code that expects "everything is already loaded" (lists of all heroes in menus) must go through `all_of`. **Needs Godot:** yes. **Done-check.** A rules test that needs three files opens three files (count the loads with a counter in the registry); start-up time of a headless run measured before and after.
Do item 3(a) first; lazy loading gains little while one file drags in half the screen.

### Item 5. Code that is specific to one hero

**Evidence.** Hero names written inside scripts are rare, which is good: outside `game/dev/` (test benches) the name scan found only `game/battle/shader_warmup.gd` (1), `game/main/main_menu.gd` (1), `game/content_types/attributes.gd` (2), `game/content_types/attribute_icon.gd` (1), `game/content_types/shared_move.gd` (1). I did not read those lines; some may be comments or examples.
The clear case is a whole file: `game/battle/madara_fire_tsunami.gd`, 646 lines for one move of one hero, with look numbers written in code and waved through by the `# tune-ok` marker (for example `:161 light.omni_range = _look.debris_width * 0.75  # tune-ok`, `:549 var up: float = 1.5 + float(r["up"]) * 0.75  # tune-ok`).
**Why it matters.** If each showpiece move gets its own 600-line script, every new hero costs a new script and nobody can reuse it.
**The change.** Not a rewrite now. Rule for new work: a move's effect is built from the shared layer players (`scene_fx.gd`, `fx_schedule_player.gd`, `fx_debris.gd`) plus data; a hero-named script needs a reason written at its top. Then one job: list what the fire wave does that the shared players cannot, and add those as layer kinds.
**Size.** Rule: small. Folding the fire wave in: large. **Risk.** High for the fold-in (the owner likes the look; leave it). **Done-check.** No new file under `game/battle/` named after a hero.

**A related number.** The marker `# tune-ok` (it tells the magic-number check "this number is fine here") appears on roughly 230 lines in `game/battle/` and `game/run_ui/`; `effects_player.gd` alone has about 90. Most are harmless geometry (`* 0.5` for "half"). But `battle.gd:427` and `:449` show the marker also covers gameplay-like numbers. A cheap fix: the check lists every new `tune-ok` in a diff so the coordinator sees them. Small, no Godot needed.

### Item 6. Every new event type and every new cue kind means editing a long `match`

**Evidence.** A `match` is a list of "if it is this kind, do that". These are the ones a new status, event or effect kind forces someone to edit: `battle.gd:1831 match ev.type:` (inside the 304-line `_present`), `battle_tally.gd:26`, `status_chips.gd:29`, `ultimate_pace.gd:28` (all on event type, so one new event type means four files), `cue_player.gd:639`, `:1311`, `:1369` (three on cue kind in one file), `camera_director.gd:807`, `:861`, `face_player.gd:180`, `:192`, `:252`, `scene_fx_ramp.gd:36`, `:84`, `effects_player.gd:163`.
On the rules side, `game/combat/active_status.gd:53` uses `"kind": ContentRegistry.type_name_of(effect)`, which is the data-driven way (the kind comes from the data class, not from a list in code). Good.
**The change.** For the event type: a table "event type -> function" built once in `battle.gd`, so a new event adds one line and one function (this falls out of item 1 step 5). For `cue_player.gd`: one table for its three matches so a new cue kind is added in one place. I did not read the bodies, so I cannot say which matches already share a kind list.
**Size.** Small each. **Risk.** Low. **Needs Godot:** yes. **Done-check.** Adding a made-up event type in a test needs an edit in one place only.

### Item 7. Battles are started in five places

**Evidence.** `BattleSim.new(` appears at:
- `game/combat/battle_sim.gd:113` (built from the sandbox config: the test battle)
- `game/battle/battle.gd:653` (practice mode: `BattleSim.new([content.character(_rehearse_id)], enemies, content.balance(), seed_value)`)
- `game/run/run_state.gd:699` `BattleSim.new([], picks, balance, _rng.randi())`
- `game/run/endless_run.gd:129` `BattleSim.new([], picks, balance, rng.randi())` and `:156` `BattleSim.new([], encounter.enemies_of_wave(wave - 1), balance, rng.randi())`

`run_state.gd:699` and `endless_run.gd:129` are the same call with an empty party that is filled in afterwards. I did not read the lines after them, so I cannot say how much of the "fill in the party, weapons and upgrades" code is repeated; that is the first thing to read.
**The change.** One function on the rules side, for example `BattleSim.for_squad(squad, enemies, balance, seed)`, used by the run, endless mode and practice mode. A fix to how a squad enters a battle is then made once.
**Size.** Small to medium. **Risk.** Medium (run save and seeded random numbers: the order of `rng.randi()` calls must not change). **Needs Godot:** yes. **Done-check.** One `BattleSim.new(` outside `battle_sim.gd`; run tests give the same results with the same seed.

### Item 8. Other big files, after `battle.gd`

- `game/battle/combatant_view.gd` (2,521 lines): the on-screen fighter. Not read. Next after item 1: list its functions by prefix, as done above for `battle.gd`, and cut along model loading, clip playing, hit reactions, floor mark.
- `game/content/content_validator.gd` (1,530 lines, a 173-line `validate`): the content check. `CLAUDE.md` says every new data type adds its checks here, so it grows with every feature. Several data classes already carry their own `validate()` (`workshop_look.gd:227`, `move_timeline.gd:143`). Make that the rule: the validator only walks the files and calls each one's own `validate()`. Medium, low risk, and it removes one shared file that every helper edits.
- `game/battle/effects_player.gd` (1,725) and `cue_player.gd` (1,516): not read.

---

## 3. What is in good shape

- **No rules file touches a node.** A pattern search of `game/combat/` and `game/run/` for `extends Node`, `get_tree(`, `get_node(`, `add_child(`, `$Name` and preloads of screen scripts found nothing.
- **The rules side does not use the `Content` autoload** (`combat`: 0 uses, `run`: 1). Data is handed in, which keeps it testable.
- **`run` does not name any `run_ui` class**, and `combat` names only one screen class (item 3).
- **Hero names in code are rare** (item 5).

---

## 4. Suggested order

1. Item 1 steps 1 and 2 with item 2 (debug switches and practice mode out of `battle.gd`, state changes moved to the rules side). Two helpers, small.
2. Item 3(a) (one function moved) and the list for 3(b). One helper, small.
3. Item 1 step 5 with item 6 (split `_present`, event table). One helper, medium.
4. Item 7 (one way to start a battle). One helper.
5. Item 4 (lazy loading), after measuring the load time first.
6. Item 8 validator rule.

## Not checked

- **Dead code** (functions and files nothing calls): not done. My scan over `game/`, `tests/` and `tools/` hung on the slow disk and I stopped it. Nothing in this file claims any function is dead.
- **`.tscn` scene files**: not measured.
- **Duplicated logic between the test battle and the run's battles**: only the five `BattleSim.new(` sites were found; the code around them was not read.
- **`load_all()` cost**: number of content files, load time and how many tests call it were not measured. Lines 40 to 64 of `content_registry.gd` were located, not read in full.
- **The 71 data-class files that name screen classes, the 5 hero-name lines, the `match` bodies, `combatant_view.gd`, `effects_player.gd`, `cue_player.gd`, each `README.md` under `game/`**: counted or located, not read.
- **`run -> main` (1 script) and `ui -> battle` (9 scripts)**: seen in the table; a second search for `main` class names in `game/run/` found no code line, so that one is likely a comment or a word match. Not resolved.
- The dependency table counts class names appearing anywhere in a script, comments included, so small numbers can be overstated.
- Nothing was run in Godot, and no git command was used.
- The counting script is at `/tmp/claude-1000/s/814705318188/scratchpad/sprint/architecture/m.py` (a temporary folder; copy it into `tools/` if the table should be re-run after each split).

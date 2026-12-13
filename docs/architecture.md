# Architecture

Summary: the combat core (data types, content registry, battle simulation, events) is tested
headless, and the 3D battle scene plays its events back. M1 is playable.

## How the pieces fit

```
content/*.tres          the numbers and names (edit these to rebalance)
      |
      v
ContentRegistry         loads every file under res://content, indexed by type and id
(autoload `Content`)    reload() re-reads edited files while the game runs
      |
      v
BattleSim               the rules: turn order, skill points, energy, damage, healing, AI
(game/combat/)          plain classes, no nodes, one seeded random number generator
      |
      v
Array[BattleEvent]      "turn started", "used skill X", "dealt 120 damage (crit)", ...
      |
      v
battle scene            plays the events back as animations and numbers, one at a time
(game/battle/)          looks and timings from content/presentation/*.tres
```

## Exists now

### Data types (`game/content_types/`)
Custom Resources (a `.gd` class with `@export` fields; values saved as `.tres` in `content/`).
None of them hold a real default number: a missing value shows up as 0 and the validator complains.

| Type | What it is |
|---|---|
| `BalanceConfig` | Global tuning: skill-point start and cap, the turn-order constant, the defense constant, crit chance and multiplier, energy per hit taken, minimum damage |
| `MoveData` | One move: kind (BASIC, LIGHT, HEAVY, ULTIMATE), `pick` (NONE, OPPONENT, ALLY: at most one player pick), skill-point change, energy gain and cost, a list of effects (`hit_count()` is the most hits of any damage effect) |
| `EffectData` | Base class. Each effect has a `target` (PICKED, ALL_ENEMIES, ALL_ALLIES, CASTER) and a `timing` (PER_HIT, ONCE). Subclasses: `DamageEffect` (total multiplier, `hits`, optional `hit_weights`), `HealEffect`, `HealFromDamageEffect` (share of the hit's damage dealt), `EnergyEffect` |
| `CharacterData` | A hero: stats, `basic`, `light`, `heavy`, `ultimate`, optional `crit_chance` / `crit_damage` (negative = use BalanceConfig), skins |
| `SkinData` | Looks only: placeholder color, optional model scene, optional portrait. Never stats |
| `EnemyData` | An enemy: stats, `flat_damage_cut`, `moves` (list of `EnemyMoveEntry`: move, weight, target rule RANDOM_HERO or LOWEST_HP_HERO), one skin |
| `EncounterData` | The enemies of one fight |
| `SandboxConfig` | The test battle the scene loads: party, encounter, random seed |
| `BattlePresentationConfig` | Looks only: battle positions and spacing, camera, capsule size, tween and pause times, damage-number size and float time, colors. One file, `content/presentation/battle_presentation.tres` (id `battle`, `Content.registry.presentation()`) |

New kinds of effects are new `EffectData` subclasses that override `apply()` and `validate()`.
Moves just list them; no existing code changes.

**Statuses** (ticket 11, ADR 0002): `StatusEffect` (extends `EffectData`; id, name, good, duration,
max_stacks, needs_damage) has four subclasses: `StatChangeEffect`, `DamageOverTimeEffect`,
`ShieldEffect`, `TauntEffect`. Status files live in `content/statuses/`; a move lists one like any
effect. On a unit they are `ActiveStatus` objects in `Combatant.statuses`. `EffectContext.apply_status`
puts them on; `BattleSim` ticks damage over time at the start of a unit's turn and counts durations
down at the end of it. Stats read through `Combatant.effective_attack()` / `effective_defense()`.
More statuses: `StunEffect` (the holder loses its turns, `TURN_SKIPPED` amount 1), speed up or down
(`StatChangeEffect` with `Stat.SPEED`; `Combatant.rescale_wait` reorders the turn queue at once),
`HealOverTimeEffect` (heals `share` of max HP at turn start) and `CleanseEffect` (an `EffectData`, not a
status: removes bad statuses, `count` 0 = all). Their `.tres` files in `content/statuses/` are named
`placeholder_*` and used by placeholder moves (Liora light/heavy, Mire Gnawer gnaw, Hollow Sentinel
slam, Kiana heavy).

**Shield layers**: `EnemyData.shield_layers` (0 = none). Each hit removes one layer (`LAYER_LOST`) and
deals `BalanceConfig.layer_damage_multiplier` of its damage. Losing the last layer breaks the enemy
(`LAYERS_BROKEN`): for `break_turns` of its own turns it loses its turns (`TURN_SKIPPED` amount 2) and takes
`break_damage_multiplier` damage, then the layers refill (`LAYERS_REFILLED`). This is separate from the
boss telegraph break (ADR 0006). Shown as "Layers n/m" on the enemy bar.
Taunt is applied in `BattleSim.valid_targets_for`. A shield soaks inside `Combatant.soak()`.

### Content registry (`game/content/`)
- `ContentRegistry` (plain class): walks `res://content` with `ResourceLoader.list_directory`
  (works in exported builds, unlike `DirAccess`), loads every `.tres`/`.res`, and indexes it by
  type (the script's `class_name`) and `id`. Helpers: `character(id)`, `move(id)`, `skin(id)`,
  `enemy(id)`, `encounter(id)`, `balance()`, `sandbox()`, `find(type, id)`, `all_of(type)`.
- `reload()` reloads with `CACHE_MODE_IGNORE_DEEP`, so a file and everything it points at are
  read fresh from disk. The resources are new objects afterwards: fetch them again.
- Autoload `Content` (`game/content/content.gd`): one shared registry, loaded at startup.
  `Content.reload()` reloads and emits `reloaded` (meant for a debug hot-reload key).
- `ContentValidator`: the data checks (duplicate ids per type, empty ids, missing skills,
  skills with no effects, stats at or below 0, skin mistakes, empty encounters or party,
  impossible balance values). `tools/validate_content.gd` runs it in `tools/verify.sh`.

### The node-map run (`game/run/`, ticket: spec `docs/specs/02-run.md`)
Plain classes, no nodes; numbers in `content/run/run.tres` (`RunConfig`, `RunDifficulty`).
`RunMap.generate()` makes a seeded map of `RunNode`s (easy fight, hard fight, reward, boss). `RunState` owns
the run: gold, the position and the rules (`choose_node`, `start_battle`, `finish_battle`, `open_reward`),
plus the hub economy of spec `docs/specs/04-hub-and-shops.md`: `CharacterPool` (27 copies per character),
`CharacterShop` (5 offers drawn by rarity weight), `RunTeam` = `Bench` (10 slots) + `Board` (4 front, 4 back,
1 support) with move/swap and auto-merge (3 copies of a rank become one of the next rank, max rank 4).
`RunState.buy_offer` / `refresh_shop` / `move_hero` are what a hub screen calls. Run mode has its own base
stats per character (`RunCharacterRow` rows in `content/run/run.tres`: rarity 1 or 3, price, stats); the rank
bonus is applied in `RunState.make_combatant`, so the combat code is untouched. A reward node pays gold,
may open the item shop (flag only, spec 05) and boosts rarity-3 odds, both for the rest of the run. Heroes can be sold (`sell_hero`). The run save is
version 2 (older saves are discarded). API notes are in the header of `run_state.gd`;
`tools/check_run.gd` is the headless check (part of `verify.sh`).

Player profile (what is left of spec `docs/specs/03-meta.md`; the Shards, Collection shop, slots and buffs were removed on 2026-12-12 because there is no account progression yet): `MetaProfile` (`game/meta/`, plain class) holds only which difficulties were won (`wins`, so Short -> Normal -> Long unlock via `unlock_requires`) and the last picked squad. `RunSession.get_profile()` loads it from `user://profile.json` (`SaveStore.save_profile`); extra keys from old profiles are ignored. The characters offered on the squad pick screen (`run_squad_pick.gd`) are the fixed list `starting_roster` in `content/meta/meta.tres` (`MetaConfig`). `run_over.gd` records a win. Run save version is 5.

Screens (`game/run_ui/, built in code on a shared `RunScreen` base): difficulty pick, map, reward,
run over (the hub screen with shop and bench comes from spec 04). `RunSession` (static, memory only) holds the current `RunState`. Fight nodes load the normal
battle scene; when `RunSession.state` is set, `battle.gd` builds its sim with `run_state.start_battle()`,
calls `finish_battle(sim)` on the end, and its one end-screen button leads to the map or run-over screen.
`tools/smoke_run.sh` plays a whole run headless (`--runplay`, plus the battle's `--autoplay`).

### Weapons (`game/run/` rules; `game/run_ui/` and `game/battle/` screens, spec 05)
`WeaponData` (`content/weapons/*.tres`, one signature weapon per character, listed in `RunConfig.weapons`) has a class, rarity 1..3, flat stat bonuses, `normal_effects` (statuses) and a `signature_owner` plus `signature_move` (a `MoveData` of the new kind `SIGNATURE`). `CharacterData.weapon_class` says which class a hero is. In a run a hero may hold one `OwnedWeapon` (`OwnedHero.weapon`); the rest wait in the `WeaponBag` (cap from content). `WeaponMerge` merges three same-weapon same-rank copies (bag and held) into the next rank, a held copy surviving first. `WeaponShop` draws offers and drops by rarity weight (the reward-node boost counts for rarity 3); weapons use their own seeded random stream (`RunState._weapon_rng`, saved), so they never change the map or fights. `RunState.make_combatant` adds the stat bonuses times the rank factor, puts the normal effects (scaled by rank, class must match) on `Combatant.innate_statuses`, and appends the signature move to `Combatant.moves` for the owner. `BattleSim.adopt_party` turns innate statuses into permanent `ActiveStatus`es (`permanent = true`, never counts down). The signature move is a normal turn move, so `sim.available_actions()` and `usable_actions()` already list it; the battle scene has a fourth action button (`SignatureButton`, shown only for a hero who has a SIGNATURE move, same select/target flow). All numbers are in `content/run/run.tres` (weapon group). The run save is version 3 (older saves are discarded). Public calls: see the "Weapons" block at the top of `game/run/run_state.gd`.

**Weapon screens.** The hub top bar has a Weapons button that opens `WeaponModal` (`game/run_ui/weapon_modal.gd`): the bag as cards on the left, the heroes of board and bench on the right; click a weapon, then a hero to equip (each hero shows green "stats + effect", "stats only", or "signature move: X"); click a hero first to Unequip; Sell weapon shows the value. The shop window's "Item shop" tab (only when `item_shop_open`) shows the five weapon offers with price, refresh button and disabled reasons (`ShopModal._build_items`). `WeaponText` builds the words; `HubCard.make_text` is the text-only card. Hero cards on the bench, the 3D board name tags and the battle show the equipped weapon: `CombatantView.set_run_weapon(weapon, looks)` attaches a placeholder shape (boxes, cylinders, spheres from `content/presentation/weapon_looks.tres`, a `WeaponLookConfig` with one `WeaponClassLook` per class) with a `BoneAttachment3D` to the right-hand bone (`SkinData.hand_bone` first, then `fallback_hand_bones`; nothing is shown when the model or bone is missing) and hides the skin's own right-hand weapon meanwhile. The sim does not know about it. Screenshots: `--hubweapons` (demo hub with weapons), `--hubweaponmodal[=bag index]`, `--hubshop=items`.

### The hub screen (`game/run_ui/`, spec 04)

`RunTeamHub` (`team_hub.tscn`, `RunSession.MAP_SCENE` points at it) is where you stand between nodes: gold, nodes cleared and difficulty on top, a `RunMapView` strip (the old map screen's logic as a reusable component, click a reachable node to start it), a 3D board from a high camera (`HubBoardView`: 9 tiles, `CombatantView` models, name tags with rank pips), a bench of 10 `HubCard`s, a Sell button, and a `ShopModal` (5 offers, Refresh, disabled reasons, "Item shop" tab when `item_shop_open`). Click a character, then a slot, to move or swap (`RunState.move_hero`); merges flash "Merged!". All looks and sizes are in `content/presentation/hub_presentation.tres` (`HubPresentationConfig`, `Content.registry.hub_presentation()`). Saves through `RunSession.save()` at the hub and after shop actions. The old map screen was removed. Debug flags: `--hubdemo[=bench_count]` (seeded run), `--hubmerge`, `--hubselect=bench:N|board:N`, `--hubbuy=<offer>`, `--hubshop[=items]`; e.g. `tools/screenshot.sh out.png res://game/run_ui/team_hub.tscn 20 --hubdemo=5`. Drag and drop is not built (click-click only).

### Battle simulation (`game/combat/`)
- `Combatant`: one unit in a battle with its own copy of the stats (the data is never changed).
  `key` is unique per battle (e.g. `party_0_ashbrand`) so the scene can map units to models.
- `BattleSim`: the rules. Built from party, enemies, a `BalanceConfig` and a seed, or with
  `BattleSim.from_sandbox(sandbox, balance)`.
  - Turn order: each unit's action value starts at `action_value_base / speed`; the lowest acts,
    time moves forward by that amount, and the actor resets. Ties go to the party, then slot order.
  - Skill points are shared by the party (start and cap from `BalanceConfig`). A skill's
    `skill_point_change` is added on use; a skill that would go below 0 can't be used.
  - Energy: gained from each skill's `energy_gain` and from each hit taken; an ultimate needs
    `energy >= energy_cost` and spends it.
  - Damage: `attack x multiplier`, crit roll, then `x (1 - def / (def + defense_constant))`,
    rounded, at least `minimum_damage`.
  - Enemy AI: a random usable skill and a random valid target, through the seeded generator.
- `EffectContext`: what an effect gets while a skill resolves (caster, balance, random
  generator) plus `deal_damage()`, `heal()` and `change_energy()`, which apply the rules and
  record events. Every effect goes through these so the rules stay in one place.
- `BattleEvent`: one thing that happened. Types: `TURN_STARTED`, `ACTION_USED`, `DAMAGE_DEALT`
  (amount, crit flag, HP after), `HEALED`, `UNIT_DEFEATED`, `SKILL_POINTS_CHANGED`,
  `ENERGY_CHANGED`, `BATTLE_ENDED` (outcome), `TURN_SKIPPED` (the actor had no usable action
  and lost its turn, so bad data can never freeze a battle). `describe()` gives a one-line text form.

### The API the battle scene uses
```gdscript
var sim := BattleSim.from_sandbox(Content.registry.sandbox(), Content.registry.balance())
play(sim.start())                               # the first TURN_STARTED
# each turn:
sim.current_actor()                              # Combatant whose turn it is (null when over)
sim.is_player_turn()
sim.available_actions()                          # all the actor's skills, for buttons
sim.usable_actions() / sim.can_use(skill)        # which buttons are enabled
sim.valid_targets(skill)                         # for target selection
play(sim.perform(skill, target))                 # target ignored for ALL_* and SELF skills
play(sim.run_enemy_turn())                       # on enemy turns
play(sim.skip_turn())                            # hero turn with no usable action
sim.preview_turns(8)                             # the turn-order strip
sim.party, sim.enemies, sim.skill_points         # for HP bars and the skill-point display
sim.outcome                                      # ONGOING, VICTORY, DEFEAT
```
`perform()` returns an empty list and changes nothing when the action isn't allowed.
Every list of events ends with the next `TURN_STARTED` or with `BATTLE_ENDED`.
Equal action values (within a tiny float tolerance) go to the party first, then slot order.

### Battle scene: the presentation layer (`game/battle/`)
- `battle.tscn` / `battle.gd`: floor, light, a fixed camera looking across the arena (party
  on the left, enemies on the right), and the HUD. It builds a `BattleSim` from the sandbox and
  never calculates gameplay: buttons are enabled from `can_use()`, rings come from
  `valid_targets()`, the turn strip from `preview_turns()`, and HP, energy and skill points
  are updated from the values inside the events.
- The presentation queue: `_play(events)` awaits each event's animation before the next
  (`ACTION_USED` lunges toward the target, `DAMAGE_DEALT` flashes the target and floats a
  number, crits bigger, `HEALED` green numbers, `UNIT_DEFEATED` fades and sinks, the actor walks
  back before the next `TURN_STARTED`). Then it hands the turn to the player, to
  `run_enemy_turn()` after a pause, or to the autoplayer.
- `combatant_view.tscn`: one unit, keyed by `Combatant.key`. A capsule in the skin's
  `placeholder_color` with a visor showing its front, or the skin's `model_scene` when set.
  A ring under it for turn and target highlights, and a pick area for mouse clicks.
- `unit_status.tscn` (name, HP bar, energy bar, follows the unit on screen) and
  `turn_entry.tscn` (one box of the turn-order strip).
- Debug: F9 calls `Content.reload()` and restarts the battle. `--autoplay=<n>` (user arg)
  plays n actions by itself, sped up by `autoplay_time_scale`, then emits `autoplay_finished`.
  Restarts bump a generation counter so animations of the old battle stop.

### Hit marks (attack feedback timed by the clip)
- `ClipMarks` (`content/clip_marks/<character_id>.tres`, plus `_stock.tres` for `stock/...` clips):
  per clip name (as the skin uses it), the seconds from clip start where each blow lands, ascending,
  and `extra_hit_gap` for hits without a mark. Example:
  `marks = { "Sword_Attack": PackedFloat32Array(0.417) }`. Lookup: the character's file, then `_stock`
  (`Content.registry.clip_marks()`); F9 reload picks edits up. `validate_content.gd` checks ascending and >= 0
  (not the clip length: it would need the model).
- `ClipMarks.hit_times(marks, hits, clip_length, gap)` maps hits to marks: equal counts one to one, fewer
  hits use the first marks, extra hits are spread evenly between the last mark and the clip end.
- In `battle.gd`, `ACTION_USED` loads the marks of the clip that started (`_load_marks`). Each
  `DAMAGE_DEALT` of that move then waits until the attacker's `AnimationPlayer` reaches its mark
  (`_wait_for_mark`), and fires the whole feedback (`_damage_feedback`: number, bars, effect, sound, target
  flash and reaction) without awaiting it, so close marks do not slip. The attacker's clip freezes for the
  hit-stop too (`CombatantView.freeze_for_hit`), so later marks stay in step. The lunge lasts at most until
  mark 1. Clips without marks, enemies with procedural motion and party ultimates with a cinematic run
  the old timing.
- `tools/anim/detect_hits.sh <model> <clip> [--hits=N] [--write --character=<id>]` finds the marks
  (speed peak followed by a sharp stop of hands, feet and Muzzle, relative to the hips); check by eye.

### Also exists
- `game/main/main_menu.tscn`: Start opens the battle scene, Quit exits.
- `game/boot/screenshot_tool.gd`: an autoload that saves a screenshot when the game is started
  with `-- --screenshot=...`. With `--autoplay=<n>` it waits for the battle's autoplay first.
  It does nothing otherwise.
- `tools/check_magic_numbers.sh` (a `verify.sh` step): fails if `game/combat/`,
  `game/content_types/` or `game/battle/` contain number literals other than 0 and 1, unless
  the line ends with `# tune-ok`. Layout numbers live in the `.tscn` files.

## Planned
- **Real models and animations (M2)**: Mixamo characters as skin `model_scene`s, playing
  attack, hit and defeat animations from the same events.
- **Out-of-turn ultimates (M3)**: in the style the game is inspired by, an ultimate can be
  fired between turns. For now an ultimate is used on the hero's own turn and takes that turn.
- **More effects (M3)**: crit changes and action-value pushes, as new `EffectData` subclasses.
  Per-unit crit stats if wanted (crit is global in `BalanceConfig` now). Stun, speed, heal over time
  and cleanse are done (see Statuses).
- **Run layer (M5)**: encounters in a row, currency, shop, saving. Undecided.
- **Run save**: `RunState.to_dict()` / `from_dict(data, registry)` (plain JSON types, content by id), written by `RunSession.save()` through `SaveStore.save_run()` to `user://run_save.json`, a second file next to `save.cfg`. Saved on every map screen and reward node; deleted on run over or Abandon. Checked in `tools/check_run.gd`.

## Why split simulation and presentation
- Rules can be tested headless in milliseconds, without rendering.
- Visuals can be swapped (capsules now, real characters later, skins) without touching rules.
- A skin changes only the presentation side; gameplay comes from one definition per character.


## Character icons, info panel and gallery (`game/ui/`, `game/gallery/`)
- **Icons**: `tools/make_icons.sh [id ...]` (needs a display) renders each character's default
  skin, head and shoulders, into `assets/icons/<id>.png` (256x256, transparent) and imports
  them. `CharacterData.icon` points at the file; `CharacterIcon` (a Control) draws it, or a
  coloured square with the first letter when there is no icon or no model (so a fresh clone
  without the private models still works). Icons of private characters are git-ignored.
- **`PreviewStage`** (`game/ui/preview_stage.gd`): a small 3D set (model, fixed orthographic
  camera, light) for a SubViewport. Used by the icon tool (head shot) and the gallery (whole
  body, slow turntable, idle clip when the skin has one). Framing comes from the Head bone.
- **`CharacterPanel`** (`game/ui/character_panel.tscn`): icon, name, stats and every move with
  its text and hit count, all read from the CharacterData. Used by team select and the gallery.
- **Gallery** (`game/gallery/gallery.tscn`): main menu button "Characters". Grid of icons; the
  chosen one gets the turning 3D preview and the panel.

## Combat rules and queue (demo slice A)

- One hit: its weight share of the multiplier, crit roll (own roll per hit, crit numbers from
  the hero or BalanceConfig), percentage defense, the target's `flat_damage_cut`, round, minimum
  `minimum_damage` (0). Every hit is one `DAMAGE_DEALT` event with `hit_index`, also a 0 hit.
- If the picked target dies mid-move, the remaining hits go to a random living opponent
  (seeded rng) and a `HIT_RETARGETED` event is added; none left means the rest are lost.
- Enemy field: the first `BalanceConfig.enemy_field_size` enemies are in `sim.enemies`, the rest
  wait in `sim.enemy_queue`. After an action, a queued enemy replaces each defeated one
  (same `slot`, fresh action value, `ENEMY_ENTERED` event). Defeated enemies stay in `sim.enemies`.
- Action queue (`docs/adr/0005`): `sim.queue_move(move, target)` (current actor's turn move),
  `sim.queue_enemy_turn()`, `sim.queue_ultimate(hero, target = null)` (any time, does not end the
  turn, re-checked with `can_ultimate(hero)` at the front and dropped silently if invalid),
  `sim.resolve_next()` (one action's events), `sim.resolve_all()`. Convenience wrappers:
  `perform(move, target)`, `run_enemy_turn()`, `skip_turn()`. The queue holds at most
  `BalanceConfig.action_queue_max` actions. Turn moves are `usable_actions()` (not the ultimate);
  `valid_targets_for(actor, move)`, `ultimate_of(unit)`.

## Endless run (demo)

- `EndlessRun` (`game/run/endless_run.gd`, plain class): owns the squad `Combatant`s for the whole
  run, so HP, energy and upgrades carry over. `start_wave()` builds the next wave from the pool
  (weighted pick with the run's seeded generator, enemy HP and attack multiplied by the compounding
  growth), builds a `BattleSim` with it and gives it the squad through `BattleSim.adopt_party()`
  (skill points restart at the start value). `record_wave_result()` counts waves cleared and
  enemies defeated. `make_rewards()` returns `RewardCard`s (a heal, upgrades, one replaced by a
  revive if a hero is down); `apply_card()` applies one. The run ends when the squad is defeated.
- Data: `content/endless/endless.tres` (`EndlessConfig`: squad, wave size start/step/cap, growth,
  pool rows `EndlessPoolRow` {enemy, first_wave, weight}, reward settings) and one
  `SquadUpgradeData` per file in `content/upgrades/` (stat, percent or flat; picks stack).
  Registry: `endless()`, `upgrades()`. The validator checks both.
- The battle scene creates a run, shows the wave number and queued enemies (top right), shows a
  three-card overlay after each cleared wave, and an end screen (waves cleared, enemies defeated,
  Play again with a new seed). `--autoplay=<n>` counts actions over the whole run and auto-picks
  the first card.

## Screens and the squad handover (demo)

- Flow: main menu -> team select -> battle -> end screen (Play again / Change squad / Main menu).
- `RunSetup` (`game/run/run_setup.gd`, static variables only): the team select screen puts the chosen
  squad (standing order) and a new seed in it; `EndlessRun` and the battle read it. When it is empty
  (autoplay test, battle scene opened directly) they fall back to the squad and seed in
  `content/endless/endless.tres`. In memory; team select also saves the ids through `SaveStore`.
- Team select (`game/main/team_select.*`): one card per `CharacterData`, hover shows the move list,
  click picks or unpicks, the squad size is `EndlessConfig.squad_size`.
- Options (`game/main/options.*`): an overlay with fullscreen, window size (list in
  `content/options/options.tres`, `OptionsConfig`) and a controls list. Used by the main menu and the pause menu.
- Pause (`PauseMenu` in `battle.tscn`, script `game/main/pause_menu.gd`): Escape sets
  `get_tree().paused`; the menu has `process_mode` Always so it still works. Resume, Options, Give up
  (`EndlessRun.abandon()`, then the end screen with the result so far).
- Battle HUD (2026-12-12 rework, HSR style): `battle.gd` builds it in code (`_build_hud`) from `HudConfig`
  (`content/presentation/battle_hud.tres`, every size, color and time). Top-left `TurnRail` (sliding portraits, speed,
  big current actor); bottom-left `HeroCard`s (portrait with energy ring, `TrailBar` HP with a lagging damage trail,
  ULT pill with hotkey; back row above); bottom-right the hint, `SkillPips` and the `ActionButton` bar (icon, cost
  diamonds, hotkeys 1-4, Tab swaps, Q/W/E/R fire ultimates); `TargetMarks` brackets and a `TargetPlate` for the
  hovered or picked target. Arrow keys cycle targets, Enter confirms, Escape backs out of target mode (then pauses).
  The older text below describes the layout before this rework.
- Battle screen layout (HUD in `battle.tscn`): turn order is a vertical strip on the left edge; wave,
  waiting count and the "move total" (sum of all hits of the current move, held for
  `move_total_hold` seconds after the last hit) top right; the bottom bar has one `HeroCard`
  (`game/battle/hero_card.gd`: name, HP bar, energy bar, "ULT" and a color when full) per hero on the left,
  skill points as a big "7/10" in the middle, Basic / Light / Heavy in an arc on the right
  (each shows name, skill point change, hit count).
- Clicking a ready hero card calls `sim.queue_ultimate(hero)` at any moment. When the scene is idle it plays
  it at once; otherwise `_fire_queued()` plays it with `sim.resolve_next()` as soon as the events in progress
  (or the enemy-turn pause) finish. A card that is not full does nothing. Autoplay never clicks cards.
- Not done: only the acting hero in the scene, back-row cards, support zone, energy ring art.

## Models and animation clips

A skin's `model_scene` replaces the capsule. Heroes use `assets/characters/mannequin/hero_model.tscn` (the Quaternius mannequin from `UAL1_Standard.glb`, which carries the AnimationPlayer). `CombatantView._setup_model()` scales and turns the model (`model_scale`, `model_yaw_degrees`), tints a private copy of each mesh material with the skin color, and plays the idle clip. `battle.gd` calls `play_attack()`, `flash()` (which plays the hit clip on models) and `play_defeat()` at the same moments as the lunge, flash and defeat; each is a no-op or the old capsule behaviour when there is no AnimationPlayer. Clip names and blend time live in `content/presentation/battle_presentation.tres`. Godot drops the `_Loop` suffix from imported clip names (`Idle`, not `Idle_Loop`).

**Per-move clips.** `SkinData.move_anims` maps a move id to a list of clip names; the list index is the hit of the move (0 = action start, the last entry repeats). `battle.gd` passes the move id and hit index to `CombatantView.play_attack()`, which asks `SkinData.move_clip()` and plays that clip when the model has it; otherwise it plays the old attack or ultimate clip. Clip names with a library prefix (`custom/Kiana_Slash`) work. Skins can also hold a second weapon in the left hand (`offhand_weapon_scene`); weapons attach to `hand_r`/`RightHand` and `hand_l`/`LeftHand`, and the shot muzzle is the first held weapon's `Muzzle`.

## Back row (phase 2 chunk A, simulation only)
- `BattleSim.party` is the front row, `BattleSim.back_row` the back row (`Combatant.in_back_row`). Enemies only
  ever see the front row; `allies_of()` for a hero is the front row too. Defeat needs both rows empty of living heroes.
- Move kind `ASSIST` (`CharacterData.assist`). A back-row hero with an assist is on the timeline (`timeline_units()`)
  and its turn plays itself (`QueuedAction.Kind.ASSIST_TURN`, started by `run_enemy_turn()`/`run_auto_turn()`): no skill
  points, energy from the move, target = last attacked enemy else a random one (seeded), lowest HP% ally for heals.
  Afterwards its wait is multiplied by `BalanceConfig.assist_turn_delay_multiplier`. No assist = no turns.
- Swap: `queue_swap(back_hero)` on a front hero's turn (uses the turn, no skill points, fresh countdown for both).
- Replacement: when a front hero falls and a back hero lives, `needs_replacement()` is true, the queue stops resolving
  and `REPLACEMENT_NEEDED` is emitted; `queue_replacement(back_hero)` (goes to the front of the queue) answers it.

## Bosses (rules, and how the screen plays them)

The run's boss node uses one boss of `RunConfig.bosses` (the Hollow Tyrant, `content/enemies/hollow_tyrant.tres`, and the Time Eater, `content/enemies/time_eater.tres`). `RunState` picks it once in its constructor with its own rng seeded from `hash([seed, "boss"])`, so it never moves the run's main rng and a loaded save (which rebuilds from the seed) gets the same boss. The Time Eater's moves (`time_eater_*`), phase names and numbers are placeholders for the owner to tune. Data: `EnemyData.phases` (`BossPhase`: hp_threshold in percent, new move set, summons plus count, attack/speed/defense multipliers, heal share, shield status) and, on an `EnemyMoveEntry`, `telegraphed`, `break_threshold` (share of the boss's max HP) and `delay_turns`.
- Phases start inside `BattleSim._after_action`, right after the action that dropped the HP, in order (a big hit can start two). Summons use the free enemy slots and the normal `ENEMY_ENTERED`; `RunState` sets `sim.summon_scaler` so they get the layer scaling.
- A telegraphed move: the boss spends its turn marking a random living front-row hero, then fires on its next turn through the normal damage path (shield and taunt work; taunt wins over the mark). Damage that reaches the break threshold first cancels it. A marked hero who is no longer in the front row means the attack is skipped. A defeated marked hero is replaced by another random front-row hero.
- New `BattleEvent` types (fields in `battle_event.gd`):
  - `BOSS_PHASE_STARTED`: source = boss, amount = index in `EnemyData.phases`, value = threshold percent, `phase` = the BossPhase. Fires after the action that caused it; its summon (`ENEMY_ENTERED`), heal (`HEALED`) and shield (`STATUS_APPLIED`) events follow (their `move` is null).
  - `BOSS_TELEGRAPH`: source = boss, target = marked hero, move, amount = HP of damage that breaks it, value = boss turns until it fires. Sent again with a new target if the marked hero falls.
  - `BOSS_BREAK`: source = boss, move, amount = damage dealt since the telegraph, value = threshold in HP. The boss's next turn is a `TURN_SKIPPED`.
  - `FOLLOW_UP_TURN`: source = the hero whose own turn move landed the breaking hit. Sent right before that hero's extra `TURN_STARTED` (ADR 0006). Data: `follow_up_turns_per_break` and `follow_up_chain_limit` in `balance.tres` (0 = off); the notice text and time are in `vfx.tres` ("Follow-up turn" group). Breaks by an assist, a support skill or an ultimate give nothing.
  - A fired attack is a normal `ACTION_USED` plus damage events; a skipped one is `TURN_SKIPPED`.
- Check: `tools/check_boss.gd` (called by `tools/verify.sh`).
- On screen (`battle.gd`, `boss_hud.gd`, `effects_player.gd`; every number and text in the "Boss" groups of `vfx.tres`): `BossHud` is the wide HP bar at the top with tick marks at the phase thresholds (the boss's small tag keeps only its status chips), the telegraph banner ("DROWNING SLAM next turn!") with a break meter, and short notices. `BOSS_TELEGRAPH` adds a red pulsing aura and light on the boss and a red ring under the marked hero (a repeat moves the ring, the meter stays); `DAMAGE_DEALT`/`DOT_TICK` on the boss fill the meter; a fired `ACTION_USED` or a `TURN_SKIPPED` clears it ("Missed: ..." or "Stunned!"). `BOSS_BREAK`: shards, flash, ring (`named_effects[boss_break]`), "BROKEN!", stagger wobble. `BOSS_PHASE_STARTED`: the ultimate cinematic with the phase name in the phase's tint, then the skin's look for that phase. The skin has `body_scale` (size of the whole unit and its anchors), `phase_tints` and `phase_glow` (index 0 = opening). Summoned enemies pop in with dust (`_pop_in`).
- Preview: `tools/screenshot.sh out.png res://game/battle/battle.tscn <frames> --boss [--bossphase=<1|2>] [--bossfx=<telegraph|retarget|meter|break|miss|phase1|phase2>@<seconds, -1 = no freeze>]`. `--boss` starts a normal-length node-map run standing on the boss node (boss arena stage); `--bossphase=n` sets the boss's HP just above its n-th phase so the next hit starts it; `--bossfx` plays hand-made boss events through the real presentation.

## Support zone (phase 3 chunk A, simulation only)
- `BattleSim.support` holds supporters (`Combatant.in_support`). They take no turns, are never targeted and never count
  for defeat. Move kind `SUPPORT` (`CharacterData.support_skill`), either a permanent buff (`SupportBuff` effects, read by
  `_apply_support_buffs()` into `Combatant.support_*_share` and a max HP bonus) or a charging skill (`MoveData.charge_source`,
  `charge_per_event`, `charge_needed`). `_execute_move` ends with `_charge_supporters()`, which adds charge from the move's
  events and calls `_fire_support()` once per full bar (events `SUPPORT_CHARGED`, `SUPPORT_FIRED`). Support skills never charge.
- Details and the UI API: `docs/handoffs/2026-12-12-demo-build.md`. Rules: `docs/adr/0004-supporters-take-no-turns-and-charge-from-events.md`.

## Support zone on screen (phase 3 chunk B)
- `SupportCard` (`game/battle/support_card.gd`) is one card per supporter in the `SupportColumn` at the right edge of `battle.tscn`
  (no 3D model, never targeted, never in the turn strip). `battle.gd` feeds it from played-back events only: `SUPPORT_CHARGED` sets the bar
  and pops "+n", `SUPPORT_FIRED` flashes and drops the bar. The fire's own `ACTION_USED` and damage/heal events play like an assist
  (`_lunge` skips units without a view). The permanent buffs show as `SupportBuffLabel` ("Support: +10% attack").
- `SupportText` (`game/battle/support_text.gd`) builds every support text from the data (cards, team select, buff line). Look numbers are in
  the presentation config (`support_card_*`, `support_charge_color`, `support_flash_time`). Team select has a Support group saved as `squad/support_ids`.

## Back row on screen (phase 2 chunk C1)
`battle.gd` builds one view per front and back hero (`_home_for(unit)` gives the stand position from the unit's row and slot).
Keys stay fixed on a swap; on a SWAPPED event the two views `relocate()` to their new slots and `_layout_cards()` moves the cards
between the big row and the small back-row strip. Assist turns run through the same auto-turn path as enemy turns. `_play()` checks
`sim.needs_replacement()` after every batch of events: the replacement prompt (or, in autoplay, the first choice) answers it.
Swap is a mode (`_swap_mode`): the Swap button highlights living back heroes, a click, a card or Enter queues `queue_swap`.

## Statuses on screen (phase 2 chunk C2)
`StatusChips` (`game/battle/status_chips.gd`) is one row of chips; every `UnitStatus` tag and every `HeroCard` owns one. It keeps its own copy of
each status (stacks, turns, shield) and changes it only from events as `battle.gd` plays them (`_status_chips`), never from the live
`unit.status_list()`, because the sim runs ahead of the playback. New sim bits for that: event `STATUS_TICKED` (a status counted down but did
not expire) and `BattleEvent.pool` (shield pool when applied). Colors and sizes are in the presentation config; chip text and pop text are
`short_label` / `pop_text` on the status files. `UNIT_DEFEATED` clears the chips. Taunt needed no new code: rings, click picking, Enter and
autoplay already go through `sim.valid_targets()`.

Placeholder visuals: `game/battle/effects_player.gd` draws attack effects from `EffectStyle` resources (`content/presentation/styles/`); `placeholder_motion.gd` animates skeleton-less enemy models from `MotionStyle` resources; skins carry weapon scene, clip overrides and styles. Presentation only, driven by battle events.

**Anime VFX pass** (`content/presentation/vfx.tres`, type `VfxConfig`, referenced as `BattlePresentationConfig.vfx`; all numbers and colors are data, re-read on F9): every landed hit gets a star burst, an impact ring and, on heavy hits, crits and ultimates, a crossing slash and radial speed lines; camera shake scales with the share of max HP lost; crits add a yellow-white screen flash and a bigger damage-number pop. A hero's ultimate plays a short cinematic (`EffectsPlayer.ultimate_cinematic`, about 1 s): spotlight dim and speed lines from `game/battle/vfx_overlay.gdshader`, camera dolly toward the hero, a big burst and the hero name as a tilted banner. It is skipped under `--autoplay` and awaited inside `_present`, so event order is unchanged. Statuses: heal sparkles, a shield bubble (`vfx_bubble.gdshader`) that flashes on absorb, bleed drips and a red tick flash, attack/defense arrows, a taunt ring; each has a burst when applied and a light looping aura while it lasts (`status_applied` / `status_removed` / `clear_auras`). Hook for later boss moments: `EffectsPlayer.play_named_effect(id, position)` plays an `EffectStyle` registered in `VfxConfig.named_effects`. **Polish pass (2026-12-12)**: hits add a core flash, shards thrown away from the attacker (count by tier, `hit_shards_*`), a camera-facing ring and, on crits, a color-shifted burst plus a camera punch (`EffectsPlayer.camera_punch`: offset and field-of-view kick only, never the position). Melee swings get a ribbon trail and guns a muzzle flare plus a two-layer tracer (`vfx_trail.gdshader`). The ultimate charges first (aura, rising motes, closing rings), flashes and freezes on release, then the dim with colored lines; the cinematic zooms the field of view instead of moving the camera, so it works with the behind-the-hero camera. Heals, buffs and debuffs have soft motes and a climbing ring, shields a hex grid (`vfx_bubble.gdshader`), defeats a burst of shards and motes (`fx.defeat`), units a soft blob shadow (`fx.add_blob_shadow`), the environment a light glow (`fx.apply_glow`), and damage numbers stagger, arc and overshoot (`fx.animate_number`). Far targets get bigger billboards (`view_ref_distance`). All numbers: new groups in `vfx.tres`. Preview one effect: `tools/screenshot.sh out.png res://game/battle/battle.tscn 55 --vfx=<hit|heavy|crit|ult|heal|shield|shieldhit|bleed|bleedtick|atkup|defdown|taunt>@-1` (the frame count picks the moment; `@<seconds>` freezes the game, but frozen particles do not draw).

## Audio
`AudioHub` (`game/audio/audio_hub.gd`) is a node the first scene creates under the tree root (no autoload). It plays sound effects from a pool of players, loops music with a crossfade (chosen by the current scene), wires click/hover sounds onto every button, and owns the `Music` and `SFX` buses. What plays and how loud is data: `content/audio/audio.tres` (`AudioMap`). Battle sounds are triggered from `battle.gd` while it plays back events (the sim knows nothing about sound).

## Stages (battle environments)
A `StageData` file in `content/stages/` describes one environment: sky colours, ambient and sun light, fog, floor colour (plain or checker), a list of `StageProp` placeholder shapes (box, cylinder, sphere, cone, optionally glowing) and optional drifting particles. `StageBuilder` (`game/battle/stage_builder.gd`) builds it into nodes under a `Stage` node of the battle scene and sets the scene's environment and sun; the old flat look is kept as the fallback when no stage applies. `battle.gd` picks the stage per fight: endless mode cycles `EndlessConfig.stages` by wave, run mode picks `RunConfig.stages` by node id and uses `RunConfig.boss_stage` for the boss node. `--stage=<id>` on the command line forces one (for screenshots). Props stay behind and beside the battle positions so they never hide the units or the UI.

## Animation map (spec 06 part A)

Which clip a character plays is chosen by rules in data, not by code. Skin fields (`anim_*`, `move_anims`) and the generic aliases stay as the fallback.

- Types (`game/content_types/`): `AnimationCondition` (a `kind` name: delivery, hit_tier, attacker_size, move; unknown kinds never match, so new kinds do not break old files), `AnimationRule` (slot, `library/clip`, conditions, note; also the `SLOTS` list), `AnimationMap` (one per character, ordered rules), `AnimationInteractions` (pair rules, empty for now), `HitTierBands` (tier names and minimum weights).
- Content: `content/animation_map/<character_id>.tres`, `interactions.tres`, `hit_tiers.tres`. New fields: `MoveData.impact` and `MoveData.delivery`, `CharacterData.poise`, `EnemyData.poise` and `size_class`.
- **Pair idles (part C piece 3)**: `content/animation_map/interactions.tres` (type `AnimationInteractions`) has a hand-edited list `pair_idles` of `PairIdle` entries: `character_a`, `character_b` (character or enemy ids), `clip_a`, `clip_b` (`library/clip`, may be the same), `note`. In plain words: "while Kiana and Mira are both on the field and alive, Kiana plays `custom/DanceLeft` as her idle and Mira plays `custom/DanceRight`; when either is defeated or gone, the survivor goes back to her normal idle." The first pair that names a unit and whose partner is present wins. A clip the model lacks falls back to the normal idle. `battle.gd` `_refresh_pair_idles()` (after the wave is built, on each defeat, on each pop-in) works out who is present (alive, with a view, any row, enemies too) with `AnimationResolver.pair_idle_clip()` and tells each view `set_pair_idle(clip)` in one frame. It never overrides attack or hit clips. `validate()` and the content validator catch empty ids, a pair with itself, bad clip names, the same pair twice and unknown characters. No assign-screen UI. `rules` in the same file is unused for now.
- **Kill callbacks (part C piece 4)**: the same file has a list `kill_callbacks` of `KillCallback` entries: `killer` (character or enemy id, required), `victim` (id, empty = any target), `move_id` (empty = any move), `clip` (`library/clip`), `note`. In plain words: "when Kiana lands the killing blow on anyone with `ashbrand_basic`, she plays `custom/Taunt` once the victim has finished falling, then goes back to idle." The first matching entry wins (`AnimationResolver.kill_callback_clip()`). In `battle.gd`, `_present` for `UNIT_DEFEATED` waits for the victim's defeat, then `_play_kill_callback()` tells the killer's view `play_callback(clip)` and waits for it. Skipped when the kill has no move (damage over time), the killer is dead or has no view, or the model lacks the clip. The validator checks killer, clip name and that named ids exist.
- `AnimationResolver` (`game/battle/`, plain class): `resolve(map, slot, context)` returns the first matching rule's clip or an empty name; `tier_for(impact, poise, bands)`; `event_context(event)`.
- The sim puts `hit_tier`, `delivery` and `attacker_size` on DAMAGE_DEALT and on a killing hit's UNIT_DEFEATED (from `EffectContext.deal_damage`; the bands come from `BattleSim.hit_bands`).
- `CombatantView` asks the resolver first (idle at setup, attack slot by move kind, `hit`, `death`) and plays the clip only if the AnimationPlayer has it; otherwise the old lookup runs unchanged. Slots `support`, `assist`, `victory`, `block` exist in data but no battle code plays them yet.
- `AnimationMapStore` (`game/battle/`): `load_map` reads the player overlay (`user://animation_overlay/`) before the shipped map; `save_map(map, dev_mode)` writes to the shipped folder in developer mode, else the overlay. `developer_mode` lives in `user://save.cfg` (default on when run from the editor build). `Content.registry.animation_map(id)` uses it and is cleared by F9 reload.

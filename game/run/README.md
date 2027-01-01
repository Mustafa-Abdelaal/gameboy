# Run rules (game/run)

Moved from `docs/architecture.md` on 2026-12-13 (split by folder). Index: `docs/architecture.md`.

### The node-map run (`game/run/`, ticket: spec `docs/specs/02-run.md`)
Plain classes, no nodes; numbers in `content/run/run.tres` (`RunConfig`, `RunDifficulty`).
`RunMap.generate()` makes a seeded map of `RunNode`s (easy fight, hard fight, reward, boss). `RunState` owns
the run: gold, the position and the rules (`choose_node`, `start_battle`, `finish_battle`, `open_reward`),
plus the hub economy of spec `docs/specs/04-hub-and-shops.md`: `CharacterPool` (27 copies per character),
`CharacterShop` (5 offers drawn by rarity weight), `RunTeam` = `Bench` (15 slots) + `Board` (4 front, 10 back,
1 support; `RunTeam.limit` says how many may be filled, from the player level and the bonus slots in `RunState`) with move/swap and auto-merge (3 copies of a rank become one of the next rank, max rank 4).
`RunState.buy_offer` / `refresh_shop` / `move_hero` are what a hub screen calls. Run mode has its own base
stats per character (`RunCharacterRow` rows in `content/run/run.tres`: rarity 1 or 3, price, stats); the rank
bonus is applied in `RunState.make_combatant`, so the combat code is untouched. A reward node pays gold,
may open the item shop (flag only, spec 05) and boosts rarity-3 odds, both for the rest of the run. Heroes can be sold (`sell_hero`). The run save is
version 6 (`SAVE_VERSION` in `run_state.gd`; other versions are discarded). API notes are in the header of `run_state.gd`;
`tools/check_run.gd` is the headless check (part of `verify.sh`).

Player profile (what is left of spec `docs/specs/03-meta.md`; the Shards, Collection shop, slots and buffs were removed on 2026-12-12 because there is no account progression yet): `MetaProfile` (`game/meta/`, plain class) holds only which difficulties were won (`wins`, so Short -> Normal -> Long unlock via `unlock_requires`) and the last picked squad. `RunSession.get_profile()` loads it from `user://profile.json` (`SaveStore.save_profile`); extra keys from old profiles are ignored. The characters offered on the squad pick screen (`run_squad_pick.gd`) are the fixed list `starting_roster` in `content/meta/meta.tres` (`MetaConfig`). `RunState.ended` fires when the boss or the squad falls; `RunSession` then deletes the run save and records a win, whichever screen comes next (the battle result panel can lead straight to the menu). `run_over.gd` only shows the result, with New run and Main menu. Run save version is 6.

**Enemies grow along the run.** An enemy's health and attack in `RunState.start_battle` are its own numbers, times the steady growth per
stop (`hp_growth`, `attack_growth` in `RunConfig`), times the row of the run length's table for that stop
(`RunDifficulty.enemy_growth`, rows of `EnemyGrowthRow`; a row counts until the next one starts), times the hard fight or boss boost.
The boss reads the row's two `boss_` numbers, everything else the other two. The three lengths share the `grow_<stop>` rows in
`content/run/run.tres`; to tune one length alone, give it its own rows. Nothing of this is saved.

Screens (`game/run_ui/, built in code on a shared `RunScreen` base): difficulty pick, map, reward,
run over (the hub screen with shop and bench comes from spec 04). `RunSession` (static, memory only) holds the current `RunState`. Fight nodes load the normal
battle scene; when `RunSession.state` is set, `battle.gd` builds its sim with `run_state.start_battle()`,
calls `finish_battle(sim)` on the end, and its one end-screen button leads to the map or run-over screen.
`tools/smoke_run.sh` plays a whole run headless (`--runplay`, plus the battle's `--autoplay`).

### Weapons (`game/run/` rules; `game/run_ui/` and `game/battle/` screens, spec 05)
`WeaponData` (`content/weapons/*.tres`, one signature weapon per character, listed in `RunConfig.weapons`) has a class, rarity 1..3, flat stat bonuses, `normal_effects` (statuses) and a `signature_owner` plus `signature_move` (a `MoveData` of the new kind `SIGNATURE`). `CharacterData.weapon_class` says which class a hero is. In a run a hero may hold one `OwnedWeapon` (`OwnedHero.weapon`); the rest wait in the `WeaponBag` (cap from content). `WeaponMerge` merges three same-weapon same-rank copies (bag and held) into the next rank, a held copy surviving first. `WeaponShop` draws offers and drops by rarity weight (the reward-node boost counts for rarity 3); weapons use their own seeded random stream (`RunState._weapon_rng`, saved), so they never change the map or fights. `RunState.make_combatant` adds the stat bonuses times the rank factor, puts the normal effects (scaled by rank, class must match) on `Combatant.innate_statuses`, and appends the signature move to `Combatant.moves` for the owner. `BattleSim.adopt_party` turns innate statuses into permanent `ActiveStatus`es (`permanent = true`, never counts down). The signature move is a normal turn move, so `sim.available_actions()` and `usable_actions()` already list it; the battle scene has a fourth action button (`SignatureButton`, shown only for a hero who has a SIGNATURE move, same select/target flow). All numbers are in `content/run/run.tres` (weapon group). Public calls: see the "Weapons" block at the top of `game/run/run_state.gd`.

**Weapon screens.** The hub top bar has a Weapons button that opens `WeaponModal` (`game/run_ui/weapon_modal.gd`): the bag as cards on the left, the heroes of board and bench on the right; click a weapon, then a hero to equip (each hero shows green "stats + effect", "stats only", or "signature move: X"); click a hero first to Unequip; Sell weapon shows the value. The shop window's "Item shop" tab (only when `item_shop_open`) shows the five weapon offers with price, refresh button and disabled reasons (`ShopModal._build_items`). `WeaponText` builds the words; `HubCard.make_text` is the text-only card. Hero cards on the bench, the 3D board name tags and the battle show the equipped weapon: `CombatantView.set_run_weapon(weapon, looks)` attaches a placeholder shape (boxes, cylinders, spheres from `content/presentation/weapon_looks.tres`, a `WeaponLookConfig` with one `WeaponClassLook` per class) with a `BoneAttachment3D` to the right-hand bone (`SkinData.hand_bone` first, then `fallback_hand_bones`; nothing is shown when the model or bone is missing) and hides the skin's own right-hand weapon meanwhile. The sim does not know about it. Screenshots: `--hubweapons` (demo hub with weapons), `--hubweaponmodal[=bag index]`, `--hubshop=items`.

### The fixed fight (golden battle)
`EndlessRun.encounter` (an `EncounterData` with `waves` and `start_energy_share`) turns the endless runner into a fixed fight:
the waves in order, enemies as written (no growth), no reward cards, `BattleSim.adopt_party(..., keep_statuses = true)` from wave 2 so
heroes keep HP, energy and statuses, `is_over()` true after the last win. Wave 2 does not rebuild the stage. `--golden` (or
`RunSetup.fixed_encounter = &"golden"`) starts it from the battle scene. Tests: `tests/unit/run/test_fixed_encounter.gd`.

## Planned
- **Real models and animations (M2)**: Mixamo characters as skin `model_scene`s, playing
  attack, hit and defeat animations from the same events.
- **Out-of-turn ultimates (M3)**: in the style the game is inspired by, an ultimate can be
  fired between turns. For now an ultimate is used on the hero's own turn and takes that turn.
- **More effects (M3)**: crit changes and action-value pushes, as new `EffectData` subclasses.
  Per-unit crit stats if wanted (crit is global in `BalanceConfig` now). Stun, speed, heal over time
  and cleanse are done (see Statuses).
- **Run save**: `RunState.to_dict()` / `from_dict(data, registry)` (plain JSON types, content by id), written by `RunSession.save()` through `SaveStore.save_run()` to `user://run_save.json`, a second file next to `save.cfg`. Saved on every map screen and reward node; deleted on run over or Abandon. Checked in `tools/check_run.gd`.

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

# Run screens and hub (game/run_ui)

Moved from `docs/architecture.md` on 2026-12-13 (split by folder). Index: `docs/architecture.md`.

### The hub screen (`game/run_ui/`, spec 04)

`RunTeamHub` (`team_hub.tscn`, `RunSession.MAP_SCENE` points at it) is where you stand between nodes: gold, nodes cleared, difficulty and the `LevelBar` (player level, XP, team count) on top, a `RunMapView` strip (the old map screen's logic as a reusable component, click a reachable node to start it), a 3D board from a high camera (`HubBoardView`: one tile per place, the back row in two lines, `CombatantView` models, name tags with rank pips), a bench of 15 `HubCard`s, a Sell button (selling also by dropping a hero on the Shop button or with Backspace / gamepad X; a `SellModal` always asks first), and a `ShopModal` (5 `ShopCard` offers, one detail panel, Refresh, Buy XP, the reason on a dimmed card) and a `WeaponModal` (`WeaponCard` bag, heroes as faces with one mark and the stat change, drag or click to equip). Both windows and `ItemShopScreen` take keys and gamepad; `RarityCard` is their shared frame. Click a character, then a slot, or drag it there, to move or swap (`RunState.move_hero`); keys and gamepad do the same (bench cards and board tiles take focus). After a won fight a "FightReport" line says the gold, the weapon dropped and any lost to a full bag. Merges flash "Merged!" in the place of the hint line under the board, where it covers nothing. All looks and sizes are in `content/presentation/hub_presentation.tres` (`HubPresentationConfig`, `Content.registry.hub_presentation()`). Saves through `RunSession.save()` at the hub and after shop actions. The old map screen was removed. Debug flags: `--hubdemo[=bench_count]` (seeded run), `--hubmerge`, `--hubselect=bench:N|board:N`, `--hubbuy=<offer>`, `--hubshop[=items]`, `--hubreport` (the after-fight line); e.g. `tools/screenshot.sh out.png res://game/run_ui/team_hub.tscn 20 --hubdemo=5`.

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
  diamonds, hotkeys Q/E/R/F, Tab swaps, 1-4 on either number row or numpad call ultimates); `TargetMarks` brackets and a `TargetPlate` for the
  hovered or picked target. A move key or button picks the move, the same one again uses it; A/D, W/S or the arrows
  change the target, Space or Enter use it, Escape or right click go back to the basic (Escape then pauses). A called
  ultimate asks for its target when it reaches the front of the action queue.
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

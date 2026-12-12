class_name RunSession
extends RefCounted
## Memory-only link between the node-map run and its screens (saved by save() at every map screen and shop purchase).
## `state` is the current RunState, or null when no run is going (then the battle scene plays endless).
## `auto` is the headless smoke test (tools/smoke_run.sh): every screen then picks by itself.

const MENU_SCENE := "res://game/main/main_menu.tscn"
const DIFFICULTY_SCENE := "res://game/run_ui/run_difficulty.tscn"
const MAP_SCENE := "res://game/run_ui/run_map_screen.tscn"
const SHOP_SCENE := "res://game/run_ui/run_shop.tscn"
const REST_SCENE := "res://game/run_ui/run_rest.tscn"
const OVER_SCENE := "res://game/run_ui/run_over.tscn"
const BATTLE_SCENE := "res://game/battle/battle.tscn"
const HUB_SCENE := "res://game/run_ui/run_hub.tscn"
const SQUAD_SCENE := "res://game/run_ui/run_squad_pick.tscn"
const AUTO_ARG := "--runplay"

static var state: RunState
static var auto := false
## The permanent profile (see get_profile) and the difficulty chosen for the squad pick screen.
static var profile: MetaProfile
static var pending_difficulty: StringName = &"short"


## The permanent profile, loaded from its file on first use. Under the smoke test it is a fresh
## profile that is never saved.
static func get_profile() -> MetaProfile:
	if profile == null:
		var meta := Content.registry.meta()
		profile = MetaProfile.create(meta) if auto else MetaProfile.from_dict(SaveStore.load_profile(), meta, Content.registry)
	return profile


static func save_profile() -> void:
	if profile != null and not auto:
		SaveStore.save_profile(profile.to_dict())


static func clear() -> void:
	state = null


## `squad_ids`: the starting heroes chosen on the squad pick screen (empty = random from the roster).
static func start(difficulty_id: StringName, squad_ids: Array = []) -> void:
	var registry := Content.registry
	var config := registry.run_config()
	var roster: Array = config.roster.duplicate()
	var heroes: Array = []
	for id in squad_ids:
		var character := registry.character(StringName(str(id)))
		if character != null:
			heroes.append(character)
	var bonus := get_profile().bonus(registry.meta())
	state = RunState.new(config, registry.balance(), roster, registry.upgrades(), difficulty_id, randi(), bonus, heroes)
	if auto:  # smoke test: a stronger start so it gets past a few fights and sees shops
		state.gold = 500  # tune-ok
		for hero in state.owned:
			hero.star = state.config.max_star


## Writes the current run to the run save (not under the smoke test).
static func save() -> void:
	if state != null and not auto and not state.is_finished():
		SaveStore.save_run(state.to_dict())


## Loads the saved run into `state`. False (and the save is dropped) when it cannot be restored.
static func resume() -> bool:
	var data := SaveStore.load_run()
	state = RunState.from_dict(data, Content.registry) if not data.is_empty() else null
	if state == null:
		push_warning("Run save could not be restored (missing content or damaged file); discarded.")
		SaveStore.delete_run()
		return false
	return true


## The scene to show after resuming: the open shop, else the map.
static func resume_scene() -> String:
	return SHOP_SCENE if state.current() != null and state.is_open() else MAP_SCENE


static func read_args() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg == AUTO_ARG:
			auto = true
		elif arg == "--runsave" and state != null:  # screenshots: write the save of the --runstart run
			SaveStore.save_run(state.to_dict())
		elif arg.begins_with("--runstart=") and state == null:  # screenshots: --runstart=normal[:steps]
			var parts := arg.trim_prefix("--runstart=").split(":")
			start(StringName(parts[0]))
			for i in (int(parts[1]) if parts.size() > 1 else 0):
				state.choose_node(state.available_nodes()[0].id)
				state.finish_node()


## "Name ★★" for a squad list.
static func hero_text(hero: OwnedHero) -> String:
	return "%s %s" % [hero.data.display_name, "★".repeat(hero.star)]

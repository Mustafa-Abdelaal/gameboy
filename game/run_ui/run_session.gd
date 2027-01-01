class_name RunSession
extends RefCounted
## Memory-only link between the node-map run and its screens (saved by save() at the hub, after shop actions and at reward nodes).
## `state` is the current RunState, or null when no run is going (then the battle scene plays endless).
## `auto` is the headless smoke test (tools/smoke_run.sh): every screen then picks by itself.

const MENU_SCENE := "res://game/main/main_menu.tscn"
const DIFFICULTY_SCENE := "res://game/run_ui/run_difficulty.tscn"
## The run hub (battle.gd and the other screens call it MAP_SCENE): the screen you stand on between nodes.
const MAP_SCENE := "res://game/run_ui/team_hub.tscn"
const REWARD_SCENE := "res://game/run_ui/run_reward.tscn"
const ITEM_SHOP_SCENE := "res://game/run_ui/item_shop_screen.tscn"
const OVER_SCENE := "res://game/run_ui/run_over.tscn"
const BATTLE_SCENE := "res://game/battle/battle.tscn"
const SQUAD_SCENE := "res://game/run_ui/run_squad_pick.tscn"
const AUTO_ARG := "--runplay"

static var state: RunState
static var auto := false
## The permanent profile (see get_profile) and the difficulty chosen for the squad pick screen.
static var profile: MetaProfile
static var pending_difficulty: StringName = &"short"
## The reward node whose item shop was opened, so its Continue button no longer asks. -1 = none.
static var shop_seen_node := -1
## Tests set this to stand in for the command line in is_demo(); empty means the real one.
static var args_override := PackedStringArray()
## Why the saved run was just dropped, until a screen has shown it.
static var load_message := ""


## The permanent profile, loaded from its file on first use. Under the smoke test it is a fresh
## profile that is never saved.
static func get_profile() -> MetaProfile:
	if profile == null:
		profile = MetaProfile.new() if auto else MetaProfile.from_dict(SaveStore.load_profile())
	return profile


static func save_profile() -> void:
	if profile != null and not auto and not is_demo():
		SaveStore.save_profile(profile.to_dict())


## True when a screenshot/demo flag is on the command line: nothing is saved or deleted then (not the run, not the profile).
## `--runsave` is the one deliberate exception (it exists to write a save for screenshots of the menu's Continue button).
static func is_demo() -> bool:
	for arg in (OS.get_cmdline_user_args() if args_override.is_empty() else args_override):
		if arg == "--boss" or arg.begins_with("--hub") or arg.begins_with("--runstart=") or arg == "--rewardshop" or arg == "--fullsquad":
			return true
	return false


static func clear() -> void:
	state = null
	shop_seen_node = -1


## `squad_ids`: the starting heroes chosen on the squad pick screen (empty = random from the roster).
static func start(difficulty_id: StringName, squad_ids: Array = []) -> void:
	var registry := Content.registry
	var config := registry.run_config()
	var roster: Array = RosterGrid.offered(config.roster)
	var heroes: Array = []
	for id in squad_ids:
		var character := registry.character(StringName(str(id)))
		if character != null:
			heroes.append(character)
	state = RunState.new(config, registry.balance(), roster, registry.upgrades(), difficulty_id, randi(), heroes)
	state.ended.connect(_on_run_ended)
	shop_seen_node = -1
	if auto:  # smoke test: a stronger start so it gets past a few fights
		state.gold = 500  # tune-ok
		for hero in state.owned:
			hero.rank = state.config.max_rank


## Writes the current run to the run save (not under the smoke test).
static func save() -> void:
	if state != null and not auto and not is_demo() and not state.is_finished():
		SaveStore.save_run(state.to_dict())


## Loads the saved run into `state`. False (and the save is dropped) when it cannot be restored.
static func resume() -> bool:
	shop_seen_node = -1
	var data := SaveStore.load_run()
	state = RunState.from_dict(data, Content.registry) if not data.is_empty() else null
	if state == null:
		var why := RunState.load_error if not data.is_empty() else "the file is damaged"
		load_message = "Your saved run could not be loaded (%s), so it was removed and you need to start a new one." % why
		push_warning("Run save could not be restored (%s); discarded." % why)
		SaveStore.delete_run()
		var tree := Engine.get_main_loop() as SceneTree
		if not tree.scene_changed.is_connected(show_load_message):  # the menu loads again next
			tree.scene_changed.connect(show_load_message, CONNECT_ONE_SHOT)
		return false
	state.ended.connect(_on_run_ended)
	return true


## Says why the save was dropped, on `screen` (default: the screen just landed on).
static func show_load_message(screen: Node = null) -> void:
	if screen == null:
		screen = (Engine.get_main_loop() as SceneTree).current_scene
	if screen != null and not load_message.is_empty():
		ChoiceBox.ask(screen, load_message, ["OK"])
		load_message = ""


## At the moment a run ends, whichever screen is up: its save goes (so it is never offered as Continue,
## even when the battle's result panel leads straight to the menu) and a win unlocks the next difficulty.
static func _on_run_ended(won: bool, difficulty_id: StringName) -> void:
	if not auto and not is_demo():
		SaveStore.delete_run()
	if won:
		get_profile().record_win(difficulty_id)
		save_profile()


## The scene to show after resuming: an open reward node (or one whose item shop you are in), else the map.
static func resume_scene() -> String:
	return REWARD_SCENE if state.current() != null and (state.is_open() or state.item_shop_here()) else MAP_SCENE


static func read_args() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg == AUTO_ARG:
			auto = true
		elif arg.begins_with("--hubdemo") and state == null:  # screenshots: --hubdemo[=bench_count]
			start_demo(int(arg.trim_prefix("--hubdemo=")) if "=" in arg else 5, OS.get_cmdline_user_args().has("--hubmerge"))
		elif arg == "--hubweapons" and state == null:  # screenshots: the demo hub with weapons in the bag and some held
			start_demo(5)
			give_demo_weapons()
		elif arg == "--rewardshop" and state == null:  # screenshots: the reward screen on a reward node that has an item shop
			start(&"normal")
			state.gold = 14  # tune-ok: demo only
			for n in state.map.nodes:
				if n.kind == RunNode.Kind.REWARD:
					n.has_item_shop = true
					state.current_node = n.id
					state._node_open = true
					break
		elif arg == "--runsave" and state != null:  # screenshots: write the save of the --runstart run
			SaveStore.save_run(state.to_dict())
		elif arg.begins_with("--runstart=") and state == null:  # screenshots: --runstart=normal[:steps]
			var parts := arg.trim_prefix("--runstart=").split(":")
			start(StringName(parts[0]))
			for i in (int(parts[1]) if parts.size() > 1 else 0):
				state.choose_node(state.available_nodes()[0].id)
				state.finish_node()


## Screenshots: a seeded run for the hub (gold, as many heroes on the board as `level` allows, `bench_count` heroes on the bench, one merged hero,
## standing in an item shop, which `--hubshop=items` opens). `--hubdemo[=bench_count]` on the hub scene; with `--hubmerge` buying offer 0 completes a merge.
static func start_demo(bench_count: int, merge_demo := false, level := 7) -> void:  # tune-ok: demo only
	start(&"normal")
	state.level = level
	state.gold = 14  # tune-ok: demo only
	state.enter_item_shop()
	var rows: Array = state.config.characters.duplicate()
	rows.shuffle()
	for row in rows:  # fill the board first
		var slot := state.team.board.free_slot_for(row.character)
		if slot >= 0 and not state.team.is_full() and not state.all_heroes().any(func(h: OwnedHero) -> bool: return h.data.id == row.character.id) and state.pool.remove(row.character.id):
			state.team.board.slots[slot] = OwnedHero.make(row.character)
	var first: OwnedHero = state.team.board.heroes()[0]
	first.rank = 2
	if bench_count > 0 and state.pool.remove(first.data.id):  # a spare copy of the first board hero
		state.team.add_to_bench(OwnedHero.make(first.data))
	for row in rows:  # then the rest of the bench: new characters first, then second copies
		for copies in [1, 2]:
			if state.team.bench.heroes().size() >= bench_count:
				break
			if state.team.all_heroes().filter(func(h: OwnedHero) -> bool: return h.data.id == row.character.id).size() >= copies:
				continue
			if state.pool.remove(row.character.id):
				state.team.add_to_bench(OwnedHero.make(row.character))
	if merge_demo:
		var other: OwnedHero = state.team.board.heroes()[1]
		other.rank = 1
		for h in state.team.bench.heroes():  # keep exactly one spare copy of it, at rank 1
			if h.data.id == other.data.id:
				h.rank = 1
		if state.team.bench.heroes().filter(func(h: OwnedHero) -> bool: return h.data.id == other.data.id).is_empty():
			state.team.add_to_bench(OwnedHero.make(other.data))
		state.shop.offers[0] = other.data


## Screenshots: fills the bag with a mix of weapons (one at rank 2) and gives board heroes a weapon each:
## the first its own signature weapon (rank 2), the second a weapon of its class, the third one of another class.
static func give_demo_weapons() -> void:
	var rows := state.config.weapons
	var heroes := state.team.board.heroes()
	var given: Array[WeaponData] = []
	for i in mini(3, heroes.size()):
		var hero := heroes[i]
		for w in rows:
			if given.has(w):
				continue
			var ok := w.signature_owner == hero.data.id if i == 0 else (w.weapon_class == hero.data.weapon_class and w.signature_owner != hero.data.id if i == 1 else w.weapon_class != hero.data.weapon_class)
			if ok:
				hero.weapon = OwnedWeapon.make(w, 2 if i == 0 else 1)
				given.append(w)
				break
	var n := 0
	for w in rows:
		if given.has(w):
			continue
		state.bag.add(OwnedWeapon.make(w, 2 if n == 0 else 1))
		n += 1
		if n >= 7:
			break


## "Name ●●○○" for a squad list: rank is shown with dots everywhere (stars mean rarity).
static func hero_text(hero: OwnedHero) -> String:
	return "%s %s" % [hero.data.display_name, HubCard.pips(hero.rank, Content.registry.run_config().max_rank)]

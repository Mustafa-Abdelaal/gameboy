extends SceneTree
## Pictures every screen of the node-map run, or films one walk through a run. Start it like this:
##   tools/heavy.sh tools/capture_clip_script.sh tools/capture/run_screens.gd --out=/abs/folder
##   FILM_SIZE=small tools/heavy.sh tools/capture_clip_script.sh tools/capture/run_screens.gd --out=/abs/folder --walk=1
## Stills: <name>_<width>x<height>.png (`CAPTURE_RES=1280x720` in front sets the window). Walk: f_0000.jpg ... (30 per second).
## The mouse is moved and clicked on the real buttons; states a player takes long to reach are set on the run itself.
## --ends=1 (after a fight) and --shops=1 (shop windows) picture only those, one or both; --levels=1 pictures the
## player levels; plain pictures the rest.
## It uses a save file of its own, so no saved run or profile is touched.

const FRAME_USEC := 33333
const SETTLE := 60  # frames: a sweep between screens, the cards flying in

var _out := ""
var _walk := false
var _ends := false
var _levels := false  # only the hub, shops, fight and run-over at different player levels
var _shops := false  # only the shop, weapon and item shop screens
var _frame := 0
var _saving: Array[int] = []
var _session: GDScript


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.substr(6)
		elif arg.begins_with("--ends"):
			_ends = true
		elif arg.begins_with("--levels"):
			_levels = true
		elif arg.begins_with("--shops"):
			_shops = true
		elif arg.begins_with("--walk"):
			_walk = true
	_trace("start")
	_run.call_deferred()


## Progress on disk at once: a film that is stopped loses what it printed.
func _trace(text: String) -> void:
	var path := _out.path_join("progress.txt")
	var file := FileAccess.open(path, FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
	if file != null:
		file.seek_end()
		file.store_line("%d %s" % [Time.get_ticks_msec(), text])


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(_out)
	var store: GDScript = load("res://game/run/save_store.gd")
	store.set("path_override", "user://run_screens_tmp.cfg")
	DirAccess.remove_absolute("user://run_screens_tmp.cfg")
	DirAccess.remove_absolute("user://run_screens_tmp_profile.json")  # the last squad and wins of an earlier run
	_trace("store ready")
	_session = load("res://game/run_ui/run_session.gd")
	_trace("session loaded")
	await process_frame
	if _levels:
		await _level_stills()
	elif _ends or (_shops and not _walk):
		if _ends:
			await _end_stills()
		if _shops and not _walk:
			_session.call("clear")
			await _shop_stills()
	elif _walk and _shops:
		await _film_shops()
	elif _walk:
		await _film_walk()
	else:
		await _stills()
	for task in _saving:
		WorkerThreadPool.wait_for_task_completion(task)
	quit()


func _state() -> RunState:
	return _session.get("state")


func _stills() -> void:
	await _open("res://game/run_ui/run_difficulty.tscn")
	await _still("01_difficulty")
	await _click("Pick_short")
	await _wait(SETTLE)
	await _still("02_squad_empty")
	await _click("Random")
	await _wait(20)
	await _still("03_squad_picked")
	await _click("Start")
	await _wait(SETTLE * 2)
	await _still("04_hub_new_run")
	await _click("ShopButton")
	await _wait(30)
	await _still("05_shop_no_gold")
	await _click("Close")
	await _wait(30)
	# A run further on: a full board, a bench, weapons in the bag, gold.
	_session.call("start_demo", 5)
	_session.call("give_demo_weapons")
	_state().leave_item_shop()
	_state().gold = 14
	await _open("res://game/run_ui/team_hub.tscn")
	await _still("06_hub_full")
	await _click("Bench_0")
	await _wait(10)
	await _hover_tile(2)
	await _still("07_hub_selected")
	await _click("Bench_0")
	for key in ["tab", "down", "right", "right"]:
		await _key(key)
	await _still("08_hub_keyboard")
	await _click("ShopButton")
	await _wait(30)
	await _hover("Offer_1")
	await _still("09_shop")
	await _click("Offer_0")
	await _wait(10)
	await _still("10_shop_bought")
	await _click("Close")
	await _wait(20)
	await _still("11_hub_after_buy")
	await _click("WeaponsButton")
	await _wait(30)
	await _still("12_weapons")
	await _click("Weapon_0")
	await _wait(10)
	await _still("13_weapons_picked")
	await _click("Close")
	await _wait(20)
	_reward_node()
	await _open("res://game/run_ui/run_reward.tscn")
	await _still("14_reward")
	await _click("VisitItemShop")
	await _wait(SETTLE)
	await _still("15_item_shop")
	await _click("Leave")
	await _wait(SETTLE)
	_state().leave_item_shop()
	await _battle_end(true)
	await _still("16_fight_won")
	await _open("res://game/run_ui/team_hub.tscn")
	await _still("17_hub_later")
	_state().over = true
	await _open("res://game/run_ui/run_over.tscn")
	await _still("18_run_lost")
	_session.call("start_demo", 5)
	_state().won = true
	_state().nodes_cleared = _state().map.nodes.size()
	await _open("res://game/run_ui/run_over.tscn")
	await _still("19_run_won")
	_session.call("clear")
	_session.call("start_demo", 15, false, 10)
	_state().leave_item_shop()
	await _open("res://game/run_ui/team_hub.tscn")
	current_scene.call("_on_slot", RunTeam.Place.BENCH, 0)
	current_scene.call("_on_slot", RunTeam.Place.BOARD, _state().team.board.slots.find(null))
	await _wait(8)
	await _still("20_team_full")


## Only what follows a fight: a reward node, then a run won (15 heroes, the boss's drop) and a run lost.
func _end_stills() -> void:
	_session.call("start_demo", 10)
	_session.call("give_demo_weapons")
	_state().leave_item_shop()
	_reward_node()
	await _open("res://game/run_ui/run_reward.tscn")
	await _still("01_reward")
	_state().leave_item_shop()
	_state().won = true
	_state().nodes_cleared = _state().map.layers.size()
	_state().call("_drop_weapons")
	_state().last_fight_gold = 50
	_state().gold += 50
	await _open("res://game/run_ui/run_over.tscn")
	await _still("02_won")
	_session.call("clear")
	_session.call("start_demo", 5)
	_state().over = true
	_state().nodes_cleared = 3
	await _open("res://game/run_ui/run_over.tscn")
	await _still("03_lost")


## The hub at levels 1, 5 and 10 (the last with every place it allows and the bench full), what it says when it refuses,
## the hero shop with Buy XP, the item shop with the extra team slot, the run-over screen and a fight with ten back heroes.
func _level_stills() -> void:
	for level: int in [1, 5, 10]:
		_session.call("clear")
		_session.call("start_demo", 15 if level == 10 else 2, false, level)
		_state().leave_item_shop()
		_state().xp = _state().xp_needed() / 2
		await _open("res://game/run_ui/team_hub.tscn")
		await _still("hub_level_%02d" % level)
		if level == 1:
			current_scene.call("_on_slot", RunTeam.Place.BENCH, 0)
			current_scene.call("_on_slot", RunTeam.Place.BOARD, 3)
			await _wait(8)
			await _still("hub_team_full")
		await _click("ShopButton")
		await _wait(SETTLE)
		await _still("shop_level_%02d" % level)
	_state().over = true
	await _open("res://game/run_ui/run_over.tscn")
	await _still("run_over_full")
	_session.call("clear")
	_session.call("start_demo", 5)
	_state().gold = 40
	await _open("res://game/run_ui/item_shop_screen.tscn")
	await _still("item_shop_extra_slot")
	_state().leave_item_shop()
	_state().level = 10
	var board := _state().team.board
	var next := 0
	var able: Array = _state().config.characters.filter(func(r: RunCharacterRow) -> bool: return r.character.assist != null)
	for i in board.slots.size():
		if board.zone_of(i) == Board.Zone.BACK:
			board.slots[i] = OwnedHero.make(able[next].character)
			next += 1
	for node: RunNode in _state().available_nodes():
		if node.is_fight():
			_state().choose_node(node.id)
			break
	await _open("res://game/battle/battle.tscn")
	await _wait(SETTLE * 4)
	await _still("fight_10_back")


## The shop windows only: a fresh shop, no gold, a merge offer, the weapons with a full bag, the item shop.
func _shop_stills() -> void:
	_session.call("start_demo", 5)
	_session.call("give_demo_weapons")
	_state().leave_item_shop()
	_state().gold = 0
	await _open("res://game/run_ui/team_hub.tscn")
	await _click("ShopButton")
	await _wait(SETTLE)
	await _still("05_shop_no_gold")
	await _click("Close")
	await _wait(20)
	_state().gold = 14
	_offer_a_merge()
	await _click("ShopButton")
	await _wait(SETTLE)
	await _key("right")
	await _wait(20)
	await _still("09_shop")
	await _click("Offer_0")
	await _wait(SETTLE)
	await _still("10_shop_bought")
	await _click("Close")
	await _wait(20)
	var drops := _state().config.weapons
	for i in _state().config.weapon_bag_size - _state().weapon_bag().size():
		_state().bag.add(OwnedWeapon.make(drops[i % drops.size()], 1))
	await _click("WeaponsButton")
	await _wait(SETTLE)
	await _still("12_weapons")
	await _click("Weapon_1")
	await _wait(20)
	await _still("13_weapons_picked")
	await _click("Close")
	await _wait(20)
	_state().gold = 14
	_reward_node()
	_state().enter_item_shop()
	await _open("res://game/run_ui/item_shop_screen.tscn")
	await _still("15_item_shop")


## One buy and one refresh, for the film.
func _film_shops() -> void:
	_session.call("start_demo", 5)
	_state().leave_item_shop()
	_state().gold = 14
	_offer_a_merge()
	await _open("res://game/run_ui/team_hub.tscn")
	await _click("ShopButton")
	await _wait(SETTLE)
	await _click("Offer_0")
	await _wait(SETTLE)
	await _click("Refresh")
	await _wait(SETTLE)


## Puts a hero you hold two plain copies of into the first offer (buying it merges).
func _offer_a_merge() -> void:
	var run := _state()
	for hero in run.all_heroes():
		if hero.rank == 1 and run.team.count_of(hero.data.id, 1) == run.config.merge_copies - 1:
			run.shop.offers[0] = hero.data
			return


func _film_walk() -> void:
	await _open("res://game/run_ui/run_difficulty.tscn")
	await _click("Pick_short")
	await _wait(SETTLE)
	await _click("Random")
	await _wait(30)
	await _click("Start")
	await _wait(SETTLE * 2)
	_state().gold = 14
	await _open("res://game/run_ui/team_hub.tscn")
	await _click("ShopButton")
	await _wait(40)
	await _click("Offer_0")
	await _wait(30)
	await _click("Close")
	await _wait(40)
	await _click("Bench_0")
	await _wait(20)
	await _click_tile(3)
	await _wait(40)
	await _click("WeaponsButton")
	await _wait(40)
	await _click("Close")
	await _wait(30)
	await _battle_end(true)
	await _wait(30)
	await _open_by_game("res://game/run_ui/team_hub.tscn")
	_reward_node()
	await _open_by_game("res://game/run_ui/run_reward.tscn")
	await _click("VisitItemShop")
	await _wait(SETTLE)
	await _click("Leave")
	await _wait(SETTLE)
	await _click("Continue")
	await _wait(SETTLE)
	_state().over = true
	await _open_by_game("res://game/run_ui/run_over.tscn")
	await _wait(30)


## Puts the run on a reward node that holds an item shop.
func _reward_node() -> void:
	var run := _state()
	if run.is_open():
		run.finish_node()
	for node in run.map.nodes:
		if node.kind == RunNode.Kind.REWARD:
			node.has_item_shop = true
			run.current_node = node.id
			run._node_open = true
			return


## A fight of the run: in, a few seconds of it, then its end screen.
func _battle_end(won: bool) -> void:
	var run := _state()
	if not run.is_open():
		run.choose_node(run.available_nodes()[0].id)
	change_scene_to_file("res://game/battle/battle.tscn")
	await scene_changed
	await _wait(SETTLE * 3)
	var battle := current_scene
	battle.set("_generation", int(battle.get("_generation")) + 1)
	battle.set("_choosing", false)
	var sim: BattleSim = battle.get("sim")
	sim.outcome = BattleSim.Outcome.VICTORY if won else BattleSim.Outcome.DEFEAT
	battle.call("_show_run_end", sim.outcome)
	await _wait(SETTLE * 2)


func _open(path: String) -> void:
	_trace("open " + path)
	change_scene_to_file(path)
	await scene_changed
	_trace("changed")
	await _wait(SETTLE)


## The same change the game itself makes (the sweep).
func _open_by_game(path: String) -> void:
	load("res://game/ui/ui_nav.gd").call("go", self, path)
	await _wait(SETTLE)


func _wait(frames: int) -> void:
	for i in frames:
		var next := Time.get_ticks_usec() + FRAME_USEC
		await process_frame
		await RenderingServer.frame_post_draw
		if _walk:
			var picture := root.get_texture().get_image()
			var path := _out.path_join("f_%04d.jpg" % _frame)
			_saving.append(WorkerThreadPool.add_task(func() -> void: picture.save_jpg(path, 0.85)))
			_frame += 1
		OS.delay_usec(maxi(next - Time.get_ticks_usec(), 0))


func _still(shot: String) -> void:
	await _wait(2)
	var picture := root.get_texture().get_image()
	picture.save_png(_out.path_join("%s_%dx%d.png" % [shot, picture.get_width(), picture.get_height()]))
	_trace("saved %s focus: %s" % [shot, _focus_name()])
	print("run_screens: saved ", shot, " ", picture.get_size(), " focus: ", _focus_name())


func _focus_name() -> String:
	var owner := root.gui_get_focus_owner()
	return "none" if owner == null else str(owner.name)


func _node(node_name: String) -> Control:
	var found := current_scene.find_child(node_name, true, false) as Control
	if found == null:
		_trace("no control " + node_name)
		printerr("run_screens: no control called ", node_name, " on ", current_scene.scene_file_path)
	return found


func _move(at: Vector2) -> void:
	for step: Vector2 in [Vector2(-2, -1), Vector2.ZERO]:
		var event := InputEventMouseMotion.new()
		event.position = root.get_final_transform() * at + step
		event.global_position = event.position
		event.relative = Vector2(2, 1)
		Input.parse_input_event(event)


func _press(at: Vector2) -> void:
	_move(at)
	await _wait(8 if _walk else 2)
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = root.get_final_transform() * at
		event.global_position = event.position
		event.pressed = pressed
		Input.parse_input_event(event)
		await _wait(3)


func _hover(node_name: String) -> void:
	var control := _node(node_name)
	if control != null:
		_move(control.get_global_rect().get_center())
		await _wait(10)


func _click(node_name: String) -> void:
	var control := _node(node_name)
	if control != null:
		await _press(control.get_global_rect().get_center())


func _tile_point(slot: int) -> Vector2:
	var board: Control = current_scene.get("_board")
	var camera: Camera3D = board.get("_camera")
	return board.global_position + camera.unproject_position(board.get("_tile_pos")[slot])


func _hover_tile(slot: int) -> void:
	_move(_tile_point(slot))
	await _wait(10)


func _click_tile(slot: int) -> void:
	await _press(_tile_point(slot))


func _key(key: String) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = OS.find_keycode_from_string(key)
		event.physical_keycode = event.keycode
		event.pressed = pressed
		Input.parse_input_event(event)
		await _wait(3)

extends GdUnitTestSuite
## The reward and run-over screens at their fullest (full board and bench, full weapon bag, the longest
## names, five item offers): every button and text is on the screen, and the item lines are inside their card.

const SAVE := "user://test_run_end_layout_tmp.cfg"
const BASE := Vector2(1920, 1080)
const WINDOWS: Array[Vector2] = [Vector2(1920, 1080), Vector2(1280, 720)]  # tune-ok
const SLACK := 1.5  # tune-ok: pixels of rounding


## The reward screen with the longest weapon names on offer (the offers are drawn while it builds).
class FullReward extends RunRewardScreen:
	var names: Array[WeaponData] = []

	func _shop_choice(cfg: HubPresentationConfig) -> Button:
		for i in state.weapon_offers().size():
			state.weapon_shop.offers[i] = names[i]
		return super(cfg)


func before_test() -> void:
	SaveStore.path_override = SAVE
	RunSession.profile = MetaProfile.new()


func after_test() -> void:
	SaveStore.delete_run()
	SaveStore.delete_profile()
	DirAccess.remove_absolute(SAVE)
	SaveStore.path_override = ""
	RunSession.profile = null
	RunSession.clear()
	Engine.time_scale = 1.0


func _longest_weapons() -> Array[WeaponData]:
	var all: Array[WeaponData] = []
	all.assign(RunSession.state.config.weapons)
	all.sort_custom(func(a: WeaponData, b: WeaponData) -> bool:
		return WeaponText.short_name(a, 40).length() > WeaponText.short_name(b, 40).length())
	return all


func _full_run() -> RunState:
	RunSession.start(&"short")
	var run := RunSession.state
	run.level = run.max_level()
	var rows: Array = run.config.characters.duplicate()
	rows.sort_custom(func(a: Variant, b: Variant) -> bool:
		return a.character.display_name.length() > b.character.display_name.length())
	var weapons := _longest_weapons()
	var n := 0
	for slots: Array[OwnedHero] in [run.team.board.slots, run.team.bench.slots]:
		for i in slots.size():
			slots[i] = OwnedHero.make(rows[n % rows.size()].character)
			slots[i].weapon = OwnedWeapon.make(weapons[n % weapons.size()])
			n += 1
	run.bag.items.clear()
	for i in run.bag.cap:
		run.bag.items.append(OwnedWeapon.make(weapons[(n + i) % weapons.size()]))
	run.gold = 99999  # tune-ok
	run.rarity_boost = 1.0  # tune-ok
	return run


func _open(screen: Control) -> SubViewport:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(BASE)
	add_child(viewport)
	auto_free(viewport)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)  # as the scene files do
	viewport.add_child(screen)
	return viewport


func _settle(viewport: SubViewport, window: Vector2) -> Rect2:
	var canvas := window / minf(window.x / BASE.x, window.y / BASE.y)
	viewport.size = Vector2i(canvas.round())
	Engine.time_scale = 20.0  # tune-ok: let the entry animations finish
	await get_tree().create_timer(3.0).timeout
	viewport.gui_release_focus()
	await get_tree().create_timer(1.0).timeout
	Engine.time_scale = 1.0
	return Rect2(Vector2.ZERO, canvas)


func _rect(control: Control) -> Rect2:
	return control.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, control.size)


func _outside(screen: Node, frame: Rect2) -> PackedStringArray:
	var problems := PackedStringArray()
	for node in screen.find_children("*", "Control", true, false):
		var control := node as Control
		if not control.is_visible_in_tree() or not (control is BaseButton or control is Label):
			continue
		if not frame.grow(SLACK).encloses(_rect(control)):
			problems.append("%s '%s' %s" % [control.name, String(control.get("text")).left(30), _rect(control)])
	return problems


func test_the_full_run_over_screen_fits() -> void:
	var run := _full_run()
	var weapons := _longest_weapons()
	run.won = true
	run.nodes_cleared = run.map.layers.size()
	run.last_fight_gold = 50  # tune-ok
	for i in run.config.weapon_drops_per_node:
		run.last_lost_drops.append(OwnedWeapon.make(weapons[i]))
	var screen := RunOverScreen.new()
	var viewport := _open(screen)
	for window in WINDOWS:
		var canvas := await _settle(viewport, window)
		assert_array(_outside(screen, canvas)).is_empty()
		var body := screen.find_child("Body", true, false) as ScrollContainer
		if body != null:  # nothing is hidden behind a scroll either
			assert_float((body.get_child(0) as Control).size.y).is_less_equal(body.size.y + SLACK)


func test_the_full_reward_screen_fits_and_its_card_holds_the_items() -> void:
	var run := _full_run()
	for node in run.map.nodes:
		if node.kind == RunNode.Kind.REWARD:
			node.has_item_shop = true
			run.current_node = node.id
			run._node_open = true
			break
	var screen := FullReward.new()
	screen.names = _longest_weapons()
	var viewport := _open(screen)
	for window in WINDOWS:
		var canvas := await _settle(viewport, window)
		for node in screen.find_children("*", "Container", true, false):
			if (node as Control).size.y > 150.0 or String(node.name) in ["Body"] or node is HFlowContainer:
				print("DBG ", node.get_class(), " ", node.name, " ", node.get_parent().get_class(), " ", _rect(node), " min ", node.get_combined_minimum_size())
		assert_array(_outside(screen, canvas)).is_empty()
		var card := screen.find_child("VisitItemShop", true, false) as Control
		assert_array(_outside(card, _rect(card))).is_empty()

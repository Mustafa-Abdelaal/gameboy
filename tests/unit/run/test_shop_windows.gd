extends GdUnitTestSuite
## The shop, weapon and item shop windows: every card and button can be reached and pressed with keys
## or a gamepad, and Back closes the window.

const HUB := "res://game/run_ui/team_hub.tscn"
const ITEM_SHOP := "res://game/run_ui/item_shop_screen.tscn"
const SAVE := "user://test_shop_windows_tmp.cfg"

var config: RunConfig


func before_test() -> void:
	SaveStore.path_override = SAVE
	config = Content.registry.run_config()


func after_test() -> void:
	DirAccess.remove_absolute(SAVE)
	SaveStore.path_override = ""
	RunSession.clear()


## A run with one hero in front, gold, and `weapons` weapons in the bag.
func _run(gold: int, weapons := 0) -> RunState:
	var run := RunState.new(config, Content.registry.balance(), config.roster.duplicate(),
			Content.registry.upgrades(), &"short", 7)
	run.team.board.slots.fill(null)
	run.team.bench.slots.fill(null)
	run.team.board.slots[0] = OwnedHero.make(config.characters[0].character)
	run.bag.items.clear()
	for i in weapons:
		run.bag.add(OwnedWeapon.make(config.weapons[i]))
	run.gold = gold
	RunSession.state = run
	return run


func _open(path: String) -> Node:
	var screen: Node = load(path).instantiate()
	add_child(screen)
	auto_free(screen)
	await _frames(4)
	return screen


func _frames(count := 2) -> void:
	for i in count:
		await get_tree().process_frame


func _control(screen: Node, node_name: String) -> Control:
	return screen.find_child(node_name, true, false)


func _focused() -> Control:
	return get_viewport().gui_get_focus_owner()


func _send(event: InputEvent) -> void:
	for down: bool in [true, false]:
		var sent := event.duplicate()
		sent.set("pressed", down)
		get_viewport().push_input(sent)


func _key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	_send(event)


func _pad(index: JoyButton) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = index
	_send(event)


## Moves the highlight with the arrows until it stands on `target`; false when it cannot be reached.
func _walk_to(screen: Node, target: String) -> bool:
	var goal := _control(screen, target)
	var queue: Array = [_focused()]
	var path := {queue[0]: []}
	while not queue.is_empty():
		var at: Control = queue.pop_front()
		if at == goal:
			for code: Key in path[at]:
				_key(code)
			return _focused() == goal
		for side: Array in [[SIDE_LEFT, KEY_LEFT], [SIDE_TOP, KEY_UP], [SIDE_RIGHT, KEY_RIGHT], [SIDE_BOTTOM, KEY_DOWN]]:
			var next := at.find_valid_focus_neighbor(side[0])
			if next != null and not path.has(next):
				path[next] = path[at] + [side[1]]
				queue.append(next)
	return false


func _press(screen: Node, target: String) -> void:
	assert_bool(_walk_to(screen, target)).override_failure_message("cannot reach " + target).is_true()
	_key(KEY_ENTER)
	await _frames(3)


func _reach_all(screen: Node, names: Array) -> void:
	for wanted: String in names:
		assert_bool(_walk_to(screen, wanted)).override_failure_message("cannot reach " + wanted).is_true()


func test_keys_buy_refresh_and_close_the_shop() -> void:
	var run := _run(20)
	var hub := await _open(HUB)
	(_control(hub, "ShopButton") as Button).grab_focus()
	_key(KEY_ENTER)
	await _frames(4)
	assert_str(_focused().name).is_equal("Offer_0")
	var names: Array = ["Refresh", "Close"]
	for i in run.shop_offers().size():
		names.append("Offer_%d" % i)
	_reach_all(hub, names)
	var owned := run.all_heroes().size()
	await _press(hub, "Offer_0")
	assert_int(run.all_heroes().size()).is_equal(owned + 1)
	assert_object(_focused()).is_not_null()
	var gold := run.gold
	await _press(hub, "Refresh")
	assert_int(run.gold).is_equal(gold - config.refresh_cost)
	assert_str(_focused().name).is_equal("Refresh")
	_key(KEY_ESCAPE)
	await _frames()
	assert_object(_focused()).is_same(_control(hub, "ShopButton"))


func test_keys_buy_xp_until_the_highest_level() -> void:
	var run := _run(config.xp_buy_cost)
	var hub := await _open(HUB)
	(_control(hub, "ShopButton") as Button).grab_focus()
	_key(KEY_ENTER)
	await _frames(4)
	assert_str((_control(hub, "BuyXP") as Button).text).contains("%d gold" % config.xp_buy_cost)
	await _press(hub, "BuyXP")
	assert_int(run.gold).is_equal(0)
	assert_int(run.level).is_equal(2)  # the first purchase is exactly the XP of level 1
	var shop := (hub as RunTeamHub)._modal
	assert_str((_control(shop, "LevelText") as Label).text).contains("Level 2")
	assert_str((_control(shop, "TeamCount") as Label).text).is_equal("Team 1/%d" % config.team_limits[1])
	assert_bool((_control(hub, "BuyXP") as Button).disabled).is_true()  # no gold left
	assert_object(_focused()).is_not_null()
	_key(KEY_ESCAPE)
	await _frames()
	run.gold = 100000
	run.level = run.max_level()
	(_control(hub, "ShopButton") as Button).grab_focus()
	_key(KEY_ENTER)
	await _frames(4)
	assert_bool((_control(hub, "BuyXP") as Button).disabled).is_true()
	assert_str((_control(hub, "BuyXP") as Button).text).contains("Highest")


func test_the_item_shop_sells_the_two_bonus_team_slots() -> void:
	var run := _run(config.bonus_team_slot_price * 3)
	run.enter_item_shop()
	var shop := await _open("res://game/run_ui/item_shop_screen.tscn")
	for n: int in [1, 2]:
		assert_bool(_walk_to(shop, "BonusSlot")).is_true()
		await _press(shop, "BonusSlot")
		assert_int(run.bonus_team_slots).is_equal(n)
	assert_int(run.gold).is_equal(config.bonus_team_slot_price)
	assert_bool((_control(shop, "BonusSlot") as Button).disabled).is_true()


func test_a_shop_with_no_gold_dims_the_cards_and_back_closes_it() -> void:
	_run(0)
	var hub := await _open(HUB)
	(_control(hub, "ShopButton") as Button).grab_focus()
	_pad(JOY_BUTTON_A)
	await _frames(4)
	assert_bool((_control(hub, "Offer_0") as Button).disabled).is_true()
	assert_object(_focused()).is_not_null()
	_pad(JOY_BUTTON_B)
	await _frames()
	assert_object(_focused()).is_same(_control(hub, "ShopButton"))


func test_keys_equip_unequip_and_sell_a_weapon() -> void:
	var run := _run(0, 3)
	var hub := await _open(HUB)
	(_control(hub, "WeaponsButton") as Button).grab_focus()
	_key(KEY_ENTER)
	await _frames(4)
	assert_str(_focused().name).is_equal("Weapon_0")
	_reach_all(hub, ["Weapon_1", "Weapon_2", "Hero_0", "Close"])
	var first := run.weapon_bag()[0]
	await _press(hub, "Weapon_0")
	await _press(hub, "Hero_0")
	assert_object(run.team.board.slots[0].weapon).is_same(first)
	assert_str(_focused().name).is_equal("Hero_0")
	await _press(hub, "Hero_0")
	await _press(hub, "Unequip")
	assert_object(run.team.board.slots[0].weapon).is_null()
	await _press(hub, "Weapon_0")
	await _press(hub, "SellWeapon")  # one press only asks, with the highlight on Keep
	assert_int(run.weapon_bag().size()).is_equal(3)
	assert_str((_focused() as Button).text).is_equal("Keep")
	_key(KEY_ENTER)  # so the same button twice keeps the weapon
	await _frames(3)
	assert_int(run.weapon_bag().size()).is_equal(3)
	assert_int(run.gold).is_equal(0)
	await _press(hub, "SellWeapon")
	_key(KEY_DOWN)
	_key(KEY_ENTER)
	await _frames(3)
	assert_int(run.weapon_bag().size()).is_equal(2)
	assert_int(run.gold).is_greater(0)
	_key(KEY_ESCAPE)
	await _frames()
	assert_object(_focused()).is_same(_control(hub, "WeaponsButton"))


func test_keys_buy_and_refresh_in_the_item_shop() -> void:
	var run := _run(60)
	run.enter_item_shop()
	var screen := await _open(ITEM_SHOP)
	assert_str(_focused().name).is_equal("WeaponOffer_0")
	var names: Array = ["RefreshWeapons", "Leave"]
	for i in run.weapon_offers().size():
		names.append("WeaponOffer_%d" % i)
	_reach_all(screen, names)
	var held := run.weapon_bag().size()
	await _press(screen, "WeaponOffer_0")
	assert_int(run.weapon_bag().size()).is_equal(held + 1)
	assert_object(_focused()).is_not_null()
	var gold := run.gold
	await _press(screen, "RefreshWeapons")
	assert_int(run.gold).is_equal(gold - config.item_shop_refresh_cost)


## Every line of every card ends above the card's bottom edge.
func _assert_lines_inside(screen: Node, prefix: String) -> void:
	var cards := screen.find_children(prefix + "*", "Button", true, false)
	assert_int(cards.size()).is_greater(0)
	for card: Control in cards:
		var bottom := card.get_global_rect().end.y - 3.0  # the frame's border
		for label: Label in card.find_children("*", "Label", true, false):
			if label.is_visible_in_tree() and not label.text.is_empty():
				assert_float(label.get_global_rect().end.y) \
						.override_failure_message("%s cuts '%s'" % [card.name, label.text]) \
						.is_less_equal(bottom)


func test_the_longest_card_fits_every_line() -> void:
	var longest: WeaponData = config.weapons[0]
	for weapon in config.weapons:
		if weapon.display_name.length() > longest.display_name.length():
			longest = weapon
	var run := _run(0, config.weapons.size())
	var data := config.characters[0].character
	run.team.board.slots[0] = OwnedHero.make(data, 2)
	run.team.bench.slots[0] = OwnedHero.make(data)
	run.team.bench.slots[1] = OwnedHero.make(data)
	run.shop.offers[0] = data  # merge note
	run.shop.offers[1] = data
	var hub := await _open(HUB)
	(_control(hub, "ShopButton") as Button).pressed.emit()
	await _frames(6)
	_assert_lines_inside(hub, "Offer_")
	run.gold = 99  # affordable: "Buy to merge!" and "Yours" instead of the reason
	(_control(hub, "Close") as Button).pressed.emit()
	await _frames(4)
	(_control(hub, "ShopButton") as Button).pressed.emit()
	await _frames(6)
	_assert_lines_inside(hub, "Offer_")
	(_control(hub, "Close") as Button).pressed.emit()
	await _frames(4)
	(_control(hub, "WeaponsButton") as Button).pressed.emit()
	await _frames(6)
	_assert_lines_inside(hub, "Weapon_")
	hub.queue_free()
	await _frames(2)
	run.gold = 0
	run.enter_item_shop()
	run.weapon_shop.offers[0] = longest
	var item_shop := await _open(ITEM_SHOP)
	_assert_lines_inside(item_shop, "WeaponOffer_")

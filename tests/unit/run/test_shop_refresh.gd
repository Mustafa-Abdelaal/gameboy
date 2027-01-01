extends GdUnitTestSuite
## The hero shop cannot be refreshed for free by buying and selling: sold copies go back in the stock and buying
## every offer brings a free new set only RunConfig.free_refreshes_per_stop times a stop.

const SAVE := "user://test_shop_refresh_tmp.cfg"

var registry: ContentRegistry
var config: RunConfig


func before_test() -> void:
	SaveStore.path_override = SAVE
	registry = Content.registry
	config = registry.run_config()


func after_test() -> void:
	SaveStore.delete_run()
	DirAccess.remove_absolute(SAVE)
	SaveStore.path_override = ""
	RunSession.clear()


func _run() -> RunState:
	var run := RunState.new(config, registry.balance(), [], [], &"short", 7)  # tune-ok: any seed
	run.gold = 1000  # tune-ok: more than the test spends
	return run


## Buys every offer on screen and sells each one straight back.
func _buy_and_sell_all(run: RunState) -> void:
	for slot in config.shop_size:
		assert_bool(run.buy_offer(slot)).is_true()
		assert_bool(run.sell_hero(RunTeam.Place.BENCH, 0)).is_true()


## Uses up the free sets of this stop, then buys out the last set.
func _empty_the_shop(run: RunState) -> void:
	for i in config.free_refreshes_per_stop + 1:
		_buy_and_sell_all(run)


func test_buying_and_selling_stops_bringing_free_offers() -> void:
	var run := _run()
	var gold := run.gold
	var stock := run.pool.to_dict()
	_empty_the_shop(run)
	assert_bool(run.shop.all_taken()).is_true()
	assert_int(run.gold).is_equal(gold)
	assert_dict(run.pool.to_dict()).is_equal(stock)
	assert_bool(run.refresh_shop()).is_true()  # new offers now cost gold
	assert_int(run.gold).is_equal(gold - config.refresh_cost)
	assert_bool(run.shop.all_taken()).is_false()
	_buy_and_sell_all(run)  # a paid set gives no new free one
	assert_bool(run.shop.all_taken()).is_true()


func test_a_sold_copy_can_be_offered_again() -> void:
	var run := _run()
	var id := &"kiana"
	for key: String in run.pool.counts:
		run.pool.counts[key] = 0
	run.pool.counts[str(id)] = 1
	assert_bool(run.refresh_shop()).is_true()
	assert_bool(run.buy_offer(0)).is_true()
	assert_bool(run.shop.all_taken()).is_true()  # the stock is empty
	assert_bool(run.sell_hero(RunTeam.Place.BENCH, 0)).is_true()
	assert_bool(run.refresh_shop()).is_true()
	assert_str(run.shop.to_array()[0]).is_equal(str(id))


func test_the_next_stop_gives_the_free_set_again() -> void:
	var run := _run()
	_empty_the_shop(run)
	var node: RunNode = run.available_nodes()[0]
	assert_bool(run.choose_node(node.id)).is_true()
	run.finish_node()
	_buy_and_sell_all(run)
	assert_bool(run.shop.all_taken()).is_equal(config.free_refreshes_per_stop == 0)


func test_a_save_remembers_the_used_free_set_and_an_older_save_loads() -> void:
	var run := _run()
	_buy_and_sell_all(run)
	var data: Dictionary = JSON.parse_string(JSON.stringify(run.to_dict()))
	var loaded := RunState.from_dict(data, registry)
	assert_int(loaded.free_refreshes_used).is_equal(run.free_refreshes_used)
	_buy_and_sell_all(loaded)
	assert_bool(loaded.shop.all_taken()).is_true()
	data.erase("free_refreshes_used")
	var older := RunState.from_dict(data, registry)
	assert_object(older).is_not_null()
	assert_int(older.free_refreshes_used).is_equal(0)
	data["free_refreshes_used"] = []
	assert_object(RunState.from_dict(data, registry)).is_null()


## A run standing in an item shop that has had all its free weapon sets bought out.
func _empty_weapon_shop() -> RunState:
	var run := _run()
	run.enter_item_shop()
	run.gold = 10000  # tune-ok: more than the test spends
	for i in config.free_weapon_refreshes_per_stop + 1:
		for slot in config.item_shop_size:
			assert_bool(run.buy_weapon_offer(slot)).is_true()
	return run


func test_buying_every_weapon_stops_bringing_free_offers() -> void:
	var run := _empty_weapon_shop()
	assert_bool(run.weapon_shop.all_taken()).is_true()
	var gold := run.gold
	assert_bool(run.refresh_weapon_shop()).is_true()  # new offers now cost gold
	assert_int(run.gold).is_equal(gold - config.item_shop_refresh_cost)
	run.bag.items.clear()
	for slot in config.item_shop_size:  # a paid set gives no new free one
		assert_bool(run.buy_weapon_offer(slot)).is_true()
	assert_bool(run.weapon_shop.all_taken()).is_true()


func test_a_save_remembers_the_used_free_weapon_set_and_the_next_stop_gives_it_again() -> void:
	var run := _empty_weapon_shop()
	var data: Dictionary = JSON.parse_string(JSON.stringify(run.to_dict()))
	var loaded := RunState.from_dict(data, registry)
	assert_int(loaded.free_weapon_refreshes_used).is_equal(config.free_weapon_refreshes_per_stop)
	data.erase("free_weapon_refreshes_used")
	var older := RunState.from_dict(data, registry)
	assert_object(older).is_not_null()
	assert_int(older.free_weapon_refreshes_used).is_equal(0)
	data["free_weapon_refreshes_used"] = []
	assert_object(RunState.from_dict(data, registry)).is_null()
	var node: RunNode = loaded.available_nodes()[0]
	assert_bool(loaded.choose_node(node.id)).is_true()
	loaded.finish_node()
	assert_int(loaded.free_weapon_refreshes_used).is_equal(0)


func test_an_emptied_hero_shop_says_why_and_what_a_refresh_costs() -> void:
	var run := _run()
	_buy_and_sell_all(run)
	for slot in config.shop_size - 1:
		assert_bool(run.buy_offer(slot)).is_true()
		assert_bool(run.sell_hero(RunTeam.Place.BENCH, 0)).is_true()
	var shop: ShopModal = auto_free(ShopModal.new())
	shop.setup(run, registry.hub_presentation())
	add_child(shop)
	assert_object(shop.find_child("SoldOut", true, false)).is_null()  # one offer is still there
	shop._on_buy(config.shop_size - 1)
	var line := shop.find_child("SoldOut", true, false) as Label
	assert_object(line).is_not_null()
	assert_str(line.text).contains("Refresh for %d gold" % config.refresh_cost)


func test_an_emptied_weapon_shop_says_why_and_what_a_refresh_costs() -> void:
	var run := _empty_weapon_shop()
	RunSession.state = run
	var screen: Node = load(RunSession.ITEM_SHOP_SCENE).instantiate()
	add_child(screen)
	auto_free(screen)
	for i in 4:
		await get_tree().process_frame
	var line := screen.find_child("SoldOut", true, false) as Label
	assert_object(line).is_not_null()
	assert_str(line.text).contains("Refresh for %d gold" % config.item_shop_refresh_cost)

extends GdUnitTestSuite
## Between-runs shop rules (spec 03): earning Shards, buying and selling, slots, buffs, unlocks,
## the hub stock, and saving. Numbers come from content/meta/meta.tres and content/run/run.tres.

var registry: ContentRegistry
var meta: MetaConfig
var config: RunConfig


func before_test() -> void:
	registry = ContentRegistry.new()
	registry.load_all()
	meta = registry.meta()
	config = registry.run_config()


func after_test() -> void:
	# Only the test that sets a temp path writes a file; never delete the real profile.
	if not SaveStore.path_override.is_empty():
		SaveStore.delete_profile()
		SaveStore.path_override = ""


func _newcomer(p: MetaProfile) -> CharacterData:
	for c in config.roster:
		if not p.owns(c):
			return c
	return null


func _ids(list: Array) -> Array:
	return list.map(func(c: CharacterData) -> String: return str(c.id))


# --- earning ---

func test_new_profile_starts_with_roster_and_shards() -> void:
	var p := MetaProfile.create(meta)
	assert_int(p.owned.size()).is_equal(meta.starting_roster.size())
	assert_int(p.shards).is_equal(meta.start_shards)


func test_win_pays_per_node_plus_boss_bonus() -> void:
	assert_int(MetaProfile.reward_for(meta, 12, true)).is_equal(12 * meta.shards_per_node + meta.shards_boss_bonus)


func test_defeat_pays_the_defeat_share_and_no_boss_bonus() -> void:
	var expected := floori(12 * meta.shards_per_node * meta.defeat_share)
	assert_int(MetaProfile.reward_for(meta, 12, false)).is_equal(expected)
	assert_int(expected).is_less(MetaProfile.reward_for(meta, 12, true))


func test_finish_run_adds_shards_and_rotates_stock_round() -> void:
	var p := MetaProfile.create(meta)
	var before := p.shards
	var earned := p.finish_run(meta, &"short", 5, false)
	assert_int(p.shards).is_equal(before + earned)
	assert_int(p.stock_round).is_equal(1)


# --- characters ---

func test_buy_new_character_then_duplicate_raises_star() -> void:
	var p := MetaProfile.create(meta)
	p.shards = 100000
	var c := _newcomer(p)
	var price := p.price_of(meta, c)
	assert_bool(p.buy_character(meta, c)).is_true()
	assert_int(p.star_of(c)).is_equal(1)
	assert_bool(p.buy_character(meta, c)).is_true()
	assert_int(p.star_of(c)).is_equal(2)
	assert_int(p.shards).is_equal(100000 - price * 2)


func test_cannot_buy_without_shards_or_past_max_star() -> void:
	var p := MetaProfile.create(meta)
	var c := _newcomer(p)
	p.shards = p.price_of(meta, c) - 1
	assert_bool(p.buy_character(meta, c)).is_false()
	p.shards = 1000000
	for i in meta.max_perm_star + 2:
		p.buy_character(meta, c)
	assert_int(p.star_of(c)).is_equal(meta.max_perm_star)


func test_sell_refunds_the_share_of_what_was_paid() -> void:
	var p := MetaProfile.create(meta)
	p.shards = 100000
	var c := _newcomer(p)
	var price := p.price_of(meta, c)
	p.buy_character(meta, c)
	p.buy_character(meta, c)  # two stars paid
	var before := p.shards
	assert_bool(p.sell_character(meta, c)).is_true()
	assert_int(p.shards).is_equal(before + floori(price * 2 * meta.sell_refund_share))
	assert_bool(p.owns(c)).is_false()


func test_must_keep_the_minimum_number_of_characters() -> void:
	var p := MetaProfile.create(meta)
	while p.owned.size() > meta.min_owned:
		assert_bool(p.sell_character(meta, registry.character(StringName(p.owned.keys()[0])))).is_true()
	var last := registry.character(StringName(p.owned.keys()[0]))
	assert_bool(p.can_sell(meta, last)).is_false()
	assert_bool(p.sell_character(meta, last)).is_false()
	assert_int(p.owned.size()).is_equal(meta.min_owned)


# --- slots and buffs ---

func test_squad_slot_prices_rise_then_stop_at_the_cap() -> void:
	var p := MetaProfile.create(meta)
	p.shards = 1000000
	for price in meta.squad_slot_prices:
		assert_int(p.squad_slot_price(meta)).is_equal(price)
		var before := p.shards
		assert_bool(p.buy_squad_slot(meta)).is_true()
		assert_int(p.shards).is_equal(before - price)
	assert_int(p.squad_slot_price(meta)).is_equal(-1)
	assert_bool(p.buy_squad_slot(meta)).is_false()
	assert_int(p.squad_slots).is_equal(meta.squad_slot_prices.size())


func test_back_slot_needs_shards() -> void:
	var p := MetaProfile.create(meta)
	p.shards = meta.back_slot_prices[0] - 1
	assert_bool(p.buy_back_slot(meta)).is_false()
	p.shards = meta.back_slot_prices[0]
	assert_bool(p.buy_back_slot(meta)).is_true()
	assert_int(p.shards).is_equal(0)
	assert_int(p.back_slots).is_equal(1)


func test_buffs_stop_at_their_cap() -> void:
	var p := MetaProfile.create(meta)
	p.shards = 100000000
	var buff := meta.buffs[0]
	for i in buff.cap + 3:
		p.buy_buff(buff)
	assert_int(p.buff_level(buff)).is_equal(buff.cap)


func test_slots_and_buffs_reach_a_new_run() -> void:
	var p := MetaProfile.create(meta)
	p.shards = 100000000
	p.buy_squad_slot(meta)
	for b in meta.buffs:
		p.buy_buff(b)
	var bonus := p.bonus(meta)
	var run := RunState.new(config, registry.balance(), config.roster.duplicate(), registry.upgrades(), &"short", 5, bonus)
	var plain := RunState.new(config, registry.balance(), config.roster.duplicate(), registry.upgrades(), &"short", 5)
	assert_int(run.owned.size()).is_equal(config.starting_squad_size + 1)
	assert_bool(run.gold > plain.gold).is_true()
	assert_bool(bonus.hp_share > 0.0).is_true()
	assert_bool(bonus.attack_share > 0.0).is_true()
	assert_bool(bonus.discount > 0.0).is_true()
	run.shop.offers[0] = registry.character(&"kiana")
	assert_int(run.offer_price(0)).is_less_equal(config.row_for(&"kiana").price)


# --- unlocks ---

func test_winning_short_unlocks_normal_only_and_a_defeat_unlocks_nothing() -> void:
	var p := MetaProfile.create(meta)
	var normal := config.difficulty(&"normal")
	var long_d := config.difficulty(&"long")
	assert_bool(p.difficulty_unlocked(config.difficulty(&"short"))).is_true()
	assert_bool(p.difficulty_unlocked(normal)).is_false()
	p.finish_run(meta, &"short", 3, false)
	assert_bool(p.difficulty_unlocked(normal)).is_false()
	p.finish_run(meta, &"short", 12, true)
	assert_bool(p.difficulty_unlocked(normal)).is_true()
	assert_bool(p.difficulty_unlocked(long_d)).is_false()
	p.finish_run(meta, &"normal", 20, true)
	assert_bool(p.difficulty_unlocked(long_d)).is_true()


# --- hub stock ---

func test_stock_is_stable_between_visits_and_has_the_set_size() -> void:
	var p := MetaProfile.create(meta)
	var first := _ids(p.stock(meta, config.roster))
	assert_array(_ids(p.stock(meta, config.roster))).is_equal(first)
	assert_int(first.size()).is_equal(mini(meta.stock_size, config.roster.size()))


func test_stock_survives_a_reload_but_changes_after_a_run() -> void:
	var p := MetaProfile.create(meta)
	var first := _ids(p.stock(meta, config.roster))
	var reloaded := MetaProfile.from_dict(JSON.parse_string(JSON.stringify(p.to_dict())), meta, registry)
	assert_array(_ids(reloaded.stock(meta, config.roster))).is_equal(first)
	# one run could roll the same stock by chance, so look over a few runs
	var changed := false
	for i in 8:
		p.finish_run(meta, &"short", 1, false)
		if _ids(p.stock(meta, config.roster)) != first:
			changed = true
	assert_bool(changed).is_true()


# --- saving ---

func test_profile_file_round_trip_uses_a_temp_path() -> void:
	SaveStore.path_override = "user://test_meta_tmp.cfg"
	SaveStore.delete_profile()
	var p := MetaProfile.create(meta)
	p.shards = 1000
	p.buy_character(meta, _newcomer(p))
	p.buy_squad_slot(meta)
	p.finish_run(meta, &"short", 12, true)
	SaveStore.save_profile(p.to_dict())
	var loaded := MetaProfile.from_dict(SaveStore.load_profile(), meta, registry)
	assert_dict(loaded.to_dict()).is_equal(p.to_dict())


func test_damaged_profile_data_gives_a_new_profile() -> void:
	var p := MetaProfile.from_dict({"owned": "junk"}, meta, registry)
	assert_int(p.owned.size()).is_equal(meta.starting_roster.size())
	assert_int(p.shards).is_equal(meta.start_shards)

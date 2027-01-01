extends GdUnitTestSuite
## What a run refuses: moving to a node that is not allowed, and loading a damaged, half-written or old save.
## A refused save means no run and a line for the menu; the file stays until a new run writes over it.

## A path of its own, so the owner's saved run (user://run_save.json) is never touched.
const SAVE := "user://test_run_refusals_tmp.cfg"

var registry: ContentRegistry
var config: RunConfig


func before_test() -> void:
	registry = Content.registry
	config = registry.run_config()
	SaveStore.path_override = SAVE


func after_test() -> void:
	SaveStore.delete_run()
	SaveStore.path_override = ""
	RunSession.clear()


func _run() -> RunState:
	return RunState.new(config, registry.balance(), [], [], &"short", 7)


# --- the map ---

func test_only_linked_nodes_can_be_chosen() -> void:
	var run := _run()
	for bad: int in [-1, run.map.nodes.size(), run.map.layers[1][0], run.map.boss_node().id]:
		assert_bool(run.choose_node(bad)).override_failure_message("node %d" % bad).is_false()
		assert_int(run.current_node).is_equal(-1)
		assert_bool(run.is_open()).is_false()
	var first := run.available_nodes()[0].id
	assert_bool(run.choose_node(first)).is_true()
	# nothing else can be picked while a node is open
	assert_array(run.available_nodes()).is_empty()
	assert_bool(run.choose_node(first)).is_false()
	assert_bool(run.choose_node(run.current().next[0])).is_false()
	assert_int(run.current_node).is_equal(first)
	run.finish_node()
	# afterwards only the nodes linked from here: not this one again, no other start node, nothing further on
	var linked := run.current().next
	for node in run.map.nodes:
		if not linked.has(node.id):
			assert_bool(run.choose_node(node.id)).override_failure_message("node %d" % node.id).is_false()
	assert_int(run.current_node).is_equal(first)
	assert_bool(run.choose_node(linked[0])).is_true()


func test_a_finished_run_refuses_every_node() -> void:
	var run := _run()
	run.over = true
	for node in run.map.nodes:
		assert_bool(run.choose_node(node.id)).is_false()


# --- wrong actions ---

## A run with gold to spend, a second hero to sell and a weapon in the bag.
func _rich_run() -> RunState:
	var run := _run()
	run.gold = 1000
	run.team.add_to_bench(OwnedHero.make(run.all_heroes()[0].data))
	run.bag.add(OwnedWeapon.make(config.weapons[0]))
	return run


func _open_fight(run: RunState) -> void:
	assert_bool(run.choose_node(run.available_nodes()[0].id)).is_true()
	run.current().kind = RunNode.Kind.EASY_FIGHT


## `action` is refused during a fight and after the run has ended, and changes nothing.
func _assert_no_trade(action: Callable) -> void:
	var fighting := _rich_run()
	_open_fight(fighting)
	var ended := _rich_run()
	ended.over = true
	for run: RunState in [fighting, ended]:
		var before := JSON.stringify(run.to_dict())
		assert_bool(action.call(run)).is_false()
		assert_str(JSON.stringify(run.to_dict())).is_equal(before)
	assert_bool(action.call(_rich_run())).is_true()  # between stops it works


func test_no_hero_is_bought_during_a_fight_or_after_the_run() -> void:
	_assert_no_trade(func(run: RunState) -> bool: return run.buy_offer(0))


func test_no_hero_is_sold_during_a_fight_or_after_the_run() -> void:
	_assert_no_trade(func(run: RunState) -> bool: return run.sell_hero(RunTeam.Place.BENCH, 0))


func test_no_xp_is_bought_during_a_fight_or_after_the_run() -> void:
	_assert_no_trade(func(run: RunState) -> bool: return run.buy_xp())


func test_the_shop_is_not_refreshed_during_a_fight_or_after_the_run() -> void:
	_assert_no_trade(func(run: RunState) -> bool: return run.refresh_shop())


func test_no_weapon_is_sold_during_a_fight_or_after_the_run() -> void:
	_assert_no_trade(func(run: RunState) -> bool: return run.sell_weapon(0))


func test_a_fight_starts_only_on_an_open_fight_stop_with_someone_in_front() -> void:
	var run := _run()
	assert_object(run.start_battle()).is_null()  # no stop chosen yet
	_open_fight(run)
	run.current().kind = RunNode.Kind.REWARD
	assert_object(run.start_battle()).is_null()
	run.current().kind = RunNode.Kind.EASY_FIGHT
	var front := run.team.board.slots.duplicate()
	run.team.board.slots.fill(null)
	assert_object(run.start_battle()).is_null()
	run.team.board.slots.assign(front)
	run.over = true
	assert_object(run.start_battle()).is_null()
	run.over = false
	assert_object(run.start_battle()).is_not_null()
	run.finish_node()
	assert_object(run.start_battle()).is_null()  # the stop is closed


func test_a_starting_squad_is_cut_to_its_size() -> void:
	var picks: Array = config.roster.slice(0, config.starting_squad_size + 2)
	var run := RunState.new(config, registry.balance(), [], [], &"short", 7, picks)
	assert_int(run.all_heroes().size()).is_equal(config.starting_squad_size)
	assert_int(run.pool.total()).is_equal(config.pool_copies * config.characters.size() - config.starting_squad_size)


func test_a_starting_hero_the_run_cannot_hold_is_left_out() -> void:
	var unfinished: CharacterData = config.roster[0].duplicate()
	unfinished.default_skin = null
	var run := RunState.new(config, registry.balance(), [], [], &"short", 7, [unfinished, config.roster[1]])
	assert_int(run.all_heroes().size()).is_equal(1)
	assert_str(run.all_heroes()[0].data.id).is_equal(config.roster[1].id)


# --- damaged saves ---

## The run data as it comes back from the file.
func _saved_data() -> Dictionary:
	return JSON.parse_string(JSON.stringify(_run().to_dict()))


## Writes `text` as the run save and resumes: there must be no run, the file untouched, and a reason.
func _assert_no_save(text: String, why: String) -> void:
	assert_str(SaveStore._run_path()).is_not_equal(SaveStore.RUN_SAVE_PATH)
	var file := FileAccess.open(SaveStore._run_path(), FileAccess.WRITE)
	file.store_string(text)
	file.close()
	assert_bool(RunSession.resume()).override_failure_message("resumed from " + why).is_false()
	assert_object(RunSession.state).is_null()
	assert_str(FileAccess.get_file_as_string(SaveStore._run_path())).override_failure_message("file changed: " + why).is_equal(text)
	assert_str(RunSession.load_problem()).override_failure_message("no reason: " + why).is_not_empty()


func test_an_untouched_save_does_resume() -> void:
	SaveStore.save_run(_run().to_dict())
	assert_bool(RunSession.resume()).is_true()
	assert_object(RunSession.state).is_not_null()


func test_a_broken_or_half_written_file_is_no_save() -> void:
	var whole := JSON.stringify(_run().to_dict())
	_assert_no_save("", "an empty file")
	_assert_no_save(whole.left(whole.length() / 2), "half a file")
	_assert_no_save(whole.left(whole.length() - 1), "a file missing its last character")
	_assert_no_save("not a save at all {{{", "plain text")
	_assert_no_save("[1, 2, 3]", "a list")
	_assert_no_save("{}", "an empty record")


func test_a_save_with_a_missing_or_impossible_part_is_no_save() -> void:
	# [key, value]; a null value removes the key
	for damage: Array in [["version", null], ["version", RunState.SAVE_VERSION - 1], ["seed", null], ["seed", "abc"],
			["rng_state", null], ["weapon_rng_state", null], ["difficulty", null], ["current_node", 999],
			["pool", 5], ["board", null], ["weapon_bag", [5]]]:
		var data := _saved_data()
		if damage[1] == null:
			data.erase(damage[0])
		else:
			data[damage[0]] = damage[1]
		_assert_no_save(JSON.stringify(data), "%s = %s" % damage)


func test_a_save_with_the_wrong_kind_of_value_is_no_save() -> void:
	var hero := _saved_data()
	var slot: int = (hero["board"] as Array).find_custom(func(h: Variant) -> bool: return h != null)
	hero["board"][slot] = 5
	_assert_no_save(JSON.stringify(hero), "a number for a hero")
	for damage: Array in [["rank", []], ["hp_share", null], ["weapon", 5], ["weapon", {"id": "x", "rank": []}]]:
		var data := _saved_data()
		data["board"][slot][damage[0]] = damage[1]
		_assert_no_save(JSON.stringify(data), "hero %s = %s" % damage)
	for damage: Array in [["board", "text"], ["bench", 5], ["shop", 5], ["weapon_shop", "text"], ["version", []], ["gold", []],
			["weapon_bag", 0], ["node_open", "text"], ["rarity_boost", null], ["pool", {"x": []}]]:
		var data := _saved_data()
		data[damage[0]] = damage[1]
		_assert_no_save(JSON.stringify(data), "%s = %s" % damage)

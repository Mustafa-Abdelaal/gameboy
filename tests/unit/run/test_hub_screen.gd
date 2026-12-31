extends GdUnitTestSuite
## The hub screen: what a won fight gave, moving heroes by keys and by dragging.

const HUB := "res://game/run_ui/team_hub.tscn"
const SAVE := "user://test_hub_screen_tmp.cfg"

var registry: ContentRegistry
var config: RunConfig


func before_test() -> void:
	SaveStore.path_override = SAVE
	registry = Content.registry
	config = registry.run_config()


func after_test() -> void:
	DirAccess.remove_absolute(SAVE)
	SaveStore.path_override = ""
	RunSession.clear()


func _run() -> RunState:
	return RunState.new(config, registry.balance(), config.roster.duplicate(), registry.upgrades(), &"short", 7)


func _hub(run: RunState) -> RunTeamHub:
	RunSession.state = run
	var hub: RunTeamHub = load(HUB).instantiate()
	add_child(hub)
	auto_free(hub)
	await _frames(4)
	return hub


func _frames(count := 2) -> void:
	for i in count:
		await get_tree().process_frame


func _report(hub: Node) -> String:
	var panel := hub.find_child("FightReport", true, false)
	return (panel.get_child(0) as Label).text if panel != null else ""


# --- what a won fight gave ---

func _win(run: RunState) -> void:
	for node in run.available_nodes():
		if node.kind != RunNode.Kind.REWARD:
			run.choose_node(node.id)
			break
	var sim := run.start_battle()
	for unit in sim.enemies:
		unit.hp = 0
	sim.outcome = BattleSim.Outcome.VICTORY
	run.finish_battle(sim)


func test_the_hub_says_what_the_fight_gave() -> void:
	var run := _run()
	_win(run)
	assert_int(run.last_fight_gold).is_greater(0)
	assert_int(run.last_weapon_drops.size()).is_equal(config.weapon_drops_per_node)
	var text := _report(await _hub(run))
	assert_str(text).contains("+%d gold" % run.last_fight_gold)
	assert_str(text).contains(run.last_weapon_drops[0].data.display_name)
	assert_str(text).not_contains("lost")


func test_a_new_run_has_no_fight_report() -> void:
	assert_str(_report(await _hub(_run()))).is_empty()


func test_a_drop_that_does_not_fit_is_said_and_stays_lost() -> void:
	var run := _run()
	run.bag.cap = 0
	_win(run)
	assert_int(run.bag.items.size()).is_equal(0)
	assert_int(run.last_weapon_drops.size()).is_equal(0)
	assert_int(run.last_lost_drops.size()).is_equal(config.weapon_drops_per_node)
	var text := _report(await _hub(run))
	assert_str(text).contains("bag full")
	assert_str(text).contains(run.last_lost_drops[0].data.display_name)


# --- ranks are dots, stars are rarity ---

func test_a_rank_is_written_with_dots() -> void:
	var hero := OwnedHero.make(config.roster[0], 2)
	var text := RunSession.hero_text(hero)
	assert_str(text).contains("●●" + "○".repeat(config.max_rank - 2))
	assert_str(text).not_contains("★")

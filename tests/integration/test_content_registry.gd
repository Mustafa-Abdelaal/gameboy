extends GdUnitTestSuite
## The registry finds the shipped content, and the shipped sandbox battle runs.

const F := preload("res://tests/helpers/combat_fixtures.gd")


func _registry() -> ContentRegistry:
	var registry := ContentRegistry.new()
	registry.load_all()
	return registry


func test_finds_all_shipped_content() -> void:
	var registry := _registry()
	assert_array(Array(registry.failed_paths)).is_empty()
	assert_int(registry.all_resources().size()).is_equal(ContentRegistry.list_files("res://content").size())
	assert_array(registry.ids_of(&"CharacterData")).contains_exactly_in_any_order([&"ashbrand", &"liora"])
	assert_array(registry.ids_of(&"EnemyData")).contains_exactly_in_any_order([&"mire_gnawer", &"hollow_sentinel"])
	assert_array(registry.ids_of(&"EncounterData")).contains_exactly([&"bog_ambush"])
	assert_int(registry.all_of(&"SkillData").size()).is_equal(9)
	assert_int(registry.all_of(&"SkinData").size()).is_equal(6)
	assert_object(registry.balance()).is_not_null()
	assert_object(registry.sandbox()).is_not_null()
	assert_object(registry.character(&"ashbrand").basic).is_same(registry.skill(&"ashbrand_basic"))


func test_shipped_content_is_valid() -> void:
	var problems := ContentValidator.validate(_registry().all_resources())
	assert_array(Array(problems)).is_empty()


func test_reload_gives_fresh_copies() -> void:
	var registry := _registry()
	var before := registry.character(&"ashbrand")
	registry.reload()
	var after := registry.character(&"ashbrand")
	assert_object(after).is_not_null()
	assert_object(after).is_not_same(before)
	assert_int(after.attack).is_equal(before.attack)


func test_shipped_sandbox_battle_reaches_an_end() -> void:
	var registry := _registry()
	var sim := BattleSim.from_sandbox(registry.sandbox(), registry.balance())
	var lines := F.auto_play(sim)
	assert_bool(sim.is_over()).is_true()
	assert_str(lines[-1]).starts_with("BATTLE_ENDED")

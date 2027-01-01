extends GdUnitTestSuite
## The registry finds the shipped content, and the shipped sandbox battle runs.

const F := preload("res://tests/helpers/combat_fixtures.gd")
const EDITED_FILE := "res://content/moves/ashbrand_basic.tres"
const EDITED_MULTIPLIER := 3.25  # tune-ok
const EDITED_SOUNDS := "res://content/audio/sounds/alice.tres"

## The edited file's original text while a test has it changed, else "".
var _original_text := ""
var _edited_file := EDITED_FILE
var _reloaded := false


func after_test() -> void:
	_restore()
	# A reload here takes the shared files out of Godot's cache, so the game's own registry would keep
	# objects that no longer know their file (the next test could not save one).
	if _reloaded:
		_reloaded = false
		Content.reload()


func _restore() -> void:
	if _original_text.is_empty():
		return
	_write(_edited_file, _original_text)
	_original_text = ""


func _write(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	assert_object(file).override_failure_message("cannot write %s" % path).is_not_null()
	file.store_string(text)
	file.close()


## How Godot writes a float in a .tres file (1.0 stays "1.0").
static func _tres_float(value: float) -> String:
	var text := str(value)
	return text if text.contains(".") else text + ".0"


func _registry() -> ContentRegistry:
	var registry := ContentRegistry.new()
	registry.load_all()
	return registry


func test_finds_all_shipped_content(timeout := 900000) -> void:  # tune-ok: the first test here loads the whole game
	var registry := _registry()
	assert_array(Array(registry.failed_paths)).is_empty()
	assert_int(registry.all_resources().size()).is_equal(ContentRegistry.list_files("res://content").size())
	assert_array(registry.ids_of(&"CharacterData")).contains([&"ashbrand", &"liora", &"tamsin", &"brann", &"dax", &"mora"])
	assert_array(registry.ids_of(&"EnemyData")).contains([&"mire_gnawer", &"hollow_sentinel", &"bog_spitter", &"marsh_brute"])
	assert_array(registry.ids_of(&"EncounterData")).contains([&"bog_ambush", &"rehearsal"])
	assert_int(registry.all_of(&"MoveData").size()).is_greater_equal(11)
	assert_int(registry.all_of(&"SkinData").size()).is_greater_equal(6)
	assert_object(registry.balance()).is_not_null()
	assert_object(registry.sandbox()).is_not_null()
	assert_object(registry.character(&"ashbrand").basic).is_same(registry.move(&"ashbrand_basic"))


func test_shipped_content_is_valid() -> void:
	var problems := ContentValidator.validate(_registry().all_resources())
	assert_array(Array(problems)).is_empty()


## Changes one number deep inside the content (a skill's damage multiplier,
## which the character only points to), reloads, and reads the new number
## through character -> skill -> effect. The file is put back afterwards, also
## in after_test() if an assert stops the test early.
func test_reload_reads_edited_nested_data(timeout := 900000) -> void:  # tune-ok
	var registry := _registry()
	var before := registry.character(&"ashbrand")
	var old_multiplier: float = before.basic.effects[0].multiplier
	assert_str(_original_text).is_empty()
	var text := FileAccess.get_file_as_string(EDITED_FILE)
	var needle := "multiplier = %s" % _tres_float(old_multiplier)
	assert_bool(text.contains(needle)).override_failure_message(
		"expected '%s' in %s" % [needle, EDITED_FILE]).is_true()
	_original_text = text
	_write(EDITED_FILE, text.replace(needle, "multiplier = %s" % _tres_float(EDITED_MULTIPLIER)))

	_reloaded = true
	registry.reload()
	var after := registry.character(&"ashbrand")
	_restore()

	assert_object(after).is_not_same(before)
	assert_float(after.basic.effects[0].multiplier).is_equal(EDITED_MULTIPLIER)
	assert_float(before.basic.effects[0].multiplier).is_equal(old_multiplier)
	assert_str(FileAccess.get_file_as_string(EDITED_FILE)).is_equal(text)


## The sound list is the shared file plus one per hero: an edit in a hero's file shows after F9 too.
func test_reload_reads_an_edited_hero_sound() -> void:
	var registry := _registry()
	var before := registry.audio().entry(&"alice_vo_die").volume_db
	var shared := registry.audio().entry(&"swing")
	var text := FileAccess.get_file_as_string(EDITED_SOUNDS)
	var needle := 'path = "res://assets/audio/alice/voice/alice_noted.wav"\nvolume_db = %s' % _tres_float(before)
	assert_bool(text.contains(needle)).is_true()
	_edited_file = EDITED_SOUNDS
	_original_text = text
	_write(EDITED_SOUNDS, text.replace(needle, needle.replace(_tres_float(before), _tres_float(before - 1.0))))

	_reloaded = true
	registry.reload()
	var after := registry.audio().entry(&"alice_vo_die").volume_db
	_restore()

	assert_object(shared).is_not_null()
	assert_float(after).is_equal(before - 1.0)
	assert_str(FileAccess.get_file_as_string(EDITED_SOUNDS)).is_equal(text)


func test_shipped_sandbox_battle_reaches_an_end() -> void:
	var registry := _registry()
	var sim := BattleSim.from_sandbox(registry.sandbox(), registry.balance())
	var lines := F.auto_play(sim)
	assert_bool(sim.is_over()).is_true()
	assert_str(lines[-1]).starts_with("BATTLE_ENDED")


## F9 in a battle: the screens' own cached config files must be read again too.
func test_a_content_reload_renews_the_cached_screen_configs() -> void:
	var getters: Array[Callable] = [TeamSelectConfig.get_config, StatusIcons.get_icons,
			TeamBannerConfig.get_config, AttributeIcons.get_icons, UiStyle.get_style]
	var before := getters.map(func(g: Callable) -> Resource: return g.call())
	Content.reload()
	for i in getters.size():
		assert_object(getters[i].call()).override_failure_message(str(getters[i])).is_not_same(before[i])


## A windowless run loads files when they are asked for (Content). That must not change any answer: same types, same ids in
## the same order, same objects.
func test_loading_when_asked_gives_the_same_answers() -> void:
	var full := _registry()
	var asked := ContentRegistry.new()
	asked.load_when_asked()
	assert_object(asked.character(&"welt")).is_same(full.character(&"welt"))  # one from the middle first: the order must stay
	assert_array(asked._by_type.keys()).contains(full._by_type.keys())
	for type: StringName in asked._by_type:  # may hold a type with an id line but no `id` field: no answers from either
		assert_array(asked.ids_of(type)).override_failure_message(type).contains_exactly(full.ids_of(type))
		assert_bool(asked.all_of(type) == full.all_of(type)).override_failure_message(type).is_true()
	assert_int(asked.all_resources().size()).is_equal(full.all_resources().size())
	assert_array(Array(asked.failed_paths)).is_empty()


func test_loading_when_asked_loads_only_what_is_asked() -> void:
	var asked := ContentRegistry.new()
	asked.load_when_asked()
	assert_object(asked.balance()).is_not_null()
	assert_object(asked.character(&"nobody")).is_null()
	assert_array(asked._by_type[&"CharacterData"].values().filter(func(v: Variant) -> bool: return v is Resource)).is_empty()

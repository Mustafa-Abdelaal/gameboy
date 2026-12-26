extends GdUnitTestSuite
## The large hero view: a picture at once, the model only after a rest, and stale requests dropped.

const SAVE := "user://test_hero_view.cfg"

var _view: HeroView
var _shown: Array = []


func before_test() -> void:
	SaveStore.path_override = SAVE
	DirAccess.remove_absolute(SAVE)
	_shown = []
	_view = auto_free(HeroView.new())
	add_child(_view)
	_view.size = Vector2(588, 816)
	_view.model_shown.connect(func(h: CharacterData) -> void: _shown.append(String(h.id)))


func after_test() -> void:
	DirAccess.remove_absolute(SAVE)
	SaveStore.path_override = ""


func _hero(id: StringName) -> CharacterData:
	return Content.registry.character(id)


func _rest() -> void:
	await await_millis(int(TeamSelectConfig.get_config().model_rest_time * 1000.0) + 300)


func test_running_over_many_heroes_builds_only_the_one_rested_on() -> void:
	var all := Content.registry.all_of(&"CharacterData")
	for res in all:
		_view.show_hero(res as CharacterData)
		assert_bool(_view.has_model()).is_false()
	_view.show_hero(_hero(&"mash"))
	await _rest()
	assert_int(_view.models_built).is_equal(1)
	assert_array(_shown).contains_exactly(["mash"])
	assert_bool(_view.has_model()).is_true()
	_view.show_hero(_hero(&"mydei"))
	assert_bool(_view.has_model()).is_false()  # the old model goes at once


func test_a_load_that_finishes_late_is_dropped() -> void:
	_view.load_in_background = true
	_view.show_hero(_hero(&"mash"))
	_view._start_load()  # asked for, not collected yet
	_view.show_hero(_hero(&"mydei"))
	await _rest()
	await await_millis(500)
	assert_array(_shown).contains_exactly(["mydei"])
	assert_int(_view.models_built).is_equal(1)


func test_another_look_of_the_same_hero_is_built_at_once() -> void:
	var mash := _hero(&"mash")
	_view.show_hero(mash)
	await _rest()
	HeroLooks.choose(mash, mash.skins[1])
	_view.show_hero(mash)
	assert_int(_view.models_built).is_equal(2)


func test_a_hero_without_a_model_keeps_the_picture() -> void:
	var bare := CharacterData.new()
	bare.id = &"bare"
	bare.display_name = "Bare"
	bare.default_skin = SkinData.new()
	_view.show_hero(bare)
	await _rest()
	assert_bool(_view.has_model()).is_false()
	_view.show_hero(null)
	assert_object(_view.hero()).is_null()

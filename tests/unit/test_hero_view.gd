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


## Team select: the view swaps heroes instead of clearing the stage.
func _swapping_on(id: StringName) -> void:
	_view.swaps = true
	_view.show_hero(_hero(id))
	await _built(1)


func _built(count: int) -> void:
	for i in 600:
		if _view.models_built >= count:
			return
		await await_idle_frame()


func _on_show() -> Array:
	return _view.find_children("*", "SubViewportContainer", true, false).filter(
			func(c: Node) -> bool: return not c.is_queued_for_deletion())


func test_swapping_keeps_the_old_hero_until_the_next_is_ready() -> void:
	await _swapping_on(&"mash")
	assert_int(_view.models_built).is_equal(1)
	_view.show_hero(_hero(&"mydei"))
	assert_int(_on_show().size()).is_equal(1)  # Mash still stands there
	assert_float(_view._standin.modulate.a).is_equal(0.0)  # and no flat picture came
	await _built(2)
	assert_array(_shown).contains_exactly(["mash", "mydei"])
	await await_millis(int(TeamSelectConfig.get_config().swap_time * 1000.0) + 200)
	assert_int(_on_show().size()).is_equal(1)  # only one model stays in memory


## Another look of the same hero stands there solid and white at once; with the player's flashes off it just fades in.
func test_another_look_flashes_unless_the_player_switched_flashes_off() -> void:
	await _swapping_on(&"mash")
	_view.closeness = 2.0
	_view.flashes = true
	var mash := _hero(&"mash")
	for on: bool in [true, false]:
		SaveStore.save_flashes(on)
		var made := _view.models_built + 1
		_view.show_hero(mash, mash.skins[1 if on else 2])
		await _built(made)
		var lit: Variant = (_view._model.material as ShaderMaterial).get_shader_parameter("flash")
		assert_bool(lit != null).is_equal(on)
		if on:
			assert_float(_view._model.modulate.a).is_equal(1.0)
	SaveStore.save_flashes(true)


## A look built on another look: its worn() is a new object every time it is asked for.
func test_swapping_to_a_look_with_a_base_shows_it_once() -> void:
	await _swapping_on(&"mash")
	var mash := _hero(&"mash")
	var made := 1
	for look in mash.skins:
		if look.base == null:
			continue
		_view.show_hero(mash, look)
		made += 1
		await _built(made)
		assert_int(_view.models_built).is_equal(made)
		assert_bool(_view.has_model()).is_true()
	assert_int(made).is_greater(1)


func test_swapping_back_to_the_hero_still_on_show_makes_nothing() -> void:
	await _swapping_on(&"mash")
	var stage := _view.stage()
	_view.show_hero(_hero(&"mydei"))
	_view.show_hero(_hero(&"mash"))
	assert_object(_view.stage()).is_same(stage)
	await _rest()
	assert_int(_view.models_built).is_equal(1)


func test_swapping_through_many_heroes_makes_only_the_last() -> void:
	await _swapping_on(&"mash")
	for res in Content.registry.all_of(&"CharacterData"):
		_view.show_hero(res as CharacterData)
	_view.show_hero(_hero(&"welt"))
	await _built(2)
	await _rest()
	assert_array(_shown).contains_exactly(["mash", "welt"])


func test_leaving_while_a_model_is_being_made_is_safe() -> void:
	await _swapping_on(&"mash")
	_view.show_hero(_hero(&"mydei"))
	for i in 600:
		if _view._making >= 0:
			break
		await await_idle_frame()
	remove_child(_view)
	assert_int(_view._making).is_equal(-1)
	add_child(_view)

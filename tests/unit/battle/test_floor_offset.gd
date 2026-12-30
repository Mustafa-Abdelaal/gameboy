extends GdUnitTestSuite
## The standard floor height (docs/pipeline/body-profiles.md, "Floor offset"): the view lowers a model by its body
## profile's floor_offset, and a body that floats keeps its height.

const VIEW_SCENE := preload("res://game/battle/combatant_view.tscn")
const CONFIG_PATH := "res://content/presentation/battle_presentation.tres"
const KIANA_PROFILE := "res://content/body_profiles/kiana.tres"
const KIANA_SKIN := "res://content/skins/kiana_default.tres"  # the skin that wears that body; not her default skin
const FLOATER_PROFILE := "res://content/body_profiles/aml_minion03.tres"


func test_the_view_lowers_the_model_by_its_profiles_floor_offset() -> void:
	var profile := load(KIANA_PROFILE) as BodyProfile
	var unit := Combatant.from_character(load("res://content/characters/kiana.tres") as CharacterData, 0)
	unit.skin = load(KIANA_SKIN) as SkinData
	var view: CombatantView = VIEW_SCENE.instantiate()
	view.auto_tick = false
	add_child(view)
	view.setup(unit, load(CONFIG_PATH) as BattlePresentationConfig)
	auto_free(view)
	assert_float(profile.floor_offset).is_greater(0.0)
	assert_float(view._model.position.y).is_equal_approx(-profile.floor_offset * view._model.scale.y, 0.0001)


func test_a_floating_body_may_not_carry_a_floor_offset() -> void:
	var profile := (load(FLOATER_PROFILE) as BodyProfile).duplicate() as BodyProfile
	assert_bool(profile.floats).is_true()
	assert_array(profile.validate()).is_empty()
	profile.floor_offset = 0.1
	assert_int(profile.validate().size()).is_equal(1)

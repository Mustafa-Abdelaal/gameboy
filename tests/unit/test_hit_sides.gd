extends GdUnitTestSuite
## Directional hit clips: which side a blow came from, and the clip a unit plays for it.

const VIEW_SCENE := preload("res://game/battle/combatant_view.tscn")
const CONFIG_PATH := "res://content/presentation/battle_presentation.tres"
const ENEMIES: Array[String] = ["aml_minion02", "aml_minion03", "flame_reaver"]


## A unit at the origin facing +X, so the sides only come out right if the view's own facing is used.
func _view(skin_path: String) -> CombatantView:
	var welt := load("res://content/characters/welt.tres") as CharacterData
	var unit := Combatant.from_character(welt, 0)
	unit.skin = load(skin_path) as SkinData
	var view: CombatantView = VIEW_SCENE.instantiate()
	view.auto_tick = false
	add_child(view)
	view.setup(unit, load(CONFIG_PATH) as BattlePresentationConfig)
	view.place(Vector3.ZERO, Vector3.RIGHT)
	auto_free(view)
	return view


func test_the_angle_splits_front_sides_and_back() -> void:
	var lib := FeedbackLibrary.new()
	lib.hit_front_half_angle_degrees = 30.0
	var from := func(degrees: float) -> StringName: return lib.hit_side_moment(Vector3.FORWARD.rotated(Vector3.UP, -deg_to_rad(degrees)))
	assert_str(from.call(29.0)).is_empty()
	assert_str(from.call(-29.0)).is_empty()
	assert_str(from.call(31.0)).is_equal("hit_right")
	assert_str(from.call(-31.0)).is_equal("hit_left")
	assert_str(from.call(149.0)).is_equal("hit_right")
	assert_str(from.call(151.0)).is_equal("hit_back")
	assert_str(from.call(-151.0)).is_equal("hit_back")
	assert_str(lib.hit_side_moment(Vector3.ZERO)).is_empty()


func test_the_enemies_play_the_clip_of_the_side_the_blow_came_from() -> void:
	for id in ENEMIES:
		var view := _view("res://content/skins/%s_default.tres" % id)
		# Facing +X: ahead is +X, the unit's right is +Z. blow_dir runs from the attacker to the unit.
		var cases := {Vector3.LEFT: "HF", Vector3.RIGHT: "HB", Vector3.BACK: "HL", Vector3.FORWARD: "HR", Vector3.ZERO: "HF"}
		for blow: Vector3 in cases:
			for tier in [FeedbackLibrary.Tier.LIGHT, FeedbackLibrary.Tier.HEAVY]:
				assert_str(view.hit_clip({}, tier, blow)).is_equal("imported/Ani_Hit_" + cases[blow])


## The models' own left and right hands say which side is which: left is -X once the view faces -Z.
func test_the_enemy_models_face_the_way_their_view_faces() -> void:
	for id in ENEMIES:
		var view := _view("res://content/skins/%s_default.tres" % id)
		var skeleton := view._skeleton
		var at := func(bone: String) -> Vector3: return view.to_local(skeleton.to_global(skeleton.get_bone_global_rest(skeleton.find_bone(bone)).origin))
		assert_float((at.call("LeftHand") as Vector3).x).is_less((at.call("RightHand") as Vector3).x)


func test_a_skin_without_side_clips_plays_the_same_from_every_side() -> void:
	var view := _view("res://content/skins/welt_default.tres")
	for blow: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.BACK, Vector3.FORWARD]:
		assert_str(view.hit_clip({}, FeedbackLibrary.Tier.HEAVY, blow)).is_equal("imported/Ani_Hit_H")
		assert_str(view.hit_clip({}, FeedbackLibrary.Tier.LIGHT, blow)).is_equal("imported/Ani_Hit_L")


func test_a_flash_from_behind_plays_the_back_clip() -> void:
	var view := _view("res://content/skins/aml_minion02_default.tres")
	view.flash({}, FeedbackLibrary.Tier.LIGHT, 1.0, Vector3.RIGHT)
	assert_str(view._anim.current_animation).is_equal("imported/Ani_Hit_HB")

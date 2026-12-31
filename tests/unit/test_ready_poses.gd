extends GdUnitTestSuite
## The waiting pose per attack (SkinData.ready_poses): the link to it, the link back, and a move in the middle.

const VIEW_SCENE := preload("res://game/battle/combatant_view.tscn")
const CONFIG_PATH := "res://content/presentation/battle_presentation.tres"
const LINK := "imported/Ani_Skill01toSkill02"
const LOOP := "imported/Ani_Skill02_Ready_Loop"
const BACK := "imported/Ani_Skill02toSkill01"
const PLAIN_LOOP := "imported/Ani_Skill01_Ready_Loop"
const PAST_ANY_CLIP := 20.0  # tune-ok


func _view(hero: String, skin: SkinData = null) -> CombatantView:
	var unit := Combatant.from_character(load("res://content/characters/%s.tres" % hero) as CharacterData, 0)
	if skin != null:
		unit.skin = skin
	var view: CombatantView = VIEW_SCENE.instantiate()
	view.auto_tick = false
	add_child(view)
	view.setup(unit, load(CONFIG_PATH) as BattlePresentationConfig)
	auto_free(view)
	return view


func _plays(view: CombatantView, clip: String, then: String) -> void:
	assert_str(view._anim.current_animation).is_equal(clip)
	assert_str(view._anim.get_queue()[0]).is_equal(then)


func test_welt_and_archer_go_through_the_link_to_the_attacks_pose_and_back() -> void:
	for hero: String in ["welt", "archer"]:
		var view := _view(hero)
		view.begin_ready()
		view.ready_for(StringName(hero + "_light"))
		_plays(view, LINK, LOOP)
		view._anim.advance(PAST_ANY_CLIP)
		view._anim.advance(0.0)
		assert_str(view._anim.current_animation).is_equal(LOOP)
		view.ready_for(StringName(hero + "_heavy"))  # the same pose: nothing restarts
		assert_str(view._anim.current_animation).is_equal(LOOP)
		view.ready_for(StringName(hero + "_basic"))
		_plays(view, BACK, PLAIN_LOOP)


func test_fast_switching_ends_in_the_last_pick() -> void:
	var view := _view("welt")
	view.begin_ready()
	for i: int in 3:
		view.ready_for(&"welt_light")
		_plays(view, LINK, LOOP)
		view.ready_for(&"welt_basic")
		_plays(view, BACK, PLAIN_LOOP)
	view._anim.advance(PAST_ANY_CLIP)
	view._anim.advance(0.0)
	assert_str(view._anim.current_animation).is_equal(PLAIN_LOOP)


func test_a_move_chosen_in_the_middle_of_a_link_starts_at_once() -> void:
	var view := _view("welt")
	view.begin_ready()
	view.ready_for(&"welt_light")
	var clip := view.play_attack(false, &"welt_light")
	assert_str(view._anim.current_animation).is_equal(String(clip))
	assert_array(view._anim.get_queue()).not_contains([LOOP])
	view.ready_for(&"welt_basic")  # no longer waiting
	assert_str(view._anim.current_animation).is_equal(String(clip))


func test_the_next_turn_starts_in_the_plain_pose_again() -> void:
	var view := _view("welt")
	view.begin_ready()
	view.ready_for(&"welt_light")
	view.end_ready()
	view.begin_ready()
	view.ready_for(&"welt_light")
	_plays(view, LINK, LOOP)


func test_a_skin_without_ready_poses_keeps_its_one_pose() -> void:
	var skin := (load("res://content/skins/welt_default.tres") as SkinData).duplicate() as SkinData
	skin.ready_poses = {}
	var view := _view("welt", skin)
	view.begin_ready()
	var before := view._anim.current_animation
	view.ready_for(&"welt_light")
	assert_str(view._anim.current_animation).is_equal(before)

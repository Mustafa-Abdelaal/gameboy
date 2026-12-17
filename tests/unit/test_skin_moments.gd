extends GdUnitTestSuite
## Skin moments (SkinData.moments): the lookup, the validator's complaints, the empty-slot fallback
## and Welt's real heavy hit.

const VIEW_SCENE := preload("res://game/battle/combatant_view.tscn")
const CONFIG_PATH := "res://content/presentation/battle_presentation.tres"
const WELT_SKIN := "res://content/skins/welt_default.tres"


func _view(skin: SkinData = null) -> CombatantView:
	var welt := load("res://content/characters/welt.tres") as CharacterData
	var unit := Combatant.from_character(welt, 0)
	if skin != null:
		unit.skin = skin
	var view: CombatantView = VIEW_SCENE.instantiate()
	view.auto_tick = false
	add_child(view)
	view.setup(unit, load(CONFIG_PATH) as BattlePresentationConfig)
	auto_free(view)
	return view


func test_a_moment_the_skin_lists_is_found_and_others_are_empty() -> void:
	var skin := SkinData.new()
	skin.moments = {&"heavy_hit": &"lib/Big"}
	assert_str(skin.moment_clip(&"heavy_hit")).is_equal("lib/Big")
	assert_str(skin.moment_clip(&"light_hit")).is_empty()


func test_unknown_moment_names_and_missing_clips_are_named() -> void:
	var skin := SkinData.new()
	skin.moments = {&"heavy_hit": &"lib/Gone", &"heavy_hitt": &"lib/Big", &"revive": &"lib/Big"}
	var has_clip := func(clip: StringName) -> bool: return clip == &"lib/Big"
	var problems := skin.moment_problems(has_clip)
	assert_int(problems.size()).is_equal(2)
	assert_bool(problems.any(func(m: String) -> bool: return m.contains("heavy_hitt"))).is_true()
	assert_bool(problems.any(func(m: String) -> bool: return m.contains("lib/Gone"))).is_true()


func test_a_clean_skin_has_no_problems() -> void:
	var skin := SkinData.new()
	skin.moments = {&"revive": &"lib/Big"}
	assert_array(skin.moment_problems(func(_c: StringName) -> bool: return true)).is_empty()


func test_welts_moments_name_only_known_moments_and_clips_the_model_has() -> void:
	var skin := load(WELT_SKIN) as SkinData
	var view := _view()
	var problems := skin.moment_problems(func(clip: StringName) -> bool: return view._anim.has_animation(clip))
	assert_array(problems).is_empty()


func test_welts_heavy_hit_plays_ani_hit_h_and_a_light_hit_plays_ani_hit_l() -> void:
	var view := _view()
	assert_str(view.hit_clip({}, FeedbackLibrary.Tier.HEAVY)).is_equal("imported/Ani_Hit_H")
	assert_str(view.hit_clip({}, FeedbackLibrary.Tier.CRIT)).is_equal("imported/Ani_Hit_H")
	assert_str(view.hit_clip({}, FeedbackLibrary.Tier.LIGHT)).is_equal("imported/Ani_Hit_L")
	view.play_hit({}, FeedbackLibrary.Tier.HEAVY)
	assert_str(view._anim.current_animation).is_equal("imported/Ani_Hit_H")


func test_a_skin_without_moments_plays_what_it_played_before() -> void:
	var skin := (load(WELT_SKIN) as SkinData).duplicate() as SkinData
	skin.moments = {}
	var view := _view(skin)
	assert_str(view.hit_clip({}, FeedbackLibrary.Tier.HEAVY)).is_empty()  # no map rule either: the old hit clip
	view.play_hit({}, FeedbackLibrary.Tier.HEAVY)
	assert_str(view._anim.current_animation).is_equal(String(skin.anim_hit))


func test_stagger_plays_start_then_loops_and_recover_goes_back_to_idle() -> void:
	var view := _view()
	assert_bool(view.begin_stagger()).is_true()
	assert_str(view._anim.current_animation).is_equal("imported/Ani_State_Stun")
	assert_str(view._anim.get_queue()[0]).is_equal("imported/Ani_State_Stun_Loop")
	view.end_stagger()
	assert_str(view._anim.current_animation).is_equal("imported/Ani_State_Stun_Recover")


func test_no_stagger_clips_leave_the_unit_alone() -> void:
	var skin := (load(WELT_SKIN) as SkinData).duplicate() as SkinData
	skin.moments = {}
	var view := _view(skin)
	var before := view._anim.current_animation
	assert_bool(view.begin_stagger()).is_false()
	view.end_stagger()
	assert_str(view._anim.current_animation).is_equal(before)

extends GdUnitTestSuite
## What the path, hide, show and react cues do to one body: the real Welt view, its clock driven by hand.

const VIEW_SCENE := preload("res://game/battle/combatant_view.tscn")
const CONFIG_PATH := "res://content/presentation/battle_presentation.tres"
const STEP := 1.0 / 60.0
const FPS := 30
const NEAR := 0.001
const UP_AND_BACK: Array[String] = ["10 up 1 away 2", "30 home"]  # one second in all

var _view: CombatantView


func before_test() -> void:
	_view = VIEW_SCENE.instantiate()
	_view.auto_tick = false  # this test drives the clock
	add_child(_view)
	_view.setup(Combatant.from_character(load("res://content/characters/welt.tres"), 0), load(CONFIG_PATH))
	_view.position = Vector3(2, 0, 1)
	auto_free(_view)


func _tick(frames: int) -> void:
	for i in frames:
		_view.tick(STEP)


func _fly(lines := UP_AND_BACK) -> int:
	return _view.follow_path(BodyPath.parse(PackedStringArray(lines)), Vector3.LEFT, FPS)


func _is_home() -> bool:
	return _view.path_offset() == Vector3.ZERO and _view._reaction.position.length() < NEAR


## A shield's thin mark (EffectsPlayer gives it the meta "mark") stays round the body on its way, at its own height.
func test_a_shield_mark_goes_along_with_the_body() -> void:
	var mark: Node3D = auto_free(Node3D.new())
	mark.set_meta(&"mark", true)
	mark.position = Vector3.UP
	_view.add_child(mark)
	_fly()
	_tick(20)
	assert_vector(mark.position).is_equal_approx(Vector3(_view.path_offset_local().x, 1, _view.path_offset_local().z), Vector3.ONE * NEAR)
	assert_float(mark.position.length()).is_greater(1.5)
	_tick(41)
	assert_vector(mark.position).is_equal_approx(Vector3.UP, Vector3.ONE * NEAR)


func test_the_body_flies_away_from_the_other_fighter_and_comes_home() -> void:
	var home := _view.position
	var chest := _view.chest_position()
	var id := _fly()
	_tick(20)  # 10 frames of the timeline
	assert_vector(_view.path_offset()).is_equal_approx(Vector3(2, 1, 0), Vector3.ONE * NEAR)
	assert_vector(_view.chest_position() - chest).is_equal_approx(Vector3(2, 1, 0), Vector3.ONE * NEAR)
	assert_vector(_view.position).is_equal(home)  # only the picture moves
	assert_bool(_view.is_on_path(id)).is_true()
	_tick(41)
	assert_bool(_view.is_on_path(id)).is_false()
	assert_bool(_is_home()).is_true()


func test_a_tumbling_body_turns_over_its_middle_and_stands_again() -> void:
	_fly(["10 up 3 away 2 spin 0.5", "20 up 1 away 3 spin 1", "30 home"])
	_tick(20)  # half a turn: head down, the middle where it would be without the turn
	var middle := Vector3.UP * (load(CONFIG_PATH) as BattlePresentationConfig).body_cues.spin_height
	assert_vector(_view._reaction.transform.basis.y.normalized()).is_equal_approx(Vector3.DOWN, Vector3.ONE * 0.01)
	assert_vector(_view._reaction.global_transform * middle - _view.position).is_equal_approx(Vector3(2, 3, 0) + middle, Vector3.ONE * 0.05)
	_tick(41)
	assert_bool(_is_home()).is_true()
	assert_vector(_view._reaction.transform.basis.y.normalized()).is_equal_approx(Vector3.UP, Vector3.ONE * NEAR)


func test_the_model_itself_moves_whatever_way_the_body_faces() -> void:
	_view.rotation.y = 1.2
	var before := _view._reaction.global_position
	_fly()
	_tick(20)
	assert_vector(_view._reaction.global_position - before).is_equal_approx(Vector3(2, 1, 0), Vector3.ONE * NEAR)


func test_a_hit_stop_holds_a_flying_body() -> void:
	_fly()
	_tick(10)
	var there := _view.path_offset()
	_view.freeze_body(10.0)
	_tick(30)
	assert_vector(_view.path_offset()).is_equal(there)
	_view._frozen = false
	_tick(2)
	assert_vector(_view.path_offset()).is_not_equal(there)


func test_the_shadow_stays_on_the_floor_and_shrinks() -> void:
	var fx: EffectsPlayer = auto_free(EffectsPlayer.new())
	fx._vfx = _view._config.vfx
	fx.add_blob_shadow(_view)
	var shadow := _view._blob_shadow()
	assert_object(shadow).is_not_null()
	var height := shadow.global_position.y
	var size := shadow.scale.x
	_fly()
	_tick(20)
	assert_float(shadow.global_position.y).is_equal_approx(height, NEAR)
	assert_float(shadow.global_position.x - _view.global_position.x).is_equal_approx(2.0, NEAR)
	assert_float(shadow.scale.x).is_less(size)
	_tick(41)
	assert_float(shadow.scale.x).is_equal_approx(size, NEAR)
	assert_vector(shadow.global_position).is_equal_approx(Vector3(2, height, 1), Vector3.ONE * NEAR)


func test_a_second_path_takes_over_without_a_jump() -> void:
	var first := _fly()
	_tick(20)
	var there := _view.path_offset()
	var second := _fly(["10 up 2", "20 home"])
	assert_vector(_view.path_offset()).is_equal_approx(there, Vector3.ONE * NEAR)
	assert_bool(_view.is_on_path(first)).is_false()
	assert_bool(_view.is_on_path(second)).is_true()
	_tick(41)
	assert_bool(_is_home()).is_true()


func test_dying_placing_or_ending_in_the_air_puts_the_body_home() -> void:
	for ending: Callable in [_view.end_body_cues, _view.place.bind(Vector3(2, 0, 1), Vector3(-2, 0, 1)), _view.play_defeat]:
		_fly()
		_view.set_cue_hidden(true)
		_tick(20)
		assert_bool(_is_home()).is_false()
		ending.call()
		assert_bool(_is_home()).override_failure_message(str(ending)).is_true()
		assert_bool(_view.is_cue_hidden()).is_false()


func test_ending_a_tumble_on_its_own_place_stands_the_body_up() -> void:
	_fly(["10 spin 0.5 up 0", "30 home"])
	_tick(20)
	assert_vector(_view.path_offset()).is_equal(Vector3.ZERO)
	assert_vector(_view._reaction.transform.basis.y.normalized()).is_equal_approx(Vector3.DOWN, Vector3.ONE * 0.01)
	_view.end_body_cues()
	_tick(1)
	assert_vector(_view._reaction.transform.basis.y.normalized()).is_equal_approx(Vector3.UP, Vector3.ONE * NEAR)


## Where the drawn body looks, flat.
func _looks() -> Vector3:
	return -_view._reaction.global_transform.basis.z.normalized()


func test_a_fitted_path_turns_the_body_to_the_other_fighter_and_back() -> void:
	var ahead := _view._facing()
	var toward := ahead.rotated(Vector3.UP, 0.6)
	var lines := PackedStringArray(["for 5", "10 toward 4", "20 toward 6", "40 home"])
	var turn_frames: int = (load(CONFIG_PATH) as BattlePresentationConfig).body_cues.path_turn_frames
	_view.follow_path(BodyPath.parse(lines).fitted(7.0), toward, FPS)
	_tick(turn_frames)  # half of the turn
	assert_float(ahead.angle_to(_looks())).is_equal_approx(0.3, 0.05)
	_tick(20 - turn_frames)
	assert_vector(_looks()).is_equal_approx(toward, Vector3.ONE * 0.01)
	assert_vector(_view.path_offset()).is_equal_approx(toward * 6.0, Vector3.ONE * 0.01)
	_tick(20)  # behind the other fighter he still looks the same way
	assert_vector(_looks()).is_equal_approx(toward, Vector3.ONE * 0.01)
	_tick(41)
	assert_bool(_is_home()).is_true()
	assert_vector(_looks()).is_equal_approx(ahead, Vector3.ONE * NEAR)
	_view.follow_path(BodyPath.parse(lines).fitted(7.0), toward, FPS)
	_tick(20)
	_view.end_body_cues()
	_tick(1)
	assert_bool(_is_home()).is_true()
	assert_vector(_looks()).is_equal_approx(ahead, Vector3.ONE * NEAR)
	_view.follow_path(BodyPath.parse(lines.slice(1)), toward, FPS)  # without the `for` line nothing turns
	_tick(20)
	assert_vector(_looks()).is_equal_approx(ahead, Vector3.ONE * NEAR)


func test_hide_takes_everything_away_and_show_brings_back_only_that() -> void:
	var seen := func() -> Array:
		return _view.find_children("*", "VisualInstance3D", true, false).filter(func(n: VisualInstance3D) -> bool: return n.is_visible_in_tree())
	var before: Array = seen.call()
	assert_bool(before.is_empty()).is_false()
	_view.set_cue_hidden(true)
	assert_array(seen.call()).is_empty()  # body, weapon, shadow, ring
	assert_bool(_view.visible).is_true()  # the stage's own switch is not touched
	_view.set_ring(Color.RED)
	assert_array(seen.call()).is_empty()
	_view.set_ring(Color.TRANSPARENT)
	_view.set_cue_hidden(true)  # twice is once
	_view.set_cue_hidden(false)
	assert_array(seen.call()).contains_exactly_in_any_order(before)


func test_a_launch_is_held_but_never_stands_still() -> void:
	var played := _view.play_reaction(&"launch")
	assert_bool(played != &"").is_true()
	assert_bool(_view.is_reaction_held()).is_true()
	var clip := _view._anim.current_animation
	_tick(120)
	assert_str(_view._anim.current_animation).is_equal(clip)
	var at := _view.clip_position(clip)
	_tick(12)
	assert_float(_view.clip_position(clip)).is_greater(at)
	_view.play_hit()  # a second blow in the air shakes the body, it does not stand it up
	assert_str(_view._anim.current_animation).is_equal(clip)
	_view.play_reaction(&"get_up")
	assert_bool(_view.is_reaction_held()).is_false()


func test_a_knockdown_lies_in_a_loop_until_it_gets_up() -> void:
	_view.play_reaction(&"knockdown")
	assert_bool(_view.is_reaction_held()).is_true()
	_tick(300)
	assert_bool(_view._anim.is_playing()).is_true()
	_view.play_reaction(&"get_up")
	_tick(300)
	assert_bool(_view.is_reaction_held()).is_false()
	assert_str(String(_view._held_loop())).is_empty()


func test_the_hit_clip_does_not_replace_a_heavy_reaction_that_just_began() -> void:
	assert_str(String(_view.play_reaction(&"heavy"))).is_equal("heavy_hit")
	var clip := _view._anim.current_animation
	_tick(2)
	_view.play_hit()
	assert_str(_view._anim.current_animation).is_equal(clip)
	assert_float(_view._anim.current_animation_position).is_greater(0.0)


func test_a_missing_clip_falls_back_and_says_which_one_played() -> void:
	var skin := _view._skin
	var kept: Dictionary = skin.moments.duplicate()
	skin.moments = {}
	assert_str(String(_view.play_reaction(&"launch"))).is_empty()  # the plain hit clip
	assert_bool(_view.is_reaction_held()).is_false()  # nothing to hold: it plays out by itself
	skin.moments = kept


func test_a_real_stagger_is_left_alone() -> void:
	_view.begin_stagger()
	var down := _view._held_loop()
	_view.play_reaction(&"launch")
	assert_bool(_view.is_reaction_held()).is_false()
	_view.end_body_cues()
	assert_str(String(_view._held_loop())).is_equal(String(down))


# --- The brace and the gust ------------------------------------------------------

func _lean() -> Vector3:
	return _view._reaction.global_transform.basis.y.normalized()


## The lean runs in a tween on the scene's time: this moves it on by hand.
func _brace_for(seconds: float) -> void:
	_view._brace_tween.custom_step(seconds)


func test_a_brace_leans_away_from_the_blow_and_the_hit_lets_go_of_it() -> void:
	_view.play_reaction(&"brace", Vector3.LEFT)
	_brace_for(0.25)
	assert_float(_lean().x).is_greater(0.1)  # the blow comes from the left: the head goes right
	assert_float(absf(_lean().z)).is_less(0.01)
	var before := _lean().x
	_view.react((load(CONFIG_PATH) as BattlePresentationConfig).feedback, 0, Vector3.RIGHT, 0.0)
	_brace_for(STEP)
	assert_float(absf(_lean().x - before)).is_less(0.05)  # it flows, no jump
	_brace_for(1.0)
	assert_vector(_lean()).is_equal_approx(Vector3.UP, Vector3.ONE * NEAR)


func test_a_brace_nobody_hits_straightens_up_by_itself() -> void:
	_view.play_reaction(&"brace", Vector3.LEFT)
	_brace_for(3.0)
	assert_vector(_lean()).is_equal_approx(Vector3.UP, Vector3.ONE * NEAR)
	_view.play_reaction(&"brace", Vector3.LEFT)
	_brace_for(0.25)
	_view.end_body_cues()
	_brace_for(1.0)
	assert_vector(_lean()).is_equal_approx(Vector3.UP, Vector3.ONE * NEAR)


## The push on the cloth as the world sees it (the springs read it in the skeleton's space).
func _wind() -> Vector3:
	return (_view._cloth_sim.get_parent() as Node3D).global_basis.orthonormalized() * _view._cloth_sim.external_force


func test_a_gust_swells_calms_down_and_leaves_the_wind_as_it_was() -> void:
	assert_object(_view._cloth_sim).is_not_null()
	var calm := _wind()
	_view.gust(Vector3.RIGHT * 5.0, 0.5, 0.2)
	var most := 0.0
	var last := calm.x
	for i in 40:
		_tick(1)
		var now := _wind().x
		assert_float(absf(now - last)).is_less(2.5)  # never a jump
		last = now
		most = maxf(most, now - calm.x)
	assert_float(most).is_greater(4.0)
	assert_array(_view._gusts).is_empty()
	assert_vector(_wind()).is_equal_approx(calm, Vector3.ONE * NEAR)


func test_a_hit_stop_holds_the_gust() -> void:
	_view.gust(Vector3.RIGHT * 5.0, 0.5, 0.2)
	_tick(3)
	var there: Vector3 = _view._cloth_sim.external_force
	_view.freeze_body(10.0)
	_tick(20)
	assert_vector(_view._cloth_sim.external_force).is_equal(there)


func test_a_clip_cue_can_change_the_pace_without_a_restart() -> void:
	var clip := &"imported/Ani_Skill03"
	assert_bool(_view.play_now(clip)).is_true()
	assert_float(_view._anim.get_playing_speed()).is_equal_approx(1.0, NEAR)  # no pace asked: its own
	_tick(12)
	var at := _view._anim.current_animation_position
	var queued := _view._anim.get_queue()
	assert_bool(_view.play_now(clip, 0.5)).is_true()
	assert_str(_view._anim.current_animation).is_equal(String(clip))
	assert_float(_view._anim.current_animation_position).is_equal_approx(at, NEAR)
	assert_array(Array(_view._anim.get_queue())).is_equal(Array(queued))
	_tick(12)
	assert_float(_view._anim.current_animation_position - at).is_equal_approx(12 * STEP * 0.5, 0.01)
	assert_bool(_view.play_now(clip)).is_true()  # without a pace it starts again, as ever
	assert_float(_view._anim.current_animation_position).is_less(NEAR)

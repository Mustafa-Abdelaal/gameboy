extends GdUnitTestSuite
## One clock for clip and cloth (B09): the real Welt view, its clock driven by hand at 1/60 s.
## A hit-stop must hold the clip AND the coat (a SpringBoneSimulator3D ignores the clip's
## speed_scale, so before B09 the coat swung about 31 cm through a 0.2 s freeze), and after the
## freeze the coat must carry on as if the freeze never happened.

const VIEW_SCENE := preload("res://game/battle/combatant_view.tscn")
const CONFIG_PATH := "res://content/presentation/battle_presentation.tres"
const STEP := 1.0 / 60.0
const FREEZE_FRAMES := 12
const IDLE_FRAMES := 15
const FRAMES_BEFORE_FREEZE := 10
const FRAMES_AFTER_FREEZE := 30
const COAT_BONES: Array[String] = ["ClothBack1_JNT", "ClothBack2_JNT", "ClothBack3_JNT", "ClothBack4_JNT"]
## Test limits, not game numbers: "did not move" and "same momentum" in metres.
const STILL_M := 0.0001
const SAME_M := 0.001

## Coat bone positions captured when the skeleton last finished its pose (springs included).
var _coat: Array[Vector3] = []


func _make_view() -> CombatantView:
	var welt := load("res://content/characters/welt.tres") as CharacterData
	var view: CombatantView = VIEW_SCENE.instantiate()
	view.auto_tick = false  # this test drives the clock
	add_child(view)
	view.setup(Combatant.from_character(welt, 0), load(CONFIG_PATH) as BattlePresentationConfig)
	auto_free(view)
	assert_object(view._skeleton).is_not_null()
	view._skeleton.skeleton_updated.connect(_capture.bind(view._skeleton))
	return view


func _capture(skel: Skeleton3D) -> void:
	_coat.clear()
	for bone_name in COAT_BONES:
		var i := skel.find_bone(bone_name)
		_coat.append(skel.global_transform * skel.get_bone_global_pose(i).origin)


## One frame: tick the view, then let the frame end so the skeleton's deferred update runs.
func _frame(view: CombatantView) -> void:
	view.tick(STEP)
	await get_tree().process_frame


func _frames(view: CombatantView, n: int) -> void:
	for f in n:
		await _frame(view)


## Largest distance between two snapshots of the coat bones.
func _max_move(a: Array[Vector3], b: Array[Vector3]) -> float:
	var worst := 0.0
	for i in a.size():
		worst = maxf(worst, a[i].distance_to(b[i]))
	return worst


## Idles, then starts the basic attack so the coat is swinging. Returns the attack clip.
func _start_attack(view: CombatantView) -> StringName:
	await _frames(view, IDLE_FRAMES)
	var clip := view.play_attack(false, &"welt_basic")
	assert_str(String(clip)).is_not_empty()
	return clip


func test_freeze_holds_clip_and_coat() -> void:
	var view := _make_view()
	var clip: StringName = await _start_attack(view)
	await _frames(view, FRAMES_BEFORE_FREEZE)
	var coat_before := _coat.duplicate()
	var pos_before := view.clip_position(clip)
	view.freeze_body(FREEZE_FRAMES * STEP)
	var worst := 0.0
	for f in FREEZE_FRAMES:
		assert_float(view.time_factor()).is_equal(0.0)
		await _frame(view)
		worst = maxf(worst, _max_move(coat_before, _coat))
		assert_float(view.clip_position(clip)).is_equal(pos_before)
	assert_float(view.time_factor()).is_equal(1.0)
	# The same 12 frames unfrozen, to show the coat really was swinging.
	await _frames(view, FREEZE_FRAMES)
	var swing := _max_move(coat_before, _coat)
	print("B09 coat movement during a %d-frame freeze: %.5f m (the next %d frames unfrozen: %.3f m)" % [FREEZE_FRAMES, worst, FREEZE_FRAMES, swing])
	assert_float(worst).override_failure_message("the coat moved %.4f m during the freeze" % worst).is_less(STILL_M)
	assert_float(swing).is_greater(0.01)
	assert_float(view.clip_position(clip)).is_greater(pos_before)


func test_a_freeze_can_let_the_body_go_on_slowly() -> void:
	var view := _make_view()
	var clip: StringName = await _start_attack(view)
	await _frames(view, FRAMES_BEFORE_FREEZE)
	var before := view.clip_position(clip)
	view.freeze_body(FREEZE_FRAMES * STEP, 0.5)
	assert_float(view.time_factor()).is_equal(0.5)
	await _frames(view, FREEZE_FRAMES)
	assert_float(view.time_factor()).is_equal(1.0)
	assert_float(view.clip_position(clip) - before).is_equal_approx(FREEZE_FRAMES * STEP * 0.5, STEP)


func test_coat_keeps_its_momentum_through_a_freeze() -> void:
	var straight := _make_view()
	await _start_attack(straight)
	await _frames(straight, FRAMES_BEFORE_FREEZE + FRAMES_AFTER_FREEZE)
	var coat_a := _coat.duplicate()
	straight.queue_free()
	await get_tree().process_frame

	var frozen := _make_view()
	await _start_attack(frozen)
	await _frames(frozen, FRAMES_BEFORE_FREEZE)
	frozen.freeze_body(FREEZE_FRAMES * STEP)
	await _frames(frozen, FREEZE_FRAMES)
	await _frames(frozen, FRAMES_AFTER_FREEZE)
	var gap := _max_move(coat_a, _coat)
	print("B09 coat after %d frames straight vs the same frames with a %d-frame freeze: %.6f m apart" % [FRAMES_BEFORE_FREEZE + FRAMES_AFTER_FREEZE, FREEZE_FRAMES, gap])
	assert_float(gap).override_failure_message("the coat lost its momentum: %.4f m off" % gap).is_less(SAME_M)


func test_time_factor_scales_the_clip() -> void:
	var view := _make_view()
	var clip: StringName = await _start_attack(view)
	view.set_time_factor(0.2)
	await _frame(view)
	var p1 := view.clip_position(clip)
	await _frame(view)
	var p2 := view.clip_position(clip)
	assert_float(p2 - p1).is_equal_approx(0.2 * STEP, 0.000001)
	view.set_time_factor(0.0)
	await _frame(view)
	assert_float(view.clip_position(clip)).is_equal(p2)


func test_springs_are_the_last_bone_helper() -> void:
	var view := _make_view()
	var skel := view._skeleton
	# A helper that must run before the cloth, added after it, still lands in front of it.
	var look := LookAtModifier3D.new()
	view._add_bone_helper(skel, look, &"look_at")
	var mods: Array[Node] = skel.get_children().filter(func(c: Node) -> bool: return c is SkeletonModifier3D)
	# Only the cloth's own turn limit may follow the springs (a hero with `max_turn_speed` in his cloth file).
	var after := mods.slice(mods.find(view._cloth_sim) + 1).map(func(c: Node) -> String: return String(c.name))
	assert_array(after).is_equal(["ClothTurnLimit"])
	assert_bool(mods.find(look) < mods.find(view._cloth_sim)).is_true()


func test_the_clock_leaves_a_finished_movement_tween_alone() -> void:
	var view := _make_view()
	# Inside `finished` a tween is still valid: play() on it then is an engine error.
	var done := [false]
	var ending := view._track_move(view.create_tween())
	ending.tween_interval(STEP)
	ending.finished.connect(func() -> void:
		view.set_time_factor(1.0)
		done[0] = true)
	await assert_error(func() -> void:
		while not done[0]:
			await get_tree().process_frame).is_success()
	var held := view._track_move(view.create_tween())
	held.tween_interval(STEP)
	view.set_time_factor(0.0)
	assert_bool(held.is_running()).is_false()
	view.set_time_factor(1.0)
	assert_bool(held.is_running()).is_true()

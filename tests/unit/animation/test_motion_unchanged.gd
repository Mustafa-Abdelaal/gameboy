extends GdUnitTestSuite
## In-between movement made by code (tools/anim/motion.gd): a move gets it only when it asks. The first test builds
## existing moves again and compares them with the fingerprints taken before the motion layer existed
## (motion_unchanged.json); the others check what a move that asks gets.

const PoseLib := preload("res://tools/anim/pose_lib.gd")
const Motion := preload("res://tools/anim/motion.gd")
const ClipPrint := preload("res://tools/anim/clip_print.gd")
const BEFORE := "res://tests/unit/animation/motion_unchanged.json"


func _key(t: float, x: float, word: String = "") -> Array:
	return [t, Vector3(x, 0, 0)] if word == "" else [t, Vector3(x, 0, 0), word]


func _at(keys: Array, t: float, m: Dictionary) -> float:
	return Motion.eval(keys, t, m, PoseLib.ease_amount).x


func _rig() -> PoseLib:
	var sk: Skeleton3D = auto_free(Skeleton3D.new())
	var bones := [["Hips", "", Vector3(0, 1.15, 0)], ["Spine", "Hips", Vector3(0, 0.1, 0)],
		["Chest", "Spine", Vector3(0, 0.15, 0)], ["Head", "Chest", Vector3(0, 0.35, 0)]]
	for side in ["Left", "Right"]:
		var x := 1.0 if side == "Left" else -1.0
		bones.append_array([
			[side + "UpperArm", "Chest", Vector3(0.18 * x, 0.2, 0)],
			[side + "LowerArm", side + "UpperArm", Vector3(0.28 * x, 0, 0)],
			[side + "Hand", side + "LowerArm", Vector3(0.25 * x, 0, 0)],
			[side + "UpperLeg", "Hips", Vector3(0.1 * x, -0.05, 0)],
			[side + "LowerLeg", side + "UpperLeg", Vector3(0, -0.5, 0)],
			[side + "Foot", side + "LowerLeg", Vector3(0, -0.5, 0)]])
	for b in bones:
		var i := sk.add_bone(b[0])
		if b[1] != "":
			sk.set_bone_parent(i, sk.find_bone(b[1]))
		sk.set_bone_rest(i, Transform3D(Basis.IDENTITY, b[2]))
	var rig := PoseLib.new()
	assert_str(rig.setup(sk)).is_equal("")
	return rig


## Global transforms of every bone of a built clip at time t.
func _pose(rig: PoseLib, anim: Animation, t: float) -> Array:
	var q: Array[Quaternion] = []
	for i in rig.n_bones:
		q.append(anim.rotation_track_interpolate(anim.find_track(NodePath("%S:" + rig.names[i]), Animation.TYPE_ROTATION_3D), t))
	return rig._globals(q, anim.position_track_interpolate(anim.find_track(NodePath("%S:Hips"), Animation.TYPE_POSITION_3D), t))


func test_moves_that_do_not_ask_are_built_as_before() -> void:
	var before: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(BEFORE))
	assert_int((before["cases"] as Array).size()).is_greater_equal(3)
	var now := ClipPrint.build_all(before["cases"])
	assert_int(now.size()).is_equal((before["prints"] as Dictionary).size())
	for label: String in before["prints"]:
		assert_bool(now.has(label) and not now[label].has("error")).override_failure_message("%s was not built" % label).is_true()
		var changed := ClipPrint.differ(before["prints"][label], now.get(label, {}), float(before["tolerance"]))
		assert_array(Array(changed)).override_failure_message("%s changed:\n%s" % [label, "\n".join(changed)]).is_empty()


func test_recipe_without_motion_gets_no_motion_and_rejects_feel_words() -> void:
	assert_bool(Motion.of_recipe({"name": "X", "length": 1.0}).is_empty()).is_true()
	assert_bool(Motion.of_recipe({"name": "X", "length": 1.0, "motion": false}).is_empty()).is_true()
	var keys := {"Spine": [[0.5, 10, 0, 0, "heavy"]]}
	assert_int(PoseLib.validate_recipe({"name": "X", "length": 1.0, "keys": keys}).size()).is_equal(1)
	assert_int(PoseLib.validate_recipe({"name": "X", "length": 1.0, "motion": true, "keys": keys}).size()).is_equal(0)


func test_a_pose_that_is_only_passed_is_not_stopped_at_and_a_rest_is() -> void:
	var m := Motion.load_data()
	var keys := [_key(0.0, 0), _key(1.0, 10), _key(2.0, 20), _key(3.0, 20)]
	var step := 0.01
	assert_float((_at(keys, 1.0 + step, m) - _at(keys, 1.0 - step, m)) / (2.0 * step)).is_greater(8.0)    # still moving through 10
	assert_float(absf(_at(keys, 0.0 + step, m) - 0.0) / step).is_less(0.5)    # leaves slowly
	assert_float(absf(_at(keys, 2.0, m) - _at(keys, 2.0 - step, m)) / step).is_less(0.5)    # arrives slowly
	for i in 31:    # never past a pose without a word
		assert_float(_at(keys, i * 0.1, m)).is_between(-0.0001, 20.0001)
	assert_float(_at(keys, 2.5, m)).is_equal_approx(20.0, 0.0001)


func test_feel_words_swing_past_and_settle_on_the_pose() -> void:
	var m := Motion.load_data()
	for word: String in ["snap", "heavy"]:
		var keys := [_key(0.0, 0), _key(0.3, 100, word), _key(2.0, 100)]
		assert_float(_at(keys, 0.3, m)).is_equal_approx(100.0, 0.001)    # on the pose at its own time
		var peak := 0.0
		for i in 200:
			peak = maxf(peak, _at(keys, i * 0.01, m))
		var past: float = m["feels"][word]["past"] * 100.0
		assert_float(peak).is_between(100.0 + past * 0.8, 100.0 + past * 1.2)
		assert_float(_at(keys, 1.5, m)).is_equal_approx(100.0, 0.05)    # settled
	# heavy waits and then rushes; snap is well ahead of an even pace (33) after a third of the time
	assert_float(_at([_key(0.0, 0), _key(0.3, 100, "heavy"), _key(2.0, 100)], 0.1, m)).is_less(15.0)
	assert_float(_at([_key(0.0, 0), _key(0.3, 100, "snap"), _key(2.0, 100)], 0.1, m)).is_greater(45.0)
	# drift never goes past
	for i in 200:
		assert_float(_at([_key(0.0, 0), _key(0.3, 100, "drift"), _key(2.0, 100)], i * 0.01, m)).is_less_equal(100.0001)


func test_a_fast_stop_without_a_word_swings_a_little_and_a_slow_one_does_not() -> void:
	var m := Motion.load_data()
	var fast := [_key(0.0, 0), _key(0.1, 60), _key(1.0, 60)]    # 600 degrees a second
	var slow := [_key(0.0, 0), _key(0.6, 60), _key(1.5, 60)]    # 100 degrees a second
	var fast_peak := 0.0
	var slow_peak := 0.0
	for i in 150:
		fast_peak = maxf(fast_peak, _at(fast, i * 0.01, m))
		slow_peak = maxf(slow_peak, _at(slow, i * 0.01, m))
	assert_float(fast_peak).is_between(61.0, 64.0)
	assert_float(slow_peak).is_less_equal(60.0001)


func test_the_body_moves_in_order_and_ends_together() -> void:
	var m := Motion.load_data()
	var length := 2.0
	assert_float(Motion.delay(m, "Hips", 1.0, length)).is_less(0.0)    # before the chest
	assert_float(Motion.delay(m, "Chest", 1.0, length)).is_equal(0.0)    # the chest keeps the typed times
	assert_float(Motion.delay(m, "Head", 1.0, length)).is_greater(Motion.delay(m, "Chest", 1.0, length))
	assert_float(Motion.delay(m, "R_Hand", 1.0, length)).is_greater(Motion.delay(m, "R_UpperArm", 1.0, length))
	assert_float(Motion.delay(m, "L_FootPos", 1.0, length)).is_equal(0.0)
	for ch: String in ["Hips", "Head", "R_Hand"]:
		assert_float(Motion.delay(m, ch, 0.0, length)).is_equal(0.0)
		assert_float(Motion.delay(m, ch, length, length)).is_equal(0.0)
	var own := Motion.load_data({"on_time": "Head", "order_frames": {"Head": 9}})
	assert_float(Motion.delay(own, "Head", 1.0, length)).is_equal(0.0)
	assert_float(Motion.delay(own, "Hips", 1.0, length)).is_equal_approx(-9.0 / 60.0, 0.0001)


func test_a_wrist_typed_as_angles_goes_round_the_shoulder_and_reaches_its_key_places() -> void:
	var rig := _rig()
	var keys := {"R_UpperArm": [[0.0, 0, 0, 0], [0.3, 0, 0, 0], [0.7, 0, 80, 0], [1.0, 0, 80, 0]],
		"R_LowerArm": [[0.0, 0, 0, 0], [0.3, 0, 0, 0], [0.7, 0, 0, 0], [1.0, 0, 0, 0]]}
	var plain: Animation = rig.build({"name": "X", "length": 1.0, "hold_end": true, "base": "stance_relaxed", "keys": keys}, "%S")["anim"]
	var moved: Animation = rig.build({"name": "X", "length": 1.0, "hold_end": true, "base": "stance_relaxed", "motion": true, "keys": keys}, "%S")["anim"]
	var up: int = rig.hmap["RightUpperArm"]
	var hand: int = rig.hmap["RightHand"]
	var reach := 0.28 + 0.25
	for t: float in [0.0, 0.2, 0.4, 0.5, 0.6, 0.8, 1.0]:
		var g := _pose(rig, moved, t)
		assert_float((g[up] as Transform3D).origin.distance_to((g[hand] as Transform3D).origin)).is_equal_approx(reach, 0.01)    # the arm stays straight: an arc, not a cut across
	for t: float in [0.0, 1.0]:    # starts and ends where the typed poses are
		assert_vector((_pose(rig, moved, t)[hand] as Transform3D).origin).is_equal_approx((_pose(rig, plain, t)[hand] as Transform3D).origin, Vector3.ONE * 0.01)

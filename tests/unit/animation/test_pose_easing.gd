extends GdUnitTestSuite
## Per-key easing in the animation recipe builder (tools/anim/pose_lib.gd).

const PoseLib := preload("res://tools/anim/pose_lib.gd")


func _value(keys: Array, t: float, interp: String = "eased") -> float:
	return PoseLib.eval_channel(keys, t, interp).x


func _key(t: float, x: float, ease_name: String = "") -> Array:
	return [t, Vector3(x, 0, 0)] if ease_name == "" else [t, Vector3(x, 0, 0), ease_name]


func test_hold_stays_then_jumps() -> void:
	var keys := [_key(0.0, 10), _key(0.5, 50, "hold"), _key(1.0, 50)]
	for t in [0.0, 0.25, 0.4999]:
		assert_float(_value(keys, t)).is_equal(10.0)
	assert_float(_value(keys, 0.5)).is_equal(50.0)


func test_identical_keys_stay_constant() -> void:
	var keys := [_key(0.0, 0), _key(0.2, 30), _key(0.6, 30), _key(1.0, -40)]
	for t in [0.2, 0.3, 0.45, 0.59]:
		assert_float(_value(keys, t)).is_equal(30.0)


func test_over_passes_target_and_ends_on_it() -> void:
	var keys := [_key(0.0, 0), _key(1.0, 100, "over")]
	var peak := 0.0
	for i in 101:
		peak = maxf(peak, _value(keys, i / 100.0))
	assert_float(peak).is_between(109.0, 111.0)
	assert_float(_value(keys, 1.0)).is_equal(100.0)


func test_unknown_ease_is_rejected() -> void:
	var bad := PoseLib.validate_recipe({"name": "X", "length": 1.0,
		"keys": {"Spine": [[0.5, 0, 0, 0, "bouncy"]], "L_curl": [[0.5, 1.0, "snap"]]}})
	assert_int(bad.size()).is_equal(1)
	assert_str(bad[0]).contains("bouncy").contains("linear, in, out, inout, snap, over, hold")


func test_recipe_without_eases_is_unchanged() -> void:
	# the cubic spline values from before easing existed
	var keys := [_key(0.0, 0), _key(0.25, 40), _key(0.5, 40), _key(1.0, 0)]
	assert_float(_value(keys, 0.125, "cubic")).is_equal_approx(17.5, 0.001)
	assert_float(_value(keys, 0.375, "cubic")).is_equal_approx(44.1667, 0.001)
	assert_bool(PoseLib._has_eases({"Spine": [[0.5, 1, 2, 3]], "L_curl": [[0.5, 1.0]]})).is_false()


func test_eased_bake_keys_the_frame_before_a_hold_jump() -> void:
	var chans := {"Spine": [_key(0.0, 0), _key(0.5, 50, "hold")]}
	var times := PoseLib._eased_times(chans, [0.0, 0.5], 0.5)
	assert_array(times).contains([0.4998, 0.5])
	assert_int(times.size()).is_between(31, 32)

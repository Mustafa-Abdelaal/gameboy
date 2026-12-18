extends GdUnitTestSuite
## Body fit at import (P18, tools/anim/fit_body.gd, docs/pipeline/fit-body.md): the data file and the
## pure maths (two-bone IK, planted-foot detection, the foot lock). Running a real import is not tested here.

const FitBody := preload("res://tools/anim/fit_body.gd")
const BodyExempt := preload("res://tools/anim/body_exempt.gd")
const LIMITS := "res://content/clip_marks/fit_limits.tres"
const EPS := 0.0005


func test_limits_load_and_validate() -> void:
	var lim := load(LIMITS) as FitLimits
	assert_object(lim).is_not_null()
	assert_str(String(lim.id)).is_equal("fit_limits")
	assert_array(lim.validate()).is_empty()


func test_bad_limits_are_caught() -> void:
	var lim := (load(LIMITS) as FitLimits).duplicate() as FitLimits
	lim.grip_main_side = &"Middle"
	lim.clear_max_arm_turn_deg = 0.0
	lim.drag_speed_mps = lim.plant_speed_mps * 0.5
	var bad := lim.validate()
	assert_int(bad.size()).is_equal(3)


func test_bad_exempt_pattern_is_caught() -> void:
	var lim := (load(LIMITS) as FitLimits).duplicate(true) as FitLimits
	lim.body_exempt[&"kiana"] = PackedStringArray(["*"])
	assert_int(lim.validate().size()).is_equal(1)


func test_exempt_pattern_rules() -> void:
	var lim := load(LIMITS) as FitLimits
	# the shipped patterns are fine
	assert_str(FitLimits.pattern_problem("New_Material_1.001", lim.body_named)).is_equal("")
	assert_str(FitLimits.pattern_problem("SkirtF*", lim.body_named)).is_equal("")
	# empty, bare or near-bare wildcards, and a wildcard that reaches a body bone, are not
	assert_str(FitLimits.pattern_problem("", lim.body_named)).is_not_equal("")
	assert_str(FitLimits.pattern_problem("*", lim.body_named)).is_not_equal("")
	assert_str(FitLimits.pattern_problem("Sk*", lim.body_named)).is_not_equal("")
	assert_str(FitLimits.pattern_problem("*Skirt", lim.body_named)).is_not_equal("")
	assert_str(FitLimits.pattern_problem("Left?????Arm", lim.body_named)).is_not_equal("")
	assert_str(FitLimits.pattern_problem("LeftHand", lim.body_named)).contains("LeftHand")
	var bad := lim.duplicate(true) as FitLimits
	bad.body_exempt[&"kiana"] = PackedStringArray(["Upper*"])      # would match UpperArm, UpperChest, UpperLeg
	assert_int(bad.validate().size()).is_equal(1)


func test_clearance_mode_runs_old_clearance_when_the_fit_did_not_run() -> void:
	# --fit-body on a shared .json clip: the fit is ignored, so the old clearance must still run
	assert_str(FitBody.clearance_mode(false, false)).is_equal("old")
	assert_str(FitBody.clearance_mode(false, true)).is_equal("guard")
	assert_str(FitBody.clearance_mode(true, false)).is_equal("none")
	assert_str(FitBody.clearance_mode(true, true)).is_equal("none")


func test_loose_cloth_lists() -> void:
	var lim := load(LIMITS) as FitLimits
	# Kiana's skirt has no bones: it is named by its materials in the data
	var kiana := BodyExempt.patterns("kiana", lim)
	assert_bool(kiana.is_empty()).is_false()
	assert_array(Array(kiana)).is_equal(Array(lim.body_exempt[&"kiana"]))
	# Saber has cloth chains: their root bones are left out of the body
	assert_array(Array(BodyExempt.patterns("saber", lim))).contains(["SkirtF_00_JNT"])
	# a character with nothing listed and no cloth keeps its whole body
	assert_bool(BodyExempt.patterns("sonic", lim).is_empty()).is_true()
	assert_str(BodyExempt.id_for_model("res://assets/characters/kiana_model.tscn")).is_equal("kiana")


func test_two_bone_reaches_target_keeps_lengths_and_bends_to_pole() -> void:
	var a := Vector3(0, 1, 0)
	var b := Vector3(0, 0.5, 0)
	var c := Vector3(0, 0, 0)
	var target := Vector3(0, 0.2, 0.4)
	var ik := FitBody.two_bone(a, b, c, target, Vector3(0, 0, 1))
	var b2: Vector3 = ik["b"]
	var c2: Vector3 = ik["c"]
	assert_float(c2.distance_to(target)).is_less(EPS)
	assert_float(a.distance_to(b2)).is_equal_approx(0.5, EPS)
	assert_float(b2.distance_to(c2)).is_equal_approx(0.5, EPS)
	assert_float(b2.z).is_greater(0.0)              # the knee went to the pole's side
	assert_float(ik["miss"]).is_equal(0.0)
	# the turns move the bones where the positions say
	var up: Quaternion = ik["up"]
	var low: Quaternion = ik["low"]
	assert_float((a + up * (b - a)).distance_to(b2)).is_less(EPS)
	assert_float((b2 + low * (up * (c - b))).distance_to(c2)).is_less(EPS)


func test_two_bone_out_of_reach_straightens_and_reports_the_miss() -> void:
	var ik := FitBody.two_bone(Vector3.ZERO, Vector3(0, -0.5, 0), Vector3(0, -1, 0), Vector3(0, -1.3, 0), Vector3(0, 0, 1))
	assert_float(ik["miss"]).is_equal_approx(0.3, EPS)
	assert_float((ik["c"] as Vector3).distance_to(Vector3(0, -1, 0))).is_less(0.001)


func test_planted_needs_low_slow_and_long_enough() -> void:
	# 10 frames at 30 fps: still and low 0-5, then the foot lifts and moves fast
	var h := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0.2, 0.3, 0.2, 0.01])
	var fl := PackedVector2Array()
	for i in 10:
		fl.append(Vector2(0, 0) if i < 6 else Vector2(0, 0.1 * (i - 5)))
	var flags := FitBody.planted(h, fl, 30.0, 0.05, 1.0, 3)
	assert_array(Array(flags)).is_equal([1, 1, 1, 1, 1, 0, 0, 0, 0, 0])
	# a stretch shorter than min_frames is dropped
	var short := FitBody.planted(PackedFloat32Array([0.2, 0, 0, 0.2]), PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]), 30.0, 0.05, 1.0, 3)
	assert_array(Array(short)).is_equal([0, 0, 0, 0])


func test_foot_lock_holds_planted_position_and_blends_out() -> void:
	# the retargeted foot drifts 2 cm per frame while the source foot stands still on frames 0-5
	var free := PackedVector3Array()
	var src := PackedVector2Array()
	for i in 10:
		free.append(Vector3(0.02 * i, 0.1, 0))
		src.append(Vector2.ZERO)
	var flags := PackedByteArray([1, 1, 1, 1, 1, 1, 0, 0, 0, 0])
	var lw := FitBody.lock_weights(flags, 2)
	var out := FitBody.lock_targets(free, lw[0], lw[1], src, 1.0)
	for i in 6:
		assert_float(out[i].distance_to(Vector3(0, 0.1, 0))).override_failure_message("frame %d" % i).is_less(EPS)
	assert_float(out[9].distance_to(free[9])).is_less(EPS)          # past the blend: free again
	assert_float(out[7].x).is_greater(0.0)                            # inside the blend: on the way back
	assert_float(out[7].x).is_less(free[7].x)


func test_foot_lock_follows_the_source_creep() -> void:
	var free := PackedVector3Array([Vector3.ZERO, Vector3(0.5, 0, 0), Vector3(0.9, 0, 0)])
	var src := PackedVector2Array([Vector2.ZERO, Vector2(0.01, 0), Vector2(0.02, 0)])
	var lw := FitBody.lock_weights(PackedByteArray([1, 1, 1]), 0)
	var out := FitBody.lock_targets(free, lw[0], lw[1], src, 0.5)
	assert_float(out[2].x).is_equal_approx(0.01, EPS)


func test_planted_stretch_wraps_in_a_loop() -> void:
	# 3 planted frames at the start and 2 at the end: each too short alone (min 4), together long enough
	var h := PackedFloat32Array([0, 0, 0, 0.2, 0.2, 0.2, 0.2, 0, 0])
	var fl := PackedVector2Array()
	fl.resize(9)
	assert_array(Array(FitBody.planted(h, fl, 30.0, 0.05, 1.0, 4))).is_equal([0, 0, 0, 0, 0, 0, 0, 0, 0])
	assert_array(Array(FitBody.planted(h, fl, 30.0, 0.05, 1.0, 4, true))).is_equal([1, 1, 1, 0, 0, 0, 0, 1, 1])


func test_foot_lock_has_no_pop_at_the_loop_seam() -> void:
	# planted at the end (7-9) and the start (0-2) of a loop; the free foot drifts 1 cm a frame
	var n := 10
	var free := PackedVector3Array()
	var src := PackedVector2Array()
	for i in n:
		free.append(Vector3(0.01 * i, 0.1, 0))
		src.append(Vector2.ZERO)
	var flags := PackedByteArray([1, 1, 1, 0, 0, 0, 0, 1, 1, 1])
	# without wrap the two stretches pin to different anchors: the seam pops by the drift between them
	var lw := FitBody.lock_weights(flags, 2)
	var plain := FitBody.lock_targets(free, lw[0], lw[1], src, 1.0)
	assert_float(absf(plain[9].x - plain[0].x)).is_greater(0.05)
	# with wrap they are one stretch anchored at frame 7: the same spot on both sides of the seam
	var lww := FitBody.lock_weights(flags, 2, true)
	assert_int(lww[1][0]).is_equal(7)
	assert_int(lww[1][9]).is_equal(7)
	var wrapped := FitBody.lock_targets(free, lww[0], lww[1], src, 1.0)
	for i in [7, 8, 9, 0, 1, 2]:
		assert_float(wrapped[i].x).override_failure_message("frame %d" % i).is_equal_approx(0.07, EPS)
	# the fade out after frame 2 and the fade in before frame 7 both exist, and the ring has no hole
	assert_float(lww[0][3]).is_between(0.0, 1.0)
	assert_float(lww[0][6]).is_between(0.0, 1.0)


func test_fade_runs_across_the_loop_seam() -> void:
	# a single stretch at frames 0-1: frames at the very end are inside its fade-in when wrapping
	var flags := PackedByteArray([1, 1, 0, 0, 0, 0, 0, 0, 0, 0])
	assert_float(FitBody.lock_weights(flags, 2)[0][9]).is_equal(0.0)
	var w := FitBody.lock_weights(flags, 2, true)
	assert_float(w[0][9]).is_greater(0.0)
	assert_int(w[1][9]).is_equal(0)


func test_ramp_max_wraps_in_a_loop() -> void:
	var v: Array = [Vector3(0, 0.1, 0), Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	assert_float((FitBody.ramp_max(v, 2)[5] as Vector3).length()).is_equal(0.0)
	assert_float((FitBody.ramp_max(v, 2, true)[5] as Vector3).length()).is_greater(0.0)


func test_dragged_marks_low_fast_feet_only() -> void:
	var h := PackedFloat32Array([0, 0, 0, 0.3])
	var fl := PackedVector2Array([Vector2.ZERO, Vector2(0.1, 0), Vector2(0.2, 0), Vector2(0.3, 0)])
	assert_array(Array(FitBody.dragged(h, fl, 30.0, 0.05, 1.5))).is_equal([1, 1, 1, 0])


func test_ramp_max_never_lowers_a_frame() -> void:
	var v: Array = [Vector3.ZERO, Vector3.ZERO, Vector3(0, 0.1, 0), Vector3.ZERO, Vector3.ZERO]
	var out := FitBody.ramp_max(v, 2)
	assert_float((out[2] as Vector3).length()).is_greater_equal(0.1 - EPS)
	assert_float((out[1] as Vector3).length()).is_greater(0.0)
	assert_float((out[0] as Vector3).length()).is_less((out[1] as Vector3).length())

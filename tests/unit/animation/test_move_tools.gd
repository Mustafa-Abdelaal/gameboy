extends GdUnitTestSuite
## Rules of the move builder (tools/anim/move.sh): single fingers, slow drift in a held pose, and what counts as a jump.

const PoseLib := preload("res://tools/anim/pose_lib.gd")
const MoveClip := preload("res://tools/anim/move_clip.gd")
const Jumps := preload("res://tools/anim/bone_jumps.gd")
const LIMITS := "res://content/clip_marks/motion_limits.tres"


## The smallest body PoseLib accepts, with two right fingers of one bone each.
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
	for f in ["Index", "Little"]:
		bones.append(["Right%sProximal" % f, "RightHand", Vector3(-0.08, 0, 0.02 if f == "Index" else -0.03)])
	for b in bones:
		var i := sk.add_bone(b[0])
		if b[1] != "":
			sk.set_bone_parent(i, sk.find_bone(b[1]))
		sk.set_bone_rest(i, Transform3D(Basis.IDENTITY, b[2]))
	var rig := PoseLib.new()
	assert_str(rig.setup(sk)).is_equal("")
	return rig


func _bend(keys: Dictionary, finger: String, t: float) -> float:
	var res := _rig().build({"name": "X", "length": 1.0, "hold_end": true, "base": "stance_relaxed", "keys": keys}, "%S")
	assert_str(String(res.get("error", ""))).is_equal("")
	var anim: Animation = res["anim"]
	var track := anim.find_track(NodePath("%S:Right" + finger + "Proximal"), Animation.TYPE_ROTATION_3D)
	return rad_to_deg(anim.rotation_track_interpolate(track, t).angle_to(Quaternion.IDENTITY))


func test_one_finger_moves_alone() -> void:
	var hand := {"R_curl": [[0, 0.8], [1, 0.8]]}
	var both := {"R_curl": [[0, 0.8], [1, 0.8]], "R_Index_curl": [[0, 0.8], [0.5, 0.0], [1, 0.0]]}
	assert_float(_bend(both, "Index", 1.0)).is_less(_bend(hand, "Index", 1.0) - 10.0)
	assert_float(_bend(both, "Little", 1.0)).is_equal_approx(_bend(hand, "Little", 1.0), 0.01)


func test_a_named_hand_opens_the_pointing_finger() -> void:
	var keys := {"R_hand_shape": [[0, "point"], [1, "point"]]}
	assert_float(_bend(keys, "Index", 0.5)).is_less(_bend(keys, "Little", 0.5) - 10.0)


func test_unknown_hand_is_refused() -> void:
	var bad := PoseLib.validate_recipe({"name": "X", "length": 1.0, "keys": {"R_hand_shape": [[0, "banana"]]}})
	assert_int(bad.size()).is_equal(1)


func test_stances_have_no_single_finger_values() -> void:
	for ch in PoseLib.finger_channels():
		assert_bool(PoseLib.load_stance("stance_relaxed").has(ch)).is_false()


func test_drift_goes_on_slowly_and_stops_at_the_end_of_the_clip() -> void:
	var anim := Animation.new()
	anim.length = 1.0
	var part := {"a": 0.0, "b": 0.5, "speed": 1.0, "drift": 0.3, "anim": anim}
	assert_float(MoveClip._source_time(part, 0.25)).is_equal_approx(0.25, 0.001)
	assert_float(MoveClip._source_time(part, 1.5)).is_equal_approx(0.8, 0.001)
	assert_float(MoveClip._source_time(part, 9.0)).is_equal_approx(1.0, 0.001)
	part["drift"] = 0.0
	assert_float(MoveClip._source_time(part, 1.5)).is_equal_approx(0.5, 0.001)


## 20 frames of two bones; bone 0 turns `step` degrees a frame and jumps `extra` more at frame 10.
func _frames(step: float, extra: float) -> Array:
	var out: Array = []
	for f in 20:
		var deg := step * f + (extra if f >= 10 else 0.0)
		out.append([Quaternion(Vector3.UP, deg_to_rad(deg)), Quaternion(Vector3.UP, deg_to_rad(f * 1.0))])
	return out


func test_a_fast_turn_is_no_jump_but_a_break_in_it_is() -> void:
	var limits: MotionLimits = load(LIMITS)
	assert_array(Jumps.find(_frames(70.0, 0.0), [0, 1], 0, 19, limits)).is_empty()
	assert_int(Jumps.find(_frames(1.0, 90.0), [0, 1], 0, 19, limits).size()).is_equal(1)

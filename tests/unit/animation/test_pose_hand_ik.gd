extends GdUnitTestSuite
## Hand-position and blade channels of the animation recipes (tools/anim/hand_ik.gd).

const PoseLib := preload("res://tools/anim/pose_lib.gd")
const HandIk := preload("res://tools/anim/hand_ik.gd")
const HAND_AT := [0.5, "chest", -0.3, -0.12, 0.2]
const ARM := ["UpperArm", "LowerArm", "Hand"]
# Most a bone may turn in one 60th of a second when keys are 0.4 s apart (half a turn in 0.2 s of
# easing is about 30). A flipping wrist or elbow turns 100 to 180.
const MOST_DEG_PER_FRAME := 50.0


## A tiny T-pose humanoid: enough bones for PoseLib.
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


func _recipe(keys: Dictionary) -> Dictionary:
	return {"name": "X", "length": 1.0, "hold_end": true, "base": "stance_relaxed", "keys": keys}


## Global transforms of every bone in the built clip at time t.
func _pose(rig: PoseLib, recipe: Dictionary, t: float, mirror: bool = false) -> Array:
	var res := rig.build(recipe, "%S", mirror)
	assert_bool(res.has("error")).is_false()
	var anim: Animation = res["anim"]
	var q: Array[Quaternion] = []
	for i in rig.n_bones:
		var track := anim.find_track(NodePath("%S:" + rig.names[i]), Animation.TYPE_ROTATION_3D)
		q.append(anim.rotation_track_interpolate(track, t))
	var hips := anim.find_track(NodePath("%S:Hips"), Animation.TYPE_POSITION_3D)
	return rig._globals(q, anim.position_track_interpolate(hips, t))


func _fist(rig: PoseLib, g: Array, side: String) -> Vector3:
	return (g[rig.hmap[side + "Hand"]] as Transform3D) * HandIk._palm(rig, side)


func _target(rig: PoseLib, g: Array, anchor: String, offset: Vector3) -> Vector3:
	return HandIk.anchor_point(rig, g, anchor, offset)


func test_fist_reaches_anchor_and_follows_the_body() -> void:
	var rig := _rig()
	for spine in [0.0, 25.0]:
		var g := _pose(rig, _recipe({"Spine": [[0.0, spine, spine, 0]], "R_HandPos": [HAND_AT]}), 0.5)
		assert_float(_fist(rig, g, "Right").distance_to(_target(rig, g, "chest", Vector3(-0.3, -0.12, 0.2)))).is_less(0.005)


func test_mirror_moves_the_other_hand() -> void:
	var rig := _rig()
	var g := _pose(rig, _recipe({"R_HandPos": [[0.5, "hip_l", 0, 0, 0]]}), 0.5, true)
	assert_float(_fist(rig, g, "Left").distance_to(_target(rig, g, "hip_r", Vector3.ZERO))).is_less(0.005)


func test_blade_points_where_asked() -> void:
	var rig := _rig()
	var g := _pose(rig, _recipe({"R_HandPos": [HAND_AT], "R_Blade": [[0.5, -1, 0, 0]]}), 0.5)
	var hand: int = rig.hmap["RightHand"]
	var blade: Vector3 = (g[hand] as Transform3D).basis * (rig.rest_g[hand].basis.inverse() * Vector3(0, 0, 1))
	assert_float(rad_to_deg(blade.angle_to(Vector3(-1, 0, 0)))).is_less(3.0)


func test_arm_starts_at_its_angle_pose_and_moves_in_an_arc() -> void:
	var rig := _rig()
	var plain := _pose(rig, _recipe({}), 0.0)
	var recipe := _recipe({"R_HandPos": [[0.4, "chest", -0.45, -0.1, 0.0], [0.8, "chest", 0.0, -0.1, 0.4]]})
	var start := _pose(rig, recipe, 0.0)
	assert_float(_fist(rig, start, "Right").distance_to(_fist(rig, plain, "Right"))).is_less(0.001)
	var middle := _pose(rig, recipe, 0.6)
	var shoulder: Vector3 = (middle[rig.hmap["RightUpperArm"]] as Transform3D).origin
	var a := _target(rig, middle, "chest", Vector3(-0.45, -0.1, 0.0))
	var b := _target(rig, middle, "chest", Vector3(0.0, -0.1, 0.4))
	# further from the shoulder than the straight line between the two spots would be
	assert_float(_fist(rig, middle, "Right").distance_to(shoulder)).is_greater(((a + b) * 0.5).distance_to(shoulder) + 0.02)


func test_free_key_and_bad_keys() -> void:
	var good := _recipe({"R_HandPos": [[0.2, "free"], [0.5, 0, 0, 0, "snap"]], "L_Blade": [[0.5, 0, 1, 0]]})
	assert_int(PoseLib.validate_recipe(good).size()).is_equal(0)
	assert_bool(PoseLib._has_eases(good["keys"])).is_true()
	var bad := PoseLib.validate_recipe(_recipe({"R_HandPos": [[0.5, "knee", 0, 0, 0]], "R_Blade": [[0.5, 0, 0, 0]]}))
	assert_int(bad.size()).is_equal(2)
	assert_str(bad[0]).contains("knee").contains("over_r_shoulder")


## The biggest turn of any bone of that arm between two frames, in degrees, and a note where.
func _worst_turn(anim: Animation, side: String) -> Array:
	var worst := [0.0, ""]
	for bone: String in ARM:
		var track := anim.find_track(NodePath("%S:" + side + bone), Animation.TYPE_ROTATION_3D)
		for k in range(1, int(anim.length * 60.0) + 1):
			var before := anim.rotation_track_interpolate(track, (k - 1) / 60.0)
			var turned := rad_to_deg(before.angle_to(anim.rotation_track_interpolate(track, k / 60.0)))
			if turned > worst[0]:
				worst = [turned, "%s at %.2f s" % [side + bone, k / 60.0]]
	return worst


func _assert_no_flip(rig: PoseLib, what: String, keys: Dictionary, side: String = "Right", mirror: bool = false) -> void:
	var recipe := {"name": "X", "length": 2.0, "base": "stance_relaxed", "keys": keys}
	var res := rig.build(recipe, "%S", mirror)
	assert_bool(res.has("error")).is_false()
	var worst := _worst_turn(res["anim"], side)
	assert_float(worst[0]).override_failure_message("%s: %s turned %.0f degrees in one frame; keys %s" % [
		what, worst[1], worst[0], str(keys)]).is_less(MOST_DEG_PER_FRAME)


func test_awkward_requests_never_flip_the_arm() -> void:
	var rig := _rig()
	var still := [[0.2, "chest", -0.2, -0.1, 0.2], [1.8, "chest", -0.2, -0.1, 0.2]]
	var cases := {
		"blade reversed twice": {"R_HandPos": still, "R_Blade": [[0.2, 0, 0, 1], [0.6, 0, 0.02, -1], [1.0, 0, 0, 1], [1.4, 0, 1, 0], [1.8, 0, -1, 0.02]]},
		"blade along the forearm": {"R_HandPos": still, "R_Blade": [[0.2, 1, 0.2, 1], [0.6, 0.4, 0.3, 0.9], [1.0, 0.3, -0.3, 0.9], [1.4, -0.4, 0.1, 0.9], [1.8, 0.5, 0, -0.9]]},
		"blade all the way round": {"R_HandPos": still, "R_Blade": [[0.2, 0, 0, 1], [0.6, 1, 0, 0], [1.0, 0, 0, -1], [1.4, -1, 0, 0], [1.8, 0, 0, 1]]},
		"blade without a hand key": {"R_Blade": [[0.2, 0, 0, 1], [0.6, 0, 1, -0.2], [1.0, 0, -1, 0.2], [1.4, 1, 0, 0], [1.8, -1, 0, 0]]},
		"shoulder to shoulder": {"R_HandPos": [[0.2, "over_r_shoulder", 0, 0, 0], [0.6, "over_l_shoulder", 0, 0, 0.1], [1.0, "hip_l", 0, 0, 0], [1.4, "over_r_shoulder", 0, 0, -0.1], [1.8, "hip_r", 0, 0, 0]],
			"R_Blade": [[0.2, 0, 0.5, -1], [0.6, 1, 0.5, 0], [1.0, 0, -0.4, -0.9], [1.4, 0, 0, -1], [1.8, 0, 0, 1]]},
		"out of reach": {"R_HandPos": [[0.2, "front", 0, 0, 0.8], [0.6, "head", 1.0, 0.5, 0], [1.0, "chest", -1.5, 0, 0], [1.4, "over_r_shoulder", 0, 1.0, 0], [1.8, "hip_l", 0.5, -0.5, -0.6]]},
		"at the shoulder joint": {"R_HandPos": [[0.2, "over_r_shoulder", 0, -0.1, 0.1], [0.6, "over_r_shoulder", 0, -0.16, -0.05], [1.0, "chest", -0.1, 0.1, 0], [1.4, "over_r_shoulder", -0.05, -0.2, 0.1], [1.8, "front", 0, 0, 0]]},
		"free in between": {"R_HandPos": [[0.2, "over_l_shoulder", 0, 0, 0], [0.6, "free"], [1.0, "hip_l", 0, 0, 0], [1.4, "free"], [1.8, "over_r_shoulder", 0, 0, 0]],
			"R_Blade": [[0.2, 0, 1, 0], [0.6, 0, -1, 0], [1.0, "free"], [1.4, 0, 0, -1], [1.8, "free"]]},
	}
	for what: String in cases:
		_assert_no_flip(rig, what, cases[what])
	_assert_no_flip(rig, "mirrored", cases["shoulder to shoulder"], "Left", true)


## Random spots and blade directions, a third of the blades turned right round. Fixed seeds.
func test_random_requests_never_flip_the_arm() -> void:
	var rig := _rig()
	var rng := RandomNumberGenerator.new()
	var some := func(most: float) -> Array:
		return [rng.randf_range(-most, most), rng.randf_range(-most, most), rng.randf_range(-most, most)]
	for number in 12:
		rng.seed = number
		var pos := []
		var blade := []
		for k in 5:
			var t := 0.2 + 0.4 * k
			var way: Array = some.call(1.0)
			if k > 0 and rng.randf() < 0.33:
				way = [-blade[-1][1], -blade[-1][2], -blade[-1][3]]
			blade.append([t] + way)
			pos.append([t, HandIk.ANCHORS[rng.randi() % HandIk.ANCHORS.size()]] + some.call(0.35))
		_assert_no_flip(rig, "random %d" % number, {"R_HandPos": pos, "R_Blade": blade})


func test_hand_goes_round_the_head_and_torso() -> void:
	var rig := _rig()
	var ways := {
		"shoulder to shoulder": [["over_r_shoulder", 0, 0, 0], ["over_l_shoulder", 0, 0, 0]],
		"hip to hip": [["hip_r", -0.05, 0, -0.1], ["hip_l", 0.05, 0, -0.1]]}
	for what: String in ways:
		var recipe := _recipe({"R_HandPos": [[0.0] + ways[what][0], [0.8] + ways[what][1]]})
		for k in range(1, 16):
			var g := _pose(rig, recipe, k * 0.05)
			var fist := _fist(rig, g, "Right")
			# plain balls well inside the real head and belly
			var head := (g[rig.hmap["Head"]] as Transform3D).origin + Vector3(0, 0.08, 0)
			var belly := (g[rig.hmap["Hips"]] as Transform3D).origin + Vector3(0, 0.05, 0)
			assert_float(fist.distance_to(head)).override_failure_message("%s: fist in the head at %.2f s" % [what, k * 0.05]).is_greater(0.11)
			assert_float(fist.distance_to(belly)).override_failure_message("%s: fist in the belly at %.2f s" % [what, k * 0.05]).is_greater(0.11)


func test_a_loop_closes() -> void:
	var rig := _rig()
	var recipe := _recipe({"R_HandPos": [[0.0, "chest", -0.3, -0.1, 0.2], [0.5, "over_l_shoulder", 0, 0, 0.1], [1.0, "chest", -0.3, -0.1, 0.2]],
		"R_Blade": [[0.0, 0, 1, 0.2], [0.5, 0, 0, -1], [1.0, 0, 1, 0.2]]})
	var res := rig.build(recipe, "%S")
	for bone: String in ARM:
		var track := (res["anim"] as Animation).find_track(NodePath("%S:Right" + bone), Animation.TYPE_ROTATION_3D)
		var gap: float = (res["anim"] as Animation).rotation_track_interpolate(track, 0.0).angle_to((res["anim"] as Animation).rotation_track_interpolate(track, 1.0))
		assert_float(rad_to_deg(gap)).is_less(1.0)

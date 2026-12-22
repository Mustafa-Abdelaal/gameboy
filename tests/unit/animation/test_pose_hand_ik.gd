extends GdUnitTestSuite
## Hand-position and blade channels of the animation recipes (tools/anim/hand_ik.gd).

const PoseLib := preload("res://tools/anim/pose_lib.gd")
const HandIk := preload("res://tools/anim/hand_ik.gd")
const HAND_AT := [0.5, "chest", -0.3, -0.12, 0.2]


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

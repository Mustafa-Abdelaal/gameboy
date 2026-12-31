extends GdUnitTestSuite
## The joint limit check (tools/anim/joint_check.gd): a clip broken on purpose fails and says where.

const ClipRunner := preload("res://tools/anim/clip_runner.gd")
const PoseLib := preload("res://tools/anim/pose_lib.gd")
const MODEL := "res://assets/characters/welt/welt_model.tscn"


func _runner() -> RefCounted:
	var model: Node = auto_free((load(MODEL) as PackedScene).instantiate())
	var runner := ClipRunner.new()
	assert_str(runner.load_model(model)).is_empty()
	return runner


## A one second clip that turns one bone from its rest pose to `degrees` about a model direction, peaking at 0.5 s.
func _bend(runner: RefCounted, human: String, axis: Vector3, degrees: float, anim: Animation = Animation.new()) -> Animation:
	var rig: RefCounted = runner.rig
	var i: int = rig.hmap[human]
	var rest: Quaternion = (rig.rest_local[i] as Transform3D).basis.get_rotation_quaternion()
	var parent_rest: Quaternion = (rig.rest_g[rig.parent[i]] as Transform3D).basis.get_rotation_quaternion()
	var local_axis: Vector3 = (parent_rest.inverse() * axis).normalized()
	var track := anim.add_track(Animation.TYPE_ROTATION_3D)
	anim.track_set_path(track, NodePath("Skeleton3D:" + runner.skel.get_bone_name(i)))
	anim.rotation_track_insert_key(track, 0.0, rest)
	anim.rotation_track_insert_key(track, 0.5, Quaternion(local_axis, deg_to_rad(degrees)) * rest)
	anim.rotation_track_insert_key(track, 1.0, rest)
	return anim


func _joints(faults: Array) -> Dictionary:
	var out := {}
	for f: Dictionary in _angles(faults):
		out[f["joint"]] = f
	return out


## The faults of the joint check alone (the runner also reports what is inside the body).
func _angles(faults: Array) -> Array:
	return faults.filter(func(f: Dictionary) -> bool: return not f.has("check"))


func test_the_rest_pose_has_no_fault() -> void:
	assert_array(_runner().check_clip(Animation.new())).is_empty()


func test_a_broken_neck_fails_and_names_the_time() -> void:
	var runner := _runner()
	var faults := _joints(runner.check_clip(_bend(runner, "Head", Vector3.UP, 120.0)))
	assert_array(faults.keys()).contains_exactly(["neck twisted"])
	assert_str(faults["neck twisted"]["level"]).is_equal("FAIL")
	assert_float(faults["neck twisted"]["value"]).is_equal_approx(120.0, 2.0)
	assert_float(faults["neck twisted"]["time"]).is_equal_approx(0.5, 0.02)


func test_elbows_and_knees_bent_the_wrong_way_fail() -> void:
	var runner := _runner()
	var rig: RefCounted = runner.rig
	for row: Array in [["LowerArm", "UpperArm", "Hand", Vector3.BACK, "elbow"], ["LowerLeg", "UpperLeg", "Foot", Vector3.FORWARD, "knee"]]:
		var joint: Vector3 = (rig.rest_g[rig.hmap["Right" + row[0]]] as Transform3D).origin
		var along: Vector3 = (rig.rest_g[rig.hmap["Right" + row[2]]] as Transform3D).origin - joint
		# Vector3.BACK is +Z, the way the model faces: turning about along x BACK swings the lower limb forward.
		var folds: Vector3 = along.cross(row[3]).normalized()
		var rest_bend := rad_to_deg((joint - (rig.rest_g[rig.hmap["Right" + row[1]]] as Transform3D).origin).angle_to(along))
		var good := _joints(runner.check_clip(_bend(runner, "Right" + row[0], folds, 100.0)))
		assert_array(good.keys()).not_contains(["right %s bent the wrong way, limb twisted" % row[4]])
		var bad := _joints(runner.check_clip(_bend(runner, "Right" + row[0], -folds, 60.0)))
		assert_dict(bad).contains_keys(["right %s bent the wrong way, limb twisted" % row[4]])
		assert_str(bad["right %s bent the wrong way, limb twisted" % row[4]]["level"]).is_equal("FAIL")
		var barely := _joints(runner.check_clip(_bend(runner, "Right" + row[0], -folds, 16.0 + rest_bend)))
		assert_str(barely["right %s bent a little the wrong way" % row[4]]["level"]).is_equal("WARN")
		# folded off to one side, but no further than a limb can turn (a hand on the hip): a warning, never a fail
		if row[4] == "elbow":
			var across := _joints(runner.check_clip(_bend(runner, "Right" + row[0], folds.rotated(along.normalized(), deg_to_rad(115.0)), 60.0)))
			assert_array(across.keys()).contains_exactly(["right elbow folds across the upper bone's twist"])
			assert_str(across["right elbow folds across the upper bone's twist"]["level"]).is_equal("WARN")

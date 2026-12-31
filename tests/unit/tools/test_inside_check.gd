extends GdUnitTestSuite
## The inside-the-body check (tools/anim/inside_check.gd): a hand put into the hips on purpose fails and says
## where; the model's rest pose (arms straight out) passes.

const ClipRunner := preload("res://tools/anim/clip_runner.gd")
const MODEL := "res://assets/characters/alice/alice_model.tscn"


func _runner() -> RefCounted:
	var model: Node = auto_free((load(MODEL) as PackedScene).instantiate())
	var runner := ClipRunner.new()
	assert_str(runner.load_model(model)).is_empty()
	return runner


## A one second clip that swings the right arm from its rest pose so that the hand is at the hips at 0.5 s.
func _hand_into_hips(runner: RefCounted) -> Animation:
	var rig: RefCounted = runner.rig
	var i: int = rig.hmap["RightUpperArm"]
	var shoulder: Vector3 = (rig.rest_g[i] as Transform3D).origin
	var hand: Vector3 = (rig.rest_g[rig.hmap["RightHand"]] as Transform3D).origin
	var hips: Vector3 = (rig.rest_g[rig.hips_idx] as Transform3D).origin
	var swing := Quaternion((hand - shoulder).normalized(), (hips - shoulder).normalized())
	var rest: Quaternion = (rig.rest_local[i] as Transform3D).basis.get_rotation_quaternion()
	var parent: Quaternion = (rig.rest_g[rig.parent[i]] as Transform3D).basis.get_rotation_quaternion()
	var anim := Animation.new()
	var track := anim.add_track(Animation.TYPE_ROTATION_3D)
	anim.track_set_path(track, NodePath("Skeleton3D:" + runner.skel.get_bone_name(i)))
	anim.rotation_track_insert_key(track, 0.0, rest)
	anim.rotation_track_insert_key(track, 0.5, parent.inverse() * swing * parent * rest)
	anim.rotation_track_insert_key(track, 1.0, rest)
	return anim


func _inside(faults: Array) -> Array:
	return faults.filter(func(f: Dictionary) -> bool: return f.get("check", "") == "inside")


func test_the_rest_pose_has_nothing_inside() -> void:
	var anim := Animation.new()
	anim.length = 0.5
	assert_array(_inside(_runner().check_clip(anim))).is_empty()


func test_a_hand_in_the_hips_fails_and_names_time_part_and_depth() -> void:
	var runner := _runner()
	var found := _inside(runner.check_clip(_hand_into_hips(runner)))
	var hand := found.filter(func(f: Dictionary) -> bool: return String(f["joint"]).begins_with("right hand in "))
	assert_array(hand).is_not_empty()
	assert_bool(hand.any(func(f: Dictionary) -> bool: return f["level"] == "FAIL")).is_true()
	assert_float(hand[0]["time"]).is_between(0.3, 0.7)
	assert_float(hand[0]["value"]).is_greater(6.0)
	assert_bool(found.any(func(f: Dictionary) -> bool: return String(f["joint"]).begins_with("left "))).is_false()

extends GdUnitTestSuite
## What `watch` calls "the face looks this way" is the way the head bone really looks, for every hero, with or without a
## toon preset. The eye bones are the judge: a face looks square off the line between its two eyes.

const VIEW_SCENE := preload("res://game/battle/combatant_view.tscn")
const CONFIG_PATH := "res://content/presentation/battle_presentation.tres"
const EYES := {  # the left and the right eye
	"alice": ["+EyeBone L A02", "+EyeBone R A02"],
	"gintoki": ["EYEBALL_01_L", "EYEBALL_01_R"],
	"phainon": ["eyeEnd_L", "eyeEnd_R"],
}
const CLOSE := 0.99  # dot product of two directions: under 9 degrees apart


func _view(id: String) -> CombatantView:
	var view: CombatantView = VIEW_SCENE.instantiate()
	view.auto_tick = false
	add_child(view)
	view.setup(Combatant.from_character(load("res://content/characters/%s.tres" % id) as CharacterData, 0), load(CONFIG_PATH) as BattlePresentationConfig)
	auto_free(view)
	view._skeleton.reset_bone_poses()
	view._skeleton.modifier_callback_mode_process = Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_MANUAL
	return view


## The way the face looks, from the eye bones alone: square off the eye line, level with the head's own up.
func _by_eyes(id: String, view: CombatantView, up: Vector3) -> Vector3:
	var at: Array[Vector3] = []
	for bone: String in EYES[id]:
		var index := view._skeleton.find_bone(bone)
		assert_int(index).is_greater_equal(0)
		at.append(view._skeleton.global_transform * view._skeleton.get_bone_global_pose(index).origin)
	return (at[0] - at[1]).cross(up).normalized()


func test_the_watched_face_follows_the_head_of_every_hero() -> void:
	for id: String in EYES:
		var view := _view(id)
		var front := view._model.global_transform.basis.orthonormalized().z
		assert_float(MoveWatchProbe.face_way(view).dot(front)).is_greater(CLOSE)
		var head := view._skeleton.find_bone("Head")
		for degrees: float in [-120.0, -60.0, 60.0, 170.0]:
			var turn := Quaternion(Vector3.UP, deg_to_rad(degrees))
			var parent := view._skeleton.get_bone_global_pose(view._skeleton.get_bone_parent(head)).basis.orthonormalized()
			var rest := view._skeleton.get_bone_global_rest(head).basis.orthonormalized()
			view._skeleton.set_bone_pose_rotation(head, (parent.inverse() * Basis(turn) * rest).get_rotation_quaternion())
			var way := MoveWatchProbe.face_way(view)
			assert_float(way.dot(_by_eyes(id, view, Vector3.UP))).override_failure_message("%s, head turned %d" % [id, degrees]).is_greater(CLOSE)
			assert_float(way.dot(front)).is_equal_approx(cos(deg_to_rad(degrees)), 0.02)


## A bone whose own axes lie across the model still gives the model's front, and turns with it.
func test_the_bones_own_axes_do_not_matter() -> void:
	var skeleton := Skeleton3D.new()
	skeleton.add_bone("Head")
	var rest := Basis.from_euler(Vector3(1.1, -0.7, 2.0))
	skeleton.set_bone_rest(0, Transform3D(rest, Vector3.UP))
	add_child(skeleton)
	auto_free(skeleton)
	skeleton.rotation.y = 0.5
	skeleton.reset_bone_poses()
	var front := skeleton.global_basis.z
	assert_vector(MoveWatchProbe.head_way(skeleton, 0, front)).is_equal_approx(front, Vector3.ONE * 0.001)
	skeleton.set_bone_pose_rotation(0, (Basis(Vector3.UP, PI / 2.0) * rest).get_rotation_quaternion())
	assert_vector(MoveWatchProbe.head_way(skeleton, 0, front)).is_equal_approx(skeleton.global_basis.x, Vector3.ONE * 0.001)

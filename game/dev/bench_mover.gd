class_name BenchMover
extends SkeletonModifier3D
## Moves the body for `cloth_bench.tscn` the way a clip would: the root bones slide and turn, the head turns.
## It runs before the cloth, so the springs feel it. Works on any skeleton with a head bone.

signal posed  ## the pose without the cloth is in place

var head := -1
var slide := Vector3.ZERO  # metres, in the fighter's own space (+z = the way it faces)
var turn := 0.0  # radians, round the upright axis
var head_turn := 0.0  # radians
var to_body := Transform3D.IDENTITY  # the skeleton as the fighter's own space sees it


func _process_modification_with_delta(_delta: float) -> void:
	var skeleton := get_skeleton()
	var there := to_body.affine_inverse() * Transform3D(Basis(Vector3.UP, turn), slide) * to_body
	for bone in skeleton.get_parentless_bones():
		var pose := there * skeleton.get_bone_pose(bone)
		skeleton.set_bone_pose_position(bone, pose.origin)
		skeleton.set_bone_pose_rotation(bone, pose.basis.get_rotation_quaternion())
	if head >= 0:
		var up := (to_body.basis.inverse() * Vector3.UP).normalized()
		var now := skeleton.get_bone_global_pose(head)
		skeleton.set_bone_global_pose(head, Transform3D(Basis(up, head_turn) * now.basis, now.origin))
	posed.emit()

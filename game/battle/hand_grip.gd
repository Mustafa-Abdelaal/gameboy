extends Node
## Holds some finger bones of the model next to it bent, so a hand stays closed round a grip in every
## clip. For models whose clips have no finger keys: nothing else moves these bones. Look only.
## Put it in a model scene beside the rig; it works on the first Skeleton3D under the parent.

## Bone name -> how far it turns, in degrees round the model's own x, y and z axes at rest.
@export var bends: Dictionary[StringName, Vector3] = {}


func _ready() -> void:
	var skeletons := get_parent().find_children("*", "Skeleton3D", true, false)
	if skeletons.is_empty():
		return
	var skeleton := skeletons[0] as Skeleton3D
	for bone in bends:
		var i := skeleton.find_bone(bone)
		if i < 0:
			push_warning("hand_grip: no bone %s" % bone)
			continue
		var at_rest := skeleton.get_bone_global_rest(i).basis.get_rotation_quaternion()
		var turn := Quaternion.from_euler(Vector3(deg_to_rad(bends[bone].x), deg_to_rad(bends[bone].y), deg_to_rad(bends[bone].z)))
		skeleton.set_bone_pose_rotation(i, skeleton.get_bone_rest(i).basis.get_rotation_quaternion() * at_rest.inverse() * turn * at_rest)

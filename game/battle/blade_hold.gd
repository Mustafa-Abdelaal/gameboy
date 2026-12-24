class_name BladeHold
extends RefCounted
## What a fighter swings right now: the visible weapon in a hand from grip to tip, or the bare hand or foot itself.
## Kept in the space of the bone it hangs on, so asking `now()` costs one matrix. Used by BladeRibbon.

var skeleton: Skeleton3D
var bone := -1
## In the bone's space: where the hand holds it, and its far end.
var grip := Vector3.ZERO
var tip := Vector3.ZERO
## No weapon: the ribbon has no blade to take its width from, so it turns to the camera.
var bare := false


## `bones`: where to look, best first. The first one with a visible weapon wins, otherwise the first the body has.
static func find(actor: Node3D, bones: Array[StringName]) -> BladeHold:
	var empty: BladeHold = null
	for body: Skeleton3D in actor.find_children("*", "Skeleton3D", true, false):
		for wanted in bones:
			var index := body.find_bone(wanted)
			if index < 0:
				continue
			var hold := BladeHold.new()
			hold.skeleton = body
			hold.bone = index
			if hold._take_weapon():
				return hold
			if empty == null:
				empty = hold
	if empty != null:
		empty._take_limb()
	return empty


func is_gone() -> bool:
	return not is_instance_valid(skeleton)


## The bone's place in the world with its turn, straight from the pose (attachments lag until the skeleton is final).
func now() -> Transform3D:
	return skeleton.global_transform * skeleton.get_bone_global_pose(bone)


## The longest visible mesh hanging on the bone, along its longest side.
func _take_weapon() -> bool:
	var longest := 0.0
	for holder: BoneAttachment3D in skeleton.find_children("*", "BoneAttachment3D", true, false):
		if holder.bone_name != skeleton.get_bone_name(bone):
			continue
		for mesh: MeshInstance3D in holder.find_children("*", "MeshInstance3D", true, false):
			if mesh.mesh == null or not mesh.is_visible_in_tree():
				continue
			var to_bone := holder.global_transform.affine_inverse() * mesh.global_transform
			var box := mesh.mesh.get_aabb()
			var half := Vector3.ZERO
			half[box.size.max_axis_index()] = box.size[box.size.max_axis_index()] / 2.0  # tune-ok
			var a := to_bone * (box.get_center() - half)
			var b := to_bone * (box.get_center() + half)
			if a.distance_to(b) <= longest:
				continue
			longest = a.distance_to(b)
			grip = Geometry3D.get_closest_point_to_segment(Vector3.ZERO, a, b)
			tip = a if a.length_squared() > b.length_squared() else b
	return longest > 0.0 and not grip.is_equal_approx(tip)


## From the wrist or ankle to the middle of what hangs on it (fingers, toes).
func _take_limb() -> void:
	bare = true
	var children := skeleton.get_bone_children(bone)
	for child in children:
		tip += skeleton.get_bone_rest(child).origin / children.size()
	if tip.is_zero_approx():
		tip = Vector3.UP * 0.1  # a hand without fingers: something to point with  # tune-ok

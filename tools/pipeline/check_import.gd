extends SceneTree
## Checks that an imported character .glb has the humanoid skeleton the animation tools need.
## Usage: tools/godot.sh headless --script res://tools/pipeline/check_import.gd -- --scene res://x.glb
## Prints "OK ..." and exits 0, or prints why not and exits 1.

# Godot's humanoid bone names; a Mixamo rig imported with the humanoid BoneMap has all of them.
const REQUIRED := ["Hips", "Spine", "Chest", "Neck", "Head", "LeftUpperArm", "LeftLowerArm", "LeftHand",
	"RightUpperArm", "RightLowerArm", "RightHand", "LeftUpperLeg", "LeftLowerLeg", "LeftFoot",
	"RightUpperLeg", "RightLowerLeg", "RightFoot"]


func _initialize() -> void:
	var path := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--scene="):
			path = a.substr(8)
	var packed := load(path) as PackedScene
	if packed == null:
		printerr("check_import: cannot load ", path)
		quit(1)
		return
	var root := packed.instantiate()
	var skel := root.find_child("GeneralSkeleton", true, false) as Skeleton3D
	if skel == null:
		printerr("check_import: no Skeleton3D named GeneralSkeleton (the humanoid BoneMap was not applied)")
		root.free()
		quit(1)
		return
	var missing: Array = []
	for b in REQUIRED:
		if skel.find_bone(b) < 0:
			missing.append(b)
	var n := skel.get_bone_count()
	root.free()
	if not missing.is_empty():
		printerr("check_import: missing humanoid bones: ", ", ".join(missing))
		quit(1)
		return
	print("OK GeneralSkeleton with %d bones, all humanoid bones present" % n)
	quit(0)

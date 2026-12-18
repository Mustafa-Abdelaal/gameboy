extends SceneTree
## P16 scratch tool: measures body proportions of model scenes in rest pose (metres, in the scene's own scale).
## godot headless --script res://tools/anim/p16_measure.gd -- --models=res://a.tscn,res://b.tscn
func _initialize() -> void:
	_main.call_deferred()

func _main() -> void:
	var list := PackedStringArray()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--models="):
			list = a.substr(9).split(",")
	for path in list:
		var n := (load(path) as PackedScene).instantiate() as Node3D
		root.add_child(n)
		await process_frame
		var PL = load("res://tools/anim/pose_lib.gd")
		var sk: Skeleton3D = PL.find_skeleton(n)
		var rig = PL.new()
		var err: String = rig.setup(sk, "")
		if err != "":
			print("MEASURE %s ERROR %s" % [path, err]); continue
		sk.reset_bone_poses()
		var gt: Transform3D = sk.global_transform
		var p := func(h: String) -> Vector3:
			return gt * (sk.get_bone_global_rest(rig.hmap[h]).origin) if rig.hmap.has(h) else Vector3.ZERO
		var hips: Vector3 = p.call("Hips")
		var head: Vector3 = p.call("Head")
		var lf: Vector3 = p.call("LeftFoot")
		var leg: float = (p.call("LeftUpperLeg") as Vector3).distance_to(p.call("LeftLowerLeg")) + (p.call("LeftLowerLeg") as Vector3).distance_to(lf)
		var arm: float = (p.call("LeftUpperArm") as Vector3).distance_to(p.call("LeftLowerArm")) + (p.call("LeftLowerArm") as Vector3).distance_to(p.call("LeftHand"))
		var sh: float = (p.call("LeftUpperArm") as Vector3).distance_to(p.call("RightUpperArm"))
		var hipw: float = (p.call("LeftUpperLeg") as Vector3).distance_to(p.call("RightUpperLeg"))
		var scale := gt.basis.get_scale()
		var minY := 1e9
		var maxY := -1e9
		for m in n.find_children("*", "MeshInstance3D", true, false):
			var bb: AABB = (m as MeshInstance3D).global_transform * (m as MeshInstance3D).get_aabb()
			minY = minf(minY, bb.position.y); maxY = maxf(maxY, bb.end.y)
		print("MEASURE %s skel_scale=%.3f hips_y=%.3f head_y=%.3f ankle_y=%.3f leg=%.3f arm=%.3f shoulderW=%.3f hipW=%.3f mesh_y=%.3f..%.3f height=%.3f" % [path.get_file(), scale.x, hips.y, head.y, lf.y, leg, arm, sh, hipw, minY, maxY, maxY - minY])
		n.queue_free()
	quit(0)

extends SceneTree
## Test rig: a body bone with a hanging chain of N segments of length L, swung by Godot's
## SpringBoneSimulator3D. Motions: "turn" (body turns 60 deg about Z in 6 frames, eased, then holds 120 frames),
## "droop" (chain held horizontal, body still), "flip" (body turns 180 deg about Z in 60 frames, then holds).
## Writes per config the first and last segment angle (signed, deg, in the body's frame, from the target) per frame.
var dt := 1.0 / 60.0
func _mk(cfg: Dictionary) -> Dictionary:
	var root3 := Node3D.new(); root.add_child(root3)
	var sk := Skeleton3D.new(); root3.add_child(sk)
	sk.modifier_callback_mode_process = Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_MANUAL
	sk.add_bone("Root"); sk.add_bone("Body"); sk.set_bone_parent(1, 0)
	sk.set_bone_rest(0, Transform3D()); sk.set_bone_rest(1, Transform3D(Basis(), Vector3(0, 1.0, 0)))
	var n: int = cfg["n"]; var L: float = cfg["L"]
	var dir := Vector3(0, -1, 0) if cfg["motion"] != "droop" else Vector3(1, 0, 0)
	var prev := 1
	for i in n + 1:
		var b := sk.add_bone("C%d" % i); sk.set_bone_parent(b, prev)
		var off := Vector3.ZERO if i == 0 else dir * L
		# bones point along +Y in their own frame: give a rest basis that maps +Y to dir
		sk.set_bone_rest(b, Transform3D(Basis(), off if i > 0 else Vector3(0, -0.05, 0)))
		prev = b
	sk.reset_bone_poses()
	var sim := SpringBoneSimulator3D.new(); sk.add_child(sim)
	sim.setting_count = 1
	sim.set_root_bone_name(0, "C0"); sim.set_end_bone_name(0, "C%d" % n)
	sim.set_extend_end_bone(0, true); sim.set_end_bone_length(0, L)
	sim.set_end_bone_direction(0, SpringBoneSimulator3D.BONE_DIRECTION_FROM_PARENT)
	sim.set_stiffness(0, cfg["s"]); sim.set_drag(0, cfg["d"]); sim.set_gravity(0, cfg["g"])
	sim.set_gravity_direction(0, Vector3(0, -1, 0)); sim.set_radius(0, 0.01)
	sim.set_center_from(0, SpringBoneSimulator3D.CENTER_FROM_NODE); sim.set_center_node(0, sim.get_path_to(root3))
	if cfg.has("curve"):
		var c := Curve.new(); c.add_point(Vector2(0, 1)); c.add_point(Vector2(1, cfg["curve"]))
		sim.set_stiffness_damping_curve(0, c)
	var d := {"sk": sk, "sim": sim, "cfg": cfg, "a": [], "z": [], "cur": [], "n": n}
	sk.skeleton_updated.connect(func():
		var bb: Transform3D = sk.get_bone_global_pose(1)
		var res := []
		for k in [0, n]:
			var p0: Vector3 = sk.get_bone_global_pose(2 + k).origin
			var p1: Vector3 = sk.get_bone_global_pose(3 + k).origin if k < n else p0 + sk.get_bone_global_pose(2 + k).basis * (dir * L)
			var v: Vector3 = bb.basis.inverse() * (p1 - p0)
			res.append(rad_to_deg(atan2(v.x, -v.y)) if cfg["motion"] != "droop" else rad_to_deg(atan2(-v.y, v.x)))
		d["cur"] = res)
	return d
func _ease(t: float) -> float: return t * t * (3.0 - 2.0 * t)
func _init():
	call_deferred("_run")
func _run():
	var cfg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]))
	var all := []
	for c in cfg["configs"]: all.append(_mk(c))
	var frames := 180
	for f in range(-60, frames):
		for d in all:
			var m: String = d["cfg"]["motion"]
			var ang := 0.0
			if m == "turn" and f >= 0: ang = 60.0 * _ease(clampf(f / 6.0, 0, 1))
			if m == "flip" and f >= 0: ang = 180.0 * _ease(clampf(f / 60.0, 0, 1))
			if m == "flip":
				d["sk"].set_bone_pose_rotation(1, Quaternion(Vector3(0, 0, 1), deg_to_rad(ang)))
			else:
				d["sk"].set_bone_pose_rotation(1, Quaternion(Vector3(0, 0, 1), deg_to_rad(ang)))
			d["sk"].advance(dt)
		await process_frame
		if f >= 0:
			for d in all:
				d["a"].append(snapped(d["cur"][0], 0.01)); d["z"].append(snapped(d["cur"][1], 0.01))
	var out := []
	for d in all: out.append({"cfg": d["cfg"], "first": d["a"], "tip": d["z"]})
	var fa := FileAccess.open(cfg["out"], FileAccess.WRITE); fa.store_string(JSON.stringify(out)); fa.close()
	print("wrote ", cfg["out"]); quit()

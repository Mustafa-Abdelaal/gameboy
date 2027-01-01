extends SceneTree
## Is a "knee bends backwards" FAIL real? Compares the joint check's hips-frame reading with one from the thigh bone, and lists fast pops.
## Usage: tools/godot.sh headless --script res://tools/pipeline/hsr_knee_probe.gd -- welt:Ani_Skill01,Ani_Skill02 acheron:Ani_Skill02
const PoseLib := preload("res://tools/anim/pose_lib.gd")

func _initialize() -> void:
	for spec: String in OS.get_cmdline_user_args():
		var parts := spec.split(":")
		var id := parts[0]
		var model: Node = (load("res://assets/characters/%s/%s_model.tscn" % [id, id]) as PackedScene).instantiate()
		var skel: Skeleton3D = PoseLib.find_skeleton(model)
		var lib := load("res://assets/characters/%s/%s_imported.res" % [id, id]) as AnimationLibrary
		var rig: RefCounted = PoseLib.new()
		rig.setup(skel, "")
		for cname: String in parts[1].split(","):
			if not lib.has_animation(cname):
				continue
			_clip(id, cname, rig, skel, lib.get_animation(cname))
		model.free()
	quit(0)

func _clip(id: String, cname: String, rig: RefCounted, skel: Skeleton3D, anim: Animation) -> void:
	var tracks := {}
	var pops := {}
	for ti in anim.get_track_count():
		var bi := skel.find_bone(String(anim.track_get_path(ti).get_concatenated_subnames()))
		if bi < 0:
			continue
		var d: Dictionary = tracks.get(bi, {})
		if anim.track_get_type(ti) == Animation.TYPE_ROTATION_3D:
			d["rot"] = ti
			for k in range(1, anim.track_get_key_count(ti)):
				var a: Quaternion = anim.track_get_key_value(ti, k - 1)
				var b: Quaternion = anim.track_get_key_value(ti, k)
				var dt := maxf(anim.track_get_key_time(ti, k) - anim.track_get_key_time(ti, k - 1), 1.0 / 60.0)
				var sp := rad_to_deg(2.0 * acos(minf(1.0, absf(a.dot(b))))) / dt
				var n := skel.get_bone_name(bi)
				if sp > 6000.0 and sp > float(pops.get(n, [0.0])[0]):
					pops[n] = [sp, anim.track_get_key_time(ti, k)]
		else:
			d["pos"] = ti
		tracks[bi] = d
	var knee := {}
	var elbow := {}
	var ref := {}  # the check's own elbow hinge, from the relaxed stance
	var stance: Array = rig.solve(PoseLib.load_stance("stance_relaxed"))["g"]
	for s: String in PoseLib.SIDES:
		var a0: Vector3 = stance[rig.hmap[s + "UpperArm"]].origin
		var a1: Vector3 = stance[rig.hmap[s + "LowerArm"]].origin
		var a2: Vector3 = stance[rig.hmap[s + "Hand"]].origin
		ref[s] = (stance[rig.hmap[s + "UpperArm"]].basis.inverse() * (a1 - a0).cross(a2 - a1)).normalized()
	var t := 0.0
	while t <= anim.length:
		var g: Array = []
		for i in int(rig.n_bones):
			var q: Quaternion = rig.rest_local[i].basis.get_rotation_quaternion()
			var o: Vector3 = rig.rest_local[i].origin
			if tracks.has(i):
				if tracks[i].has("rot"):
					q = anim.rotation_track_interpolate(tracks[i]["rot"], t)
				if tracks[i].has("pos"):
					o = anim.position_track_interpolate(tracks[i]["pos"], t)
			var local := Transform3D(Basis(q), o)
			g.append(local if rig.parent[i] < 0 else g[rig.parent[i]] * local)
		var hips: Basis = g[rig.hips_idx].basis * rig.rest_g[rig.hips_idx].basis.inverse()
		for s: String in PoseLib.SIDES:
			var ua: int = rig.hmap[s + "UpperArm"]
			var a: Vector3 = g[rig.hmap[s + "LowerArm"]].origin - g[ua].origin
			var h: Vector3 = g[rig.hmap[s + "Hand"]].origin - g[rig.hmap[s + "LowerArm"]].origin
			var fe := rad_to_deg(a.angle_to(h))
			var dot: float = (g[ua].basis.inverse() * a.cross(h)).normalized().dot(ref[s])
			if fe > 8.0 and dot < -0.3:
				var w: Array = elbow.get(s, [0, 1.0, 0.0, 0.0])
				w[0] += 1
				w[1] = minf(float(w[1]), dot)
				if fe > float(w[2]):
					w[2] = fe
					w[3] = t
				elbow[s] = w
			var up: int = rig.hmap[s + "UpperLeg"]
			var kn: int = rig.hmap[s + "LowerLeg"]
			var an: int = rig.hmap[s + "Foot"]
			var u: Vector3 = g[kn].origin - g[up].origin
			var v: Vector3 = g[an].origin - g[kn].origin
			var f := rad_to_deg(u.angle_to(v))
			if f <= 15.0:
				continue
			var check_bad: bool = (hips.inverse() * u).cross(hips.inverse() * v).x < 0.0
			# the same hinge seen from the thigh bone, so a turned-out leg does not flip it
			var ax: Vector3 = (g[up].basis.inverse() * u.cross(v)).normalized()
			var own: float = ax.dot((rig.rest_g[up].basis.inverse() * Vector3.RIGHT).normalized())
			var e: Array = knee.get(s, [0, 0, 1.0, 0.0, 0.0])
			if check_bad:
				e[0] += 1
				if own < -0.3:
					e[1] += 1
				e[2] = minf(float(e[2]), own)
				if f > float(e[3]):
					e[3] = f
					e[4] = t
			knee[s] = e
		t += 1.0 / 30.0
	print("PROBE %s %s pops=%s" % [id, cname, pops])
	for s: String in knee:
		var e: Array = knee[s]
		print("PROBE   %s knee: check says backwards in %d frames, thigh-frame agrees in %d, min thigh dot %.2f, max bend %.0f at %.2fs" % [s, e[0], e[1], e[2], e[3], e[4]])
	for s: String in elbow:
		var w: Array = elbow[s]
		print("PROBE   %s elbow: %d frames of 30 a second against the hinge, min dot %.2f, most bend %.0f at %.2fs" % [s, w[0], w[1], w[2], w[3]])

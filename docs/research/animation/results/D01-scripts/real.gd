extends SceneTree
## Real heroes: their own clips (sprung chains carry no keys), one instance per cloth variant.
## Per chain group and clip: swing (angle from the target pose, in the parent bone's frame), largest
## per-frame speed, final deviation (droop/flip) in the last 20 frames, and poke-through: how deep any
## joint after the root, or any segment midpoint, sits inside a body capsule (the variant's own colliders
## or the "measure" capsules from the config). Stepping copies the game (manual clip then skeleton).
var cfg: Dictionary
var dt := 1.0 / 60.0
func _init(): call_deferred("_run")
func _cap_depth(p: Vector3, a: Vector3, b: Vector3, r: float) -> float:
	var ab := b - a; var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1e-9), 0.0, 1.0)
	return r - p.distance_to(a + ab * t)
func _make(v: Dictionary) -> Dictionary:
	var c: String = cfg["model"]
	var m: Node3D = load("res://assets/characters/%s/%s_model.tscn" % [c, c]).instantiate()
	root.add_child(m)
	var sk: Skeleton3D = m.find_children("*", "Skeleton3D", true, false)[0]
	var ap: AnimationPlayer = m.find_children("*", "AnimationPlayer", true, false)[0]
	ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	sk.modifier_callback_mode_process = Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_MANUAL
	var d := {"m": m, "sk": sk, "ap": ap, "v": v, "sim": null, "chains": [], "cur": null, "st": {}}
	var data = load(v["tres"])
	var sim := SpringBoneSimulator3D.new(); sk.add_child(sim); d["sim"] = sim
	sim.setting_count = data.chains.size()
	for i in data.chains.size():
		var ch: Dictionary = data.chains[i].duplicate()
		var g := _group(ch["root"])
		var ov: Dictionary = v.get("override", {}).get(g, {})
		var bones := []; var b := sk.find_bone(ch["end"]); var r := sk.find_bone(ch["root"])
		while b != r and b >= 0: bones.push_front(b); b = sk.get_bone_parent(b)
		bones.push_front(r)
		var L := 0.0
		for k in range(1, bones.size()): L += sk.get_bone_rest(bones[k]).origin.length()
		L /= maxf(1, bones.size() - 1)
		var s: float = ch["stiffness"]; var dr: float = ch["drag"]; var gr: float = ch["gravity"]
		if ov.has("K"): s = ov["K"] * L
		if ov.has("s"): s = ov["s"]
		if ov.has("d"): dr = ov["d"]
		if ov.has("gs"): gr = ov["gs"] * s
		if ov.has("g"): gr = ov["g"]
		sim.set_root_bone_name(i, ch["root"]); sim.set_end_bone_name(i, ch["end"])
		var ebl: float = v.get("end_len", data.end_bone_length)
		sim.set_extend_end_bone(i, ebl > 0.0)
		if ebl > 0.0: sim.set_end_bone_length(i, ebl)
		sim.set_radius(i, ov.get("radius", ch["radius"])); sim.set_stiffness(i, s); sim.set_drag(i, dr); sim.set_gravity(i, gr)
		sim.set_gravity_direction(i, Vector3(0, -1, 0))
		if ov.has("axis"): sim.set_rotation_axis(i, int(ov["axis"]))
		var cb: Dictionary = v.get("center_bone", {})
		if cb.has(g) or cb.has("default"):
			sim.set_center_from(i, SpringBoneSimulator3D.CENTER_FROM_BONE); sim.set_center_bone_name(i, cb.get(g, cb.get("default")))
		elif v.get("center", "character") == "character":
			sim.set_center_from(i, SpringBoneSimulator3D.CENTER_FROM_NODE); sim.set_center_node(i, sim.get_path_to(m))
		else:
			sim.set_center_from(i, SpringBoneSimulator3D.CENTER_FROM_WORLD_ORIGIN)
		var entry := {"g": g, "bones": bones, "parent": sk.get_bone_parent(r), "s": s, "d": dr, "gr": gr, "L": L}
		var rp: Vector3 = sk.get_bone_global_rest(r).origin
		if absf(rp.x) > 0.03: entry["thigh"] = sk.find_bone("LeftUpperLeg" if rp.x > 0 else "RightUpperLeg")
		d["chains"].append(entry)
	var cols: Array = v.get("colliders", data.colliders)
	var infl: float = v.get("inflate", 1.0)
	for col in cols:
		if sk.find_bone(col["bone"]) < 0: continue
		var cap := SpringBoneCollisionCapsule3D.new(); sim.add_child(cap)
		cap.bone_name = col["bone"]; cap.radius = col["radius"] * infl; cap.height = col["height"] + 2 * col["radius"] * (infl - 1)
		var o = col["offset"]
		cap.position_offset = o if o is Vector3 else Vector3(o[0], o[1], o[2])
	if v.get("no_sim", false): sim.active = false
	if v.has("limit_av"):
		var lim := LimitAngularVelocityModifier3D.new(); sk.add_child(lim)
		lim.chain_count = data.chains.size()
		for i in data.chains.size():
			lim.set_root_bone_name(i, data.chains[i]["root"]); lim.set_end_bone_name(i, data.chains[i]["end"])
		lim.max_angular_velocity = deg_to_rad(float(v["limit_av"]))
	# rest directions of every segment in its chain parent's frame
	for ch in d["chains"]:
		var pr: Transform3D = sk.get_bone_global_rest(ch["parent"])
		var rd := []
		for k in range(ch["bones"].size() - 1):
			rd.append((pr.basis.inverse() * (sk.get_bone_global_rest(ch["bones"][k + 1]).origin - sk.get_bone_global_rest(ch["bones"][k]).origin)).normalized())
		ch["rest"] = rd
	sk.skeleton_updated.connect(_cap.bind(d))
	return d
func _gq(sk: Skeleton3D, b: int) -> Quaternion:
	var q := Quaternion.IDENTITY
	while b >= 0:
		q = sk.get_bone_pose_rotation(b) * q; b = sk.get_bone_parent(b)
	return q
func _gq_rest(sk: Skeleton3D, b: int) -> Quaternion:
	return sk.get_bone_global_rest(b).basis.get_rotation_quaternion()
## Driven skirt roots (helper joints): before the spring, turn each skirt chain's root by a share of the
## nearer thigh's turn relative to the hips, so the spring's target already moves out of the leg's way.
func _drive(d: Dictionary) -> void:
	var a: float = d["v"]["drive"]
	var sk: Skeleton3D = d["sk"]
	var hips := sk.find_bone("Hips")
	var Dh := _gq(sk, hips) * _gq_rest(sk, hips).inverse()
	for ch in d["chains"]:
		if ch["g"] != "skirt" or not ch.has("thigh"): continue
		var th: int = ch["thigh"]
		var Dt := _gq(sk, th) * _gq_rest(sk, th).inverse()
		var rel := Dh.inverse() * Dt
		var r: int = ch["bones"][0]
		var Gs := Dh * Quaternion.IDENTITY.slerp(rel, a) * _gq_rest(sk, r)
		var Gp := _gq(sk, sk.get_bone_parent(r))
		sk.set_bone_pose_rotation(r, Gp.inverse() * Gs)
func _group(n: String) -> String:
	var l := n.to_lower()
	if l.contains("hair") or l.contains("braid"): return "hair"
	if l.contains("ribbon") or l.contains("pendant") or l.contains("decor"): return "ribbon"
	if l.contains("belt"): return "belt"
	return "skirt"
func _cap(d: Dictionary):
	var sk: Skeleton3D = d["sk"]
	var dirs := []; var pts := []
	for ch in d["chains"]:
		var pb: Transform3D = sk.get_bone_global_pose(ch["parent"])
		var cd := []; var cp := []
		for k in range(ch["bones"].size() - 1):
			var a: Vector3 = sk.get_bone_global_pose(ch["bones"][k]).origin
			var b: Vector3 = sk.get_bone_global_pose(ch["bones"][k + 1]).origin
			cd.append((pb.basis.inverse() * (b - a)).normalized())
			cp.append(b); cp.append((a + b) * 0.5)
		dirs.append(cd); pts.append(cp)
	var caps := []
	for col in cfg["measure"]:
		var bi := sk.find_bone(col["bone"])
		if bi < 0: continue
		var t: Transform3D = sk.get_bone_global_pose(bi)
		var o := Vector3(col["offset"][0], col["offset"][1], col["offset"][2])
		var cen: Vector3 = t * o; var up: Vector3 = t.basis.y.normalized() * (float(col["height"]) * 0.5 - float(col["radius"]))
		caps.append([cen - up, cen + up, col["radius"], col["bone"]])
	d["cur"] = {"dirs": dirs, "pts": pts, "caps": caps}
func _run():
	cfg = JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]))
	var all := []
	for v in cfg["variants"]: all.append(_make(v))
	var res := {}
	for cn in cfg["clips"]:
		if not all[0]["ap"].has_animation("imported/" + cn): continue
		for d in all:
			d["ap"].play("imported/" + cn, 0.0); d["ap"].seek(0.0, true); d["sim"].reset()
		var n := int(all[0]["ap"].current_animation_length / dt)
		var prev := []
		for d in all: prev.append(null)
		var acc := []
		for d in all: acc.append({})
		for f in range(-45, n):
			for d in all:
				d["ap"].advance(dt if f >= 0 else 0.0)
				if d["v"].has("drive"): _drive(d)
				d["sk"].advance(dt)
			await process_frame
			if f < 0: continue
			if cfg.get("trace_clip", "") == cn:
				var skb: Skeleton3D = all[0]["sk"]
				var cq: Quaternion = skb.get_bone_global_pose(skb.find_bone("Chest")).basis.get_rotation_quaternion()
				var hq: Vector3 = skb.get_bone_global_pose(skb.find_bone("Head")).origin
				var bt: Dictionary = res.get_or_add("_body", {})
				if bt.has("pq"): bt[str(f)] = [rad_to_deg(cq.angle_to(bt["pq"])), hq.distance_to(bt["ph"]) * 100.0]
				bt["pq"] = cq; bt["ph"] = hq
			for j in all.size():
				var d: Dictionary = all[j]; var cur: Dictionary = d["cur"]; var A: Dictionary = acc[j]
				for ci in d["chains"].size():
					var ch: Dictionary = d["chains"][ci]; var g: String = ch["g"]
					var st: Dictionary = A.get_or_add(g, {"swing": [], "speed": 0.0, "final": [], "pen": 0.0, "pen_frames": 0, "frames": 0, "idle": []})
					var mx := 0.0
					for k in cur["dirs"][ci].size():
						var dv: Vector3 = cur["dirs"][ci][k]
						var sw := rad_to_deg(dv.angle_to(ch["rest"][k]))
						mx = maxf(mx, sw)
						if prev[j] != null:
							var spd := rad_to_deg(dv.angle_to(prev[j]["dirs"][ci][k]))
							st["speed"] = maxf(st["speed"], spd)
							if spd > 30.0: st["spk"] = st.get("spk", 0) + 1
							if spd > 60.0 and st.get_or_add("ev", []).size() < 6:
								st["ev"].append([cn, d["sk"].get_bone_name(ch["bones"][0]), k, f, snappedf(spd, 0.1)])
						if f >= n - 20: st["final"].append(sw)
					st["swing"].append(mx)
					if cfg.get("trace_clip", "") == cn:
						var tr: Dictionary = st.get_or_add("trace", {})
						var row: Array = tr.get_or_add(f, [0.0, 0.0, 0])
						row[0] += mx; row[2] += 1
					var pen := 0.0
					for p in cur["pts"][ci]:
						for cap in cur["caps"]:
							if g == "hair" and cap[3] != "Head" and cap[3] != "Neck": pass
							pen = maxf(pen, _cap_depth(p, cap[0], cap[1], cap[2]))
					st["pen"] = maxf(st["pen"], pen)
					if pen > 0.01: st["pen_frames"] += 1
					st["frames"] += 1
				prev[j] = cur
		for j in all.size():
			var out := {}
			for g in acc[j]:
				var st: Dictionary = acc[j][g]
				var sw: Array = st["swing"]; sw.sort()
				var fin: Array = st["final"]; fin.sort()
				out[g] = {"swing_med": sw[sw.size() / 2], "swing_max": sw[-1], "speed": st["speed"], "final_med": fin[fin.size() / 2] if fin.size() > 0 else 0.0,
					"trace": st.get("trace", {}), "ev": st.get("ev", []), "spk": st.get("spk", 0), "nfr": st["frames"], "pen_max": st["pen"], "pen_share": float(st["pen_frames"]) / maxf(1, st["frames"])}
			res.get_or_add(all[j]["v"]["name"], {})[cn] = out
	var fa := FileAccess.open(cfg["out"], FileAccess.WRITE); fa.store_string(JSON.stringify(res, " ")); fa.close()
	print("wrote ", cfg["out"]); quit()

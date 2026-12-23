extends SceneTree
## C01 research sampler (scratch, read-only). Samples clips at 60 fps with plain forward kinematics
## and writes per-frame world positions of key bones plus per-bone turn speeds as JSON.
## Args: --scene=res://model_or_clip_scene --lib=res://lib.res (optional; else the scene's own AnimationPlayer)
##       --clips=a,b (optional) --out=/abs/file.json --tag=name
const FPS := 60.0
const ROLES := {
	"hips": ["Hips", "pelvis", "mixamorig_Hips"],
	"spine": ["Spine", "spine_01", "mixamorig_Spine"],
	"chest": ["Chest", "spine_02", "mixamorig_Spine1"],
	"upperchest": ["UpperChest", "spine_03", "mixamorig_Spine2"],
	"neck": ["Neck", "neck_01", "mixamorig_Neck"],
	"head": ["Head", "mixamorig_Head"],
	"l_shoulder": ["LeftShoulder", "clavicle_l", "mixamorig_LeftShoulder"],
	"l_upperarm": ["LeftUpperArm", "upperarm_l", "mixamorig_LeftArm"],
	"l_lowerarm": ["LeftLowerArm", "lowerarm_l", "mixamorig_LeftForeArm"],
	"l_hand": ["LeftHand", "hand_l", "mixamorig_LeftHand"],
	"r_shoulder": ["RightShoulder", "clavicle_r", "mixamorig_RightShoulder"],
	"r_upperarm": ["RightUpperArm", "upperarm_r", "mixamorig_RightArm"],
	"r_lowerarm": ["RightLowerArm", "lowerarm_r", "mixamorig_RightForeArm"],
	"r_hand": ["RightHand", "hand_r", "mixamorig_RightHand"],
	"l_upperleg": ["LeftUpperLeg", "thigh_l", "mixamorig_LeftUpLeg"],
	"l_lowerleg": ["LeftLowerLeg", "calf_l", "mixamorig_LeftLeg"],
	"l_foot": ["LeftFoot", "foot_l", "mixamorig_LeftFoot"],
	"r_upperleg": ["RightUpperLeg", "thigh_r", "mixamorig_RightUpLeg"],
	"r_lowerleg": ["RightLowerLeg", "calf_r", "mixamorig_RightLeg"],
	"r_foot": ["RightFoot", "foot_r", "mixamorig_RightFoot"],
}
func _args() -> Dictionary:
	var r := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"):
			var p := a.substr(2).split("=", true, 1)
			r[p[0]] = p[1] if p.size() > 1 else "true"
	return r
func _find(n: Node, cls: String) -> Node:
	if n.is_class(cls): return n
	for c in n.get_children():
		var r := _find(c, cls)
		if r: return r
	return null
func _initialize() -> void:
	var a := _args()
	var inst: Node = (load(a["scene"]) as PackedScene).instantiate()
	var sk := _find(inst, "Skeleton3D") as Skeleton3D
	var anims := {}
	if a.has("lib"):
		var lib := load(a["lib"]) as AnimationLibrary
		for n in lib.get_animation_list(): anims[String(n)] = lib.get_animation(n)
	else:
		var ap := _find(inst, "AnimationPlayer") as AnimationPlayer
		for n in ap.get_animation_list(): anims[String(n)] = ap.get_animation(n)
	var only: Array = Array(String(a.get("clips", "")).split(",", false))
	# skeleton-to-world transform (node chain)
	var xf := Transform3D.IDENTITY
	var n: Node = sk
	while n != null:
		if n is Node3D: xf = (n as Node3D).transform * xf
		n = n.get_parent()
	var role_idx := {}
	for role in ROLES:
		for cand in ROLES[role]:
			var bi := sk.find_bone(cand)
			if bi >= 0:
				role_idx[role] = bi
				break
	var nb := sk.get_bone_count()
	var parent := []
	var rest := []
	for i in nb:
		parent.append(sk.get_bone_parent(i))
		rest.append(sk.get_bone_rest(i))
	var out := {"tag": a.get("tag", ""), "roles": role_idx.keys(), "clips": {}}
	for cname in anims:
		if cname == "RESET" or (not only.is_empty() and not only.has(cname)): continue
		var anim: Animation = anims[cname]
		var tr := {}
		for ti in anim.get_track_count():
			var bn := String(anim.track_get_path(ti).get_concatenated_subnames())
			var bi := sk.find_bone(bn)
			if bi < 0: continue
			if not tr.has(bi): tr[bi] = {}
			tr[bi][anim.track_get_type(ti)] = ti
		var frames := int(floor(anim.length * FPS + 0.01))
		var pos := {}
		var rot := {}
		for role in role_idx:
			pos[role] = []
			rot[role] = []
		for f in frames + 1:
			var t := minf(f / FPS, anim.length)
			var g := []
			g.resize(nb)
			var loc := []
			loc.resize(nb)
			for i in nb:
				var r: Transform3D = rest[i]
				var q := r.basis.get_rotation_quaternion()
				var o := r.origin
				var s := r.basis.get_scale()
				var d: Dictionary = tr.get(i, {})
				if d.has(Animation.TYPE_ROTATION_3D): q = anim.rotation_track_interpolate(d[Animation.TYPE_ROTATION_3D], t)
				if d.has(Animation.TYPE_POSITION_3D): o = anim.position_track_interpolate(d[Animation.TYPE_POSITION_3D], t) * sk.motion_scale
				if d.has(Animation.TYPE_SCALE_3D): s = anim.scale_track_interpolate(d[Animation.TYPE_SCALE_3D], t)
				var l := Transform3D(Basis(q).scaled_local(s), o)
				loc[i] = q
				g[i] = l if parent[i] < 0 else (g[parent[i]] as Transform3D) * l
			for role in role_idx:
				var bi: int = role_idx[role]
				var w: Vector3 = xf * (g[bi] as Transform3D).origin
				pos[role].append([snappedf(w.x, 0.0001), snappedf(w.y, 0.0001), snappedf(w.z, 0.0001)])
				var qq: Quaternion = loc[bi]
				rot[role].append([qq.x, qq.y, qq.z, qq.w])
		out["clips"][cname] = {"len": anim.length, "frames": frames, "pos": pos, "rot": rot}
	var fa := FileAccess.open(a["out"], FileAccess.WRITE)
	fa.store_string(JSON.stringify(out))
	fa.close()
	print("wrote ", a["out"], " clips ", out["clips"].size(), " roles ", role_idx.size())
	inst.free()
	quit(0)

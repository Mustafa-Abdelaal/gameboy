extends RefCounted
## Measures a body in its rest pose and returns a BodyProfile (docs/pipeline/body-profiles.md).
## Used by tools/anim/measure_bodies.gd (writes content/body_profiles/<id>.tres) and by
## tools/anim/import_clip.gd --use-profile (measures a clip file's own body when it has no profile).
## The measuring is the one from the P16 scratch tool (tools/anim/p16_measure.gd), plus hands, torso and head.
## Lengths are in the scene's world space (the model's scale included), heights above the mesh's lowest point.

const PoseLib := preload("res://tools/anim/pose_lib.gd")


## scene_root: the instanced model (in the tree); rig: a PoseLib already set up on its skeleton.
static func measure(scene_root: Node3D, rig) -> BodyProfile:
	var sk: Skeleton3D = rig.sk
	var gt: Transform3D = sk.global_transform
	var p := func(h: String) -> Vector3:
		return gt * (rig.rest_g[rig.hmap[h]] as Transform3D).origin if rig.hmap.has(h) else Vector3.ZERO
	# the floor: the lowest vertex carried by a foot (soles, heels); the top: the highest vertex carried by
	# the Head bone itself. Long hair, capes, hats and ribbons hang below the feet or stand above the head
	# on several models, so the whole mesh's bounds are not used. Without skinned meshes: the bones.
	var ys := _skinned_y_range(scene_root, rig)
	var min_y: float = ys.x
	var max_y: float = ys.y
	if min_y == INF:
		for s in PoseLib.SIDES:
			for b in ["Foot", "Toes"]:
				if rig.hmap.has(s + b):
					min_y = minf(min_y, (p.call(s + b) as Vector3).y)
	if max_y == -INF:
		max_y = (p.call("Head") as Vector3).y
	var bp := BodyProfile.new()
	bp.height = max_y - min_y
	bp.hips_height = (p.call("Hips") as Vector3).y - min_y
	var legs := 0.0
	var arms := 0.0
	var joints := 0.0
	var ankles := 0.0
	var hands := 0.0
	for s in PoseLib.SIDES:
		var ul: Vector3 = p.call(s + "UpperLeg")
		var ll: Vector3 = p.call(s + "LowerLeg")
		var ft: Vector3 = p.call(s + "Foot")
		legs += ul.distance_to(ll) + ll.distance_to(ft)
		joints += ul.y - min_y
		ankles += ft.y - min_y
		var ua: Vector3 = p.call(s + "UpperArm")
		var la: Vector3 = p.call(s + "LowerArm")
		var hd: Vector3 = p.call(s + "Hand")
		arms += ua.distance_to(la) + la.distance_to(hd)
		hands += _hand_length(rig, s, gt, hd)
	var sides := float(PoseLib.SIDES.size())
	bp.leg_length = legs / sides
	bp.arm_length = arms / sides
	bp.hip_joint_height = joints / sides
	bp.ankle_height = ankles / sides
	bp.hand_length = hands / sides
	bp.shoulder_width = (p.call("LeftUpperArm") as Vector3).distance_to(p.call("RightUpperArm"))
	bp.hip_width = (p.call("LeftUpperLeg") as Vector3).distance_to(p.call("RightUpperLeg"))
	var neck: Vector3 = p.call("Neck") if rig.hmap.has("Neck") else p.call("Head")
	bp.torso_length = (p.call("Hips") as Vector3).distance_to(neck)
	bp.head_height = max_y - neck.y
	return bp


## x = lowest, y = highest world height of any vertex skinned to the rig's skeleton, posed at rest
## (INF, -INF when there is none). Bones of the bind are looked up like tools/anim/body_clearance.gd does.
static func _skinned_y_range(scene_root: Node3D, rig) -> Vector2:
	var sk: Skeleton3D = rig.sk
	var gt: Transform3D = sk.global_transform
	var lo := INF
	var hi := -INF
	# which bones count: feet and toes with everything below them for the floor, the Head bone for the top
	var feet := {}
	for s in PoseLib.SIDES:
		for b in ["Foot", "Toes"]:
			if rig.hmap.has(s + b):
				feet[rig.hmap[s + b]] = true
	for i in rig.n_bones:
		var a: int = rig.parent[i]
		while a >= 0 and not feet.has(a):
			a = rig.parent[a]
		if a >= 0:
			feet[i] = true
	var head_i: int = rig.hmap["Head"]
	for node in scene_root.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree() or mi.get_node_or_null(mi.skeleton) != sk:
			continue
		var binds: Array[Transform3D] = []
		var bind_ok: Array[bool] = []
		var bone_of: Array[int] = []      # bind index -> bone index
		if mi.skin == null:
			for i in rig.n_bones:
				binds.append(gt)     # Godot's own skin: the vertices are in the rest pose already
				bind_ok.append(true)
				bone_of.append(i)
		else:
			for j in mi.skin.get_bind_count():
				var b := mi.skin.get_bind_bone(j)
				if b < 0:
					b = sk.find_bone(mi.skin.get_bind_name(j))
				bind_ok.append(b >= 0)
				bone_of.append(b)
				binds.append(gt * (rig.rest_g[b] as Transform3D) * mi.skin.get_bind_pose(j) if b >= 0 else Transform3D.IDENTITY)
		for s in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(s)
			if arr[Mesh.ARRAY_BONES] == null or arr[Mesh.ARRAY_WEIGHTS] == null:
				continue
			var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var weights: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			var per := bones.size() / maxi(verts.size(), 1)
			for vi in verts.size():
				var y := 0.0
				var wsum := 0.0
				var top_w := 0.0
				var top_bone := -1
				for j in per:
					var w := weights[vi * per + j]
					var bi := bones[vi * per + j]
					if w <= 0.0 or bi >= binds.size() or not bind_ok[bi]:
						continue
					y += w * (binds[bi] * verts[vi]).y
					wsum += w
					if w > top_w:
						top_w = w
						top_bone = bone_of[bi]
				if wsum <= 0.0:
					continue
				y /= wsum
				if feet.has(top_bone):
					lo = minf(lo, y)
				elif top_bone == head_i:
					hi = maxf(hi, y)
	return Vector2(lo, hi)


## Wrist to the farthest finger joint of that hand; without finger bones, to the farthest bone below the hand.
static func _hand_length(rig, side: String, gt: Transform3D, hand: Vector3) -> float:
	var best := 0.0
	for h in rig.hmap:
		var hs := String(h)
		if hs.begins_with(side) and (hs.contains("Thumb") or hs.contains("Index") or hs.contains("Middle") or hs.contains("Ring") or hs.contains("Little")):
			best = maxf(best, hand.distance_to(gt * (rig.rest_g[rig.hmap[h]] as Transform3D).origin))
	if best > 0.0:
		return best
	var hand_i: int = rig.hmap[side + "Hand"]
	for i in rig.n_bones:
		var a: int = rig.parent[i]
		while a >= 0 and a != hand_i:
			a = rig.parent[a]
		if a == hand_i:
			best = maxf(best, hand.distance_to(gt * (rig.rest_g[i] as Transform3D).origin))
	return best

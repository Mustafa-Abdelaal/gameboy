extends SceneTree
## Measures where a hero's hands can touch the hero's own body, once per hero, in the rest pose, and writes
## tools/anim/bodies/<id>.json. plan_move.py reads it to fit the hand gestures to the body (gesture_fit.py).
## Run by `tools/anim/move.sh <id> reindex`. Args after "--": --model=res://...tscn --out=res://...json 
##
## Everything is in hip heights (the height of the hips above the floor = 1), x to the hero's left, y up, z forward.
## "joints": the way from the parent joint to this one, in the parent's own directions, as pose_lib.gd turns them.
## "front", "side": [height from the neck joint, how far the trunk reaches there]. "chin", "brow": from the head joint; brow is the brim of a
## hat at its side (then "hat" is true) or the fringe.

const PoseLib := preload("res://tools/anim/pose_lib.gd")
const CHAIN := {"Spine": "Hips", "Chest": "Spine", "UpperChest": "Chest", "Neck": "UpperChest", "Head": "Neck",
	"Shoulder": "UpperChest", "UpperArm": "Shoulder", "LowerArm": "UpperArm", "Hand": "LowerArm", "MiddleProximal": "Hand", "MiddleDistal": "Hand"}
const SHORT := {"MiddleProximal": "Knuckle", "MiddleDistal": "Tip"}
const BIN := 0.01      # hip heights
const MIDDLE := 0.02   # this near the middle plane counts as the middle
const ROWS := 0.04     # one row of "front" and "side" per this much height
const BROW_X := 0.10   # the fringe is measured this far to the right of the middle, so the hand stays beside the face
const CHIN := 0.88      # the chin is the lowest point of the face this near to the nose (its share); below it comes the throat
const HAT := 0.06      # a brow this far before the face is a brim
const BRIM_X := 0.14   # and a brim is held at its side, this far to the right

var rig: Object
var unit := 1.0


func _initialize() -> void:
	_main.call_deferred()


func _main() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var packed := load(String(args.get("model", ""))) as PackedScene
	if packed == null or not args.has("out"):
		printerr("measure_reach: needs --model and --out")
		quit(2)
		return
	var n := packed.instantiate() as Node3D
	root.add_child(n)
	await process_frame
	var sk := PoseLib.find_skeleton(n)
	rig = PoseLib.new()
	var err: String = "no skeleton" if sk == null else rig.setup(sk, "")
	if err != "":
		printerr("measure_reach: ", err)
		quit(1)
		return
	unit = (rig.rest_g[rig.hmap["Hips"]] as Transform3D).origin.y
	var out := {"joints": _joints()}
	out.merge(_spots(n))
	var f := FileAccess.open(String(args["out"]), FileAccess.WRITE)
	var lines: PackedStringArray = []
	for k: String in out:
		lines.append(" %s: %s" % [JSON.stringify(k), JSON.stringify(out[k])])
	f.store_string("{\n" + ",\n".join(lines) + "\n}\n")
	f.close()
	print("REACH ", args["out"])
	quit(0)


func _r(v: Vector3) -> Array:
	return [snappedf(v.x, 0.0001), snappedf(v.y, 0.0001), snappedf(v.z, 0.0001)]


func _joints() -> Dictionary:
	var out := {}
	for side in ["", "Right", "Left"]:
		for b: String in CHAIN:
			var arm := not ["Spine", "Chest", "UpperChest", "Neck", "Head"].has(b)
			if arm == (side == "") or not rig.hmap.has(side + b):
				continue
			var p: String = CHAIN[b]
			while not rig.hmap.has(side + p) and not rig.hmap.has(p):
				p = CHAIN[p]    # a skeleton without an upper chest or a shoulder: the next one down carries it
			var pi: int = rig.hmap[side + p] if rig.hmap.has(side + p) else rig.hmap[p]
			var way: Vector3 = (rig.rest_g[pi] as Transform3D).affine_inverse() * (rig.rest_g[rig.hmap[side + b]] as Transform3D).origin
			out[({"Right": "R_", "Left": "L_", "": ""}[side]) + SHORT.get(b, b)] = [({"Right": "R_", "Left": "L_", "": ""}[side] if rig.hmap.has(side + p) else "") + p] + _r(Basis(rig.eff[pi]) * way / unit)
	return out


## The outermost points of the skin. Skirts, ribbons and ties hang on their own bones and do not count.
func _spots(model: Node3D) -> Dictionary:
	var sk: Skeleton3D = rig.sk
	var kin := {}    # bone -> "torso", "limb" or "head", itself or through its parents
	for i in rig.n_bones:
		var a: int = i
		while a >= 0 and not rig.hname.has(a):
			a = rig.parent[a]
		var h: String = rig.hname.get(a, "")
		kin[i] = "head" if h == "Head" else "torso" if a == i and h in ["Hips", "Spine", "Chest", "UpperChest", "Neck"] else ""
	var neck: Vector3 = (rig.rest_g[rig.hmap["Neck"]] as Transform3D).origin if rig.hmap.has("Neck") else (rig.rest_g[rig.hmap["Head"]] as Transform3D).origin
	var head: Vector3 = (rig.rest_g[rig.hmap["Head"]] as Transform3D).origin
	var front := {}
	var side := {}
	var face := {}
	var brow := {}
	var brim := {}
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null or mi.skin == null or not mi.is_visible_in_tree() or mi.get_node_or_null(mi.skeleton) != sk:
			continue
		var binds: Array[Transform3D] = []
		var bone_of: Array[int] = []
		for j in mi.skin.get_bind_count():
			var b := mi.skin.get_bind_bone(j)
			if b < 0:
				b = sk.find_bone(mi.skin.get_bind_name(j))
			bone_of.append(b)
			binds.append((rig.rest_g[b] as Transform3D) * mi.skin.get_bind_pose(j) if b >= 0 else Transform3D.IDENTITY)
		for s in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(s)
			if arr[Mesh.ARRAY_BONES] == null:
				continue
			var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var weights: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			var per := bones.size() / maxi(verts.size(), 1)
			for vi in verts.size():
				var top_w := 0.0
				var top := -1
				for j in per:
					if weights[vi * per + j] > top_w:
						top_w = weights[vi * per + j]
						top = bones[vi * per + j]
				if top < 0 or bone_of[top] < 0:
					continue
				var at: Vector3 = binds[top] * verts[vi]
				var kind: String = kin[bone_of[top]]
				if kind == "":
					continue
				var from := (at - (head if kind == "head" else neck)) / unit
				var key := int(round(from.y / BIN))
				if kind == "head":
					if absf(from.x) < MIDDLE and rig.hname.has(bone_of[top]):
						face[key] = maxf(face.get(key, -INF), from.z)
					elif absf(from.x + BROW_X) < MIDDLE:
						brow[key] = maxf(brow.get(key, -INF), from.z)
					elif absf(from.x + BRIM_X) < MIDDLE:
						brim[key] = maxf(brim.get(key, -INF), from.z)
				else:
					if absf(from.x) < MIDDLE:
						front[key] = maxf(front.get(key, -INF), from.z)
					side[key] = maxf(side.get(key, -INF), -from.x)
	var out := {"front": _rows(front), "side": _rows(side)}
	if face.is_empty() or brow.is_empty():
		return out
	var nose: float = face.values().max()
	var chin: int = face.keys().filter(func(k: int) -> bool: return face[k] > nose * CHIN).min()
	out["chin"] = _r(Vector3(0, chin * BIN, face[chin]))
	var top_z: float = brow.values().max()
	out["brow"] = _r(Vector3(-BROW_X, int(brow.find_key(top_z)) * BIN, top_z))
	out["hat"] = top_z > nose + HAT
	if out["hat"] and not brim.is_empty():
		top_z = brim.values().max()
		out["brow"] = _r(Vector3(-BRIM_X, int(brim.find_key(top_z)) * BIN, top_z))
	return out


## One row per ROWS of height, below the neck: the furthest point near that height.
func _rows(found: Dictionary) -> Array:
	var out: Array = []
	for i in range(1, 16):
		var y := -i * ROWS
		var most := -INF
		for k: int in found:
			if absf(k * BIN - y) <= ROWS / 2 + 0.001:
				most = maxf(most, found[k])
		if most > 0.0:
			out.append([snappedf(y, 0.001), snappedf(most, 0.001)])
	return out

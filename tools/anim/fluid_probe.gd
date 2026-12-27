extends SceneTree
## The fluidity probe: plays one battle move of one hero through the real battle (rehearsal room, headless) at
## 60 pictures a second and writes, for every picture, where the body parts, the weapon and the camera are.
## tools/anim/fluid_probe.py turns the file into the table that shows jerks, dead stops and parts that stop together.
##   tools/anim/fluid_probe.sh <hero> <basic|light|heavy|ultimate> <out.json>
## How to read it: docs/animation/fluidity.md. Needs a hero with a model.

const BATTLE_SCENE := "res://game/battle/battle.tscn"
const FPS := 60.0
const LEAD := 20           # pictures of idle recorded before the move
const TAIL := 40           # pictures of idle recorded after it
const MAX_SECONDS := 20.0
const PARTS := ["Hips", "Chest", "UpperChest", "Head", "LeftUpperArm", "LeftLowerArm", "LeftHand", "RightUpperArm", "RightLowerArm", "RightHand", "LeftUpperLeg", "LeftFoot", "RightUpperLeg", "RightFoot"]

var battle: Node3D
var hero  # a CombatantView (untyped: game classes use autoloads, which a --script file cannot name while compiling)
var sk: Skeleton3D
var hero_id := ""
var move_name := "basic"
var out_path := ""
var rows: Array = []
var parts_now := {}
var frame := 0
var started_at := -1
var quiet := 0
var left_idle := false


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--rehearse="):
			hero_id = a.substr(11)
		elif a.begins_with("--move="):
			move_name = a.substr(7)
		elif a.begins_with("--out="):
			out_path = a.substr(6)


func _process(_delta: float) -> bool:
	frame += 1
	if battle == null:
		battle = (load(BATTLE_SCENE) as PackedScene).instantiate()
		root.add_child(battle)
		return false
	if hero == null:
		if battle.sim != null and not battle.sim.party.is_empty():
			var key = battle.sim.party[0].key
			if battle.views.has(key) and battle.views[key]._skeleton != null:
				hero = battle.views[key]
				sk = hero._skeleton
				sk.skeleton_updated.connect(_see_pose)  # the bone helpers' work is only on the bones during this signal
		return false
	if parts_now.is_empty():
		return false
	_record()
	if started_at < 0:
		if rows.size() > LEAD:
			started_at = rows.size() - 1
			battle._rehearsal_fire(move_name)
		return false
	var clip: Animation = hero._anim.get_animation(hero._anim.current_animation) if hero._anim.current_animation != "" else null
	var waiting := clip != null and clip.loop_mode != Animation.LOOP_NONE  # only the waiting pose goes round and round
	left_idle = left_idle or not waiting
	quiet = quiet + 1 if left_idle and waiting else 0
	if quiet < TAIL and frame < MAX_SECONDS * FPS:
		return false
	var file := FileAccess.open(out_path, FileAccess.WRITE)
	file.store_string(JSON.stringify({"hero": hero_id, "move": move_name, "fps": FPS, "start": started_at, "rows": rows}))
	file.close()
	print("fluid_probe: %d pictures, move starts at %d, written to %s" % [rows.size(), started_at, out_path])
	return true


## The body as drawn: called when the skeleton has a new pose. A frozen fighter keeps the last one.
func _see_pose() -> void:
	var parts := {}
	for part in PARTS:
		var bone := sk.find_bone(part)
		if bone >= 0:
			var at: Transform3D = sk.global_transform * sk.get_bone_global_pose(bone)
			parts[part] = _flat(at.origin) + _quat(at.basis)
	for bone in sk.get_bone_count():  # the end of every cloth and hair chain
		var name := sk.get_bone_name(bone)
		if sk.get_bone_children(bone).is_empty() and (name.containsn("cloth") or name.containsn("hair") or name.containsn("skirt") or name.containsn("ribbon")):
			parts["~" + name] = _flat((sk.global_transform * sk.get_bone_global_pose(bone)).origin)
	parts_now = parts


func _record() -> void:
	var row := {"clip": String(hero._anim.current_animation), "at": hero._anim.current_animation_position, "pace": hero._time_factor, "parts": parts_now}
	var weapon := _held()
	if weapon != null:
		row["weapon"] = _flat(weapon.global_position) + _quat(weapon.global_basis)
	var camera := root.get_viewport().get_camera_3d()
	if camera != null:
		row["camera"] = _flat(camera.global_position) + _quat(camera.global_basis) + [camera.fov]
	rows.append(row)


## The first weapon that hangs on a hand and is shown.
func _held() -> Node3D:
	for holder in sk.find_children("*", "BoneAttachment3D", true, false):
		if String((holder as BoneAttachment3D).bone_name).ends_with("Hand") and holder.is_visible_in_tree():
			for child in holder.get_children():
				if child is Node3D and child.visible:
					return child
	return null


func _flat(v: Vector3) -> Array:
	return [v.x, v.y, v.z]


func _quat(b: Basis) -> Array:
	var q := b.orthonormalized().get_rotation_quaternion()
	return [q.x, q.y, q.z, q.w]

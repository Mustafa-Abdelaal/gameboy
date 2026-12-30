extends SceneTree
## Measures how much every hero's clips breathe by themselves, to fill `skins` in content/presentation/breath.tres: how far
## the chest leans against the hips, how often, how far the shoulders rise, and which poses a clip holds.
## (No class names of the game in here: a --script is read before the game's own singletons exist.)
## Start: tools/heavy.sh tools/godot.sh headless --script res://pipeline/breath/measure.gd -- [--skin=madara_default] [--all=1]
##   LOOP/CLIP rows: seconds, chest lean from least to most (degrees), swings a minute, shoulder rise (mm), then the held
##   poses: from-until and how far the chest still leans in them. --all=1 also lists clips the content never names.
##   --trace=<clip>,<clip> prints only these clips, every 0.1 s: time:speed of chest and arms (degrees a second)/chest lean.

const RATE := 30.0
const STILL := 12.0  # degrees a second, chest and arms
const SHORTEST := 0.35  # seconds a pose must last to count as held


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		args[a.get_slice("=", 0)] = a.get_slice("=", 1)
	var data = load("res://content/presentation/breath.tres")
	var layer_script = load("res://game/battle/breath_layer.gd")
	var registry = root.get_node("Content").registry
	var stand_in = load("res://content/characters/madara.tres")
	for skin in registry.all_of(&"SkinData"):
		if args.has("--skin") and String(skin.id) != args["--skin"]:
			continue
		var worn = skin.worn()
		if worn.model_scene == null:
			print("SKIN %s: no model" % skin.id)
			continue
		var hero = stand_in.duplicate()
		hero.default_skin = skin
		var view = load("res://game/battle/combatant_view.tscn").instantiate()
		view.auto_tick = false
		root.add_child(view)
		view.setup(load("res://game/combat/combatant.gd").from_character(hero, 0), load("res://content/presentation/battle_presentation.tres"))
		view.place(Vector3.ZERO, Vector3.BACK)
		if view._skeleton == null or view._anim == null:
			print("SKIN %s: no skeleton or clips" % skin.id)
			view.free()
			continue
		var sk: Skeleton3D = view._skeleton
		var layer = layer_script.create(sk, data, skin.lineage_ids(), &"")
		if layer == null:
			print("SKIN %s: OFF, bones not found among %s" % [skin.id, ", ".join(range(mini(sk.get_bone_count(), 40)).map(func(b): return sk.get_bone_name(b)))])
			view.free()
			continue
		print("SKIN %s: spine %s, chest %s, neck %s, head %s, collars %s %s, arms %s %s" % ([skin.id] + [layer._spine, layer._chest, layer._neck, layer._head, layer._collars[0], layer._collars[1], layer._arms[0], layer._arms[1]].map(
				func(b): return sk.get_bone_name(b) if b >= 0 else "-")))
		var text := ""
		var paths := {}
		for s in skin.lineage():
			_gather(s, paths)
		for p in paths:
			text += FileAccess.get_file_as_string(p)
		if args.has("--trace"):
			for clip: String in String(args["--trace"]).split(","):
				if view._anim.has_animation(clip):
					_measure(view, layer, clip, skin.id, false, true)
			layer.free()
			view.free()
			continue
		var used := {}
		for c in view._clips.values():
			used[String(c)] = true
		for clip: String in view._anim.get_animation_list():
			if used.has(clip) or text.contains('"%s"' % clip):
				_measure(view, layer, clip, skin.id, clip == String(view._clips.get(&"idle", "")))
			elif args.has("--all"):
				_measure(view, layer, clip, "(unused) " + skin.id, false)
		layer.free()
		view.free()
	quit()


## The files of a skin and of everything it points at under content/ (timelines, idle changes).
func _gather(res: Resource, paths: Dictionary) -> void:
	if res.resource_path.contains("::") or paths.has(res.resource_path):
		return
	paths[res.resource_path] = true
	for d in ResourceLoader.get_dependencies(res.resource_path):
		var p := d.get_slice("::", 2) if d.contains("::") else d
		if p.begins_with("res://content/") and p.ends_with(".tres"):
			_gather(load(p), paths)


func _measure(view, layer, clip: String, skin_id: String, idle: bool, trace := false) -> void:
	var sk: Skeleton3D = view._skeleton
	var anim: AnimationPlayer = view._anim
	var length := anim.get_animation(clip).length
	anim.play(clip)
	var lean := PackedFloat32Array()
	var rise := PackedFloat32Array()
	var stills: Array = []
	var row := PackedStringArray()
	var top := 0.0
	var from := -1
	var was: Array = []
	var count := maxi(2, int(length * RATE) + 1)
	var scale := sk.global_transform.basis.get_scale().y * 1000.0
	for i in count:
		anim.seek(minf(i / RATE, length), true)
		var hip: Transform3D = sk.get_bone_global_pose(sk.get_bone_parent(layer._spine))
		var hip_rest: Transform3D = sk.get_bone_global_rest(sk.get_bone_parent(layer._spine))
		var chest: Transform3D = sk.get_bone_global_pose(layer._chest)
		var chest_rest: Transform3D = sk.get_bone_global_rest(layer._chest)
		var body: Quaternion = chest_rest.basis.get_rotation_quaternion() * layer._to_body[layer._chest].inverse()
		var hip_turn := hip.basis.get_rotation_quaternion() * hip_rest.basis.get_rotation_quaternion().inverse()
		var chest_turn := chest.basis.get_rotation_quaternion() * chest_rest.basis.get_rotation_quaternion().inverse()
		var up: Vector3 = body.inverse() * (hip_turn.inverse() * (chest_turn * (body * Vector3.UP)))
		lean.append(rad_to_deg(atan2(-up.z, up.y)))
		var mid: Vector3 = (sk.get_bone_global_pose(layer._arms[0]).origin + sk.get_bone_global_pose(layer._arms[1]).origin) / 2.0 - chest.origin
		rise.append(mid.dot(chest_turn * (body * Vector3.UP)) * scale)
		var now: Array = []
		for b in [layer._chest, layer._arms[0], layer._arms[1]]:
			now.append(sk.get_bone_global_pose(b).basis.get_rotation_quaternion())
		var speed := 0.0
		for k in was.size():
			speed = maxf(speed, rad_to_deg((was[k] as Quaternion).angle_to(now[k])) * RATE)
		was = now
		top = maxf(top, speed)
		if trace and i % 3 == 0:
			row.append("%.1f:%.0f/%.1f" % [i / RATE, top, lean[-1]])
			top = 0.0
		if speed <= STILL and from < 0:
			from = i
		if from >= 0 and (speed > STILL or i == count - 1):
			if (i - from) / RATE >= SHORTEST:
				var part := lean.slice(from, i)
				stills.append("%.2f-%.2f(%.1f)" % [from / RATE, i / RATE, _range(part)])
			from = -1
	if trace:
		print("TRACE %s %s %s" % [skin_id, clip, " ".join(row)])
		return
	print("%s %s %s: %.2f s, lean %.2f, swings a minute %.0f, shoulders %.1f mm, held %s" % ["IDLE" if idle else ("LOOP" if anim.get_animation(clip).loop_mode != 0 else "CLIP"),
			skin_id, clip, length, _range(lean), _swings(lean) / length * 60.0, _range(rise), " ".join(stills)])


func _range(values: PackedFloat32Array) -> float:
	if values.is_empty():
		return 0.0
	var sorted := values.duplicate()
	sorted.sort()
	return sorted[-1] - sorted[0]


## Full swings: turns between high and low that are more than a third of the whole range.
func _swings(values: PackedFloat32Array) -> float:
	var need := _range(values) / 3.0
	if need < 0.03:
		return 0.0
	var turns := 0
	var way := 0
	var far := values[0]
	for v in values:
		if way >= 0 and v < far - need:
			turns += 1
			way = -1
			far = v
		elif way <= 0 and v > far + need:
			turns += 1
			way = 1
			far = v
		elif (way >= 0 and v > far) or (way < 0 and v < far):
			far = v
	return turns / 2.0

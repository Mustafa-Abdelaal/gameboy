extends SceneTree
## Measures how a pair of traced weapons (TracedPair) sits in the fists of a body: the grip through the closed fingers, the
## tip on the thumb's side, the cutting edge away from the wrist. The numbers go into content/presentation/traced/<hero>_<name>.tres.
## Run: tools/godot.sh headless --script res://tools/pipeline/traced_fit.gd -- --skin=res://content/skins/shirou_default.tres
##        without --clip: the moments of the body's own clips whose fingers are closed most, best first (TRACED_FIST <clip> <second> ...)
##        --clip=imported/x --time=0.4: the offset and the turn of both hands at that moment (TRACED_FIT ...)
##        --only=<text>: look only at clips with this text in the name

const HANDS: PackedStringArray = ["Right", "Left"]
const FINGERS: PackedStringArray = ["Index", "Middle", "Ring", "Little"]
const STEP := 0.1  # seconds between two looks at a clip
const SHOWN := 12


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var parts := a.trim_prefix("--").split("=", true, 1)
		args[parts[0]] = parts[1] if parts.size() > 1 else "1"
	var skin := load(String(args.get("skin", ""))) as SkinData
	if skin == null:
		printerr("traced_fit: need --skin=res://content/skins/<skin>.tres")
		quit(2)
		return
	var model: Node3D = skin.worn().model_scene.instantiate()
	root.add_child(model)
	var skeleton := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var player := model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	player.active = true
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for side in HANDS:
		for finger in FINGERS:
			if skeleton.find_bone(side + finger + "Proximal") < 0:
				printerr("traced_fit: no bone %s%sProximal; this body's bones: %s" % [side, finger, ", ".join(skeleton.get_concatenated_bone_names().split(",").slice(0, 80))])
				quit(2)
				return
	if args.has("clip"):
		_pose(player, args["clip"], float(args.get("time", "0")), skeleton)
		for side in HANDS:
			_fit(skeleton, side)
		quit(0)
		return
	var found: Array = []
	for clip in player.get_animation_list():
		if args.has("only") and not String(args["only"]) in clip:
			continue
		var length := player.get_animation(clip).length
		var t := 0.0
		while t <= length:
			_pose(player, clip, t, skeleton)
			var open := [_open(skeleton, "Right"), _open(skeleton, "Left")]
			found.append([maxf(open[0], open[1]), clip, t, open])
			t += STEP
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var seen := {}
	for row: Array in found:
		if seen.has(row[1]) or seen.size() >= SHOWN:
			continue
		seen[row[1]] = true
		print("TRACED_FIST %s %.1f  open: right %.2f left %.2f (1 = straight fingers)" % [row[1], row[2], row[3][0], row[3][1]])
	quit(0)


func _pose(player: AnimationPlayer, clip: String, t: float, skeleton: Skeleton3D) -> void:
	player.play(clip)
	player.seek(t, true)
	player.advance(0.0)
	skeleton.force_update_all_bone_transforms()


## The first joint of a finger, or the one `down` bones after it (or the last there is: some bodies have only two).
func _joint(skeleton: Skeleton3D, side: String, finger: String, down: int) -> Vector3:
	var bone := skeleton.find_bone(side + finger + "Proximal")
	for i in down:
		var next := skeleton.get_bone_children(bone)
		if not next.is_empty():
			bone = next[0]
	return skeleton.get_bone_global_pose(bone).origin


## How open a hand is: straight line from knuckle to the last joint, against the way along the finger, and the turn of the first joint.
func _open(skeleton: Skeleton3D, side: String) -> float:
	var hand := skeleton.get_bone_global_pose(skeleton.find_bone(side + "Hand")).origin
	var sum := 0.0
	for finger in FINGERS:
		var a := _joint(skeleton, side, finger, 0)
		var c := _joint(skeleton, side, finger, 2)
		var b := _joint(skeleton, side, finger, 1)
		sum += hand.distance_to(c) / (hand.distance_to(a) + a.distance_to(b) + b.distance_to(c))
	return sum / FINGERS.size()


func _fit(skeleton: Skeleton3D, side: String) -> void:
	var to_hand := skeleton.get_bone_global_pose(skeleton.find_bone(side + "Hand")).affine_inverse()
	var middle := Vector3.ZERO
	var knuckles := Vector3.ZERO
	for finger in FINGERS:
		var bent := Vector3.ZERO
		for joint in 3:
			bent += to_hand * _joint(skeleton, side, finger, joint)
		middle += bent / 3.0
		knuckles += to_hand * _joint(skeleton, side, finger, 1)
	middle /= FINGERS.size()
	knuckles /= FINGERS.size()
	var tip := (to_hand * _joint(skeleton, side, "Index", 0) - to_hand * _joint(skeleton, side, "Little", 0)).normalized()
	var edge := (knuckles - tip * knuckles.dot(tip)).normalized()
	var turn := Basis(tip.cross(edge), tip, edge).get_euler() * (180.0 / PI)
	print("TRACED_FIT %s_offset = Vector3(%.4f, %.4f, %.4f)" % [side.to_lower(), middle.x, middle.y, middle.z])
	print("TRACED_FIT %s_rotation_degrees = Vector3(%.1f, %.1f, %.1f)" % [side.to_lower(), turn.x, turn.y, turn.z])

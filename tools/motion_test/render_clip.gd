extends SceneTree
## Renders one rehearsal move of one hero as a movie, optionally with ONE planted fault (for the
## motion-judging exam in tools/motion_test/, slice P02). Only a test tool: nothing in game/ or content/ changes,
## the fault is added in memory after the real pose is made (a SkeletonModifier3D put last on the skeleton).
##   godot --write-movie out.avi --fixed-fps 30 --quit-after N --resolution 960x540 --script res://tools/motion_test/render_clip.gd \
##     -- --rehearse=<hero> --move=<basic|light|heavy> [--fault=snap|slide|arm|nohome|coat|wrist] [--seconds=2.0] [--lead=0.3] [--slow=0.25]
## Game seconds count from the moment the move is fired (the video shows them 1/slow times longer).
## `--probe=1` prints the hero's position and the clip name every 0.1 game seconds (to choose fault times).

var args := {}
var battle: Node3D
var view
var sk: Skeleton3D
var mod: Node
var fired := false
var game_t := 0.0     # game seconds since the scene started
var fire_at := 0.0
var begun := false
var frames := 0
var cam: Camera3D
var cam_dir := Vector3.ZERO
var true_pos := Vector3.ZERO   # where the game put the hero
var written := Vector3.INF     # what this script last wrote into view.position
var held := false
var hold_pos := Vector3.ZERO
var last_away := INF

class FaultMod extends SkeletonModifier3D:
	var kind := ""
	var t := 0.0          # game seconds since the move was fired
	var humanoid := {}    # bone index -> true for the main body bones
	var hmap := {}        # humanoid name -> bone index of this skeleton
	var frozen := {}      # bone index -> Quaternion (the coat, frozen)

	func _process_modification() -> void:
		var sk := get_skeleton()
		if sk == null or kind == "":
			return
		match kind:
			"snap":
				# Spine and chest jump 55 degrees for 0.1 s (3 game frames), then jump back.
				if t >= 0.6 and t < 0.7:
					_twist_local(sk, "Spine", Vector3(1, 0, 0), 55.0)
					_twist_local(sk, "Head", Vector3(0, 0, 1), 40.0)
			"arm":
				if t >= 0.5 and t < 1.7:
					var k := clampf((t - 0.5) / 0.2, 0.0, 1.0)
					_arm_into_body(sk, "Left", k)
					_arm_into_body(sk, "Right", k)
			"wrist":
				if t >= 0.5 and t < 1.7:
					var k := clampf((t - 0.5) / 0.15, 0.0, 1.0)
					_twist_hand(sk, "RightHand", 170.0 * k)
					_twist_hand(sk, "LeftHand", -170.0 * k)
			"coat":
				if t >= 0.2:
					for i in sk.get_bone_count():
						var low := sk.get_bone_name(i).to_lower()
						if humanoid.has(i) or not (low.contains("cloth") or low.contains("skirt") or low.contains("coat") or low.contains("cape")):
							continue
						if not frozen.has(i):
							frozen[i] = sk.get_bone_pose_rotation(i)   # first frame: this is the pose that stays
						sk.set_bone_pose_rotation(i, frozen[i])

	func _idx(nm: String) -> int:
		return int(hmap.get(nm, -1))

	func _twist_local(sk: Skeleton3D, nm: String, axis: Vector3, deg: float) -> void:
		var i := _idx(nm)
		if i < 0:
			return
		sk.set_bone_pose_rotation(i, sk.get_bone_pose_rotation(i) * Quaternion(axis.normalized(), deg_to_rad(deg)))

	func _twist_hand(sk: Skeleton3D, nm: String, deg: float) -> void:
		var i := _idx(nm)
		if i < 0:
			return
		var ch := sk.get_bone_children(i)
		var axis := Vector3.UP
		if not ch.is_empty():
			axis = sk.get_bone_rest(ch[0]).origin.normalized()
		var side_axis := axis.cross(Vector3.UP if absf(axis.y) < 0.9 else Vector3.RIGHT).normalized()
		var bend := Quaternion(side_axis, deg_to_rad(deg * 0.75))
		sk.set_bone_pose_rotation(i, sk.get_bone_pose_rotation(i) * bend * Quaternion(axis, deg_to_rad(deg)))

	## Aims the upper arm at the middle of the chest and the forearm on towards the other hip: through the torso.
	func _arm_into_body(sk: Skeleton3D, side: String, k: float) -> void:
		var other := "Right" if side == "Left" else "Left"
		_aim(sk, side + "UpperArm", side + "LowerArm", "Spine", k)
		_aim(sk, side + "LowerArm", side + "Hand", other + "UpperLeg", k)

	func _aim(sk: Skeleton3D, bone_name: String, child_name: String, at_name: String, k: float) -> void:
		var bone := _idx(bone_name)
		var child := _idx(child_name)
		var at := _idx(at_name)
		if bone < 0 or child < 0 or at < 0:
			return
		var g := sk.get_bone_global_pose(bone)
		var d := (sk.get_bone_global_pose(child).origin - g.origin).normalized()
		var want := (sk.get_bone_global_pose(at).origin - g.origin).normalized()
		var new_basis := Basis(Quaternion(d, d.slerp(want, k).normalized())) * g.basis.orthonormalized()
		var pg := sk.get_bone_global_pose(sk.get_bone_parent(bone))
		sk.set_bone_pose_rotation(bone, (pg.basis.orthonormalized().inverse() * new_basis).get_rotation_quaternion())


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and a.contains("="):
			var kv := a.substr(2).split("=", true, 1)
			args[kv[0]] = kv[1]
	Engine.time_scale = float(args.get("slow", "0.25"))


## Runs after the game has moved everything, just before the frame is drawn. It plants the two faults that move
## the whole body (nohome, slide) and places the one close camera every exam clip uses: same world direction
## (front and a bit to the side), following where the hero SHOULD be, so a planted glide shows against the screen.
func _before_draw() -> void:
	if view == null:
		return
	if not view.position.is_equal_approx(written):
		true_pos = view.position
	var shown: Vector3 = true_pos
	var t := (game_t - fire_at) if fired else -1.0
	var fault := String(args.get("fault", ""))
	if fault == "nohome":
		var away: Vector3 = true_pos - view.home_position
		if t > 1.0 and not held and away.length() < 1.3 and away.length() < last_away:
			held = true
			hold_pos = true_pos
		last_away = away.length()
		if held:
			shown = hold_pos
	elif fault == "slide" and t >= 1.7:
		shown = true_pos + view.global_transform.basis.x.normalized() * 0.8 * minf(t - 1.7, 0.8)
	view.position = shown
	written = shown
	if cam == null:
		cam = Camera3D.new()
		cam.fov = 40.0
		root.add_child(cam)
		var enemy: Vector3 = battle.views[battle.sim.enemies[0].key].global_position
		var fwd: Vector3 = (enemy - view.global_position) * Vector3(1, 0, 1)
		cam_dir = fwd.normalized().rotated(Vector3.UP, deg_to_rad(float(args.get("yaw", "-55"))))
	var at: Vector3 = view.global_position - view.position + true_pos + Vector3(0, 0.95, 0)
	cam.global_position = at + cam_dir * float(args.get("dist", "3.3")) + Vector3(0, 0.6, 0)
	cam.look_at(at)
	cam.make_current()


func _process(delta: float) -> bool:
	if not begun:
		begun = true
		battle = (load("res://game/battle/battle.tscn") as PackedScene).instantiate()
		root.add_child(battle)
		RenderingServer.frame_pre_draw.connect(_before_draw)
		return false
	frames += 1
	game_t += delta
	if view == null:
		if battle.sim == null or battle.sim.party.is_empty():
			return false
		var key = battle.sim.party[0].key
		if not battle.views.has(key):
			return false
		view = battle.views[key]
		sk = view._skeleton
		if sk == null:
			printerr("render_clip: no skeleton")
			quit(2)
			return true
		fire_at = game_t + float(args.get("lead", "0.3"))
		var fault := String(args.get("fault", ""))
		if fault != "":
			mod = FaultMod.new()
			mod.kind = fault
			var rig = load("res://tools/anim/pose_lib.gd").new()
			rig.setup(sk, "")
			mod.hmap = rig.hmap
			for nm in rig.hmap:
				mod.humanoid[int(rig.hmap[nm])] = true
			if args.has("probe"):
				var others := []
				for i in sk.get_bone_count():
					if not mod.humanoid.has(i):
						others.append(sk.get_bone_name(i))
				print("probe other bones (%d): %s" % [others.size(), ", ".join(others.slice(0, 12))])
			mod.name = "PlantedFault"
			sk.add_child(mod)   # last child: runs after the cloth springs
		return false
	if not fired and game_t >= fire_at:
		fired = true
		battle._rehearsal_fire(String(args.get("move", "basic")))
		fire_at = game_t
		print("render_clip: move fired at video frame %d" % frames)
	if mod != null:
		mod.t = (game_t - fire_at) if fired else -1.0
	if args.has("probe") and fired and frames % 3 == 0:
		print("probe t=%.2f pos=%s clip=%s" % [game_t - fire_at, view.position, view._anim.current_animation])
	if fired and game_t - fire_at >= float(args.get("seconds", "2.0")):
		quit(0)
		return true
	return false

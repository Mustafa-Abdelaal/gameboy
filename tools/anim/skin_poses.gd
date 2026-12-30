extends SceneTree
## Pictures of skins in the poses that show a bad skeleton: front, side, back, arms up, deep crouch, one clip, and close-ups
## of the raised shoulders and of the back. In the game's own toon look, without cloth physics. For a new or newly rigged model.
## Run it through tools/anim/skin_poses.sh. Args after "--":
##   --skins=<skin id>[,<skin id>]  --out=<folder>  [--clip=custom/Kiana_Slash] [--at=0.45 (share of the clip)]
## Writes <skin id>_poses.png for each skin, and beside.png (all of them from the front) when there are several.

const CELL := Vector2i(720, 900)
const COLUMNS := 4
const BACK := Color(0.45, 0.47, 0.5)
const DEG := PI / 180.0
## The picture holds this many model heights, so that raised arms and a clip that lifts the body still fit ...
const TALL_PER_HEAD_BONE := 1.2  # a body is about this many times as tall as its head joint sits
const FRAME_HEIGHTS := 1.38
const FRAME_ABOVE := 0.27  # ... and this much of a height is above the head
const HEAD_SPACE := 0.12  # close-ups: space above the head, in model heights
const CLOSER := 2.1

var _args := {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--") and arg.contains("="):
			_args[arg.get_slice("=", 0).trim_prefix("--")] = arg.substr(arg.find("=") + 1)
	RenderingServer.set_default_clear_color(BACK)
	var fronts: Array[Image] = []
	for id in str(_args.get("skins", "")).split(",", false):
		var skin := load("res://content/skins/%s.tres" % id) as SkinData
		var cells: Array[Image] = []
		for pose in ["front", "side", "back", "up", "crouch", "clip", "up_close", "back_close"]:
			cells.append(await _shoot(skin, pose))
		fronts.append(cells[0])
		_sheet(cells, "%s_poses.png" % id)
	if fronts.size() > 1:
		_sheet(fronts, "beside.png")
	quit(0)


func _shoot(skin: SkinData, pose: String) -> Image:
	var viewport := SubViewport.new()
	viewport.size = CELL
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var stage := PreviewStage.new()
	viewport.add_child(stage)
	if not stage.setup(skin, false, false):
		push_error("skin_poses: no model for %s" % skin.id)
		quit(1)
	var skeleton := stage.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	stage.turn_by({"side": 90.0, "back": 180.0, "back_close": 180.0, "crouch": -35.0, "clip": -35.0}.get(pose, 0.0))
	if pose == "clip":
		var clip := str(_args.get("clip", skin.worn().anim_attack))
		if not stage.play_clip(clip, false):
			push_error("skin_poses: %s has no clip %s" % [skin.id, clip])
		var player := stage.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
		player.seek(player.get_animation(clip).length * float(_args.get("at", 0.45)), true)
		player.pause()
	elif pose.begins_with("up") or pose == "crouch":
		(stage.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer).stop()
		skeleton.reset_bone_poses()
		_pose(skeleton, pose)
	_frame(stage, pose.ends_with("_close"))
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := viewport.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	viewport.queue_free()
	return image


## The menu's own framing is tight around the standing body.
func _frame(stage: PreviewStage, close: bool) -> void:
	var cam := stage.find_children("*", "Camera3D", true, false)[0] as Camera3D
	var skeleton := stage.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var rest := skeleton.global_transform * skeleton.get_bone_global_rest(skeleton.find_bone("Head"))
	var tall := rest.origin.y * TALL_PER_HEAD_BONE
	cam.size = tall * FRAME_HEIGHTS
	cam.position.y = tall * (1.0 + FRAME_ABOVE) - cam.size / 2.0
	if close:
		cam.size /= CLOSER
		cam.position.y = tall * (1.0 + HEAD_SPACE) - cam.size / 2.0


## Every hero looks along +Z in its own space; its left is +X.
func _pose(s: Skeleton3D, pose: String) -> void:
	for side in [1.0, -1.0]:
		var n := "Left" if side > 0 else "Right"
		if pose.begins_with("up"):
			_turn(s, n + "Shoulder", Vector3.BACK, 22.0 * side)
			_aim(s, n + "UpperArm", n + "LowerArm", Vector3(0.3 * side, 1, 0.05))
			_aim(s, n + "LowerArm", n + "Hand", Vector3(-0.1 * side, 1, 0.15))
		else:
			_aim(s, n + "UpperArm", n + "LowerArm", Vector3(0.5 * side, -0.7, 0.4))
			_aim(s, n + "LowerArm", n + "Hand", Vector3(-0.3 * side, 0.2, 1))
	if pose != "crouch":
		return
	var hips := s.find_bone("Hips")
	var feet := {}
	for n in ["LeftFoot", "RightFoot"]:
		feet[n] = s.get_bone_global_pose(s.find_bone(n)).basis
	var knee := s.get_bone_global_pose(s.find_bone("LeftLowerLeg")).origin.distance_to(s.get_bone_global_pose(s.find_bone("LeftUpperLeg")).origin)
	s.set_bone_pose_position(hips, s.get_bone_pose_position(hips) + Vector3(0, -1.05 * knee, 0))
	_turn(s, "Hips", Vector3.RIGHT, 20.0)
	_turn(s, "Chest", Vector3.RIGHT, 12.0)
	_turn(s, "Neck", Vector3.RIGHT, -25.0)
	for side in [1.0, -1.0]:
		var n := "Left" if side > 0 else "Right"
		_aim(s, n + "UpperLeg", n + "LowerLeg", Vector3(0.4 * side, -0.05, 0.9))
		_aim(s, n + "LowerLeg", n + "Foot", Vector3(-0.05 * side, -0.9, -0.45))
		_set_global(s, s.find_bone(n + "Foot"), feet[n + "Foot"])


func _aim(s: Skeleton3D, bone: String, child: String, to: Vector3) -> void:
	var b := s.find_bone(bone)
	var now := s.get_bone_global_pose(s.find_bone(child)).origin - s.get_bone_global_pose(b).origin
	_set_global(s, b, Basis(Quaternion(now.normalized(), to.normalized())) * s.get_bone_global_pose(b).basis)


func _turn(s: Skeleton3D, bone: String, axis: Vector3, degrees: float) -> void:
	var b := s.find_bone(bone)
	_set_global(s, b, Basis(axis, degrees * DEG) * s.get_bone_global_pose(b).basis)


func _set_global(s: Skeleton3D, b: int, basis: Basis) -> void:
	var over := s.get_bone_parent(b)
	var parent := s.get_bone_global_pose(over).basis if over >= 0 else Basis.IDENTITY
	s.set_bone_pose_rotation(b, (parent.inverse() * basis).get_rotation_quaternion())


func _sheet(cells: Array[Image], file: String) -> void:
	var columns := mini(COLUMNS, cells.size())
	var rows := ceili(float(cells.size()) / columns)
	var out := Image.create(CELL.x * columns, CELL.y * rows, false, Image.FORMAT_RGB8)
	for i in cells.size():
		out.blit_rect(cells[i], Rect2i(Vector2i.ZERO, CELL), Vector2i(i % columns, i / columns) * CELL)
	out.save_png(str(_args.get("out", "user://")).path_join(file))
	print("skin_poses: " + file)

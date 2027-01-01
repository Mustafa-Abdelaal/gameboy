extends SceneTree
## Stills of one skin in the game's toon look: idle from four sides with close-ups of the face and both hands, one attack
## at four moments, and a check sheet of the other clips. Made to look at a hand-held gun and skin tones (Train, H50).
## Args after "--": --skin=<id> --out=<folder> --tag=<before|after> --name=<hero> --attack=<clip> [--check=<png>]
const CELL := Vector2i(600, 900)
const CHECK := ["Ani_Skill01", "Ani_Skill02", "Ani_Skill03", "Ani_TeamStandBy", "Ani_Skill01_Ready", "Ani_Hit_H", "Ani_State_Stun_Loop"]
var _args := {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--") and arg.contains("="):
			_args[arg.get_slice("=", 0).trim_prefix("--")] = arg.substr(arg.find("=") + 1)
	RenderingServer.set_default_clear_color(Color(0.45, 0.47, 0.5))
	var skin := load("res://content/skins/%s.tres" % _args["skin"]) as SkinData
	var idle := str(skin.anim_idle)
	var out := "%s/%s_%%s_%s.png" % [_args["out"], _args["name"], _args["tag"]]
	var cells: Array[Image] = []
	for turn in [0.0, -45.0, -90.0, 180.0]:
		cells.append(await _shoot(skin, idle, 0.3, turn, ""))
	for bone in ["Head", "RightHand", "LeftHand"]:
		cells.append(await _shoot(skin, idle, 0.3, -20.0, bone))
	cells.append(await _shoot(skin, idle, 0.3, 160.0, "LeftHand"))
	_sheet(cells, 4, out % "idle")
	cells = []
	for turn in [0.0, -60.0]:
		for at in [0.2, 0.4, 0.6, 0.8]:
			cells.append(await _shoot(skin, "imported/" + str(_args["attack"]), at, turn, ""))
	_sheet(cells, 4, out % "attack")
	if _args.has("check"):
		cells = []
		for clip in CHECK:
			for at in [0.05, 0.25, 0.45, 0.65, 0.85]:
				cells.append(await _shoot(skin, "imported/" + clip, at, -40.0, ""))
		_sheet(cells, 5, str(_args["check"]))
	quit(0)


func _shoot(skin: SkinData, clip: String, at: float, turn: float, close_on: String) -> Image:
	var viewport := SubViewport.new()
	viewport.size = CELL
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var stage := PreviewStage.new()
	viewport.add_child(stage)
	if not stage.setup(skin, false, false):
		push_error("no model")
		quit(1)
	stage.turn_by(turn)
	if not stage.play_clip(clip, false):
		push_error("no clip " + clip)
	var player := stage.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	player.seek(player.get_animation(clip).length * at, true)
	player.pause()
	for i in 3:
		await process_frame
	var cam := stage.find_children("*", "Camera3D", true, false)[0] as Camera3D
	var skeleton := stage.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var tall := (skeleton.global_transform * skeleton.get_bone_global_rest(skeleton.find_bone("Head"))).origin.y * 1.2
	if close_on.is_empty():
		cam.size = tall * 1.38
		cam.position.y = tall * 1.27 - cam.size / 2.0
	else:
		var spot := (skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(close_on))).origin
		cam.size = tall * 0.24
		cam.position.x = spot.x
		cam.position.y = spot.y
	for i in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := viewport.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	viewport.queue_free()
	return image


func _sheet(cells: Array[Image], columns: int, file: String) -> void:
	var rows := ceili(float(cells.size()) / columns)
	var sheet := Image.create(CELL.x * columns, CELL.y * rows, false, Image.FORMAT_RGB8)
	for i in cells.size():
		sheet.blit_rect(cells[i], Rect2i(Vector2i.ZERO, CELL), Vector2i(i % columns, i / columns) * CELL)
	sheet.save_png(file)
	print("wrote ", file)

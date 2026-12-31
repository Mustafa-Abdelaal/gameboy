extends SceneTree
## The two pictures of the real Shadow skins (M17), in the game's own look.
## Run through pipeline/sonic/shadow_shots.sh <out folder>.

const CELL := Vector2i(520, 680)
const VIEW_HEIGHT := 1.32  # metres in a full-body cell
const FACE_HEIGHT := 0.55

var _out := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.substr(6)
	RenderingServer.set_default_clear_color(Color(0.45, 0.47, 0.5))
	var rows: Array[Image] = []
	for id in ["sonic_shadow", "sonic_supershadow", "sonic_default"]:
		for yaw in [0.0, 90.0, 180.0, -35.0]:
			rows.append(await _shoot(id, yaw, "", 0.0, VIEW_HEIGHT))
	_sheet(rows, 4, "shadow_front_side_back.png")
	var cells: Array[Image] = []
	for shot in [["custom/Sonic_Idle_Bounce", 0.3], ["custom/Slash", 0.45], ["custom/Hit", 0.35], ["custom/Defeat", 0.9],
			["custom/HomingAttack", 0.3], ["custom/BoostRun", 0.5], ["custom/SpinDash", 0.2], ["custom/SonicVictory", 0.7]]:
		cells.append(await _shoot("sonic_shadow", -35.0, shot[0], shot[1], 1.55))
	for id in ["sonic_shadow", "sonic_supershadow", "sonic_default"]:
		cells.append(await _shoot(id, -25.0, "custom/Sonic_Idle_Bounce", 0.3, FACE_HEIGHT))
	cells.append(await _shoot("sonic_shadow", 0.0, "custom/Sonic_Idle_Bounce", 0.3, FACE_HEIGHT))
	_sheet(cells, 4, "shadow_poses.png")
	quit(0)


func _shoot(id: String, yaw: float, clip: String, at: float, height: float) -> Image:
	var viewport := SubViewport.new()
	viewport.size = CELL
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var stage := PreviewStage.new()
	viewport.add_child(stage)
	var skin := load("res://content/skins/%s.tres" % id) as SkinData
	if not stage.setup(skin, false, false):
		push_error("shadow_shots: no model for " + id)
		quit(1)
	stage.turn_by(yaw)
	var player := stage.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	if clip.is_empty():
		player.stop()
		(stage.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D).reset_bone_poses()
	elif stage.play_clip(clip, false):
		player.seek(player.get_animation(clip).length * at, true)
		player.pause()
	else:
		push_error("shadow_shots: no clip " + clip)
	var camera := stage.find_children("*", "Camera3D", true, false)[0] as Camera3D
	camera.size = height
	camera.position.x = 0.0
	camera.position.y = 0.74 if height == FACE_HEIGHT else height / 2.0 - 0.12
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := viewport.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	viewport.queue_free()
	return image


func _sheet(cells: Array[Image], columns: int, file: String) -> void:
	var rows := ceili(float(cells.size()) / columns)
	var out := Image.create(CELL.x * columns, CELL.y * rows, false, Image.FORMAT_RGB8)
	for i in cells.size():
		out.blit_rect(cells[i], Rect2i(Vector2i.ZERO, CELL), Vector2i(i % columns, i / columns) * CELL)
	out.save_png(_out.path_join(file))
	print("shadow_shots: " + file)

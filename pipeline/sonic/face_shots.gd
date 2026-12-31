extends SceneTree
## Close-ups of Sonic's face (front, three-quarter, side) and the whole body, per skin, in the game's look.
## Run: tools/heavy.sh pipeline/sonic/face_shots.sh <out folder> <skin id>[,<skin id>]  ->  <out>/<skin id>.png

const CELL := Vector2i(540, 640)
const VIEWS := {"front": [0.0, true], "three": [-40.0, true], "side": [-90.0, true], "body": [-20.0, false]}
const HEAD_FRAME := 0.62  # close-up height in model heads-joint heights
const BODY_FRAME := 1.65
const FACE_ABOVE := 0.05


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out_dir := args[0]
	RenderingServer.set_default_clear_color(Color(0.45, 0.47, 0.5))
	for id in args[1].split(",", false):
		var cells: Array[Image] = []
		for view: String in VIEWS:
			cells.append(await _shoot(load("res://content/skins/%s.tres" % id), VIEWS[view][0], VIEWS[view][1]))
		var sheet := Image.create(CELL.x * cells.size(), CELL.y, false, Image.FORMAT_RGB8)
		for i in cells.size():
			sheet.blit_rect(cells[i], Rect2i(Vector2i.ZERO, CELL), Vector2i(i * CELL.x, 0))
		sheet.save_png(out_dir.path_join(id + ".png"))
		print("face_shots: " + id)
	quit(0)


func _shoot(skin: SkinData, turn: float, close: bool) -> Image:
	var viewport := SubViewport.new()
	viewport.size = CELL
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var stage := PreviewStage.new()
	viewport.add_child(stage)
	stage.setup(skin, false, false)
	stage.turn_by(turn)
	for i in 8:
		await process_frame
	var skeleton := stage.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var cam := stage.find_children("*", "Camera3D", true, false)[0] as Camera3D
	var head := (skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("Head"))).origin
	var rest := (skeleton.global_transform * skeleton.get_bone_global_rest(skeleton.find_bone("Head"))).origin
	cam.size = rest.y * (HEAD_FRAME if close else BODY_FRAME)
	cam.position.y = head.y + rest.y * FACE_ABOVE if close else rest.y * BODY_FRAME / 2.0 - rest.y * FACE_ABOVE
	cam.position.x = head.x if close else 0.0
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := viewport.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	viewport.queue_free()
	return image

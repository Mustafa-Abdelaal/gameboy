extends SceneTree
## A close still of a Jotaro look's face, drawn as the menus draw him (PreviewStage: toon look, idle pose).
## tools/heavy.sh tools/capture_clip_script.sh pipeline/jotaro/face_still.gd --out=/abs/face.png [--skin=jotaro_default] [--mouth=1]
## `--mouth` sets the Mouth_Open face shape to that share, to see the shape itself.

const SIDE := 900
const FRAMES := 8


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := {"skin": "jotaro_default", "mouth": "0"}
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--") and arg.contains("="):
			args[arg.get_slice("=", 0).trim_prefix("--")] = arg.get_slice("=", 1)
	var viewport := SubViewport.new()
	viewport.size = Vector2i(SIDE, SIDE)
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.msaa_3d = Viewport.MSAA_4X
	root.add_child(viewport)
	var stage := PreviewStage.new()
	viewport.add_child(stage)
	stage.head_view_share = 0.12
	stage.head_center_share = 1.02
	stage.setup(load("res://content/skins/%s.tres" % args["skin"]) as SkinData, true, false)
	for mesh: MeshInstance3D in stage.find_children("*", "MeshInstance3D", true, false):
		var i := mesh.find_blend_shape_by_name(&"Mouth_Open")
		if i >= 0:
			mesh.set_blend_shape_value(i, float(args["mouth"]))
	for i in FRAMES:
		await process_frame
	await RenderingServer.frame_post_draw
	viewport.get_texture().get_image().save_png(String(args["out"]))
	print("face_still: ", args["out"])
	quit(0)

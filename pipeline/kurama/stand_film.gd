extends SceneTree
## Films Kurama standing in the golden battle, 8 s: his own turn through the game camera, then all four heroes
## through a wide camera. One JPG a frame; pipeline/kurama/join_film.py makes the mp4. Not run yet in this form.
## tools/heavy.sh tools/capture_clip_script.sh pipeline/kurama/stand_film.gd --out=/abs/folder
var out := ""
var frames := 0

func _process(_delta: float) -> bool:
	frames += 1
	if frames > 2400:
		print("GAVE UP")
		quit(1)
	return false

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()

func _run() -> void:
	await process_frame
	await _battle(["kurama", "saber", "archer", "jotaro"], 0, 105, false)
	await _battle(["saber", "kurama", "archer", "jotaro"], 105, 240, true)
	print("FILM done")
	quit()

func _show_all(own: Camera3D) -> void:
	if not is_instance_valid(own):
		return
	own.make_current()
	for view in current_scene.views.values():
		(view as Node3D).visible = true

func _battle(ids: Array, from: int, to: int, wide: bool) -> void:
	var setup: GDScript = load("res://game/run/run_setup.gd")
	var registry: Object = root.get_node("Content").registry
	var team := []
	for id in ids:
		team.append(registry.character(StringName(id)))
	setup.squad.assign(team)
	setup.choose_battle(true)
	var before := current_scene
	change_scene_to_file("res://game/battle/battle.tscn")
	while current_scene == null or current_scene == before or not current_scene._choosing:
		await process_frame
	print("STANDING ", ids)
	for n in 45:
		await process_frame
	if wide:
		var own := Camera3D.new()
		own.fov = 40.0
		current_scene.add_child(own)
		own.look_at_from_position(Vector3(1.5, 2.3, -5.3), Vector3(-3.4, 1.25, -0.4))
		RenderingServer.frame_pre_draw.connect(_show_all.bind(own))
		for n in 20:
			await process_frame
	for at in range(from, to):
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("%s/f_%04d.jpg" % [out, at], 0.92)

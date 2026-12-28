extends SceneTree
## Films a menu while it presses the keys for you, and saves single pictures on the way. Start it like this:
##   tools/heavy.sh tools/capture_clip_script.sh tools/capture/menu_film.gd --scene=res://game/gallery/gallery.tscn
##       --out=/abs/folder --keys=40:right,70:tab,100:escape --shots=60:alice,90:kit --frames=120
## `--keys=<frame>:<key name>` presses and releases that key (names as OS.find_keycode_from_string knows them).
## `--shots=<frame>:<name>` saves <name>.png. `--film=1` saves every frame as f_0000.jpg too (30 per second).
## `CAPTURE_RES=1280x720` in front of the command films in that window size. Other `--name=value` words reach the game as usual.
## Frames last their real 1/30 s, so what loads in the background takes as long as in the game.

const FRAME_USEC := 33333

var _args := {}
var _saving: Array[int] = []


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		_args[arg.get_slice("=", 0).trim_prefix("--")] = arg.substr(arg.find("=") + 1)
	_run.call_deferred()


func _run() -> void:
	var out: String = _args.get("out", "user://")
	DirAccess.make_dir_recursive_absolute(out)
	var keys := _timed("keys")
	var shots := _timed("shots")
	change_scene_to_file(_args["scene"])
	await scene_changed
	var film := _args.has("film")
	var next := Time.get_ticks_usec()
	for frame in int(_args.get("frames", "120")):
		for key: String in keys.get(frame, []):
			for pressed: bool in [true, false]:
				var event := InputEventKey.new()
				event.keycode = OS.find_keycode_from_string(key)
				event.physical_keycode = event.keycode
				event.pressed = pressed
				Input.parse_input_event(event)
		next = maxi(next + FRAME_USEC, Time.get_ticks_usec())
		await process_frame
		await RenderingServer.frame_post_draw
		if film or shots.has(frame):
			var picture := root.get_texture().get_image()
			for shot: String in shots.get(frame, []):
				picture.save_png(out.path_join(shot + ".png"))
				print("menu_film: saved ", shot, " ", picture.get_size())
			if film:
				_save_later(picture, out.path_join("f_%04d.jpg" % frame))
		OS.delay_usec(maxi(next - Time.get_ticks_usec(), 0))
	for task in _saving:
		WorkerThreadPool.wait_for_task_completion(task)
	quit()


## Saves on another thread. The lambda holds the picture; `picture.save_jpg.bind()` would not, and it would be gone.
func _save_later(picture: Image, path: String) -> void:
	_saving.append(WorkerThreadPool.add_task(func() -> void: picture.save_jpg(path, 0.9)))


## "40:right,70:tab" as {40: ["right"], 70: ["tab"]}.
func _timed(arg: String) -> Dictionary:
	var found := {}
	for word: String in String(_args.get(arg, "")).split(",", false):
		var at := int(word.get_slice(":", 0))
		found[at] = found.get(at, []) + [word.get_slice(":", 1)]
	return found

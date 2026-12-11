extends Node
## Autoload. Does nothing unless the game is started with user args after `--`:
##   --screenshot=<path.png> [--scene=<res://path.tscn>] [--frames=<n>]
## Opens the scene (or keeps the main scene), waits n frames, saves the
## viewport as a PNG, and quits. Exit code 0 on success, 1 on failure.
## Used by tools/screenshot.sh for visual checks; needs a real display.

const DEFAULT_FRAMES := 10


func _ready() -> void:
	var args := _parse_user_args()
	if not args.has("screenshot"):
		return
	_run.call_deferred(args)


func _parse_user_args() -> Dictionary:
	var result := {}
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--") and "=" in arg:
			var parts := arg.substr(2).split("=", true, 1)
			result[parts[0]] = parts[1]
	return result


func _run(args: Dictionary) -> void:
	var out_path: String = args["screenshot"]
	var frames := int(args.get("frames", DEFAULT_FRAMES))
	if args.has("scene"):
		var err := get_tree().change_scene_to_file(args["scene"])
		if err != OK:
			printerr("screenshot: could not open scene %s (error %d)" % [args["scene"], err])
			get_tree().quit(1)
			return
	for i in frames:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	if image == null or image.is_empty():
		printerr("screenshot: viewport image is empty (headless mode cannot render)")
		get_tree().quit(1)
		return
	var save_err := image.save_png(out_path)
	if save_err != OK:
		printerr("screenshot: could not save %s (error %d)" % [out_path, save_err])
		get_tree().quit(1)
		return
	print("screenshot: saved %s" % out_path)
	get_tree().quit(0)

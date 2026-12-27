extends SceneTree
## Puts pictures side by side with a caption each, as one sheet.
## tools/heavy.sh tools/capture_clip_script.sh pipeline/mash/shield_sheet.gd --list=/abs/list.txt --out=/abs/sheet.png
## The list has one picture a line: x y width height path|caption (the sheet is as big as the pictures reach).


func _initialize() -> void:
	_run()


func _run() -> void:
	var list := ""
	var out := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--list="):
			list = arg.trim_prefix("--list=")
		elif arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
	var view := SubViewport.new()
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var back := ColorRect.new()
	back.color = Color(0.1, 0.1, 0.12)
	view.add_child(back)
	var size := Vector2i.ZERO
	for line in FileAccess.get_file_as_string(list).split("\n", false):
		var parts := line.split(" ", false, 4)
		var rest := parts[4].split("|")
		var rect := Rect2i(int(parts[0]), int(parts[1]), int(parts[2]), int(parts[3]))
		var picture := TextureRect.new()
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		# a square cell cuts the empty sides off a wide picture
		picture.stretch_mode = (TextureRect.STRETCH_KEEP_ASPECT_COVERED if rect.size.x == rect.size.y
				else TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
		picture.texture = ImageTexture.create_from_image(Image.load_from_file(rest[0]))
		picture.position = rect.position
		picture.size = rect.size
		view.add_child(picture)
		var caption := Label.new()
		caption.text = rest[1]
		caption.position = rect.position + Vector2i(6, 2)
		caption.add_theme_font_size_override("font_size", 20)
		caption.add_theme_color_override("font_outline_color", Color.BLACK)
		caption.add_theme_constant_override("outline_size", 6)
		view.add_child(caption)
		size = size.max(rect.end)
	view.size = size
	back.size = size
	for i in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	view.get_texture().get_image().save_png(out)
	quit()

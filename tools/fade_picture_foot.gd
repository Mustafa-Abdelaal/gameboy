extends SceneTree
## Makes the bottom of a picture see-through, so that lettering at its foot does not show. The size stays, so
## a face box measured on the picture still holds. Usage (headless is enough):
## tools/godot.sh headless --script res://tools/fade_picture_foot.gd -- <in.png> <out.png> <fade from> <gone at>
## The two numbers are pixel rows of the input picture.


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var image := Image.load_from_file(ProjectSettings.globalize_path(args[0]))
	image.convert(Image.FORMAT_RGBA8)
	var from := args[2].to_int()
	var gone := args[3].to_int()
	for y in range(from, image.get_height()):
		var keep := clampf(float(gone - y) / maxi(gone - from, 1), 0.0, 1.0)
		for x in image.get_width():
			var color := image.get_pixel(x, y)
			color.a *= keep
			image.set_pixel(x, y, color)
	image.save_png(ProjectSettings.globalize_path(args[1]))
	quit(0)

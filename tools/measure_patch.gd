extends SceneTree
## Mean colour of 20x20 patches of a still (B07 flash check).
## Usage: tools/godot.sh headless --script res://tools/measure_patch.gd -- <img.png> <x,y> [<x,y> ...]
func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var img := Image.load_from_file(args[0])
	for i in range(1, args.size()):
		var p := args[i].split(",")
		var sum := Vector3.ZERO
		for dy in 20:
			for dx in 20:
				var c := img.get_pixel(int(p[0]) - 10 + dx, int(p[1]) - 10 + dy)
				sum += Vector3(c.r, c.g, c.b) * 255.0
		print("patch %s = %s" % [args[i], (sum / 400.0).round()])
	quit()

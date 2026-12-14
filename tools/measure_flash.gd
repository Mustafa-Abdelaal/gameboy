extends SceneTree
## Compares a hit-flash still against the no-flash still of the same scene (B07).
## Usage: tools/godot.sh headless --script res://tools/measure_flash.gd -- <none.png> <flash.png>
## Prints, over the pixels that changed: how many, the mean colour, and the share whose weakest
## colour channel is 235 or more (reads as near white).

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var a := Image.load_from_file(args[0])
	var b := Image.load_from_file(args[1])
	var changed := 0
	var white := 0
	var sum := Vector3.ZERO
	var mins: Array[int] = []
	for y in a.get_height():
		for x in a.get_width():
			var ca := a.get_pixel(x, y)
			var cb := b.get_pixel(x, y)
			var d := absf(ca.r - cb.r) + absf(ca.g - cb.g) + absf(ca.b - cb.b)
			if d * 255.0 > 30.0:
				changed += 1
				sum += Vector3(cb.r, cb.g, cb.b) * 255.0
				var m := int(minf(cb.r, minf(cb.g, cb.b)) * 255.0)
				mins.append(m)
				if m >= 235:
					white += 1
	mins.sort()
	print("changed=%d mean=%s white_share=%.2f p50_min=%d p90_min=%d" % [changed, (sum / maxf(changed, 1)).round(), float(white) / maxf(changed, 1), mins[mins.size() / 2] if changed > 0 else 0, mins[mins.size() * 9 / 10] if changed > 0 else 0])
	quit()

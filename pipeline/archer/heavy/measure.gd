extends "res://tools/anim/move_clip.gd"
## Prints where Archer's hands, hips and feet are in a clip: `-- <library> <clip> <step seconds>`.
## Metres in his own space (z = the way he faces), speed = metres a second.

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var model := _rig("res://assets/characters/archer/archer_model.tscn")
	var lib := ResourceLoader.load("res://assets/characters/archer/%s.res" % a[0]) as AnimationLibrary
	var anim := lib.get_animation(a[1])
	var step := float(a[2])
	print("CLIP %s %.3f s" % [a[1], anim.length])
	var last := {}
	var t := 0.0
	while t <= anim.length + 0.001:
		var line := "%.2f" % t
		for h: String in ["Hips", "Chest", "LeftHand", "RightHand", "LeftFoot", "RightFoot"]:
			var g := _global(anim, dumped[h], t)
			var o := g.origin
			line += " | %s %5.2f %5.2f %5.2f v%4.1f" % [h.left(2) + h.right(2), o.x, o.y, o.z, o.distance_to(last.get(h, o)) / step]
			last[h] = o
		print(line)
		t += step
	model.free()
	quit(0)

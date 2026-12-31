extends "res://tools/anim/move_clip.gd"
## Writes where Archer's head, hands and elbows are in his heavy's clip, to place a camera by numbers instead of by guess.
## `-- <out.json> <first second> <last second> <step>`. Metres in his own space (z = the way he faces, x = his left).

const BONES: Array[String] = ["Head", "Neck", "Chest", "Hips", "LeftHand", "RightHand", "LeftLowerArm", "RightLowerArm", "LeftUpperArm", "RightUpperArm"]


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var model := _rig("res://assets/characters/archer/archer_model.tscn")
	var anim := (ResourceLoader.load("res://assets/characters/archer/archer_anims.res") as AnimationLibrary).get_animation("Archer_Heavy_Shot")
	var rows := []
	var t := float(a[1])
	while t <= float(a[2]) + 0.001:
		var row := {"t": t}
		for h in BONES:
			var g := _global(anim, dumped[h], t)
			var b := g.basis.orthonormalized()
			row[h] = [g.origin.x, g.origin.y, g.origin.z, b.x.x, b.x.y, b.x.z, b.y.x, b.y.y, b.y.z, b.z.x, b.z.y, b.z.z]
		rows.append(row)
		t += float(a[3])
	model.free()
	var file := FileAccess.open(a[0], FileAccess.WRITE)
	file.store_string(JSON.stringify(rows))
	quit(0)

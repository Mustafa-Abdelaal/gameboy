extends SceneTree
# Turns the left-hand sword of her three skins so the sheath points back and down in the idle; writes the angles into the skins.
# Run: tools/godot.sh headless --script res://pipeline/raiden_mei/grip.gd
func _initialize() -> void:
	_go()

func _go() -> void:
	for id in ["raiden_mei_default", "raiden_mei_thunder", "raiden_mei_acheron"]:
		var path := "res://content/skins/%s.tres" % id
		var skin := load(path) as SkinData
		var n := skin.model_scene.instantiate() as Node3D
		root.add_child(n)
		var ap := n.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
		var sk := n.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		ap.play("custom/Idle")
		ap.seek(0.1, true)
		await process_frame
		await process_frame
		var bone := sk.find_bone("LeftHand")
		var hand := (sk.global_transform * sk.get_bone_global_pose(bone)).basis.orthonormalized()
		var tip := Vector3(0.32, -0.5, -0.8).normalized()
		var z := -tip
		var y := (Vector3.UP - z * Vector3.UP.dot(z)).normalized()
		var want := Basis(y.cross(z), y, z)
		var deg := (hand.inverse() * want).orthonormalized().get_euler() * 180.0 / PI
		deg = deg.round()
		var text := FileAccess.get_file_as_string(path)
		var lines := text.split("\n")
		for i in lines.size():
			if lines[i].begins_with("offhand_weapon_rotation_degrees"):
				lines[i] = "offhand_weapon_offset = Vector3(0, 0.07, 0.02)\noffhand_weapon_rotation_degrees = Vector3(%d, %d, %d)" % [deg.x, deg.y, deg.z]
		FileAccess.open(path, FileAccess.WRITE).store_string("\n".join(lines))
		print("GRIP ", id, " ", deg)
		n.queue_free()
	quit()

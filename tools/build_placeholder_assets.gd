extends SceneTree
## Builds the primitive placeholder scenes (weapons and enemy models) and saves
## them as .tscn under assets/. Rerun after changing shapes or colors:
##   tools/godot.sh headless --script res://tools/build_placeholder_assets.gd
## The saved scenes are the real assets; this script is only how they were made.
## Weapons point along -Z with the grip at the origin. Enemies face +Z (like glTF).


func _initialize() -> void:
	_save(_pistol(), "res://assets/weapons/pistol.tscn")
	_save(_blade(), "res://assets/weapons/blade.tscn")
	_save(_gnawer(), "res://assets/enemies/mire_gnawer.tscn")
	_save(_sentinel(), "res://assets/enemies/hollow_sentinel.tscn")
	_save(_spitter(), "res://assets/enemies/bog_spitter.tscn")
	_save(_brute(), "res://assets/enemies/marsh_brute.tscn")
	quit(0)


func _save(root: Node, path: String) -> void:
	_own(root, root)
	var packed := PackedScene.new()
	packed.pack(root)
	var err := ResourceSaver.save(packed, path)
	print("saved %s: %d" % [path, err])


func _own(node: Node, root: Node) -> void:
	for c in node.get_children():
		c.owner = root
		_own(c, root)


func _mat(color: Color, glow := 0.0, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.7
	m.metallic = metal
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	return m


func _add(parent: Node, name: String, mesh: Mesh, color: Color, pos := Vector3.ZERO, rot := Vector3.ZERO, glow := 0.0, metal := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = name
	mi.mesh = mesh
	mi.material_override = _mat(color, glow, metal)
	mi.position = pos
	mi.rotation_degrees = rot
	parent.add_child(mi)
	return mi


func _box(parent: Node, name: String, size: Vector3, color: Color, pos := Vector3.ZERO, rot := Vector3.ZERO, glow := 0.0, metal := 0.0) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = size
	return _add(parent, name, m, color, pos, rot, glow, metal)


func _ball(parent: Node, name: String, radius: float, color: Color, pos := Vector3.ZERO, squash := Vector3.ONE, glow := 0.0) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	var mi := _add(parent, name, m, color, pos, Vector3.ZERO, glow)
	mi.scale = squash
	return mi


func _cyl(parent: Node, name: String, radius: float, height: float, color: Color, pos := Vector3.ZERO, rot := Vector3.ZERO, metal := 0.0) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = radius
	m.bottom_radius = radius
	m.height = height
	return _add(parent, name, m, color, pos, rot, 0.0, metal)


func _pistol() -> Node3D:
	var root := Node3D.new()
	root.name = "Pistol"
	var dark := Color(0.12, 0.12, 0.14)
	_box(root, "Grip", Vector3(0.05, 0.13, 0.06), Color(0.08, 0.08, 0.09), Vector3(0, -0.05, 0.02), Vector3(-12, 0, 0), 0.0, 0.3)
	_box(root, "Slide", Vector3(0.055, 0.06, 0.26), dark, Vector3(0, 0.02, -0.08), Vector3.ZERO, 0.0, 0.8)
	_cyl(root, "Barrel", 0.016, 0.09, Color(0.25, 0.25, 0.28), Vector3(0, 0.02, -0.25), Vector3(90, 0, 0), 0.9)
	_box(root, "Sight", Vector3(0.012, 0.02, 0.02), Color(0.8, 0.7, 0.2), Vector3(0, 0.06, -0.17), Vector3.ZERO, 0.5)
	var muzzle := Marker3D.new()
	muzzle.name = "Muzzle"
	muzzle.position = Vector3(0, 0.02, -0.31)
	root.add_child(muzzle)
	return root


func _blade() -> Node3D:
	var root := Node3D.new()
	root.name = "Blade"
	_box(root, "Hilt", Vector3(0.04, 0.04, 0.16), Color(0.25, 0.15, 0.1), Vector3(0, 0, 0.02))
	_box(root, "Guard", Vector3(0.18, 0.03, 0.03), Color(0.7, 0.55, 0.2), Vector3(0, 0, -0.07), Vector3.ZERO, 0.0, 0.8)
	_box(root, "Blade", Vector3(0.05, 0.012, 0.9), Color(0.8, 0.85, 0.95), Vector3(0, 0, -0.55), Vector3.ZERO, 0.2, 0.9)
	var muzzle := Marker3D.new()
	muzzle.name = "Muzzle"
	muzzle.position = Vector3(0, 0, -1.0)
	root.add_child(muzzle)
	return root


func _gnawer() -> Node3D:
	var r := Node3D.new()
	r.name = "MireGnawer"
	var hide := Color(0.35, 0.22, 0.3)
	var dark := Color(0.2, 0.12, 0.18)
	_ball(r, "Body", 0.6, hide, Vector3(0, 0.55, -0.1), Vector3(1.0, 0.75, 1.5))
	_box(r, "Head", Vector3(0.7, 0.5, 0.7), hide, Vector3(0, 0.5, 0.85), Vector3(12, 0, 0))
	_box(r, "Jaw", Vector3(0.62, 0.14, 0.6), dark, Vector3(0, 0.22, 0.95))
	for i in 5:
		var x := -0.24 + i * 0.12
		_box(r, "ToothTop%d" % i, Vector3(0.07, 0.16, 0.07), Color(0.95, 0.93, 0.8), Vector3(x, 0.3, 1.22))
		_box(r, "ToothLow%d" % i, Vector3(0.06, 0.13, 0.06), Color(0.95, 0.93, 0.8), Vector3(x + 0.05, 0.3, 1.2))
	_ball(r, "EyeL", 0.07, Color(1, 0.9, 0.2), Vector3(-0.22, 0.75, 1.0), Vector3.ONE, 2.5)
	_ball(r, "EyeR", 0.07, Color(1, 0.9, 0.2), Vector3(0.22, 0.75, 1.0), Vector3.ONE, 2.5)
	for i in 4:
		var sx := -1.0 if i % 2 == 0 else 1.0
		var sz := -0.5 if i < 2 else 0.4
		_box(r, "Leg%d" % i, Vector3(0.18, 0.4, 0.18), dark, Vector3(sx * 0.55, 0.2, sz), Vector3(0, 0, sx * 15))
	for i in 4:
		_box(r, "Spine%d" % i, Vector3(0.08, 0.3, 0.08), Color(0.6, 0.5, 0.55), Vector3(0, 1.0, -0.5 + i * 0.35), Vector3(15, 0, 0))
	return r


func _sentinel() -> Node3D:
	var r := Node3D.new()
	r.name = "HollowSentinel"
	var stone := Color(0.5, 0.52, 0.58)
	var dark := Color(0.32, 0.34, 0.4)
	_box(r, "LegL", Vector3(0.5, 1.0, 0.5), dark, Vector3(-0.4, 0.5, 0))
	_box(r, "LegR", Vector3(0.5, 1.0, 0.5), dark, Vector3(0.4, 0.5, 0))
	_box(r, "Hips", Vector3(1.4, 0.4, 0.8), stone, Vector3(0, 1.1, 0))
	_box(r, "Torso", Vector3(1.6, 1.2, 0.95), stone, Vector3(0, 1.9, 0))
	_box(r, "Chest", Vector3(0.7, 0.5, 0.1), Color(0.3, 0.9, 1.0), Vector3(0, 1.95, 0.5), Vector3.ZERO, 1.8)
	_box(r, "Head", Vector3(0.6, 0.55, 0.6), stone, Vector3(0, 2.8, 0.05))
	_box(r, "EyeL", Vector3(0.18, 0.08, 0.05), Color(0.3, 0.9, 1.0), Vector3(-0.15, 2.82, 0.36), Vector3.ZERO, 3.0)
	_box(r, "EyeR", Vector3(0.18, 0.08, 0.05), Color(0.3, 0.9, 1.0), Vector3(0.15, 2.82, 0.36), Vector3.ZERO, 3.0)
	_box(r, "ArmL", Vector3(0.45, 1.3, 0.45), dark, Vector3(-1.1, 1.8, 0.1), Vector3(0, 0, 8))
	_box(r, "ArmR", Vector3(0.45, 1.3, 0.45), dark, Vector3(1.1, 1.8, 0.1), Vector3(0, 0, -8))
	_box(r, "FistL", Vector3(0.65, 0.6, 0.65), stone, Vector3(-1.2, 1.0, 0.15))
	_box(r, "FistR", Vector3(0.65, 0.6, 0.65), stone, Vector3(1.2, 1.0, 0.15))
	_box(r, "ShoulderL", Vector3(0.6, 0.4, 0.6), stone, Vector3(-0.95, 2.6, 0), Vector3(0, 20, 10))
	_box(r, "ShoulderR", Vector3(0.6, 0.4, 0.6), stone, Vector3(0.95, 2.6, 0), Vector3(0, -20, -10))
	return r


func _spitter() -> Node3D:
	var r := Node3D.new()
	r.name = "BogSpitter"
	var skin := Color(0.4, 0.62, 0.2)
	var belly := Color(0.75, 0.8, 0.45)
	_ball(r, "Body", 0.65, skin, Vector3(0, 0.6, 0), Vector3(1.0, 0.85, 1.1))
	_ball(r, "Belly", 0.5, belly, Vector3(0, 0.5, 0.25), Vector3(0.9, 0.7, 0.8))
	_ball(r, "Sac", 0.42, Color(0.75, 0.9, 0.35), Vector3(0, 1.1, -0.45), Vector3.ONE, 0.25)
	_ball(r, "Head", 0.4, skin, Vector3(0, 0.95, 0.5), Vector3(1.2, 0.8, 1.0))
	_ball(r, "EyeL", 0.14, Color(1, 0.95, 0.4), Vector3(-0.25, 1.28, 0.55), Vector3.ONE, 1.0)
	_ball(r, "EyeR", 0.14, Color(1, 0.95, 0.4), Vector3(0.25, 1.28, 0.55), Vector3.ONE, 1.0)
	_ball(r, "PupilL", 0.06, Color(0.05, 0.05, 0.05), Vector3(-0.25, 1.3, 0.67))
	_ball(r, "PupilR", 0.06, Color(0.05, 0.05, 0.05), Vector3(0.25, 1.3, 0.67))
	_box(r, "Mouth", Vector3(0.7, 0.06, 0.1), Color(0.15, 0.2, 0.05), Vector3(0, 0.82, 0.88))
	_ball(r, "LegL", 0.28, skin, Vector3(-0.55, 0.28, -0.15), Vector3(0.7, 1.0, 1.3))
	_ball(r, "LegR", 0.28, skin, Vector3(0.55, 0.28, -0.15), Vector3(0.7, 1.0, 1.3))
	_ball(r, "FootL", 0.2, skin, Vector3(-0.5, 0.12, 0.4), Vector3(1.0, 0.5, 1.4))
	_ball(r, "FootR", 0.2, skin, Vector3(0.5, 0.12, 0.4), Vector3(1.0, 0.5, 1.4))
	for i in 3:
		_ball(r, "Wart%d" % i, 0.07, Color(0.3, 0.45, 0.12), Vector3(-0.3 + i * 0.3, 1.1, 0.0))
	return r


func _brute() -> Node3D:
	var r := Node3D.new()
	r.name = "MarshBrute"
	var hide := Color(0.55, 0.42, 0.3)
	var dark := Color(0.38, 0.28, 0.2)
	_box(r, "LegL", Vector3(0.55, 0.9, 0.6), dark, Vector3(-0.5, 0.45, 0))
	_box(r, "LegR", Vector3(0.55, 0.9, 0.6), dark, Vector3(0.5, 0.45, 0))
	_ball(r, "Torso", 0.95, hide, Vector3(0, 1.5, 0), Vector3(1.35, 1.0, 1.0))
	_ball(r, "Belly", 0.7, Color(0.7, 0.58, 0.42), Vector3(0, 1.2, 0.35), Vector3(1.2, 0.9, 0.8))
	_ball(r, "Head", 0.38, hide, Vector3(0, 2.4, 0.2), Vector3(1.1, 0.9, 1.0))
	_box(r, "Brow", Vector3(0.7, 0.1, 0.2), dark, Vector3(0, 2.52, 0.5))
	_ball(r, "EyeL", 0.06, Color(1, 0.3, 0.2), Vector3(-0.15, 2.45, 0.52), Vector3.ONE, 3.0)
	_ball(r, "EyeR", 0.06, Color(1, 0.3, 0.2), Vector3(0.15, 2.45, 0.52), Vector3.ONE, 3.0)
	_box(r, "TuskL", Vector3(0.07, 0.25, 0.07), Color(0.95, 0.92, 0.8), Vector3(-0.2, 2.15, 0.55), Vector3(-20, 0, 8))
	_box(r, "TuskR", Vector3(0.07, 0.25, 0.07), Color(0.95, 0.92, 0.8), Vector3(0.2, 2.15, 0.55), Vector3(-20, 0, -8))
	_box(r, "ArmL", Vector3(0.5, 1.3, 0.5), hide, Vector3(-1.5, 1.4, 0.1), Vector3(0, 0, 14))
	_box(r, "ArmR", Vector3(0.5, 1.3, 0.5), hide, Vector3(1.5, 1.4, 0.1), Vector3(0, 0, -14))
	_ball(r, "FistL", 0.55, dark, Vector3(-1.7, 0.7, 0.2))
	_ball(r, "FistR", 0.55, dark, Vector3(1.7, 0.7, 0.2))
	_box(r, "Belt", Vector3(1.9, 0.18, 1.2), Color(0.5, 0.15, 0.12), Vector3(0, 0.95, 0.05))
	return r

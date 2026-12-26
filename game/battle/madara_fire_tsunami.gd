extends Node3D
## Madara's Great Fire Annihilation: a thin jet from the mouth that opens into one wall of fire, rolls over the enemy
## line, breaks into smoke and embers and leaves fires on the floor. Scene: assets/effects/madara/fire_tsunami.tscn.
## Play it from an FxScheduleEntry: scene = that file, attach MOUTH, face_enemies on, seconds = the look's
## total_seconds. All numbers: content/presentation/madara_fire_tsunami.tres. Presentation only.
##
## The wall stays where it was first aimed; only the jet's root follows the mouth.

const LOOK := "res://content/presentation/madara_fire_tsunami.tres"
const LICKS := preload("res://assets/effects/madara/fire_licks.png")
const PUFF := preload("res://assets/effects/madara/fire_smoke.png")
const WALL_SHADER := preload("res://game/battle/madara_fire_wall.gdshader")
const JET_SHADER := preload("res://game/battle/madara_fire_jet.gdshader")
const CARD_SHADER := preload("res://game/battle/madara_fire_card.gdshader")
const FLOOR_SHADER := preload("res://game/battle/madara_fire_floor.gdshader")
const SILHOUETTE_SHADER := preload("res://game/battle/madara_fire_silhouette.gdshader")
## The sheets across the way, nearest to Madara first: [metres behind the wall's front, width share, height share,
## heat added, only hotter than (-1 = all of it)]. Art, not balance.
const SHEETS := [[-1.3, 0.72, 0.7, 0.06, 0.66], [0.0, 1.0, 0.9, 0.05, -1.0], [1.8, 1.14, 1.12, -0.2, -1.0]]

## Seconds since it appeared. A bench may set it and switch `_process` off.
var time := 0.0

var _look: MadaraFireLook
var _aim: Node3D  # set on the first frame: the mouth, +Z to the enemies, stays
var _mats: Array[ShaderMaterial] = []
var _sheets: Array[MeshInstance3D] = []
var _side: Array[MeshInstance3D] = []
var _jet: MeshInstance3D
var _smoke: Array[Dictionary] = []
var _patches: Array[Dictionary] = []
var _floor: MeshInstance3D
var _embers: CPUParticles3D
var _lights: Array[OmniLight3D] = []
var _distance := 0.0
var _floor_y := 0.0
var _dressed: Array = []  # [mesh, its overlay before]
var _silhouette: ShaderMaterial


func _process(delta: float) -> void:
	if _aim == null:
		_build()
	time += delta
	_show()


func _exit_tree() -> void:
	for item: Array in _dressed:
		if is_instance_valid(item[0]) and (item[0] as MeshInstance3D).material_overlay == _silhouette:
			(item[0] as MeshInstance3D).material_overlay = item[1]
	_dressed.clear()


func _build() -> void:
	_look = load(LOOK) as MadaraFireLook
	_aim = Node3D.new()
	_aim.top_level = true
	add_child(_aim)
	_aim.global_transform = Transform3D(global_basis.orthonormalized(), global_position)
	_distance = _look.reach_metres
	_floor_y = -1.5
	_find_fighters()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var grid := _grid(96, 24)
	for i in SHEETS.size():
		var row: Array = SHEETS[i]
		var sheet := _mesh(_aim, grid, _fire(WALL_SHADER))
		var m := sheet.material_override as ShaderMaterial
		m.set_shader_parameter(&"seed", 0.31 * i + 0.07)
		m.set_shader_parameter(&"heat_bias", row[3])
		m.set_shader_parameter(&"only_above", row[4])
		_sheets.append(sheet)
	# Seen from the side the sheets across are thin: one more runs along the way, from the mouth to the wall.
	var along := _mesh(_aim, grid, _fire(WALL_SHADER))
	var am := along.material_override as ShaderMaterial
	am.set_shader_parameter(&"shape", 1)
	am.set_shader_parameter(&"seed", 0.55)
	am.set_shader_parameter(&"heat_bias", 0.04)
	_side.append(along)
	_jet = _mesh(self, _grid(20, 40), _fire(JET_SHADER))
	_jet.top_level = true
	var quad := QuadMesh.new()
	quad.center_offset = Vector3(0, 0.5, 0)
	for i in _look.smoke_count:
		var puff := _mesh(_aim, quad, _fire(CARD_SHADER))
		(puff.material_override as ShaderMaterial).set_shader_parameter(&"is_smoke", true)
		(puff.material_override as ShaderMaterial).set_shader_parameter(&"seed", rng.randf())
		var x := (i + rng.randf()) / _look.smoke_count * 2.0 - 1.0
		# Some along the outer rim from the start, the rest rise where the wall was.
		_smoke.append({"node": puff, "x": x, "rim": i % 3 == 0, "up": rng.randf(), "size": rng.randf_range(2.6, 4.8), "late": rng.randf_range(0.0, 0.3)})
	for i in _look.patch_count:
		var flame := _mesh(_aim, quad, _fire(CARD_SHADER))
		(flame.material_override as ShaderMaterial).set_shader_parameter(&"seed", rng.randf())
		_patches.append({"node": flame, "x": (i + rng.randf()) / _look.patch_count * 1.5 - 0.75,
				"z": rng.randf_range(-4.5, 2.0), "size": rng.randf_range(0.7, 2.2), "late": rng.randf_range(0.0, 0.35)})
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE
	var fm := ShaderMaterial.new()
	fm.shader = FLOOR_SHADER
	fm.set_shader_parameter(&"licks", LICKS)
	fm.set_shader_parameter(&"colour", _look.colour_orange)
	_mats.append(fm)
	_floor = _mesh(_aim, plane, fm)
	_build_embers()
	for i in 2:
		var light := OmniLight3D.new()
		light.light_color = _look.colour_orange
		light.omni_range = _look.wall_width * 0.75
		light.omni_attenuation = 0.7
		light.shadow_enabled = false
		_aim.add_child(light)
		_lights.append(light)


## Who breathes (the fighter closest under the mouth) and how far ahead the others stand.
func _find_fighters() -> void:
	var views := get_tree().root.find_children("*", "Node3D", true, false).filter(
			func(n: Node) -> bool: return n is CombatantView and (n as Node3D).is_visible_in_tree())
	var breather: CombatantView
	var near := 2.0
	var ahead: Array[float] = []
	for view: CombatantView in views:
		var at := _aim.to_local(view.global_position)
		var flat := Vector2(at.x, at.z).length()
		if flat < near:
			near = flat
			breather = view
		elif at.z > 3.0:
			ahead.append(at.z)
	if not ahead.is_empty():
		_distance = ahead.reduce(func(a: float, b: float) -> float: return a + b, 0.0) / ahead.size()
	if breather == null:
		return
	_floor_y = _aim.to_local(breather.global_position).y
	_silhouette = ShaderMaterial.new()
	_silhouette.shader = SILHOUETTE_SHADER
	for mesh: MeshInstance3D in breather.find_children("*", "MeshInstance3D", true, false):
		_dressed.append([mesh, mesh.material_overlay])
		mesh.material_overlay = _silhouette


func _build_embers() -> void:
	_embers = CPUParticles3D.new()
	var bit := QuadMesh.new()
	bit.size = Vector2(0.09, 0.09)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_color = _look.colour_yellow * _look.glow_gain
	bit.material = m
	_embers.mesh = bit
	_embers.amount = _look.ember_count
	_embers.lifetime = 1.3
	_embers.explosiveness = 0.2
	_embers.one_shot = true
	_embers.emitting = false
	_embers.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_embers.emission_box_extents = Vector3(_look.wall_width * 0.42, 2.5, 3.0)
	_embers.direction = Vector3(0, 1, 0.3)
	_embers.spread = 75.0
	_embers.initial_velocity_min = 1.0
	_embers.initial_velocity_max = 6.0
	_embers.gravity = Vector3(0, -1.5, 0)
	_embers.scale_amount_min = 0.4
	_embers.scale_amount_max = 1.6
	_aim.add_child(_embers)
	_embers.position = Vector3(0, _floor_y + 2.8, _distance)


func _show() -> void:
	for m in _mats:
		m.set_shader_parameter(&"time_s", time)
	var l := _look
	var open := ease(clampf((time - l.open_start) / l.open_seconds, 0.0, 1.0), 0.45)
	var roll := clampf((time - l.open_start) / (l.break_start + l.break_seconds - l.open_start), 0.0, 1.0)
	var front := lerpf(l.wall_start_ahead, _distance + l.wall_end_beyond, ease(roll, 0.55))
	var gone := clampf((time - l.break_start) / l.break_seconds, 0.0, 1.0)
	var width := l.wall_width * lerpf(0.06, 1.0, open)
	var height := l.wall_height * lerpf(0.1, 1.0, open) * (1.0 - gone * 0.3)
	# It opens at the height of the jet and settles onto the floor as it grows.
	var base := lerpf(-height * 0.4, _floor_y - 0.4, ease(open, 0.5))
	var there := time >= l.open_start and gone < 1.0
	for i in _sheets.size():
		var row: Array = SHEETS[i]
		var sheet := _sheets[i]
		sheet.visible = there
		sheet.position = Vector3(0, base, front + float(row[0]) * open)
		var m := sheet.material_override as ShaderMaterial
		m.set_shader_parameter(&"width", width * float(row[1]))
		m.set_shader_parameter(&"height", height * float(row[2]))
		m.set_shader_parameter(&"bow", l.wall_bow * open)
		m.set_shader_parameter(&"lean", l.wall_lean * open)
		m.set_shader_parameter(&"erode", gone * 1.05 if float(row[4]) < 0.0 else gone * 1.4)
	for along in _side:
		along.visible = there
		along.position = Vector3(0, base, front + l.wall_bow * open * 0.8)
		var m := along.material_override as ShaderMaterial
		m.set_shader_parameter(&"tail_z", -maxf(front + l.wall_bow * open * 0.8 - 1.2, 0.5))
		m.set_shader_parameter(&"height", height * 0.85)
		m.set_shader_parameter(&"lean", l.wall_lean * open)
		m.set_shader_parameter(&"erode", gone * 1.2)
	_show_jet(front, gone)
	_show_smoke(front, width, height, open)
	_show_patches(width)
	var burning := 1.0 - clampf((time - l.burn_start - l.burn_seconds * 0.5) / (l.burn_seconds * 0.5), 0.0, 1.0)
	var hot := open * lerpf(1.0, 0.35, gone) * burning
	_floor.position = Vector3(0, _floor_y + 0.04, front * 0.62)
	_floor.scale = Vector3(width * 1.1, 1, front + 9.0)
	(_floor.material_override as ShaderMaterial).set_shader_parameter(&"strength", 0.75 * maxf(hot, open * burning * 0.5))
	for i in _lights.size():
		_lights[i].position = Vector3((i * 2 - 1) * width * 0.22, _floor_y + 3.0, front - 3.5)
		_lights[i].light_energy = l.light_energy * hot
	if time >= l.break_start - 0.25 and not _embers.emitting and time < l.break_start + 0.4:
		_embers.emitting = true
	if _silhouette != null:
		var dark := open * (1.0 - clampf((time - l.break_start) / l.break_seconds, 0.0, 1.0) * 0.75) * burning
		_silhouette.set_shader_parameter(&"amount", l.silhouette * dark)


func _show_jet(front: float, gone: float) -> void:
	var l := _look
	var out := clampf(time / l.jet_seconds, 0.0, 1.0)
	_jet.global_transform = Transform3D(_aim.global_basis, global_position)
	var m := _jet.material_override as ShaderMaterial
	m.set_shader_parameter(&"len", maxf(minf(front - 0.6, l.wall_start_ahead + 1.0) * out, 0.05))
	m.set_shader_parameter(&"end_radius", lerpf(0.12, 2.1, clampf((time - l.jet_seconds * 0.5) / l.open_seconds, 0.0, 1.0)))
	m.set_shader_parameter(&"erode", clampf((time - l.break_start + 0.35) / 0.35, 0.0, 1.0))
	_jet.visible = time < l.break_start and gone <= 0.0


func _show_smoke(front: float, width: float, height: float, open: float) -> void:
	var l := _look
	for s in _smoke:
		var node: MeshInstance3D = s["node"]
		var born: float = l.open_start + 0.15 if s["rim"] else l.break_start - 0.15 + float(s["late"])
		var age := time - born
		var life := l.total_seconds - born
		node.visible = age > 0.0 and age < life
		if not node.visible:
			continue
		var x: float = s["x"]
		var size: float = float(s["size"]) * lerpf(0.4, 1.15, ease(clampf(age / 0.9, 0.0, 1.0), 0.4))
		if s["rim"]:
			var side := signf(x) * lerpf(0.4, 0.52, absf(x))
			node.position = Vector3(side * width, _floor_y + float(s["up"]) * height * 0.8 + age * 0.8, front - 0.8 + l.wall_bow * open * 0.3)
		else:
			node.position = Vector3(x * width * 0.45, _floor_y - 0.3 + float(s["up"]) * height * 0.45 + age * 1.6, front - 1.0 + l.wall_bow * (1.0 - x * x))
		node.scale = Vector3(size, size * 0.85, 1)
		(node.material_override as ShaderMaterial).set_shader_parameter(&"erode", clampf((age / life - 0.45) / 0.55, 0.0, 1.0))


func _show_patches(width: float) -> void:
	var l := _look
	for p in _patches:
		var node: MeshInstance3D = p["node"]
		var born: float = l.burn_start - 0.3 + float(p["late"])
		var age := time - born
		var life := l.burn_start + l.burn_seconds - born
		node.visible = age > 0.0 and age < life
		if not node.visible:
			continue
		var size: float = p["size"]
		node.position = Vector3(float(p["x"]) * width * 0.6, _floor_y - 0.1, _distance + float(p["z"]))
		node.scale = Vector3(size * 1.1, size * (1.4 - 0.6 * age / life), 1)
		(node.material_override as ShaderMaterial).set_shader_parameter(&"erode", clampf((age / life - 0.6) / 0.4, 0.0, 1.0))


func _fire(shader: Shader) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter(&"licks", LICKS)
	m.set_shader_parameter(&"puff", PUFF)
	for key: StringName in [&"colour_core", &"colour_yellow", &"colour_orange", &"colour_deep", &"colour_edge", &"colour_smoke", &"colour_smoke_shade", &"glow_gain"]:
		m.set_shader_parameter(key, _look.get(key))
	m.set_shader_parameter(&"tile", _look.lick_metres)
	m.set_shader_parameter(&"climb", _look.climb_speed)
	_mats.append(m)
	return m


func _mesh(parent: Node3D, mesh: Mesh, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The shaders move the points far from the mesh's own box.
	node.custom_aabb = AABB(Vector3(-40, -20, -40), Vector3(80, 60, 80)) if mesh is ArrayMesh else AABB()
	node.visible = false
	parent.add_child(node)
	if parent == self:
		node.visible = true
	return node


## A flat grid of points from (0,0) to (1,1); the shaders put them where they belong.
func _grid(across: int, up: int) -> ArrayMesh:
	var points := PackedVector3Array()
	var uvs := PackedVector2Array()
	var index := PackedInt32Array()
	for j in up + 1:
		for i in across + 1:
			var uv := Vector2(float(i) / across, float(j) / up)
			points.append(Vector3(uv.x, uv.y, 0))
			uvs.append(uv)
	for j in up:
		for i in across:
			var a := j * (across + 1) + i
			index.append_array([a, a + 1, a + across + 1, a + 1, a + across + 2, a + across + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

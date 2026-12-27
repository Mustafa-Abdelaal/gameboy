extends Node3D
## Madara's Great Fire Annihilation: a small flame at the lips that bursts over the whole close-up, then a narrow jet to the floor, where one wall of fire bursts open, rolls
## over the enemy line, breaks into smoke and embers and leaves fires on the floor. Scene: assets/effects/madara/fire_tsunami.tscn.
## Play it from an FxScheduleEntry: scene = that file, attach MOUTH, face_enemies on, seconds = the look's
## total_seconds. All numbers: content/presentation/madara_fire_tsunami.tres. Presentation only.
##
## The wall stays where it was first aimed; only the jet's root follows the mouth.

enum Tone { NONE, FIRE, NIGHT }

const LOOK := "res://content/presentation/madara_fire_tsunami.tres"
const PETALS := preload("res://assets/effects/madara/fire_petals.png")
const PUFF := preload("res://assets/effects/madara/fire_smoke.png")
const WALL_SHADER := preload("res://game/battle/madara_fire_wall.gdshader")
const JET_SHADER := preload("res://game/battle/madara_fire_jet.gdshader")
const BREATH_SHADER := preload("res://game/battle/madara_fire_breath.gdshader")
const CARD_SHADER := preload("res://game/battle/madara_fire_card.gdshader")
const BANK_SHADER := preload("res://game/battle/madara_fire_bank.gdshader")
const FLOOR_SHADER := preload("res://game/battle/madara_fire_floor.gdshader")
const STREAK_SHADER := preload("res://game/battle/madara_fire_streak.gdshader")
const SILHOUETTE_SHADER := preload("res://game/battle/madara_fire_silhouette.gdshader")
## The sheets of fire, nearest to Madara first: [metres behind the wall's front, width share, height share, how much of
## the darker fire behind it is (0 or 1), how far its lower half rolls out]. The first is the low rolling front. Art.
const SHEETS := [[-0.8, 0.8, 0.45, 0.0, 2.2], [1.2, 1.0, 1.0, 0.0, 1.2], [3.6, 1.06, 1.35, 1.0, 0.4]]  # tune-ok
## A sheet is this much larger than the fire on it, for the points of the outer petals.
const SHEET_ROOM := Vector2(1.6, 1.6)  # tune-ok
## The smoke bank: metres behind the wall's front, width share, height share.
const BANK := Vector3(3.0, 1.2, 1.7)  # tune-ok
## The fire at the lips is a drawing for close by: from further away than this many metres it is not there.
const BREATH_SEEN_FROM := 1.5  # tune-ok
const ROCK_COLOUR := Color(0.09, 0.045, 0.035)  # tune-ok

## Seconds since it appeared. A bench may set it and switch `_process` off.
var time := 0.0
## Set by the shader warm-up: everything shows at once and no fighter is darkened.
var warming := false

var _look: MadaraFireLook
var _aim: Node3D  # set on the first frame: the mouth, +Z to the enemies, stays
var _mats: Array[ShaderMaterial] = []
var _sheets: Array[MeshInstance3D] = []
var _jet: MeshInstance3D
var _breath: MeshInstance3D
var _bank: MeshInstance3D
var _rocks: Array[Dictionary] = []
var _streaks: Array[Dictionary] = []
var _patches: Array[Dictionary] = []
var _floor: MeshInstance3D
var _embers: CPUParticles3D
var _lights: Array[OmniLight3D] = []
var _distance := 0.0
var _floor_y := 0.0
var _dressed: Array = []  # [mesh, its overlay before, ours]
var _shades: Array = []  # [material, how dark]: on the one who breathes and on the enemies in the fire
var _lighting: LightingDirector
var _toned := Tone.NONE  # which of our looks the battle has at the moment


func _process(delta: float) -> void:
	if _aim == null:
		_build()
	time += delta
	if warming:
		time = _look.break_start
	_show()
	if warming:
		for node: Node3D in find_children("*", "MeshInstance3D", true, false):
			node.visible = true


func _exit_tree() -> void:
	for item: Array in _dressed:
		if is_instance_valid(item[0]) and (item[0] as MeshInstance3D).material_overlay == item[2]:  # tune-ok
			(item[0] as MeshInstance3D).material_overlay = item[1]
	_dressed.clear()
	for shade: Array in _shades:  # where another overlay lies over ours and puts it back later, it shows nothing
		(shade[0] as ShaderMaterial).set_shader_parameter(&"amount", 0.0)
	_tone(Tone.NONE, 0.0)


func _build() -> void:
	_look = load(LOOK) as MadaraFireLook
	_aim = Node3D.new()
	_aim.top_level = true
	add_child(_aim)
	_aim.global_transform = Transform3D(global_basis.orthonormalized(), global_position)
	_distance = _look.reach_metres
	_floor_y = -1.5  # tune-ok
	if warming:
		var shade := ShaderMaterial.new()
		shade.shader = SILHOUETTE_SHADER
		var sample := _mesh(_aim, QuadMesh.new(), shade)
		sample.visible = true
	else:
		_find_fighters()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7  # tune-ok
	var grid := _grid(96, 24)  # tune-ok
	for i in SHEETS.size():
		var row: Array = SHEETS[i]
		var sheet := _mesh(_aim, grid, _fire(WALL_SHADER))
		var m := sheet.material_override as ShaderMaterial
		m.set_shader_parameter(&"seed", 0.31 * i + 0.07)  # tune-ok
		m.set_shader_parameter(&"cool", row[3])  # tune-ok
		m.set_shader_parameter(&"depth", _look.burst_depth)
		_sheets.append(sheet)
	_jet = _mesh(self, _grid(16, 32), _fire(JET_SHADER))  # tune-ok
	_jet.top_level = true
	_breath = _mesh(self, _grid(1, 1), _fire(BREATH_SHADER))
	_bank = _mesh(_aim, grid, _fire(BANK_SHADER))
	var quad := QuadMesh.new()
	quad.center_offset = Vector3(0, 0.5, 0)  # tune-ok
	for i in _look.patch_count:
		var flame := _mesh(_aim, quad, _fire(CARD_SHADER))
		(flame.material_override as ShaderMaterial).set_shader_parameter(&"seed", rng.randf())
		_patches.append({"node": flame, "x": (i + rng.randf()) / _look.patch_count - 0.5,  # tune-ok
				"z": rng.randf_range(-4.5, 2.0), "size": rng.randf_range(0.7, 2.2), "late": rng.randf_range(0.0, 0.35)})  # tune-ok
	_build_debris(rng)
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE
	_floor = _mesh(_aim, plane, _fire(FLOOR_SHADER))
	_floor.visible = true
	_build_embers()
	for i in 2:  # tune-ok
		var light := OmniLight3D.new()
		light.light_color = _look.colour_orange
		light.omni_range = _look.debris_width * 0.75  # tune-ok
		light.omni_attenuation = 0.7  # tune-ok
		light.shadow_enabled = false
		light.light_specular = 0.0  # on the glossy floor it would draw a bright upright streak
		_aim.add_child(light)
		_lights.append(light)


## Fighters are found by a method, not by their class: tools load this script without the Content autoload.
## Who breathes (the fighter closest under the mouth) and how far ahead the others stand.
func _find_fighters() -> void:
	for node in get_tree().root.find_children("*", "Node", true, false):
		if node is LightingDirector:
			_lighting = node
			break
	var views := get_tree().root.find_children("*", "Node3D", true, false).filter(
			func(n: Node) -> bool: return n.has_method(&"body_meshes") and (n as Node3D).is_visible_in_tree())
	var breather: Node3D
	var near := 2.0  # tune-ok
	var ahead: Array[float] = []
	for view: Node3D in views:
		var at := _aim.to_local(view.global_position)
		var flat := Vector2(at.x, at.z).length()
		if flat < near:
			near = flat
			breather = view
		elif at.z > 3.0:  # tune-ok
			ahead.append(at.z)
			_dress(view, _look.enemy_silhouette)
	if not ahead.is_empty():
		_distance = ahead.reduce(func(a: float, b: float) -> float: return a + b, 0.0) / ahead.size()
	if breather == null:
		return
	_floor_y = _aim.to_local(breather.global_position).y
	_dress(breather, _look.silhouette)


## Body and weapon only: on the flat shadow under the feet the rim light would paint an orange square.
func _dress(view: Node3D, dark: float) -> void:
	var shade: ShaderMaterial
	for mesh: MeshInstance3D in view.body_meshes():
		if shade == null or shade.next_pass != mesh.material_overlay:
			shade = ShaderMaterial.new()
			shade.shader = SILHOUETTE_SHADER
			shade.next_pass = mesh.material_overlay  # the hit flash stays on top
			_shades.append([shade, dark])
		_dressed.append([mesh, mesh.material_overlay, shade])
		mesh.material_overlay = shade


func _build_embers() -> void:
	_embers = CPUParticles3D.new()
	var bit := QuadMesh.new()
	bit.size = Vector2(0.045, 0.1)  # tune-ok
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_color = _look.colour_yellow
	bit.material = m
	_embers.mesh = bit
	_embers.amount = _look.ember_count
	_embers.lifetime = 1.3  # tune-ok
	_embers.explosiveness = 0.2  # tune-ok
	_embers.one_shot = true
	_embers.emitting = false
	_embers.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_embers.emission_box_extents = Vector3(_look.debris_width * 0.5, 2.5, 2.0)  # tune-ok
	_embers.direction = Vector3(0, 1, 0.3)  # tune-ok
	_embers.spread = 75.0  # tune-ok
	_embers.initial_velocity_min = 1.0
	_embers.initial_velocity_max = 6.0  # tune-ok
	_embers.gravity = Vector3(0, -1.5, 0)  # tune-ok
	_embers.scale_amount_min = 0.4  # tune-ok
	_embers.scale_amount_max = 1.6  # tune-ok
	_aim.add_child(_embers)
	_embers.position = Vector3(0, _floor_y + 2.8, _distance)  # tune-ok


func _show() -> void:
	var flow := time * _look.climb_speed + _look.open_burst * (1.0 - exp(-maxf(time - _look.open_start, 0.0) / 0.3))  # tune-ok
	for m in _mats:
		m.set_shader_parameter(&"time_s", time)
		m.set_shader_parameter(&"flow", flow)
	var l := _look
	var open := ease(clampf((time - l.open_start) / l.open_seconds, 0.0, 1.0), 0.45)  # tune-ok
	var front := _front()
	var gone := clampf((time - l.break_start) / l.break_seconds, 0.0, 1.0)
	var width := l.wall_width * lerpf(0.06, 1.0, open)  # tune-ok
	var height := l.wall_height * lerpf(0.1, 1.0, open)  # tune-ok
	var there := time >= l.open_start and gone < 1.0
	# The camera may cut a picture before our own clock says so.
	var night := time >= l.breath_seconds and time < l.night_end and (time >= l.night_start or not _camera_near())
	if night:
		_tone(Tone.NIGHT, 0.0)
	else:
		_tone(Tone.FIRE if time > l.breath_seconds * 0.7 and gone < 0.4 else Tone.NONE, 0.0 if _toned == Tone.NIGHT else -1.0)  # tune-ok
	for i in _sheets.size():
		var row: Array = SHEETS[i]
		var sheet := _sheets[i]
		sheet.visible = there
		sheet.position = Vector3(0, _floor_y, front + float(row[0]) * open)
		var m := sheet.material_override as ShaderMaterial
		var reach := Vector2(width * 0.5 * float(row[1]), height * float(row[2]))  # tune-ok
		m.set_shader_parameter(&"reach", reach)
		m.set_shader_parameter(&"sheet", Vector2(reach.x * 2.0 * SHEET_ROOM.x, reach.y * SHEET_ROOM.y) + Vector2(4, 4))  # tune-ok
		m.set_shader_parameter(&"bow", l.wall_bow * open)
		m.set_shader_parameter(&"lean", l.wall_lean * open * float(row[2]))  # tune-ok
		m.set_shader_parameter(&"belly", float(row[4]) * open)  # tune-ok
		m.set_shader_parameter(&"heart", 4.5 * (1.0 - gone) if i == 1 else 0.0)  # tune-ok
		m.set_shader_parameter(&"erode", gone)
	_show_breath()
	_show_jet(front, gone)
	_show_bank(front, width, height)
	_show_debris(front, l.debris_width * lerpf(0.06, 1.0, open), height)  # tune-ok
	_show_patches()
	var burning := 1.0 - clampf((time - l.burn_start - l.burn_seconds * 0.5) / (l.burn_seconds * 0.5), 0.0, 1.0)  # tune-ok
	var hot := maxf(open, clampf((time - l.jet_start) / l.jet_seconds, 0.0, 1.0) * 0.9) * lerpf(1.0, 0.35, gone) * burning  # tune-ok
	var lit := Vector2(maxf(width * 1.15, 10.0), front + 8.0)  # tune-ok
	_floor.position = Vector3(0, _floor_y + 0.04, front * 0.55)  # tune-ok
	_floor.scale = Vector3(lit.x, 1, lit.y)
	var fm := _floor.material_override as ShaderMaterial
	fm.set_shader_parameter(&"size", lit)
	fm.set_shader_parameter(&"hit", Vector2(0, l.wall_start_ahead - _floor.position.z))
	fm.set_shader_parameter(&"hit_metres", lerpf(5.5, 2.6, open))  # tune-ok
	fm.set_shader_parameter(&"hit_strength", clampf((time - l.jet_start) / l.jet_seconds - 0.5, 0.0, 1.0) * (1.0 - gone))  # tune-ok
	fm.set_shader_parameter(&"strength", 0.85 * open * burning)  # tune-ok
	for i in _lights.size():
		_lights[i].position = Vector3((i * 2 - 1) * minf(width, l.debris_width) * 0.22, _floor_y + 3.0, front - 3.5)  # tune-ok
		_lights[i].light_energy = l.light_energy * hot * (l.night_fire_light if night else 1.0)
		_lights[i].omni_range = lerpf(l.reach_metres * 0.5, l.debris_width * 0.75, open)  # tune-ok
	if time >= l.break_start - 0.25 and not _embers.emitting and time < l.break_start + 0.4:  # tune-ok
		_embers.emitting = true
	var dark := open * (1.0 - clampf((time - l.break_start) / l.silhouette_fade, 0.0, 1.0))
	for shade: Array in _shades:
		(shade[0] as ShaderMaterial).set_shader_parameter(&"amount", float(shade[1]) * dark)


## Metres from the mouth to the front of the wall: fast to the enemies, then slowly over them.
func _front() -> float:
	var l := _look
	if time < l.arrive:
		return lerpf(l.wall_start_ahead, _distance, clampf((time - l.open_start) / (l.arrive - l.open_start), 0.0, 1.0))
	return _distance + l.wall_end_beyond * ease(clampf((time - l.arrive) / (l.break_start - l.arrive), 0.0, 1.0), 0.5)  # tune-ok


## The battle's look while the fire burns, nearly black around the jet, and back.
func _tone(to: Tone, seconds: float) -> void:
	if to == _toned or not is_instance_valid(_lighting) or _lighting.base() == null:
		return
	_toned = to
	if to == Tone.NONE:
		_lighting.blend_back(_look.tone_out_seconds if seconds < 0.0 else seconds)
		return
	var look := LightingPreset.new()
	look.copy_from(_lighting.base())
	look.set_tone(_look.tone_white, _look.tone_contrast, _look.tone_saturation, _look.tone_glow_threshold)
	if to == Tone.NIGHT:
		look.set_tone(_look.tone_white, _look.tone_contrast, _look.night_saturation, _look.tone_glow_threshold)
		look.ambient_energy *= _look.night_light
		look.sky_energy *= _look.night_light
		look.key_energy *= _look.night_light
		look.rim_energy *= _look.night_light
		look.floor_glow *= _look.night_light
	_lighting.blend_to(look, _look.tone_in_seconds if seconds < 0.0 else seconds)


## The camera is close to his mouth: the shot of his face.
func _camera_near() -> bool:
	var camera := get_viewport().get_camera_3d()
	return camera != null and camera.global_position.distance_to(global_position) < BREATH_SEEN_FROM


## The small flame, then the burst: it grows by the same factor every moment, so it seems to come at the camera.
func _show_breath() -> void:
	var l := _look
	_breath.visible = time < l.night_start and _camera_near()
	if not _breath.visible:
		return
	var small := clampf(time / l.breath_seconds, 0.0, 1.0)
	var burst := clampf((time - l.breath_seconds) / l.burst_seconds, 0.0, 1.0)
	var m := _breath.material_override as ShaderMaterial
	m.set_shader_parameter(&"radius", l.breath_radius * lerpf(0.25, 1.0, small) * pow(l.burst_radius / l.breath_radius, burst))  # tune-ok
	m.set_shader_parameter(&"glow", l.face_glow * lerpf(0.3, 1.0, small) * (1.0 + 2.0 * burst))  # tune-ok
	m.set_shader_parameter(&"glow_strength", lerpf(l.face_glow_strength * small, 1.0, burst))
	m.set_shader_parameter(&"burst", smoothstep(0.0, 0.6, burst))  # tune-ok
	m.set_shader_parameter(&"flow", time * l.breath_speed + burst * 0.8)  # tune-ok


func _show_jet(_front_at: float, gone: float) -> void:
	var l := _look
	var hit := _aim.to_global(Vector3(0, _floor_y, l.wall_start_ahead))
	_jet.global_transform = Transform3D(Basis.looking_at(hit - global_position, Vector3.UP, true), global_position)
	var m := _jet.material_override as ShaderMaterial
	m.set_shader_parameter(&"len", maxf(global_position.distance_to(hit) * clampf((time - l.jet_start) / l.jet_seconds, 0.0, 1.0), 0.05))  # tune-ok
	m.set_shader_parameter(&"erode", clampf((time - l.break_start + 0.3) / 0.3, 0.0, 1.0))  # tune-ok
	m.set_shader_parameter(&"dark_shot", 1.0 if _toned == Tone.NIGHT else 0.0)
	m.set_shader_parameter(&"dark_colour", l.tone_saturation)
	_jet.visible = time >= l.jet_start and time < l.break_start and gone <= 0.0 and not _breath.visible


func _show_bank(front: float, width: float, height: float) -> void:
	var l := _look
	var born := l.break_start - 0.35  # tune-ok
	var age := time - born
	var thick := clampf(age / 0.45, 0.0, 1.0) * (1.0 - clampf((time - l.break_start - 0.5) / (l.total_seconds - l.break_start - 0.5), 0.0, 1.0))  # tune-ok
	_bank.visible = age > 0.0 and thick > 0.0
	_bank.position = Vector3(0, _floor_y + maxf(age, 0.0) * 0.9, front + BANK.x + maxf(age, 0.0) * 0.8)  # tune-ok
	var m := _bank.material_override as ShaderMaterial
	m.set_shader_parameter(&"width", width * BANK.y)
	m.set_shader_parameter(&"height", height * BANK.z)
	m.set_shader_parameter(&"amount", thick * 0.92)  # tune-ok


## Flat dark scraps of the floor and long pale streaks. Where each one is comes from the time alone.
func _build_debris(rng: RandomNumberGenerator) -> void:
	var rock := StandardMaterial3D.new()
	rock.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rock.cull_mode = BaseMaterial3D.CULL_DISABLED
	rock.albedo_color = ROCK_COLOUR
	var shapes: Array[ArrayMesh] = []
	for k in 5:  # tune-ok
		var outline := PackedVector2Array()
		for i in 9:  # tune-ok
			outline.append(Vector2.from_angle(TAU * i / 9.0) * rng.randf_range(0.12, 0.65))  # tune-ok
		shapes.append(_flat(outline))
	for i in _look.rock_count:
		var node := _mesh(_aim, shapes[i % shapes.size()], rock)
		_rocks.append({"node": node, "x": (i + rng.randf()) / _look.rock_count * 2.0 - 1.0, "back": rng.randf_range(2.0, 4.5),  # tune-ok
				"born": rng.randf(), "up": rng.randf_range(1.5, 6.5), "out": rng.randf_range(-2.5, 2.5),  # tune-ok
				"size": rng.randf_range(0.2, 0.95), "spin": rng.randf_range(-9.0, 9.0)})  # tune-ok
	var lens := QuadMesh.new()
	lens.center_offset = Vector3(0, 0.5, 0)  # tune-ok
	var pale := _fire(STREAK_SHADER)
	for i in _look.streak_count:
		var node := _mesh(_aim, lens, pale)
		_streaks.append({"node": node, "angle": ((i + rng.randf()) / _look.streak_count * 2.0 - 1.0) * 1.35,  # tune-ok
				"phase": rng.randf(), "long": rng.randf_range(3.0, 8.0), "wide": rng.randf_range(0.3, 0.8)})  # tune-ok


func _show_debris(front: float, width: float, height: float) -> void:
	var l := _look
	var first := l.open_start + 0.12  # tune-ok
	for r in _rocks:
		var node: MeshInstance3D = r["node"]
		var born: float = lerpf(first, l.break_start, r["born"])
		var age := time - born
		var y: float = float(r["up"]) * age - 6.0 * age * age  # tune-ok
		node.visible = age > 0.0 and y > -0.1  # tune-ok
		if not node.visible:
			continue
		var x: float = r["x"]
		# Torn up where the foot of the wall is at that moment, on the breather's side of it.
		node.position = Vector3(x * width * 0.5 + float(r["out"]) * age, _floor_y + 0.15 + y,  # tune-ok
				front + l.wall_bow * (1.0 - x * x) - float(r["back"]))
		node.rotation = Vector3(float(r["spin"]) * age * 0.6, 0, float(r["spin"]) * age)  # tune-ok
		node.scale = Vector3(r["size"], float(r["size"]) * 0.7, 1)  # tune-ok
	var shoots := time > l.open_start + 0.2 and time < l.break_start + 0.1  # tune-ok
	for s in _streaks:
		var node: MeshInstance3D = s["node"]
		var p := fposmod(time * 1.7 + float(s["phase"]), 1.0)  # tune-ok
		node.visible = shoots and p < 0.75  # tune-ok
		if not node.visible:
			continue
		var angle: float = s["angle"]
		var way := Vector3(sin(angle), cos(angle), 0)
		var far := height * (0.2 + p * 1.3)  # tune-ok
		node.position = Vector3(0, _floor_y + 0.6, front - 2.9) + way * far  # tune-ok
		node.rotation = Vector3(0, 0, -angle)
		var thin := sin(p / 0.75 * PI)  # tune-ok
		node.scale = Vector3(float(s["wide"]) * thin, float(s["long"]) * (0.4 + thin), 1)  # tune-ok


## A flat shape in the XY plane from its outline, which every point must see from the middle.
func _flat(outline: PackedVector2Array) -> ArrayMesh:
	var middle := Vector2.ZERO
	for point in outline:
		middle += point / outline.size()
	var points := PackedVector3Array()
	for i in outline.size():
		for point: Vector2 in [middle, outline[i], outline[(i + 1) % outline.size()]]:
			points.append(Vector3(point.x, point.y, 0))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _show_patches() -> void:
	var l := _look
	for p in _patches:
		var node: MeshInstance3D = p["node"]
		var born: float = l.burn_start - 0.3 + float(p["late"])  # tune-ok
		var age := time - born
		var life := l.burn_start + l.burn_seconds - born
		node.visible = age > 0.0 and age < life
		if not node.visible:
			continue
		var size: float = p["size"]
		node.position = Vector3(float(p["x"]) * l.debris_width, _floor_y - 0.1, _distance + float(p["z"]))  # tune-ok
		node.scale = Vector3(size * 1.1, size * (1.4 - 0.6 * age / life), 1)  # tune-ok
		(node.material_override as ShaderMaterial).set_shader_parameter(&"erode", clampf((age / life - 0.6) / 0.4, 0.0, 1.0))  # tune-ok


func _fire(shader: Shader) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter(&"petals", PETALS)
	m.set_shader_parameter(&"petal_roots", PETALS)
	m.set_shader_parameter(&"puff", PUFF)
	for key: StringName in [&"colour_core", &"colour_yellow", &"colour_gold", &"colour_orange", &"colour_deep", &"colour_dark",
			&"colour_smoke", &"colour_smoke_shade", &"colour_face"]:
		m.set_shader_parameter(key, _look.get(key))
	_mats.append(m)
	return m


func _mesh(parent: Node3D, mesh: Mesh, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The shaders move the points far from the mesh's own box.
	node.custom_aabb = AABB(Vector3(-40, -20, -40), Vector3(80, 60, 80)) if mesh is ArrayMesh and mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV] != null else AABB()  # tune-ok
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
			index.append_array([a, a + 1, a + across + 1, a + 1, a + across + 2, a + across + 1])  # tune-ok
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

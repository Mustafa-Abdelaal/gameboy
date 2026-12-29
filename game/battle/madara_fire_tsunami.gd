extends Node3D
## Madara's Great Fire Annihilation: a small flame at the lips that bursts over the whole close-up, then a stream that widens on its way to
## the floor. There the fire runs over the ground, as wide as he is at first, and grows into a wave; it stands over the enemy line, stops for the hit, burns as one
## wall, sinks into low flames, smoke and embers. Scene: assets/effects/madara/fire_tsunami.tscn.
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
const SKY_SHADER := preload("res://game/battle/madara_fire_sky.gdshader")
const SILHOUETTE_SHADER := preload("res://game/battle/madara_fire_silhouette.gdshader")
## The sheets of fire, nearest to Madara first: [metres behind the wall's front, width share, height share, how much of
## the darker fire behind it is (0 or 1), how far its lower half rolls out]. The first is the low rolling front. Art.
const SHEETS := [[-0.8, 0.8, 0.45, 0.0, 2.2], [1.2, 1.0, 1.0, 0.0, 1.2], [3.6, 1.06, 1.35, 1.0, 0.4]]  # tune-ok
## The same while the fire runs over the ground: the low front rolls ahead of the others.
const RUN_SHEETS := [[1.0, 1.0, 0.42, 0.0, 1.5], [0.0, 0.96, 1.0, 0.0, 0.8], [-1.6, 0.85, 1.4, 1.0, 0.3]]  # tune-ok
## A running sheet goes on this far past the fire on it.
const RUN_ROOM := 1.25  # tune-ok
## Which side of the running fire the camera is on (x of `_aim`): most rocks and streaks fly there.
const CAMERA_SIDE := -1.0
## A sheet is this much larger than the fire on it, for the points of the outer petals.
const SHEET_ROOM := Vector2(1.6, 1.6)  # tune-ok
## The smoke bank: metres behind the wall's front, width share, height share.
const BANK := Vector3(3.0, 1.2, 1.7)  # tune-ok
## The fire at the lips is a drawing for close by: from further away than this many metres it is not there.
const BREATH_SEEN_FROM := 1.5  # tune-ok
const ROCK_COLOUR := Color(0.09, 0.045, 0.035)  # tune-ok

## Seconds since it appeared. A bench may set it and switch `_process` off.
var time := 0.0
var _held := 0.0  # seconds the picture has stood still on the hit
## Set by the shader warm-up: everything shows at once and no fighter is darkened.
var warming := false

var _look: MadaraFireLook
var _aim: Node3D  # set on the first frame: the mouth, +Z to the enemies, stays
var _mats: Array[ShaderMaterial] = []
var _sheets: Array[MeshInstance3D] = []
var _run: Array[MeshInstance3D] = []  # the fire while it runs over the ground, each bent into one round bow
var _sky: MeshInstance3D
var _glows: Array = []  # [material, its colour]: the soft light the arena shows behind a dark enemy; no such light in a fire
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
var _shades: Array = []  # [material, how dark, true on the one who breathes]: on the one who breathes and on the enemies in the fire
var _lighting: LightingDirector
var _toned := Tone.NONE  # which of our looks the battle has at the moment


func _process(delta: float) -> void:
	if _aim == null:
		_build()
	time += delta
	if time > _look.arrive and _held < _look.hold_seconds:  # the fire stands still with everyone it hits
		_held += time - _look.arrive
		time = _look.arrive + maxf(_held - _look.hold_seconds, 0.0)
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
	_show_glows(1.0)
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
		m.set_shader_parameter(&"dark_top", _look.wall_dark_top)
		_sheets.append(sheet)
	for i in RUN_SHEETS.size():
		var sheet := _mesh(_aim, grid, _fire(WALL_SHADER))
		var m := sheet.material_override as ShaderMaterial
		m.set_shader_parameter(&"seed", 0.43 * i + 0.21)  # tune-ok
		m.set_shader_parameter(&"cool", RUN_SHEETS[i][3])  # tune-ok
		m.set_shader_parameter(&"swell", 1.0)
		_run.append(sheet)
	var ball := SphereMesh.new()
	ball.radius = _look.sky_radius
	ball.height = _look.sky_radius * 2.0  # tune-ok
	_sky = _mesh(_aim, ball, _fire(SKY_SHADER))
	_sky.material_override.render_priority = -100  # behind everything else that is see-through  # tune-ok
	for key: StringName in [&"colour_sky_low", &"colour_sky_high"]:
		(_sky.material_override as ShaderMaterial).set_shader_parameter(key, _look.get(key))
	_jet = _mesh(self, _grid(16, 32), _fire(JET_SHADER))  # tune-ok
	_jet.top_level = true
	_breath = _mesh(self, _grid(1, 1), _fire(BREATH_SHADER))
	_bank = _mesh(_aim, grid, _fire(BANK_SHADER))
	var quad := QuadMesh.new()
	quad.center_offset = Vector3(0, 0.5, 0)  # tune-ok
	for i in _look.patch_count:
		var flame := _mesh(_aim, quad, _fire(CARD_SHADER))
		(flame.material_override as ShaderMaterial).set_shader_parameter(&"seed", rng.randf())
		var patch := {"node": flame, "x": (i + rng.randf()) / _look.patch_count - 0.5,  # tune-ok
				"z": rng.randf_range(-4.5, 2.0), "size": rng.randf_range(0.7, 2.2), "late": rng.randf_range(0.0, 0.35)}  # tune-ok
		if absf(float(patch["x"]) * _look.debris_width) < 3.0 and float(patch["z"]) < 1.0:  # low before the enemies, or it hides them  # tune-ok
			patch["size"] = 0.55  # tune-ok
		_patches.append(patch)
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
			_dress(view, _look.enemy_silhouette, false)
			for glow in view.find_children("BackGlow", "MeshInstance3D", true, false):
				var m := (glow as MeshInstance3D).material_override as ShaderMaterial
				if m != null:
					_glows.append([m, m.get_shader_parameter(&"glow_color")])
	if not ahead.is_empty():
		_distance = ahead.reduce(func(a: float, b: float) -> float: return a + b, 0.0) / ahead.size()
	if breather == null:
		return
	_floor_y = _aim.to_local(breather.global_position).y
	_dress(breather, _look.silhouette, true)


## Body and weapon only: on the flat shadow under the feet the rim light would paint an orange square.
func _dress(view: Node3D, dark: float, breathes: bool) -> void:
	var shade: ShaderMaterial
	for mesh: MeshInstance3D in view.body_meshes():
		if shade == null or shade.next_pass != mesh.material_overlay:
			shade = ShaderMaterial.new()
			shade.shader = SILHOUETTE_SHADER
			shade.next_pass = mesh.material_overlay  # the hit flash stays on top
			_shades.append([shade, dark, breathes])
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
	var ran := _ran()
	var open := ease(clampf((time - l.open_start) / l.open_seconds, 0.0, 1.0), 1.5)  # tune-ok
	var front := _front()
	var gone := clampf((time - l.break_start) / l.break_seconds, 0.0, 1.0)
	var standing := time >= l.open_start  # the shot of the hit begins: from here on it is a wall
	var width := lerpf(l.contact_width, l.wall_width, open) if standing else lerpf(l.travel_width_from, l.travel_width_to, ran)
	var height := lerpf(l.contact_height, l.wall_height, open) if standing else lerpf(l.travel_height_from, l.travel_height_to, ran)
	height *= lerpf(1.0, l.sink_height, smoothstep(0.0, 0.5, gone))  # tune-ok
	var grown := height / l.wall_height
	var there := time >= l.travel_start and gone < 1.0
	# The camera may cut a picture before our own clock says so.
	var night := time >= l.breath_seconds and time < l.night_end and (time >= l.night_start or not _camera_near())
	if night:
		_tone(Tone.NIGHT, 0.0)
	else:
		_tone(Tone.FIRE if time > l.breath_seconds * 0.7 and gone <= 0.35 else Tone.NONE, 0.0 if _toned == Tone.NIGHT else -1.0)  # tune-ok
	var erode := clampf((gone - 0.6) / 0.4, 0.0, 1.0)  # first it sinks, then it goes out  # tune-ok
	for i in _sheets.size():
		var row: Array = SHEETS[i]
		var sheet := _sheets[i]
		sheet.position = Vector3(0, _floor_y, front + float(row[0]) * grown)
		_shape(sheet, Vector2(width * 0.5 * float(row[1]), height * float(row[2])), grown, float(row[2]), float(row[4]), erode)  # tune-ok
		(sheet.material_override as ShaderMaterial).set_shader_parameter(&"heart", 4.5 * (1.0 - gone) * grown if i == 1 else 0.0)  # tune-ok
		sheet.visible = there and standing
	_show_run(front, width, height, there and not standing)
	var dusk := smoothstep(l.breath_seconds, l.jet_start, time) * (1.0 - smoothstep(l.break_start + l.sky_waits, l.break_start + l.sky_waits + l.tone_out_seconds, time))
	_sky.visible = dusk > 0.0
	(_sky.material_override as ShaderMaterial).set_shader_parameter(&"share", dusk * l.sky_share)
	# the enemies' cards come back when the fire no longer stands behind them
	_show_glows(1.0 - smoothstep(l.breath_seconds, l.jet_start, time) * (1.0 - smoothstep(l.break_start + l.break_seconds * 0.8, l.total_seconds, time)))  # tune-ok
	_show_breath()
	_show_jet(front, gone)
	_show_bank(front)
	_show_debris(front, minf(l.debris_width, width), height, grown)
	_show_patches()
	var burning := 1.0 - clampf((time - l.burn_start - l.burn_seconds * 0.5) / (l.burn_seconds * 0.5), 0.0, 1.0)  # tune-ok
	var warm := 0.0 if time < l.travel_start else lerpf(l.travel_glow, 1.0, open)
	var hot := maxf(warm, clampf((time - l.jet_start) / l.jet_seconds, 0.0, 1.0) * 0.9) * lerpf(1.0, 0.35, gone) * burning  # tune-ok
	var lit := Vector2(maxf(width * 1.15, 10.0), front + 8.0)  # tune-ok
	_floor.position = Vector3(0, _floor_y + 0.04, front * 0.55)  # tune-ok
	_floor.scale = Vector3(lit.x, 1, lit.y)
	var fm := _floor.material_override as ShaderMaterial
	fm.set_shader_parameter(&"size", lit)
	fm.set_shader_parameter(&"hit", Vector2(0, (l.wall_start_ahead if night else front) - _floor.position.z))
	fm.set_shader_parameter(&"white", l.stream_white if night else 0.0)
	fm.set_shader_parameter(&"hit_metres", l.stream_floor if night else lerpf(1.2, 2.6, grown))  # tune-ok
	fm.set_shader_parameter(&"hit_strength", clampf((time - l.jet_start) / l.jet_seconds - 0.5, 0.0, 1.0) * (1.0 - gone))  # tune-ok
	fm.set_shader_parameter(&"strength", lerpf(l.travel_floor, 0.85, open) * warm * burning)  # tune-ok
	for i in _lights.size():
		_lights[i].position = Vector3((i * 2 - 1) * minf(width, l.debris_width) * 0.22, _floor_y + lerpf(1.6, 3.0, open), front + (1.6 if not standing else 3.0 if time < l.roll_start else -3.5))  # tune-ok
		_lights[i].light_energy = l.light_energy * hot * (l.night_fire_light if night else 1.0)
		_lights[i].omni_range = lerpf(l.reach_metres * 0.5, l.debris_width * 0.75, open)  # tune-ok
	if night:  # the breath lights the one who breathes it, from in front and the camera's side
		_lights[0].position = Vector3(CAMERA_SIDE * 1.3, 0.3, 1.5)  # tune-ok
		_lights[0].light_energy = l.stream_light * hot
		_lights[0].omni_range = 3.5  # tune-ok
	if time >= l.break_start - 0.25 and not _embers.emitting and time < l.break_start + 0.4:  # tune-ok
		_embers.emitting = true
	var him := 1.0 - clampf((time - l.break_start) / l.silhouette_fade, 0.0, 1.0)
	var them := lerpf(1.0, l.burnt, smoothstep(0.0, 0.45, gone)) * (1.0 - smoothstep(l.burnt_until, l.total_seconds, time))  # tune-ok
	for i in _shades.size():
		var shade: Array = _shades[i]
		(shade[0] as ShaderMaterial).set_shader_parameter(&"amount", float(shade[1]) * (him if shade[2] else them) if standing else 0.0)  # tune-ok


## How far the fire has run over the ground: 0 at his feet, 1 when the picture changes to the enemies. It picks up speed.
func _ran() -> float:
	return pow(clampf((time - _look.travel_start) / (_look.open_start - _look.travel_start), 0.0, 1.0), _look.travel_curve)


## Metres from the mouth to the front of the fire: over the ground, up to just before the enemies, and from `roll_start` over them.
func _front() -> float:
	var l := _look
	var there := _distance - l.contact_before
	var ran_to := _distance * l.travel_reach
	if time < l.open_start:
		return lerpf(l.travel_from, ran_to, _ran())
	if time < l.arrive:
		return lerpf(_distance - l.contact_from, there, clampf((time - l.open_start) / (l.arrive - l.open_start), 0.0, 1.0))  # tune-ok
	if time < l.roll_start:
		return there + (time - l.arrive) * l.contact_push
	return _distance + l.wall_end_beyond * ease(clampf((time - l.roll_start) / (l.break_start - l.roll_start), 0.0, 1.0) * 0.2 + 0.8, 0.5)  # tune-ok


## Gives one sheet of fire its size and its bulge. `grown` = how much of the full wall it is.
func _shape(sheet: MeshInstance3D, reach: Vector2, grown: float, lean: float, belly: float, erode: float) -> void:
	var m := sheet.material_override as ShaderMaterial
	var depth := _look.burst_depth * clampf(grown * 1.6, 0.22, 1.0)  # tune-ok
	var room := Vector2(3.0, 4.0) * depth * (1.0 - smoothstep(0.4, 0.9, grown))  # a low fire has lobes larger than itself: without it they end in a straight cut  # tune-ok
	m.set_shader_parameter(&"reach", reach)
	m.set_shader_parameter(&"sheet", Vector2(reach.x * 2.0 * SHEET_ROOM.x, reach.y * SHEET_ROOM.y) + Vector2(4, 4) * minf(grown * 2.0, 1.0) + room)  # tune-ok
	m.set_shader_parameter(&"depth", depth)
	m.set_shader_parameter(&"bow", _look.wall_bow * minf(grown * 1.5, 1.0))  # tune-ok
	m.set_shader_parameter(&"lean", _look.wall_lean * grown * lean)
	m.set_shader_parameter(&"belly", belly * grown)
	m.set_shader_parameter(&"erode", erode)


## While it runs over the ground the fire is one round bow: its nose ahead, its sides trailing back past the camera, with no fold anywhere.
func _show_run(front: float, width: float, height: float, there: bool) -> void:
	for i in _run.size():
		var sheet := _run[i]
		sheet.visible = there
		if not there:
			continue
		var row: Array = RUN_SHEETS[i]
		var big := height / _look.travel_height_to
		var bow := Vector2(width * 0.5 * float(row[1]), _trail())  # tune-ok
		var reach := Vector2(bow.length() * 1.05, height * float(row[2]))  # tune-ok
		sheet.position = Vector3(0, _floor_y, front + float(row[0]) * big)
		var m := sheet.material_override as ShaderMaterial
		m.set_shader_parameter(&"reach", reach)
		m.set_shader_parameter(&"sheet", Vector2(reach.x * 2.0 * RUN_ROOM, reach.y * SHEET_ROOM.y + 2.0 * big))  # tune-ok
		m.set_shader_parameter(&"bow_round", Vector3(bow.x, bow.y, RUN_ROOM))
		m.set_shader_parameter(&"depth", _look.run_depth * big)
		m.set_shader_parameter(&"lean", _look.run_lean * big)
		m.set_shader_parameter(&"belly", float(row[4]) * big)  # tune-ok


## How far the sides of the running fire reach back.
func _trail() -> float:
	return _look.travel_trail * lerpf(0.35, 1.0, _ran())  # tune-ok


## `share` 1 = as the arena shows it.
func _show_glows(share: float) -> void:
	for glow: Array in _glows:
		var colour: Color = glow[1]
		(glow[0] as ShaderMaterial).set_shader_parameter(&"glow_color", Color(colour, colour.a * share))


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
	if to == Tone.FIRE:  # the arena is a little darker while the fire burns, so the fire is what lights it
		look.ambient_energy *= _look.dusk_light
		look.sky_energy *= _look.dusk_light
		look.key_energy *= _look.dusk_light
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


func _show_jet(front: float, gone: float) -> void:
	var l := _look
	var hit := _aim.to_global(Vector3(0, _floor_y, maxf(l.wall_start_ahead, front - 1.0) if time < l.roll_start else l.wall_start_ahead))
	_jet.global_transform = Transform3D(Basis.looking_at(hit - global_position, Vector3.UP, true), global_position)
	var m := _jet.material_override as ShaderMaterial
	m.set_shader_parameter(&"len", maxf(global_position.distance_to(hit) * clampf((time - l.jet_start) / l.jet_seconds, 0.0, 1.0), 0.05))  # tune-ok
	m.set_shader_parameter(&"erode", clampf((time - l.break_start + 0.3) / 0.3, 0.0, 1.0))  # tune-ok
	var wide := clampf((time - l.jet_start) / (l.travel_start - l.jet_start), 0.0, 1.0)
	m.set_shader_parameter(&"root_radius", lerpf(0.05, l.stream_root, wide))  # tune-ok
	m.set_shader_parameter(&"end_radius", lerpf(l.stream_from, l.stream_to, wide * wide))
	m.set_shader_parameter(&"dark_shot", 1.0 if _toned == Tone.NIGHT else 0.0)
	m.set_shader_parameter(&"dark_colour", l.tone_saturation)
	_jet.visible = time >= l.jet_start and time < l.break_start and gone <= 0.0 and not _breath.visible


func _show_bank(front: float) -> void:
	var l := _look
	var born := l.break_start - 0.35  # tune-ok
	var age := time - born
	var thick := clampf(age / 0.45, 0.0, 1.0) * (1.0 - clampf((time - l.break_start - 0.5) / (l.total_seconds - l.break_start - 0.5), 0.0, 1.0))  # tune-ok
	_bank.visible = age > 0.0 and thick > 0.0
	_bank.position = Vector3(0, _floor_y + maxf(age, 0.0) * 0.9, front + BANK.x + maxf(age, 0.0) * 0.8)  # tune-ok
	var m := _bank.material_override as ShaderMaterial
	m.set_shader_parameter(&"width", l.wall_width * BANK.y)
	m.set_shader_parameter(&"height", l.smoke_height * BANK.z)
	m.set_shader_parameter(&"amount", thick * l.smoke_amount)


## Flat dark scraps of the floor and long pale streaks. Where each one is comes from the time alone.
func _build_debris(rng: RandomNumberGenerator) -> void:
	var rock := StandardMaterial3D.new()
	rock.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rock.cull_mode = BaseMaterial3D.CULL_DISABLED
	rock.albedo_color = ROCK_COLOUR
	var shapes: Array[ArrayMesh] = []
	for k in 7:  # tune-ok
		var outline := PackedVector2Array()
		var corners := 5 + k % 3  # tune-ok
		for i in corners:
			outline.append(Vector2.from_angle(TAU * (i + rng.randf_range(-0.25, 0.25)) / corners) * rng.randf_range(0.36, 0.62))  # tune-ok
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


func _show_debris(front: float, width: float, height: float, grown: float) -> void:
	var l := _look
	var before := time < l.roll_start  # seen from ahead of the fire: they fly before it, later on the breather's side
	for r in _rocks:
		var node: MeshInstance3D = r["node"]
		if time >= l.travel_start and time < l.open_start:
			_run_rock(r, front, width)
			continue
		var since := time - l.travel_start - float(r["born"]) * l.rock_seconds
		var age := fposmod(since, l.rock_seconds)  # each one is torn up again and again until the wall breaks
		var y: float = (float(r["up"]) * age - 6.0 * age * age) * 1.0  # tune-ok
		node.visible = since > 0.0 and time - age < l.break_start and y > -0.1 and (before or (float(r["born"]) < 0.5 and absf(float(r["x"])) > 0.25))  # not in front of the enemies  # tune-ok
		if not node.visible:
			continue
		var x: float = r["x"]
		# Torn up where the foot of the fire is at that moment.
		var z := l.wall_bow * minf(grown * 1.5, 1.0) * (1.0 - x * x)  # tune-ok
		z += lerpf(-0.8, 1.0, r["born"]) + age * 1.5 if before else -float(r["back"])  # tune-ok
		node.position = Vector3(x * width * 0.5 + float(r["out"]) * age * minf(grown * 2.0, 1.0), _floor_y + 0.1 + y, front + z)  # tune-ok
		node.rotation = Vector3(float(r["spin"]) * age * 0.6, 0 if not before else float(r["spin"]) * 0.2, float(r["spin"]) * age)  # tune-ok
		var size: float = r["size"]
		node.scale = Vector3(size, size * 0.7, 1)  # tune-ok
	var runs := time >= l.travel_start and time < l.open_start
	var seen := _seen_from()
	var shoots := runs or (time > l.open_start + 0.1 and time < l.break_start + 0.1)  # tune-ok
	for i in _streaks.size():
		var s := _streaks[i]
		var node: MeshInstance3D = s["node"]
		var p := fposmod(time * (2.6 if runs else 1.7) + float(s["phase"]), 1.0)  # tune-ok
		node.visible = shoots and p < 0.75  # tune-ok
		if not node.visible:
			continue
		var angle: float = s["angle"]
		var thin := sin(p / 0.75 * PI)  # tune-ok
		node.set_instance_shader_parameter(&"bend", 1.0 if runs else 0.0)
		if runs:  # out of the side the camera runs on: ahead, up and past the camera
			var from := absf(angle) / 1.35 * 0.75  # tune-ok
			var ahead := Vector3(CAMERA_SIDE * (0.25 + 0.5 * float(s["phase"])), 0.1 + 0.9 * absf(sin(angle * 5.0)), 0.9).normalized()  # tune-ok
			var at := Vector3(CAMERA_SIDE * width * 0.5 * from, _floor_y + 0.4 + height * 0.45 * absf(cos(angle * 7.0)), front - _trail() * from * from) + ahead * p * (3.0 + height)  # tune-ok
			var across := ahead.cross(seen - at).normalized()
			var big := l.streak_size * height / l.travel_height_to * (0.45 if i % 3 > 0 else 1.0)  # one in three is large  # tune-ok
			node.transform = Transform3D(Basis(across * float(s["wide"]) * thin * big, ahead * float(s["long"]) * (0.2 + thin) * big * 0.6, across.cross(ahead)), at)  # tune-ok
			continue
		var way := Vector3(sin(angle), cos(angle), 0)
		var far := height * (0.2 + p * 1.3)  # tune-ok
		node.position = Vector3(0, _floor_y + 0.6, front - 2.9) + way * far  # tune-ok
		node.rotation = Vector3(0, 0, -angle)
		node.scale = Vector3(float(s["wide"]) * thin, float(s["long"]) * (0.4 + thin), 1)  # tune-ok


## The row of rocks along the foot of the running fire, on the camera's side and around its nose: most of them lie in it as one dark heap
## that is pushed along, the others are torn out and fly. All are turned to the camera.
func _run_rock(r: Dictionary, front: float, width: float) -> void:
	var l := _look
	var node: MeshInstance3D = r["node"]
	var along: float = (float(r["x"]) + 1.0) * 0.5 * 1.15 - 0.15  # a few past the nose  # tune-ok
	var foot := Vector3(CAMERA_SIDE * width * 0.5 * along, _floor_y, front + 0.9 - _trail() * along * along)  # tune-ok
	var size: float = float(r["size"]) * l.run_rock_size * lerpf(0.45, 1.0, _ran())  # tune-ok
	var turn: float = r["spin"]
	var out := Vector3(CAMERA_SIDE, 0, 0.4)  # tune-ok
	if float(r["born"]) < l.run_rock_heap:
		foot += out * (float(r["back"]) - 2.0) * 0.18  # tune-ok
		# High enough that the floor doesn't cut its corners off: a row of flat bottoms looks like boxes.
		foot += Vector3.UP * size * (0.36 + 0.1 * sin(turn * 5.0) + 0.1 * sin(time * 22.0 + turn * 3.0))  # tune-ok
	else:
		var age := fposmod(time + float(r["born"]) * 7.0, l.run_rock_seconds)  # tune-ok
		var up: float = 1.5 + float(r["up"]) * 0.75  # tune-ok
		foot += out * age * float(r["back"]) + Vector3(0, up * age - 6.0 * age * age, 0)  # tune-ok
		size *= 0.55  # tune-ok
		turn *= 1.0 + age
	node.visible = time > l.travel_start and foot.y > _floor_y - 0.2  # tune-ok
	var camera := get_viewport().get_camera_3d()
	var facing := _aim.global_basis.inverse() * camera.global_basis if camera != null else Basis.IDENTITY
	node.transform = Transform3D(facing.orthonormalized() * Basis(Vector3.BACK, turn) * Basis.from_scale(Vector3(size, size * 0.85, 1)), foot)  # tune-ok


## Where the camera is, seen from the fire.
func _seen_from() -> Vector3:
	var camera := get_viewport().get_camera_3d()
	return _aim.to_local(camera.global_position) if camera != null else Vector3.UP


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
		(node.material_override as ShaderMaterial).set_shader_parameter(&"erode", clampf((age / life - 0.78) / 0.22, 0.0, 1.0))  # tune-ok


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

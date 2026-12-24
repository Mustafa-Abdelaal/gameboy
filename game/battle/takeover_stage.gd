class_name TakeoverStage
extends Node3D
## The screen takeover of a hero's ultimate (UltimateTakeover): the stage blends to the dark, a spotlight
## lands on the hero and follows her, and a wipe crosses the screen and the hero's face shows on a slanted panel. `enter` switches it on, `leave` eases
## it off, `stop` removes it at once (restart). The HUD and the music are the battle's. Presentation only.

const LIGHT_SHADER := preload("res://game/battle/takeover_light.gdshader")
const WIPE_SHADER := preload("res://game/battle/takeover_wipe.gdshader")
const WIPE_LAYER := 5  # over the dim (4), under the screen flash (6) and the name banner (7)  # tune-ok

var _on := false
var _data: UltimateTakeover
var _lighting: LightingDirector
var _hero: Node3D
var _rig: Node3D  # the lamp, cone and pool of this takeover
var _lamps: Node3D  # the two lamps that follow her body, a child of the rig
var _wipe: CanvasLayer
var _face: FaceCutinPanel
var _tween: Tween


func is_on() -> bool:
	return _on


func enter(hero: Node3D, data: UltimateTakeover, lighting: LightingDirector) -> void:
	stop_nodes()
	_on = true
	_hero = hero
	_data = data
	_lighting = lighting
	lighting.blend_to(data.lighting)
	_start_wipe()
	_start_spotlight()
	if data.face_cutin != null and hero is CombatantView:
		_face = FaceCutinPanel.new()
		add_child(_face)
		_face.show_face(hero as CombatantView, data.face_cutin)


## Eases back to the stage's own look.
func leave() -> void:
	if not _on:
		return
	_on = false
	if is_instance_valid(_face):
		_face.queue_free()
	_lighting.blend_back()
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_parallel()
	for mesh: MeshInstance3D in _rig.find_children("*", "MeshInstance3D", true, false):
		_tween.tween_property(mesh.material_override, "shader_parameter/strength", 0.0, _data.fade_seconds)
	for lamp: SpotLight3D in _rig.find_children("*", "SpotLight3D", true, false):
		_tween.tween_property(lamp, "light_energy", 0.0, _data.fade_seconds)
	_tween.chain().tween_callback(stop_nodes)


## Everything off at once.
func stop() -> void:
	if _on:
		_on = false
		_lighting.blend_back(0.0)
	stop_nodes()


func stop_nodes() -> void:
	if _tween != null:
		_tween.kill()
		_tween = null
	for node in [_rig, _wipe, _face]:  # untyped: the wipe and the face panel free themselves when done
		if is_instance_valid(node):
			node.queue_free()
	_rig = null
	_lamps = null
	_wipe = null
	_face = null


func _process(_delta: float) -> void:
	if is_instance_valid(_rig) and is_instance_valid(_hero):
		_rig.global_position = _hero.global_position
		_place_lamps()


## The lamps go where the body is: a path cue moves the body away from the hero's own place.
func _place_lamps() -> void:
	if not is_instance_valid(_lamps):
		return
	var body := (_hero as CombatantView).path_offset() if _hero is CombatantView else Vector3.ZERO
	_lamps.global_transform = Transform3D(_hero.global_basis.orthonormalized(), _hero.global_position + body)


func _start_wipe() -> void:
	_wipe = CanvasLayer.new()
	_wipe.layer = WIPE_LAYER
	add_child(_wipe)
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = WIPE_SHADER
	mat.set_shader_parameter("band_color", _data.wipe_color)
	mat.set_shader_parameter("edge_color", _data.wipe_edge_color)
	mat.set_shader_parameter("width", _data.wipe_width)
	mat.set_shader_parameter("edge_width", _data.wipe_edge_width)
	mat.set_shader_parameter("slant", _data.wipe_slant)
	mat.set_shader_parameter("progress", 0.0)  # a tween needs the parameter set first  # tune-ok
	rect.material = mat
	_wipe.add_child(rect)
	var layer := _wipe
	var t := layer.create_tween()
	t.tween_property(mat, "shader_parameter/progress", 1.0, _data.wipe_seconds).from(0.0)
	t.tween_callback(layer.queue_free)


## The cone hangs from a pivot at the lamp, so growing it makes the light drop onto the floor.
func _start_spotlight() -> void:
	_rig = Node3D.new()
	add_child(_rig)
	_rig.global_position = _hero.global_position
	var lamp := SpotLight3D.new()
	lamp.position.y = _data.spot_height
	lamp.rotation_degrees.x = -90.0  # straight down  # tune-ok
	lamp.light_color = _data.spot_color
	lamp.light_energy = 0.0
	lamp.light_specular = 0.0
	lamp.spot_range = _data.spot_height * 1.5  # reaches past the floor  # tune-ok
	lamp.spot_angle = rad_to_deg(atan(_data.spot_radius / _data.spot_height))
	_rig.add_child(lamp)

	var cone := CylinderMesh.new()
	cone.top_radius = _data.beam_top_radius
	cone.bottom_radius = _data.spot_radius
	cone.height = _data.spot_height
	cone.cap_top = false
	cone.cap_bottom = false
	var pivot := Node3D.new()
	pivot.position.y = _data.spot_height
	pivot.scale.y = 0.001  # not 0: a flat basis cannot be inverted  # tune-ok
	_rig.add_child(pivot)
	var beam := _light_mesh(cone, _data.beam_color, false)
	beam.position.y = -_data.spot_height * 0.5  # tune-ok
	pivot.add_child(beam)

	var disc := PlaneMesh.new()
	disc.size = Vector2.ONE * _data.spot_radius * 2.0  # tune-ok
	disc.orientation = PlaneMesh.FACE_Y
	disc.flip_faces = true  # the shader draws back faces (for the cone), so turn the disc's to the camera
	var pool := _light_mesh(disc, _data.pool_color, true)
	pool.position.y = 0.04  # above the floor  # tune-ok
	(pool.material_override as ShaderMaterial).set_shader_parameter("strength", 0.0)
	_rig.add_child(pool)

	_tween = create_tween()
	_tween.tween_interval(_data.land_delay)
	_tween.tween_property(pivot, "scale:y", 1.0, _data.land_seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.tween_property(pool.material_override, "shader_parameter/strength", 1.0, _data.land_seconds)
	_tween.parallel().tween_property(lamp, "light_energy", _data.spot_energy, _data.land_seconds)
	_start_lamps()


func _start_lamps() -> void:
	_lamps = Node3D.new()
	_rig.add_child(_lamps)
	_add_lamp(_data.front_light_color, _data.front_light_energy, _data.front_light_at)
	_add_lamp(_data.back_light_color, _data.back_light_energy, _data.back_light_at)
	_place_lamps()


func _add_lamp(color: Color, energy: float, at: Vector3) -> void:
	if energy <= 0.0:
		return
	var lamp := SpotLight3D.new()
	lamp.light_color = color
	lamp.light_energy = 0.0
	lamp.light_specular = 0.0
	_lamps.add_child(lamp)
	var aim := Vector3.UP * _data.lamps_aim_height
	lamp.position = Vector3(at.x, at.y, -at.z)  # a hero looks down -Z
	lamp.basis = Basis.looking_at(aim - lamp.position)
	lamp.spot_range = (aim - lamp.position).length() * 2.0  # past her, not as far as the enemies  # tune-ok
	lamp.spot_angle = 45.0  # her whole body, feet to hat  # tune-ok
	lamp.create_tween().tween_property(lamp, "light_energy", energy, _data.lighting.blend_in_seconds)


func _light_mesh(mesh: PrimitiveMesh, color: Color, pool: bool) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = LIGHT_SHADER
	mat.set_shader_parameter("color", color)
	mat.set_shader_parameter("strength", 1.0)
	mat.set_shader_parameter("pool", pool)
	mat.set_shader_parameter("pool_soft_start", _data.pool_soft_start)
	mat.set_shader_parameter("beam_top_strength", _data.beam_top_strength)
	if not pool:
		mat.set_shader_parameter("height", (mesh as CylinderMesh).height)
	node.material_override = mat
	return node

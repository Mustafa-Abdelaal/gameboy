class_name WeaponTrail
extends MeshInstance3D
## A ribbon behind a held weapon (B23). Every tick of the fighter's own clock it takes the weapon's
## base and tip points in world space, ages the old slices and rebuilds the ribbon. The fighter
## does not call `tick` during a hit-stop, so the ribbon freezes with the body. A jump of the base
## point larger than the look's `break_distance` (a teleport, a walk home) drops the old slices so
## no stretched strip is drawn. Without an `emitting` switch the slices simply age out.

const SHADER := preload("res://game/battle/weapon_trail.gdshader")
## Frames the tiny warm-up ribbon stays drawn so the shader compiles before the first real swing.
const WARM_FRAMES := 4  # tune-ok
## Size of the warm-up ribbon in metres: invisible, but still drawn.
const WARM_SIZE := 0.001  # tune-ok

var look: WeaponTrailLook
var _weapon: Node3D
var _on := false
var _warming := false
var _bases: Array[Vector3] = []
var _tips: Array[Vector3] = []
var _ages: Array[float] = []
var _mesh := ImmediateMesh.new()


## Sets the look and the weapon node whose space the look's points are in.
func setup(trail_look: WeaponTrailLook, weapon: Node3D) -> void:
	look = trail_look
	_weapon = weapon
	top_level = true  # slices are world positions; the fighter's moves must not drag the ribbon
	global_transform = Transform3D.IDENTITY
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh = _mesh
	material_override = material_for(look)


## The material every ribbon of `trail_look` shares: built once, all numbers from the look.
static func material_for(trail_look: WeaponTrailLook) -> ShaderMaterial:
	if trail_look.runtime_material == null:
		var mat := ShaderMaterial.new()
		mat.shader = SHADER
		mat.set_shader_parameter("base_color", trail_look.base_color)
		mat.set_shader_parameter("tip_color", trail_look.tip_color)
		mat.set_shader_parameter("brightness", trail_look.brightness)
		mat.set_shader_parameter("fade_power", trail_look.fade_power)
		trail_look.runtime_material = mat
	return trail_look.runtime_material


## Starts or stops adding slices. Switching on starts a fresh ribbon; switching off lets the
## slices already there age out.
func set_emitting(on: bool) -> void:
	if on and not _on:
		clear()
	_on = on


func is_emitting() -> bool:
	return _on


func slice_count() -> int:
	return _ages.size()


## Drops every slice at once (a teleport, a restart).
func clear() -> void:
	_bases.clear()
	_tips.clear()
	_ages.clear()
	_mesh.clear_surfaces()


## One step of the fighter's clock, `dt` seconds. Call it after the skeleton has moved.
func tick(dt: float) -> void:
	if look == null or _warming or dt <= 0.0:
		return
	var keep := 0
	for i in _ages.size():
		_ages[i] += dt
		if _ages[i] < look.lifetime:
			_bases[keep] = _bases[i]
			_tips[keep] = _tips[i]
			_ages[keep] = _ages[i]
			keep += 1
	if keep != _ages.size():
		_bases.resize(keep)
		_tips.resize(keep)
		_ages.resize(keep)
	if _on and _weapon != null and is_instance_valid(_weapon) and _weapon.is_inside_tree():
		var xf := _weapon.global_transform
		var base := xf * look.base_point
		if not _bases.is_empty() and _bases[_bases.size() - 1].distance_to(base) > look.break_distance:
			_bases.clear()
			_tips.clear()
			_ages.clear()
		_bases.append(base)
		_tips.append(xf * look.tip_point)
		_ages.append(0.0)
		while _ages.size() > look.max_samples:
			_bases.remove_at(0)
			_tips.remove_at(0)
			_ages.remove_at(0)
	_rebuild()


func _rebuild() -> void:
	_mesh.clear_surfaces()
	if _ages.size() < 2:  # tune-ok
		return
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in _ages.size():
		var u := clampf(_ages[i] / look.lifetime, 0.0, 1.0)
		_mesh.surface_set_uv(Vector2(u, 0.0))
		_mesh.surface_add_vertex(_bases[i])
		_mesh.surface_set_uv(Vector2(u, 1.0))
		_mesh.surface_add_vertex(_tips[i])
	_mesh.surface_end()


## Draws a tiny ribbon for a few frames so the shader's pipeline is compiled before the first swing.
func warm_up() -> void:
	if look == null or _weapon == null or not is_inside_tree():
		return
	_warming = true
	var at := _weapon.global_position
	_bases = [at, at + Vector3(WARM_SIZE, 0, 0)]
	_tips = [at + Vector3(0, WARM_SIZE, 0), at + Vector3(WARM_SIZE, WARM_SIZE, 0)]
	_ages = [0.0, 0.0]
	_rebuild()
	for i in WARM_FRAMES:
		await get_tree().process_frame
		if not is_instance_valid(self):
			return
	_warming = false
	clear()

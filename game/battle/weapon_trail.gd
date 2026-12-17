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
var _head_fresh := false  # the newest slice was added this frame and is still waiting for the final pose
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
	if not RenderingServer.frame_pre_draw.is_connected(_on_pre_draw):
		RenderingServer.frame_pre_draw.connect(_on_pre_draw)


## The material every ribbon of `trail_look` shares: built once, all numbers from the look.
static func material_for(trail_look: WeaponTrailLook) -> ShaderMaterial:
	if trail_look.runtime_material == null:
		var mat := ShaderMaterial.new()
		mat.shader = SHADER
		mat.set_shader_parameter("base_color", trail_look.base_color)
		mat.set_shader_parameter("tip_color", trail_look.tip_color)
		mat.set_shader_parameter("brightness", trail_look.brightness)
		mat.set_shader_parameter("fade_power", trail_look.fade_power)
		mat.set_shader_parameter("edge_softness", trail_look.edge_softness)
		trail_look.runtime_material = mat
	return trail_look.runtime_material


## Starts or stops adding slices. Switching on starts a fresh ribbon; switching off lets the
## slices already there age out.
func set_emitting(on: bool) -> void:
	if on and not _on:
		clear()
		if look != null:
			material_override = material_for(look)  # an edit in the F10 panel dropped the old material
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
	_head_fresh = false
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
		_head_fresh = true
		while _ages.size() > look.max_samples:
			_bases.remove_at(0)
			_tips.remove_at(0)
			_ages.remove_at(0)
	_rebuild()


## Just before the frame is drawn, the weapon and the body have their final pose for this frame (the
## move tween and the skeleton update after the fighter's own tick). The newest slice is rewritten
## from that pose, so the ribbon is joined to the blade and not one frame behind it.
func _on_pre_draw() -> void:
	if not _head_fresh or _warming or _ages.is_empty():
		return
	_head_fresh = false
	if _weapon == null or not is_instance_valid(_weapon) or not _weapon.is_inside_tree():
		return
	var xf := _weapon.global_transform
	var last := _ages.size() - 1
	_bases[last] = xf * look.base_point
	_tips[last] = xf * look.tip_point
	_rebuild()


## Builds the ribbon: the slices are smoothed with a spline (`subdivisions` in-between slices per
## gap, so a fast dash still bends), each slice narrows towards the old end (`taper_power`), and
## the shader softens the two edges and fades the age.
func _rebuild() -> void:
	_mesh.clear_surfaces()
	var n := _ages.size()
	if n < 2:  # tune-ok
		return
	var steps := maxi(look.subdivisions, 1) + 1
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	# slices are stored oldest first: index n-1 is the newest
	for i in n - 1:
		var b0 := _bases[maxi(i - 1, 0)]
		var b1 := _bases[i]
		var b2 := _bases[i + 1]
		var b3 := _bases[mini(i + 2, n - 1)]  # tune-ok
		var t0 := _tips[maxi(i - 1, 0)]
		var t1 := _tips[i]
		var t2 := _tips[i + 1]
		var t3 := _tips[mini(i + 2, n - 1)]  # tune-ok
		for k in steps:
			var w := float(k) / steps
			_add_slice(b1.cubic_interpolate(b2, b0, b3, w), t1.cubic_interpolate(t2, t0, t3, w), lerpf(_ages[i], _ages[i + 1], w))
	_add_slice(_bases[n - 1], _tips[n - 1], _ages[n - 1])
	_mesh.surface_end()


func _add_slice(base: Vector3, tip: Vector3, age: float) -> void:
	var u := clampf(age / look.lifetime, 0.0, 1.0)
	var centre := (base + tip) * 0.5  # tune-ok
	var s := pow(1.0 - u, look.taper_power)
	_mesh.surface_set_uv(Vector2(u, 0.0))
	_mesh.surface_add_vertex(centre + (base - centre) * s)
	_mesh.surface_set_uv(Vector2(u, 1.0))
	_mesh.surface_add_vertex(centre + (tip - centre) * s)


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

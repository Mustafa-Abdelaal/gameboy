class_name SceneFxRamp
extends RefCounted
## One SceneFxRampLayer on screen: SceneFx makes one per layer and calls `step` every frame.

const MIX_SHADER := preload("res://game/battle/scene_fx_ramp.gdshader")
const ADD_SHADER := preload("res://game/battle/scene_fx_ramp_add.gdshader")
const BLADE_SHADER := preload("res://game/battle/blade_ribbon.gdshader")
const EROSION_STOPS := 9  # samples of the erosion curve on the particles' colour ramp  # tune-ok
const REDRAW_SLIDE := 0.37  # how far the noise jumps per redraw; any uneven number does  # tune-ok
const TINY := 0.001  # never a zero scale  # tune-ok

var layer: SceneFxRampLayer
var node: Node3D
var _fx: SceneFx
var _turn := 0.0
var _variant := 0.0
var _started := false
var _k := 1.0
var _spots: Array[Vector3] = []  # TRAIL: x, y, z of each place, newest last
var _spot_times := PackedFloat32Array()
var _ribbon: BladeRibbon  # BLADE


func _init(fx: SceneFx, from: SceneFxRampLayer, rng: RandomNumberGenerator) -> void:
	_fx = fx
	layer = from
	_k = fx.look.scale * fx.size_scale
	if layer.random_roll:
		_turn = rng.randf_range(-PI, PI)
	_variant = rng.randf()
	match layer.kind:
		SceneFxRampLayer.Kind.LAMP:
			node = _lamp()
		SceneFxRampLayer.Kind.BITS:
			node = _bits(rng.randi())
		_:
			node = _card()
	node.visible = false
	node.position = layer.offset * _k
	node.rotation_degrees = layer.rotation_degrees
	if layer.kind == SceneFxRampLayer.Kind.NEEDLE:
		node.rotation = Vector3(PI / 2.0, 0.0, 0.0)  # its long side lies along +Z  # tune-ok
	fx.add_child(node)
	if layer.kind == SceneFxRampLayer.Kind.BLADE:
		_ribbon = BladeRibbon.new(layer, fx.blade, _k)
	if _is_ribbon():
		node.top_level = true  # its points are places in the world
		node.global_transform = Transform3D.IDENTITY
	_tell(&"variant", _variant)
	_tell(&"holes_at", _variant)
	_tell(&"strength", 1.0 if layer.dims_heat_only else fx.strength)
	if layer.dims_heat_only:
		_tell(&"heat", fx.strength)


## Draws the layer at `t` seconds of the effect. False once it is over.
func step(t: float) -> bool:
	var local := t - layer.delay
	if local < 0.0:
		return true
	if t >= layer.end_time():
		node.visible = false
		return false
	var f := local / layer.life
	if not _started:
		_started = true
		node.visible = true
		_tell(&"floor_y", _fx.floor_height())
		if layer.kind == SceneFxRampLayer.Kind.BITS:
			(node as CPUParticles3D).emitting = true
	var strength := _at(layer.strength_curve, f, 1.0) * (1.0 if layer.dims_heat_only else _fx.strength)
	match layer.kind:
		SceneFxRampLayer.Kind.BLADE:
			var lives := _ribbon.advance(local)
			node.visible = lives
			if lives:
				redraw_blade()
			return lives
		SceneFxRampLayer.Kind.BITS:
			return true
		SceneFxRampLayer.Kind.LAMP:
			(node as OmniLight3D).light_energy = layer.lamp_energy * strength
			return true
		SceneFxRampLayer.Kind.TRAIL:
			_draw_trail(local)
		_:
			var size := size_at(f)
			node.scale = Vector3(maxf(size * layer.stretch.x * _at(layer.width_curve, f, 1.0), TINY), maxf(size * layer.stretch.y, TINY), 1.0)
			if layer.moves:
				node.position = layer.offset.lerp(layer.offset_end, pow(minf(f / layer.move_share, 1.0), layer.move_power)) * _k
	var turned := deg_to_rad(layer.turn_degrees.z) * pow(minf(f / layer.move_share, 1.0), layer.move_power)
	var aim := _fx.aim_turn(node) if layer.follows_aim else 0.0
	var flip := _fx.bulge_side(aim) if layer.bulges_away else 1.0
	_tell(&"flip", flip)
	_tell(&"turn", _turn + turned * flip + deg_to_rad(layer.spin_degrees_per_second) * local + aim)
	_tell(&"age", local)
	_tell(&"reveal", _at(layer.reveal_curve, f, 1.0))
	var gone := maxf(local - layer.life, 0.0) / layer.trail_seconds if layer.kind == SceneFxRampLayer.Kind.TRAIL else 0.0
	_tell(&"erode", maxf(_at(layer.erode_curve, f, 0.0), gone))
	_tell(&"heat", _at(layer.heat_curve, f, 1.0) * (_fx.strength if layer.dims_heat_only else 1.0))
	var cells := layer.flipbook.x * layer.flipbook.y
	if cells > 1:
		_tell(&"cell", mini(floori(f * cells), cells - 1))
	if layer.redraw_seconds > 0.0:
		var redrawn := _variant + floorf(local / layer.redraw_seconds) * REDRAW_SLIDE
		_tell(&"variant", redrawn)
		if not layer.holes_stay:
			_tell(&"holes_at", redrawn)
	_tell(&"strength", strength)
	return true


func size_at(f: float) -> float:
	return lerpf(layer.size_start, layer.size_end, _at(layer.size_curve, f, f)) * _k


## Warm-up: shows it at once, too small to see.
func warm() -> void:
	node.visible = true
	if node is CPUParticles3D:
		(node as CPUParticles3D).emitting = true
	elif layer.kind == SceneFxRampLayer.Kind.BLADE:
		BladeRibbon.draw_tiny((node as MeshInstance3D).mesh as ImmediateMesh, _fx.global_position)
	elif node is MeshInstance3D and layer.kind != SceneFxRampLayer.Kind.TRAIL:
		node.scale = Vector3.ONE * SceneFx.WARM_SCALE


func _is_ribbon() -> bool:
	return layer.kind == SceneFxRampLayer.Kind.TRAIL or layer.kind == SceneFxRampLayer.Kind.BLADE


## The skeleton has its final pose of this frame: the ribbon's newest slice follows it.
func settle_blade() -> void:
	if _ribbon != null and _started and node.visible:
		_ribbon.settle()
		redraw_blade()


func redraw_blade() -> void:
	var camera := _fx.get_viewport().get_camera_3d()
	if camera != null:
		_ribbon.draw((node as MeshInstance3D).mesh as ImmediateMesh, camera.global_position)


static func _at(curve: Curve, f: float, otherwise: float) -> float:
	return curve.sample_baked(clampf(f, 0.0, 1.0)) if curve != null else otherwise


func _tell(what: StringName, value: float) -> void:
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).set_instance_shader_parameter(what, value)


func _card() -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	if _is_ribbon():
		mi.mesh = ImmediateMesh.new()
	else:
		if layer.runtime_mesh == null:
			layer.runtime_mesh = QuadMesh.new()  # 1 x 1 m, sized by the layer
		mi.mesh = layer.runtime_mesh
	mi.material_override = material()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = maxf(layer.size_start, layer.size_end) * _k + absf(layer.pull)
	return mi


func _lamp() -> OmniLight3D:
	var lamp := OmniLight3D.new()
	var c := _fx.role(layer.tone_mid)
	var most := maxf(maxf(c.r, c.g), maxf(c.b, TINY))
	lamp.light_color = Color(c.r / most, c.g / most, c.b / most).linear_to_srgb()
	lamp.light_energy = 0.0
	lamp.light_specular = 0.0
	lamp.omni_range = maxf(layer.size_start * _k, TINY)
	lamp.shadow_enabled = false
	return lamp


func _bits(fixed_seed: int) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.one_shot = true
	p.use_fixed_seed = _fx.repeatable
	if _fx.repeatable:
		p.seed = fixed_seed
	p.explosiveness = layer.spark_explosiveness
	p.amount = maxi(roundi(layer.spark_count * _fx.count_scale), 1)
	p.lifetime = layer.life * _fx.life_scale
	p.lifetime_randomness = layer.bit_life_spread
	p.direction = layer.bit_direction
	p.spread = layer.spark_spread_degrees
	p.flatness = layer.bit_flatness
	var speed := layer.spark_speed * _k / _fx.life_scale
	p.initial_velocity_min = speed * layer.spark_speed_min_share
	p.initial_velocity_max = speed
	p.damping_min = speed * layer.spark_damping_min_share
	p.damping_max = speed * layer.spark_damping_max_share
	p.gravity = Vector3.DOWN * layer.spark_gravity * _k
	if layer.spark_emit_radius > 0.0:
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = layer.spark_emit_radius * _k
	if layer.gathers:
		_pull_in(p)
	p.scale_amount_min = layer.bit_size_min
	p.scale_amount_max = 1.0
	p.scale_amount_curve = layer.size_curve
	if layer.random_roll:
		p.angle_min = -180.0  # tune-ok
		p.angle_max = 180.0  # tune-ok
	p.angular_velocity_min = -layer.bit_tumble
	p.angular_velocity_max = layer.bit_tumble
	var quad := QuadMesh.new()
	quad.size = Vector2(1.0, maxf(layer.bit_stretch, 1.0)) * layer.spark_size * _k * (SceneFx.WARM_SCALE if _fx.warming else 1.0)
	p.mesh = quad
	p.particle_flag_align_y = layer.bit_stretch > 0.0
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.material_override = material()
	if layer.erode_curve != null:
		p.color_ramp = _erosion_ramp()
	return p


## From rest on the ball's skin to its middle in one life: half the pull times the time squared is the radius.
func _pull_in(p: CPUParticles3D) -> void:
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE_SURFACE
	var pulled := -2.0 * p.emission_sphere_radius / (p.lifetime * p.lifetime)  # tune-ok
	p.radial_accel_min = pulled
	p.radial_accel_max = pulled
	p.initial_velocity_min = 0.0
	p.initial_velocity_max = 0.0
	p.damping_min = 0.0
	p.damping_max = 0.0
	p.gravity = Vector3.ZERO


## The erosion curve as the alpha of a particle colour ramp (1 = whole): each bit breaks on its own clock.
func _erosion_ramp() -> Gradient:
	if layer.runtime_ramp == null:
		var offsets := PackedFloat32Array()
		var colors := PackedColorArray()
		for i in EROSION_STOPS:
			var f := i / float(EROSION_STOPS - 1)
			offsets.append(f)
			colors.append(Color(1, 1, 1, 1.0 - _at(layer.erode_curve, f, 0.0)))
		layer.runtime_ramp = Gradient.new()
		layer.runtime_ramp.offsets = offsets
		layer.runtime_ramp.colors = colors
	return layer.runtime_ramp


## One material per layer and palette, shared by every spawn.
func material() -> ShaderMaterial:
	var made := _fx.cached_material(layer) as ShaderMaterial
	if made != null:
		return made
	var mat := ShaderMaterial.new()
	if layer.kind == SceneFxRampLayer.Kind.BLADE:
		_set_blade(mat)
		_fx.store_material(layer, mat)
		return mat
	mat.shader = ADD_SHADER if layer.additive else MIX_SHADER
	mat.render_priority = layer.draw_order
	mat.set_shader_parameter("shape_tex", layer.texture)
	mat.set_shader_parameter("noise_tex", layer.noise)
	mat.set_shader_parameter("low", _light(layer.tone_low, layer.tone_gain.x))
	mat.set_shader_parameter("mid", _light(layer.tone_mid, layer.tone_gain.y))
	mat.set_shader_parameter("high", _light(layer.tone_high, layer.tone_gain.z))
	mat.set_shader_parameter("soft", layer.soft)
	var pointed := layer.kind == SceneFxRampLayer.Kind.NEEDLE or (layer.kind == SceneFxRampLayer.Kind.BITS and layer.bit_stretch > 0.0)
	var placed := layer.kind == SceneFxRampLayer.Kind.PLATE or layer.kind == SceneFxRampLayer.Kind.TRAIL
	mat.set_shader_parameter("facing", 2 if pointed else (0 if placed else 1))  # tune-ok
	mat.set_shader_parameter("bits", layer.kind == SceneFxRampLayer.Kind.BITS)
	mat.set_shader_parameter("flipbook", Vector2(layer.flipbook))
	mat.set_shader_parameter("pull", layer.pull)
	mat.set_shader_parameter("noise_tiles", layer.noise_tiles)
	mat.set_shader_parameter("by_order", layer.erode_by_order)
	mat.set_shader_parameter("rim", layer.erode_rim)
	mat.set_shader_parameter("waver", layer.waver)
	mat.set_shader_parameter("waver_speed", layer.waver_speed)
	mat.set_shader_parameter("boil", layer.boil)
	mat.set_shader_parameter("floor_fade", layer.floor_fade)
	mat.set_shader_parameter("body_fade", layer.body_fade)
	mat.set_shader_parameter("edge_soft", layer.edge_soft)
	mat.set_shader_parameter("opacity", layer.opacity)
	_fx.store_material(layer, mat)
	return mat


func _set_blade(mat: ShaderMaterial) -> void:
	mat.shader = BLADE_SHADER
	mat.render_priority = layer.draw_order
	mat.set_shader_parameter("noise_tex", layer.noise)
	mat.set_shader_parameter("low", _light(layer.tone_low, layer.tone_gain.x))
	mat.set_shader_parameter("mid", _light(layer.tone_mid, layer.tone_gain.y))
	mat.set_shader_parameter("high", _light(layer.tone_high, layer.tone_gain.z))
	mat.set_shader_parameter("threads", layer.blade_threads)
	mat.set_shader_parameter("edge", layer.blade_edge)
	mat.set_shader_parameter("lead", layer.blade_lead)
	mat.set_shader_parameter("run_in", layer.blade_run_in)
	mat.set_shader_parameter("body", layer.blade_body)
	mat.set_shader_parameter("by_order", layer.erode_by_order)
	mat.set_shader_parameter("opacity", layer.opacity)
	mat.set_shader_parameter("pull", layer.pull)


func _light(role_name: StringName, gain: float) -> Vector3:
	var c := _fx.role(role_name)
	return Vector3(c.r, c.g, c.b) * gain


## The ribbon runs through the places the effect was in during the last `trail_seconds`.
func _draw_trail(local: float) -> void:
	if local <= layer.life:
		_spots.append(_fx.to_global(layer.offset * _k))
		_spot_times.append(local)
	while not _spots.is_empty() and local - _spot_times[0] > layer.trail_seconds:
		_spots.remove_at(0)
		_spot_times.remove_at(0)
	var mesh := (node as MeshInstance3D).mesh as ImmediateMesh
	mesh.clear_surfaces()
	var camera := _fx.get_viewport().get_camera_3d()
	if _spots.size() < 2 or camera == null:  # tune-ok
		return
	var half := layer.size_start * _k * layer.stretch.x * 0.5  # tune-ok
	var oldest := maxf(local - _spot_times[0], TINY)  # the thin end is always at the oldest place, also while it grows
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in _spots.size():
		var along := _spots[mini(i + 1, _spots.size() - 1)] - _spots[maxi(i - 1, 0)]
		var side := along.cross(camera.global_position - _spots[i]).normalized() * half
		var v := (local - _spot_times[i]) / oldest
		mesh.surface_set_uv(Vector2(0.0, v))
		mesh.surface_add_vertex(_spots[i] - side)
		mesh.surface_set_uv(Vector2(1.0, v))
		mesh.surface_add_vertex(_spots[i] + side)
	mesh.surface_end()

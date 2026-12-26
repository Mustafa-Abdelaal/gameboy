class_name SceneFxRamp
extends RefCounted
## One SceneFxRampLayer on screen: SceneFx makes one per layer and calls `step` every frame.

const MIX_SHADER := preload("res://game/battle/scene_fx_ramp.gdshader")
const ADD_SHADER := preload("res://game/battle/scene_fx_ramp_add.gdshader")
const BLADE_SHADER := preload("res://game/battle/blade_ribbon.gdshader")
const CHUNK_SHADER := preload("res://game/battle/fx_chunk.gdshader")
const EROSION_STOPS := 9  # samples of the erosion curve on the particles' colour ramp  # tune-ok
const REDRAW_SLIDE := 0.37  # how far the noise jumps per redraw; any uneven number does  # tune-ok
const TINY := 0.001  # never a zero scale  # tune-ok
const FAR := 30.0  # metres around itself in which a wake is never culled  # tune-ok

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
var debris: FxDebris  # DEBRIS
var _wake: FxWake  # WAKE
var _rng := RandomNumberGenerator.new()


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
		SceneFxRampLayer.Kind.DEBRIS, SceneFxRampLayer.Kind.WAKE:
			_rng.seed = rng.randi()
			node = _many()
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
		elif node is MultiMeshInstance3D:
			_throw()
	if layer.matter != null:
		_tell(&"dim", layer.matter.light_share(_fx.surroundings()))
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
		SceneFxRampLayer.Kind.DEBRIS:
			(node as MultiMeshInstance3D).multimesh.buffer = debris.buffer(local, deg_to_rad(layer.bit_tumble))
			_tell(&"heat", _fx.strength)
			return true
		SceneFxRampLayer.Kind.WAKE:
			if _wake != null:
				(node as MultiMeshInstance3D).multimesh.buffer = _wake.buffer(local)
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
	if layer.churn > 0.0:
		_tell(&"cooling", _at(layer.cooling_curve, f, 0.0))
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
	elif node is MultiMeshInstance3D:
		var mm := (node as MultiMeshInstance3D).multimesh
		for i in mm.instance_count:
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * SceneFx.WARM_SCALE), Vector3.ZERO))
			mm.set_instance_color(i, Color.WHITE)  # tune-ok
	elif node is MeshInstance3D and layer.kind != SceneFxRampLayer.Kind.TRAIL:
		node.scale = Vector3.ONE * SceneFx.WARM_SCALE


## The node of the thrown pieces, or of the puffs behind them.
func _many() -> MultiMeshInstance3D:
	var mi := MultiMeshInstance3D.new()
	if layer.runtime_mesh == null:
		layer.runtime_mesh = FxDebris.mesh_of(layer.chunk) if layer.kind == SceneFxRampLayer.Kind.DEBRIS else QuadMesh.new()
	mi.multimesh = FxDebris.many(layer.runtime_mesh, maxi(roundi(layer.spark_count * _fx.count_scale), 1))
	mi.material_override = material()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if layer.casts_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## The pieces fly now. From here on they are on their own in the world, whatever the effect's place does.
func _throw() -> void:
	node.top_level = true
	node.global_transform = Transform3D(_fx.global_basis.orthonormalized() * Basis.from_scale(Vector3.ONE * _k), _fx.to_global(layer.offset * _k))
	var mi := node as MultiMeshInstance3D
	var many := mi.multimesh
	if layer.kind == SceneFxRampLayer.Kind.DEBRIS:
		var to_hero := node.global_basis.inverse() * (_fx.hero_at - node.global_position) if _fx.hero_at.is_finite() else Vector3.ZERO
		to_hero.y = 0.0
		debris = FxDebris.new(layer, many.instance_count, (_fx.floor_height() - node.global_position.y) / _k, _rng, to_hero)
		many.buffer = debris.buffer(0.0, 0.0)
	else:
		var source := _fx.debris_of(layer.wake_of)
		if source == null:
			return
		_wake = FxWake.new(layer, many.instance_count, source, _rng)
		many.buffer = _wake.buffer(0.0)
	var reach := layer.spark_emit_radius + layer.spark_speed * layer.end_time() + layer.spark_size  # it can't get farther
	mi.custom_aabb = AABB(-Vector3.ONE * reach, Vector3.ONE * 2.0 * reach) if layer.kind == SceneFxRampLayer.Kind.DEBRIS else AABB(-Vector3.ONE * FAR, Vector3.ONE * 2.0 * FAR)  # tune-ok


func _is_ribbon() -> bool:
	return layer.kind == SceneFxRampLayer.Kind.TRAIL or layer.kind == SceneFxRampLayer.Kind.BLADE


## The skeleton has its final pose of this frame: the ribbon's newest slice follows it.
func settle_blade() -> void:
	if _ribbon != null and _started and node.visible:
		_ribbon.settle()
		redraw_blade()


func redraw_blade() -> void:
	var camera := SceneFx.camera_of(_fx)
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
	p.local_coords = layer.rides_along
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
	if layer.kind == SceneFxRampLayer.Kind.DEBRIS and layer.chunk != SceneFxRampLayer.Chunk.SPARK:
		_set_chunk(mat)
		_fx.store_material(layer, mat)
		return mat
	mat.shader = ADD_SHADER if layer.additive else MIX_SHADER
	mat.render_priority = layer.draw_order
	mat.set_shader_parameter("shape_tex", layer.texture)
	mat.set_shader_parameter("noise_tex", layer.noise)
	_set_tones(mat)
	mat.set_shader_parameter("soft", layer.soft)
	var pointed := layer.kind == SceneFxRampLayer.Kind.NEEDLE or layer.kind == SceneFxRampLayer.Kind.DEBRIS or (layer.kind == SceneFxRampLayer.Kind.BITS and layer.bit_stretch > 0.0)
	var placed := layer.kind == SceneFxRampLayer.Kind.PLATE or layer.kind == SceneFxRampLayer.Kind.TRAIL
	mat.set_shader_parameter("facing", 2 if pointed else (0 if placed else 1))  # tune-ok
	mat.set_shader_parameter("bits", layer.kind == SceneFxRampLayer.Kind.BITS or layer.kind == SceneFxRampLayer.Kind.DEBRIS or layer.kind == SceneFxRampLayer.Kind.WAKE)
	mat.set_shader_parameter("sway", layer.sway * _k)
	mat.set_shader_parameter("sway_turns", layer.sway_turns)
	mat.set_shader_parameter("twinkles", layer.twinkles)
	mat.set_shader_parameter("flipbook", Vector2(layer.flipbook))
	mat.set_shader_parameter("pull", layer.pull)
	mat.set_shader_parameter("noise_tiles", layer.noise_tiles)
	mat.set_shader_parameter("by_order", layer.erode_by_order)
	mat.set_shader_parameter("rim", layer.erode_rim)
	mat.set_shader_parameter("waver", layer.waver)
	mat.set_shader_parameter("waver_speed", layer.waver_speed)
	mat.set_shader_parameter("boil", layer.boil)
	if layer.churn > 0.0:
		mat.set_shader_parameter("churn", layer.churn)
		mat.set_shader_parameter("churn_tiles", layer.churn_tiles)
		mat.set_shader_parameter("churn_speed", layer.churn_speed)
		mat.set_shader_parameter("curl", layer.churn_curl)
		mat.set_shader_parameter("ash", _light(layer.tone_ash, layer.ash_gain))
	mat.set_shader_parameter("floor_fade", layer.floor_fade)
	mat.set_shader_parameter("body_fade", layer.body_fade)
	mat.set_shader_parameter("edge_soft", layer.edge_soft)
	mat.set_shader_parameter("opacity", layer.opacity)
	_fx.store_material(layer, mat)
	return mat


## The three tones: the palette's roles, or the colours of the ground the layer is made of.
func _set_tones(mat: ShaderMaterial) -> void:
	var roles := [layer.tone_low, layer.tone_mid, layer.tone_high]
	for i in roles.size():
		var tone := _light(roles[i], layer.tone_gain[i])
		if layer.matter != null:
			var c := layer.matter.tone(i, layer.kind == SceneFxRampLayer.Kind.DEBRIS)
			tone = Vector3(c.r, c.g, c.b) * layer.tone_gain[i]
		mat.set_shader_parameter(["low", "mid", "high"][i], tone)


func _set_chunk(mat: ShaderMaterial) -> void:
	mat.shader = CHUNK_SHADER
	_set_tones(mat)
	mat.set_shader_parameter("edge", layer.hot_edge)
	mat.set_shader_parameter("gloss", layer.gloss)
	mat.set_shader_parameter("glow_through", layer.glow_through)


func _set_blade(mat: ShaderMaterial) -> void:
	mat.shader = BLADE_SHADER
	mat.render_priority = layer.draw_order
	mat.set_shader_parameter("noise_tex", layer.noise)
	_set_tones(mat)
	mat.set_shader_parameter("threads", layer.blade_threads)
	mat.set_shader_parameter("edge", layer.blade_edge)
	mat.set_shader_parameter("lead", layer.blade_lead)
	mat.set_shader_parameter("run_in", layer.blade_run_in)
	mat.set_shader_parameter("body", layer.blade_body)
	mat.set_shader_parameter("soft", layer.blade_soft)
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
	var camera := SceneFx.camera_of(_fx)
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

class_name EffectsPlayer
extends Node3D
## Builds and plays the battle's placeholder visual effects from primitives:
## muzzle flashes, tracers, sparks, slashes, rings, globs, screen flash, camera
## shake and hit-stop. Everything is sized and colored by an EffectStyle
## (content/presentation/styles/*.tres). Presentation only; the battle scene
## calls it while it plays back events.

enum Weight { NORMAL, HEAVY, ULTIMATE }

## True while autoplaying fast: hit-stop is skipped so it stays quick.
var fast := false

var _camera: Camera3D
var _config: BattlePresentationConfig
var _flash_rect: ColorRect
var _shake_power := 0.0
var _shake_left := 0.0
var _shake_total := 0.0
var _stop_value := -1.0
var _restore_scale := 1.0

static var _glow_texture: Texture2D
static var _crescent_texture: Texture2D


func setup(camera: Camera3D, config: BattlePresentationConfig) -> void:
	_camera = camera
	_config = config
	if _flash_rect == null:
		var layer := CanvasLayer.new()
		layer.layer = 5  # tune-ok: above the 3D view, below nothing important  # tune-ok
		add_child(layer)
		_flash_rect = ColorRect.new()
		_flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_flash_rect.color = Color.TRANSPARENT
		layer.add_child(_flash_rect)


func _exit_tree() -> void:
	_end_hit_stop()


func _process(delta: float) -> void:
	if _camera == null:
		return
	if _shake_left > 0.0:
		_shake_left -= delta
		var k := clampf(_shake_left / maxf(_shake_total, 0.001), 0.0, 1.0)  # tune-ok
		_camera.h_offset = randf_range(-1.0, 1.0) * _shake_power * k
		_camera.v_offset = randf_range(-1.0, 1.0) * _shake_power * k
	elif _camera.h_offset != 0.0 or _camera.v_offset != 0.0:
		_camera.h_offset = 0.0
		_camera.v_offset = 0.0


# --- Public ------------------------------------------------------------------

## One hit landing: `from` is the muzzle (or the attacker's chest), `to` the
## target's chest, `feet` the target's feet. Waits for travelling effects (a glob).
func hit(style: EffectStyle, from: Vector3, to: Vector3, feet: Vector3, weight: Weight, crit: bool) -> void:
	if style == null:
		return
	var s := 1.0
	match weight:
		Weight.HEAVY:
			s = style.heavy_scale
		Weight.ULTIMATE:
			s = style.ultimate_scale
	if crit:
		s *= style.crit_scale
	match style.kind:
		EffectStyle.Kind.GUN:
			_flash(from, style.core_color, style.flash_size * s, style.flash_time, style.light_energy * s, style.color)
			_sparks(from, style.color, int(style.spark_count * 0.5), style.spark_speed, style.spark_size, style.spark_time * 0.6, (to - from).normalized(), 25.0)  # tune-ok
			_tracer(style, from, to, s)
			_impact(style, to, s, (from - to).normalized())
		EffectStyle.Kind.SLASH:
			_slash(style, to, s, style.color)
			_impact(style, to, s, Vector3.UP)
		EffectStyle.Kind.BITE:
			_slash(style, to, s * 0.7, style.core_color)  # tune-ok
			_impact(style, to, s * 0.6, Vector3.UP)  # tune-ok
		EffectStyle.Kind.SLAM:
			_flash(to, style.core_color, style.flash_size * s * 1.6, style.flash_time * 1.5, style.light_energy * s, style.color)  # tune-ok
			_impact(style, to, s, Vector3.UP)
			_ring(feet, style.color, style.ring_radius * 0.5 * s, style.ring_time)  # tune-ok
		EffectStyle.Kind.STOMP:
			_ring(feet, style.color, style.ring_radius * s, style.ring_time)
			dust(feet, style.color, style.dust_count)
			_impact(style, to, s * 0.6, Vector3.UP)  # tune-ok
		EffectStyle.Kind.SPIT:
			await _glob(style, from, to)
			_impact(style, to, s, Vector3.UP)
			_flash(to, style.core_color, style.flash_size * s, style.flash_time, style.light_energy * 0.5, style.color)  # tune-ok
	shake(style.shake * s, style.shake_time)
	if crit or weight != Weight.NORMAL:
		hit_stop(style.hitstop_time)


## The big effect when an ultimate starts: screen flash, ring, glow on the caster.
func ultimate(style: EffectStyle, feet: Vector3, chest: Vector3) -> void:
	if style == null:
		return
	var c := style.color
	_flash_screen(Color(c.r, c.g, c.b, style.ult_flash_alpha), style.ult_flash_time)
	_ring(feet, c, style.ult_ring_radius, style.ult_ring_time)
	_flash(chest, style.core_color, style.flash_size * 3.0, style.ult_glow_time, style.light_energy * 2.0, c)  # tune-ok
	_sparks(feet, c, style.spark_count * 3, style.spark_speed * 0.8, style.spark_size, style.ult_glow_time, Vector3.UP, 35.0)  # tune-ok
	shake(style.ult_shake, style.ult_glow_time * 0.5)  # tune-ok


## A puff of dust or smoke.
func dust(at: Vector3, color: Color, count: int) -> void:
	_sparks(at + Vector3.UP * 0.1, color, count, 1.6, 0.18, 0.7, Vector3.UP, 70.0, Vector3(0, 0.3, 0), true)  # tune-ok


func shake(power: float, time: float) -> void:
	if power >= _shake_power * clampf(_shake_left / maxf(_shake_total, 0.001), 0.0, 1.0):  # tune-ok
		_shake_power = power
		_shake_left = time
		_shake_total = time


## Freezes the game for a moment (real time). Skipped while autoplaying.
func hit_stop(seconds: float) -> void:
	if fast or seconds <= 0.0 or _stop_value >= 0.0 or _config == null or not is_inside_tree():
		return
	_restore_scale = Engine.time_scale
	_stop_value = maxf(_restore_scale * _config.hitstop_time_scale, 0.001)  # tune-ok
	Engine.time_scale = _stop_value
	await get_tree().create_timer(seconds, true, false, true).timeout
	_end_hit_stop()


# --- Building blocks ---------------------------------------------------------

func _end_hit_stop() -> void:
	if _stop_value >= 0.0:
		if is_equal_approx(Engine.time_scale, _stop_value):
			Engine.time_scale = _restore_scale
		_stop_value = -1.0


func _mat(color: Color, tex: Texture2D = null, additive := true) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if additive:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = color
	if tex != null:
		m.albedo_texture = tex
	return m


func _add_temp(node: Node3D, at: Vector3, life: float) -> void:
	add_child(node)
	node.global_position = at
	get_tree().create_timer(life, true, false, false).timeout.connect(node.queue_free)


func _fade(mat: StandardMaterial3D, time: float) -> Tween:
	var t := create_tween()
	t.tween_property(mat, "albedo_color:a", 0.0, time)
	return t


func _glow() -> Texture2D:
	if _glow_texture == null:
		var g := Gradient.new()
		g.set_color(0, Color.WHITE)  # tune-ok
		g.set_color(1, Color(1, 1, 1, 0))
		var tex := GradientTexture2D.new()
		tex.gradient = g
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)  # tune-ok
		tex.fill_to = Vector2(1.0, 0.5)  # tune-ok
		tex.width = 64  # tune-ok
		tex.height = 64  # tune-ok
		_glow_texture = tex
	return _glow_texture


func _crescent() -> Texture2D:
	if _crescent_texture == null:
		var n := 96  # tune-ok
		var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		for y in n:
			for x in n:
				var p := Vector2(x, y) / float(n) * 2.0 - Vector2.ONE  # tune-ok
				var outer := p.length()
				var inner := (p - Vector2(0.35, 0.0)).length()  # tune-ok
				var a := 0.0
				if outer < 1.0 and inner > 0.95:  # tune-ok
					a = clampf((1.0 - outer) * 8.0, 0.0, 1.0) * clampf((inner - 0.95) * 8.0, 0.0, 1.0)  # tune-ok
				img.set_pixel(x, y, Color(1, 1, 1, a))
		_crescent_texture = ImageTexture.create_from_image(img)
	return _crescent_texture


## Bright billboard glow that grows a little and fades, plus a short light.
func _flash(at: Vector3, color: Color, size: float, time: float, energy: float, light_color: Color) -> void:
	var quad := MeshInstance3D.new()
	var mesh := QuadMesh.new()
	mesh.size = Vector2.ONE * size
	quad.mesh = mesh
	var mat := _mat(color, _glow())
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	quad.material_override = mat
	_add_temp(quad, at, time + 0.05)  # tune-ok
	var t := create_tween().set_parallel()
	t.tween_property(quad, "scale", Vector3.ONE * 1.6, time)  # tune-ok
	t.tween_property(mat, "albedo_color:a", 0.0, time)
	if energy > 0.0:
		var light := OmniLight3D.new()
		light.light_color = light_color
		light.light_energy = energy
		light.omni_range = size * 6.0 + 1.0  # tune-ok
		_add_temp(light, at, time + 0.05)  # tune-ok
		t.tween_property(light, "light_energy", 0.0, time)


func _sparks(at: Vector3, color: Color, count: int, speed: float, size: float, life: float, dir: Vector3, spread: float, gravity := Vector3(0, -6, 0), soft := false) -> void:  # tune-ok
	if count <= 0:
		return
	var p := CPUParticles3D.new()
	p.emitting = false
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = count
	p.lifetime = life
	p.direction = dir if dir != Vector3.ZERO else Vector3.UP
	p.spread = spread
	p.initial_velocity_min = speed * 0.4  # tune-ok
	p.initial_velocity_max = speed
	p.gravity = gravity
	p.damping_min = speed * 0.5  # tune-ok
	p.damping_max = speed
	var mesh := SphereMesh.new()
	mesh.radius = size
	mesh.height = size * 2.0  # tune-ok
	mesh.radial_segments = 6  # tune-ok
	mesh.rings = 3  # tune-ok
	p.mesh = mesh
	var mat := _mat(Color.WHITE, null, not soft)  # tune-ok
	mat.vertex_color_use_as_albedo = true
	p.material_override = mat
	p.color = color
	var ramp := Gradient.new()
	ramp.set_color(0, Color.WHITE)  # tune-ok
	ramp.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = ramp
	_add_temp(p, at, life + 0.2)  # tune-ok
	p.emitting = true


func _impact(style: EffectStyle, at: Vector3, s: float, dir: Vector3) -> void:
	_flash(at, style.core_color, style.flash_size * s * 0.8, style.flash_time, 0.0, style.color)  # tune-ok
	_sparks(at, style.color, int(style.spark_count * s), style.spark_speed, style.spark_size, style.spark_time, dir, 55.0)  # tune-ok


func _tracer(style: EffectStyle, from: Vector3, to: Vector3, s: float) -> void:
	var length := from.distance_to(to)
	if length < 0.01:  # tune-ok
		return
	var box := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(style.tracer_width * s, style.tracer_width * s, length)
	box.mesh = mesh
	var mat := _mat(style.color)
	box.material_override = mat
	add_child(box)
	box.global_position = (from + to) / 2.0  # tune-ok
	box.look_at(to, Vector3.UP)
	var t := create_tween().set_parallel()
	t.tween_property(mat, "albedo_color:a", 0.0, style.tracer_time)
	t.tween_property(box, "scale:x", 0.1, style.tracer_time)  # tune-ok
	t.tween_property(box, "scale:y", 0.1, style.tracer_time)  # tune-ok
	t.chain().tween_callback(box.queue_free)


func _slash(style: EffectStyle, at: Vector3, s: float, color: Color) -> void:
	var quad := MeshInstance3D.new()
	var mesh := QuadMesh.new()
	mesh.size = Vector2.ONE * style.slash_size * s
	quad.mesh = mesh
	var mat := _mat(color, _crescent())
	mat.albedo_color = color
	quad.material_override = mat
	add_child(quad)
	quad.global_position = at
	if _camera != null:
		quad.look_at(_camera.global_position, Vector3.UP)
	var roll := randf_range(-0.6, 0.6)  # tune-ok
	quad.rotate_object_local(Vector3.FORWARD, roll - 0.9)  # tune-ok
	quad.scale = Vector3(0.5, 0.5, 1.0)  # tune-ok
	var t := create_tween().set_parallel()
	t.tween_property(quad, "scale", Vector3.ONE, style.slash_time * 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)  # tune-ok
	t.tween_property(quad, "rotation:z", quad.rotation.z + 1.6, style.slash_time)  # tune-ok
	t.tween_property(mat, "albedo_color:a", 0.0, style.slash_time).set_delay(style.slash_time * 0.4)  # tune-ok
	t.chain().tween_callback(quad.queue_free)


func _ring(feet: Vector3, color: Color, radius: float, time: float) -> void:
	var ring := MeshInstance3D.new()
	var mesh := TorusMesh.new()
	mesh.inner_radius = 0.88  # tune-ok
	mesh.outer_radius = 1.0
	ring.mesh = mesh
	var mat := _mat(color)
	ring.material_override = mat
	add_child(ring)
	ring.global_position = feet + Vector3.UP * 0.06  # tune-ok
	ring.scale = Vector3(0.2, 0.15, 0.2)  # tune-ok
	var t := create_tween().set_parallel()
	t.tween_property(ring, "scale", Vector3(radius, 0.15, radius), time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)  # tune-ok
	t.tween_property(mat, "albedo_color:a", 0.0, time)
	t.chain().tween_callback(ring.queue_free)


func _glob(style: EffectStyle, from: Vector3, to: Vector3) -> void:
	var ball := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = style.glob_size
	mesh.height = style.glob_size * 2.0  # tune-ok
	ball.mesh = mesh
	ball.material_override = _mat(style.color, null, false)
	add_child(ball)
	ball.global_position = from
	var step := func(k: float) -> void:
		if is_instance_valid(ball):
			ball.global_position = from.lerp(to, k) + Vector3.UP * sin(k * PI) * style.glob_arc_height
	var t := create_tween()
	t.tween_method(step, 0.0, 1.0, style.glob_time)
	await t.finished
	if is_instance_valid(ball):
		ball.queue_free()


func _flash_screen(color: Color, time: float) -> void:
	if _flash_rect == null:
		return
	_flash_rect.color = color
	var t := create_tween()
	t.tween_property(_flash_rect, "color:a", 0.0, time)

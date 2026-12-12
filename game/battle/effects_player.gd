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
var _vfx: VfxConfig
var _cine_rect: ColorRect
var _lines_rect: ColorRect
var _lines_tween: Tween
var _cine_tween: Tween
var _cine_id := 0
var _banner_bar: ColorRect
var _banner_label: Label
var _cam_base := Vector3.ZERO
var _cam_pushed := false
var _marker: Node3D  # the red ring under the hero a boss attack is aimed at
var _auras := {}  # "unit key/status id" -> the looping Node3D on that unit

static var _glow_texture: Texture2D
static var _crescent_texture: Texture2D
static var _textures := {}  # cache of star / ring / arrow textures by name
const OVERLAY_SHADER := preload("res://game/battle/vfx_overlay.gdshader")
const BUBBLE_SHADER := preload("res://game/battle/vfx_bubble.gdshader")


func setup(camera: Camera3D, config: BattlePresentationConfig) -> void:
	_camera = camera
	_config = config
	_vfx = config.vfx  # re-read on every F9 reload
	_cine_id += 1  # drops a cinematic that was still running
	_cam_pushed = false
	_auras.clear()
	_marker = null
	if _cine_tween != null:
		_cine_tween.kill()
	if _lines_tween != null:
		_lines_tween.kill()
	if _flash_rect == null:
		_cine_rect = _make_overlay(4)  # tune-ok
		_lines_rect = _make_overlay(4)  # tune-ok
		var layer := CanvasLayer.new()
		layer.layer = 5  # tune-ok: above the 3D view, below nothing important  # tune-ok
		add_child(layer)
		_flash_rect = ColorRect.new()
		_flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_flash_rect.color = Color.TRANSPARENT
		layer.add_child(_flash_rect)
		var banner_layer := CanvasLayer.new()
		banner_layer.layer = 6  # tune-ok
		add_child(banner_layer)
		_banner_bar = ColorRect.new()
		_banner_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_banner_bar.visible = false
		banner_layer.add_child(_banner_bar)
		_banner_label = Label.new()
		_banner_label.set_anchors_preset(Control.PRESET_FULL_RECT)
		_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_banner_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_banner_bar.add_child(_banner_label)
	_cine_rect.visible = false
	_lines_rect.visible = false
	_banner_bar.visible = false


func _make_overlay(layer_index: int) -> ColorRect:
	var layer := CanvasLayer.new()
	layer.layer = layer_index
	add_child(layer)
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = OVERLAY_SHADER
	rect.material = mat
	rect.visible = false
	layer.add_child(rect)
	return rect


func _exit_tree() -> void:
	_end_hit_stop()
	if _cam_pushed and is_instance_valid(_camera):
		_camera.global_position = _cam_base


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
func hit(style: EffectStyle, from: Vector3, to: Vector3, feet: Vector3, weight: Weight, crit: bool, damage_share := 0.0) -> void:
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
	var gain := 1.0
	if _vfx != null:
		_anime_hit(style, to, s, weight, crit)
		gain += _vfx.shake_damage_gain * minf(damage_share, _vfx.shake_share_cap)
	shake(style.shake * s * gain, style.shake_time)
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
					a = clampf((1.0 - outer) * 24.0, 0.0, 1.0) * clampf((inner - 0.95) * 24.0, 0.0, 1.0)  # tune-ok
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
	t.tween_property(quad, "scale", Vector3.ONE, style.slash_time * 0.5).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)  # tune-ok
	t.tween_property(quad, "rotation:z", quad.rotation.z + 1.6, style.slash_time).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)  # tune-ok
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


# --- Anime look: impacts -----------------------------------------------------

## Star burst, impact ring, a crossing slash, crit flash and speed lines on top of the kind's own effect.
func _anime_hit(style: EffectStyle, to: Vector3, s: float, weight: Weight, crit: bool) -> void:
	var color := _vfx.crit_star_color if crit else style.color
	var core := _vfx.crit_core_color if crit else style.core_color
	var size := style.flash_size * _vfx.star_size * s * (_vfx.crit_star_scale if crit else 1.0)
	var star := _tex_star(_vfx.star_points)
	_pop(to, star, color, size, _vfx.star_time, 0.3)  # tune-ok
	_pop(to, star, core, size * 0.5, _vfx.star_time * 0.8, 0.3)  # tune-ok
	_pop(to, _tex_ring(), style.color, style.flash_size * _vfx.hit_ring_size * s, _vfx.hit_ring_time, 0.15)  # tune-ok
	var big := crit or weight != Weight.NORMAL
	if big and (style.kind == EffectStyle.Kind.SLASH or style.kind == EffectStyle.Kind.BITE):
		_slash(style, to, s * _vfx.cross_slash_scale, style.core_color)
	if crit:
		_flash_screen(Color(_vfx.crit_core_color, _vfx.crit_flash_alpha), _vfx.crit_flash_time)
	if big:
		_lines_pulse(to, color, _vfx.hit_lines_alpha, _vfx.hit_lines_count, _vfx.hit_lines_time)


## Hook for later boss moments: plays the style registered under `effect_id` in the vfx config at `at`.
func play_named_effect(effect_id: StringName, at: Vector3) -> void:
	if _vfx == null or not _vfx.named_effects.has(effect_id):
		return
	var style: EffectStyle = _vfx.named_effects[effect_id]
	hit(style, at, at, at, Weight.HEAVY, false)


## A hard-edged billboard that pops out fast and fades slowly.
func _pop(at: Vector3, tex: Texture2D, color: Color, size: float, time: float, start: float) -> void:
	var quad := MeshInstance3D.new()
	var mesh := QuadMesh.new()
	mesh.size = Vector2.ONE * size
	quad.mesh = mesh
	var mat := _mat(color, tex)
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	quad.material_override = mat
	add_child(quad)
	quad.global_position = at
	quad.scale = Vector3.ONE * start
	var t := create_tween().set_parallel()
	t.tween_property(quad, "scale", Vector3.ONE, time * 0.6).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)  # tune-ok
	t.tween_property(mat, "albedo_color:a", 0.0, time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.chain().tween_callback(quad.queue_free)


func _screen_uv(at: Vector3) -> Vector2:
	return _camera.unproject_position(at) / get_viewport().get_visible_rect().size


func _set_amount(value: float, mat: ShaderMaterial) -> void:
	mat.set_shader_parameter("amount", value)
	mat.set_shader_parameter("t", Time.get_ticks_msec() / 1000.0)  # tune-ok


## Radial speed lines around a world point, fading out.
func _lines_pulse(at: Vector3, color: Color, alpha: float, count: float, time: float) -> void:
	if _lines_rect == null or _camera == null or _camera.is_position_behind(at):
		return
	var mat := _lines_rect.material as ShaderMaterial
	mat.set_shader_parameter("center", _screen_uv(at))
	mat.set_shader_parameter("dim_color", Color(0, 0, 0, 0))  # tune-ok
	mat.set_shader_parameter("line_color", color)
	mat.set_shader_parameter("line_count", count)
	mat.set_shader_parameter("line_alpha", alpha)
	_lines_rect.visible = true
	if _lines_tween != null:
		_lines_tween.kill()
	_lines_tween = create_tween()
	_lines_tween.tween_method(_set_amount.bind(mat), 1.0, 0.0, time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_lines_tween.tween_callback(func() -> void: _lines_rect.visible = false)


# --- Anime look: ultimate cinematic ------------------------------------------

## The ultimate's opening: dim everything but the hero, push the camera in, speed lines,
## a big burst and the hero's name as a banner. Returns when the hold is over; the ease-out
## then runs while the hits start. Skipped (just the old burst) while autoplaying fast.
func ultimate_cinematic(style: EffectStyle, hero_name: String, feet: Vector3, chest: Vector3, tint := Color(0, 0, 0, 0)) -> void:
	if style == null:
		return
	if tint.a > 0.0:  # a boss phase: same cinematic, its own color
		style = style.duplicate()
		style.color = tint
		style.core_color = tint.lightened(0.6)  # tune-ok
	ultimate(style, feet, chest)
	if _vfx == null or fast or _camera == null or not is_inside_tree():
		return
	var behind := chest + (chest - _camera.global_position).normalized() * 0.6  # tune-ok
	var star := _tex_star(_vfx.ult_star_points)
	_pop(behind, star, style.color, _vfx.ult_burst_size, _vfx.ult_burst_time, 0.1)  # tune-ok
	_pop(behind, star, style.core_color, _vfx.ult_burst_size * 0.45, _vfx.ult_burst_time * 0.8, 0.1)  # tune-ok
	_pop(behind, _tex_ring(), style.color, _vfx.ult_burst_size * 1.3, _vfx.ult_burst_time, 0.1)  # tune-ok
	_cine_id += 1
	var id := _cine_id
	if _cine_tween != null:
		_cine_tween.kill()
	var size := get_viewport().get_visible_rect().size
	var mat := _cine_rect.material as ShaderMaterial
	mat.set_shader_parameter("center", _screen_uv(chest))
	mat.set_shader_parameter("dim_color", _vfx.ult_dim_color)
	mat.set_shader_parameter("spot_radius", _vfx.ult_spot_radius)
	mat.set_shader_parameter("spot_soft", _vfx.ult_spot_soft)
	mat.set_shader_parameter("line_color", style.core_color)
	mat.set_shader_parameter("line_count", _vfx.ult_line_count)
	mat.set_shader_parameter("line_alpha", _vfx.ult_line_alpha)
	mat.set_shader_parameter("amount", 0.0)
	_cine_rect.visible = true
	var h := _vfx.ult_banner_height
	var rest := Vector2(-size.x * 0.2, size.y * _vfx.ult_banner_y - h / 2.0)  # tune-ok
	_banner_bar.size = Vector2(size.x * 1.4, h)  # tune-ok
	_banner_bar.pivot_offset = _banner_bar.size / 2.0  # tune-ok
	_banner_bar.rotation_degrees = _vfx.ult_banner_tilt
	_banner_bar.position = rest - Vector2(size.x * 1.6, 0.0)  # tune-ok
	_banner_bar.color = Color(style.color.darkened(0.5), _vfx.ult_banner_bar_alpha)  # tune-ok
	_banner_label.text = hero_name.to_upper()
	_banner_label.add_theme_font_size_override("font_size", _vfx.ult_banner_font_size)
	_banner_label.add_theme_color_override("font_color", _vfx.ult_banner_text_color)
	_banner_label.add_theme_color_override("font_outline_color", style.color.darkened(0.6))  # tune-ok
	_banner_label.add_theme_constant_override("outline_size", _vfx.ult_banner_outline)
	_banner_bar.visible = true
	if not _cam_pushed:
		_cam_base = _camera.global_position
	_cam_pushed = true
	var t := create_tween().set_parallel()
	t.tween_method(_set_amount.bind(mat), 0.0, 1.0, _vfx.ult_in_time).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	t.tween_property(_camera, "global_position", _cam_base.lerp(chest, _vfx.ult_push), _vfx.ult_in_time).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	t.tween_property(_banner_bar, "position", rest, _vfx.ult_in_time).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	_cine_tween = t
	await get_tree().create_timer(_vfx.ult_in_time + _vfx.ult_hold_time, true, false, false).timeout
	if id == _cine_id:
		_cinematic_out(id, size)


func _cinematic_out(id: int, size: Vector2) -> void:
	var mat := _cine_rect.material as ShaderMaterial
	var t := create_tween().set_parallel()
	t.tween_method(_set_amount.bind(mat), 1.0, 0.0, _vfx.ult_out_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(_camera, "global_position", _cam_base, _vfx.ult_out_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(_banner_bar, "position:x", _banner_bar.position.x + size.x * 1.6, _vfx.ult_out_time).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)  # tune-ok
	t.chain().tween_callback(_cinematic_done.bind(id))
	_cine_tween = t


func _cinematic_done(id: int) -> void:
	if id != _cine_id:
		return
	_cine_rect.visible = false
	_banner_bar.visible = false
	_cam_pushed = false


# --- Boss moments --------------------------------------------------------------

## The boss starts charging: a red pulsing aura, a light and rising sparks on it, and a ring on
## the floor under the marked hero. Call again for a new target to move the marker.
func telegraph_start(boss_view: Node3D, boss_key: String, hero_view: Node3D) -> void:
	if _vfx == null:
		return
	if not (_auras.has(boss_key + "/telegraph") and is_instance_valid(_auras[boss_key + "/telegraph"])):
		var local_chest := Vector3.UP * _config.chest_height * boss_view.scale.y
		var aura := Node3D.new()
		var bubble := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = _vfx.telegraph_aura_radius
		mesh.height = _vfx.telegraph_aura_radius * 2.0  # tune-ok
		bubble.mesh = mesh
		var mat := ShaderMaterial.new()
		mat.shader = BUBBLE_SHADER
		mat.set_shader_parameter("color", _vfx.telegraph_color)
		mat.set_shader_parameter("base_alpha", _vfx.telegraph_aura_alpha)
		bubble.material_override = mat
		bubble.position = local_chest
		aura.add_child(bubble)
		var pulse := bubble.create_tween().set_loops()
		pulse.tween_property(mat, "shader_parameter/base_alpha", _vfx.telegraph_aura_alpha + _vfx.telegraph_aura_pulse, _vfx.telegraph_pulse_time * 0.5).set_trans(Tween.TRANS_SINE)  # tune-ok
		pulse.tween_property(mat, "shader_parameter/base_alpha", _vfx.telegraph_aura_alpha, _vfx.telegraph_pulse_time * 0.5).set_trans(Tween.TRANS_SINE)  # tune-ok
		var light := OmniLight3D.new()
		light.light_color = _vfx.telegraph_color
		light.omni_range = _vfx.telegraph_aura_radius * 3.0  # tune-ok
		light.position = local_chest
		aura.add_child(light)
		var lpulse := light.create_tween().set_loops()
		lpulse.tween_property(light, "light_energy", _vfx.telegraph_light_energy, _vfx.telegraph_pulse_time * 0.5).from(0.0).set_trans(Tween.TRANS_SINE)  # tune-ok
		lpulse.tween_property(light, "light_energy", 0.0, _vfx.telegraph_pulse_time * 0.5).set_trans(Tween.TRANS_SINE)  # tune-ok
		var sparks := _quad_particles(_tex_star(4), _vfx.telegraph_color, _vfx.telegraph_sparks, _vfx.telegraph_pulse_time * 1.5, 0.25, Vector3.UP, 2.5, 25.0, Vector3.ZERO, true)  # tune-ok
		sparks.emission_sphere_radius = _vfx.telegraph_aura_radius * 0.6  # tune-ok
		sparks.position = local_chest
		aura.add_child(sparks)
		boss_view.add_child(aura)
		sparks.emitting = true
		_auras[boss_key + "/telegraph"] = aura
		_flash(boss_view.to_global(local_chest), _vfx.telegraph_color, _config.chest_height * 2.0, 0.3, 0.0, _vfx.telegraph_color)  # tune-ok
	_move_marker(hero_view)


func _move_marker(hero_view: Node3D) -> void:
	if _marker != null and is_instance_valid(_marker):
		_marker.queue_free()
	_marker = null
	if hero_view == null or not is_instance_valid(hero_view):
		return
	var quad := _flat_ring(_vfx.telegraph_color, _vfx.telegraph_marker_diameter)
	var mat := quad.material_override as StandardMaterial3D
	quad.position = Vector3.UP * 0.07  # tune-ok
	hero_view.add_child(quad)
	var t := quad.create_tween().set_loops().set_parallel()
	t.tween_property(quad, "scale", Vector3.ONE, _vfx.telegraph_pulse_time).from(Vector3.ONE * 0.6).set_trans(Tween.TRANS_SINE)  # tune-ok
	t.tween_property(mat, "albedo_color:a", 0.25, _vfx.telegraph_pulse_time).from(_vfx.telegraph_marker_alpha).set_trans(Tween.TRANS_QUAD)  # tune-ok
	_marker = quad


## The charge is over (fired, broken or skipped): the aura and the marker go.
func telegraph_clear(boss_key: String) -> void:
	var key := boss_key + "/telegraph"
	if _auras.has(key):
		_drop_aura(_auras[key])
		_auras.erase(key)
	if _marker != null and is_instance_valid(_marker):
		_drop_aura(_marker)
	_marker = null


## The charge aura shatters: shards fly out, a flash, a ring and a shake.
func boss_break(boss_view: Node3D, boss_key: String) -> void:
	if _vfx == null:
		return
	var chest := boss_view.global_position + Vector3.UP * _config.chest_height * boss_view.scale.y
	telegraph_clear(boss_key)
	var shards := _quad_particles(_tex_star(5), _vfx.break_color, _vfx.break_shatter_count, 0.7, _vfx.break_shatter_size, Vector3.UP, _vfx.break_shatter_speed, 180.0, Vector3(0, -9, 0), false)  # tune-ok
	shards.explosiveness = 1.0
	_add_temp(shards, chest, 1.0)  # tune-ok
	shards.emitting = true
	_flash_screen(Color(_vfx.break_color.r, _vfx.break_color.g, _vfx.break_color.b, _vfx.break_flash_alpha), _vfx.break_flash_time)
	_ring(boss_view.global_position, _vfx.telegraph_color, _vfx.telegraph_aura_radius * 1.6, 0.5)  # tune-ok
	play_named_effect(&"boss_break", boss_view.global_position)
	shake(_vfx.break_shake, 0.4)  # tune-ok


# --- Anime look: heal and status effects --------------------------------------

## Green sparkles rising from the healed unit.
func heal(feet: Vector3, chest: Vector3) -> void:
	if _vfx == null:
		return
	var p := _quad_particles(_tex_star(4), _vfx.heal_color, _vfx.heal_count, _vfx.heal_time, _vfx.heal_size, Vector3.UP, _vfx.heal_rise, 25.0, Vector3.ZERO, false)  # tune-ok
	_add_temp(p, feet + Vector3.UP * 0.2, _vfx.heal_time + 0.2)  # tune-ok
	p.emitting = true
	_ring(feet, _vfx.heal_color, _vfx.taunt_ring_radius, _vfx.heal_time * 0.5)  # tune-ok
	_flash(chest, _vfx.heal_color, _config.chest_height, _vfx.heal_time * 0.4, 0.0, _vfx.heal_color)  # tune-ok


## A status landed: a short burst now, and a light looping aura while it lasts.
func status_applied(view: Node3D, unit_key: String, effect: StatusEffect) -> void:
	if _vfx == null or not is_instance_valid(view):
		return
	var feet := view.global_position
	var local_chest := Vector3.UP * _config.chest_height
	var chest := view.to_global(local_chest)
	var key := "%s/%s" % [unit_key, effect.id]
	var had := _auras.has(key) and is_instance_valid(_auras[key])
	var color := _vfx.attack_up_color if effect.good else _vfx.down_color
	var aura: Node3D = null
	if effect is ShieldEffect:
		color = _vfx.shield_color
		_ring(feet, color, _vfx.shield_radius * 2.0, _vfx.shield_pop_time * 2.0)  # tune-ok
		if had:
			shield_hit(unit_key)
		else:
			aura = _make_bubble(local_chest)
	elif effect is DamageOverTimeEffect:
		color = _vfx.bleed_color
		_burst_drips(chest, _vfx.bleed_count)
		if not had:
			aura = _make_drips(local_chest)
	elif effect is StatChangeEffect:
		var change := effect as StatChangeEffect
		var up := change.share >= 0.0
		color = _vfx.down_color
		if up:
			color = _vfx.attack_up_color if change.stat == StatChangeEffect.Stat.ATTACK else _vfx.defense_up_color
		var origin := feet + Vector3.UP * 0.1 if up else chest + Vector3.UP * _config.chest_height * 0.6  # tune-ok
		var arrows := _quad_particles(_tex_arrow(not up), color, _vfx.arrow_count, _vfx.arrow_time, _vfx.arrow_size, Vector3.UP if up else Vector3.DOWN, _vfx.arrow_speed, 8.0, Vector3.ZERO, false)  # tune-ok
		_add_temp(arrows, origin, _vfx.arrow_time + 0.2)  # tune-ok
		arrows.emitting = true
		if not had:
			var loop := _quad_particles(_tex_arrow(not up), color, _vfx.aura_arrow_count, _vfx.aura_arrow_time, _vfx.arrow_size * 0.8, Vector3.UP if up else Vector3.DOWN, _vfx.arrow_speed * 0.6, 8.0, Vector3.ZERO, true)  # tune-ok
			loop.position = Vector3.UP * 0.1 if up else local_chest + Vector3.UP * _config.chest_height * 0.6  # tune-ok
			aura = loop
	elif effect is HealOverTimeEffect:
		color = _vfx.heal_color
		_ring(feet, color, _vfx.taunt_ring_radius, _vfx.heal_time * 0.5)  # tune-ok
	elif effect is StunEffect:
		color = _vfx.down_color
		_pop_flat(feet, color, _vfx.taunt_ring_radius * 2.5, _vfx.taunt_pulse_time * 0.6)  # tune-ok
	elif effect is TauntEffect:
		color = _vfx.taunt_color
		_pop_flat(feet, color, _vfx.taunt_ring_radius * 2.5, _vfx.taunt_pulse_time * 0.6)  # tune-ok
		if not had:
			aura = _make_taunt_ring()
	_flash(chest, Color.WHITE, _config.chest_height, 0.2, 0.0, color)  # tune-ok
	if aura != null:
		view.add_child(aura)
		_auras[key] = aura
		if aura is CPUParticles3D:
			(aura as CPUParticles3D).emitting = true  # only once it is in the tree


## A status ended: its aura shrinks away.
func status_removed(unit_key: String, effect: StatusEffect) -> void:
	var key := "%s/%s" % [unit_key, effect.id]
	if _auras.has(key):
		_drop_aura(_auras[key])
		_auras.erase(key)


## The unit is gone: all its auras go.
func clear_auras(unit_key: String) -> void:
	for key: String in _auras.keys():
		if key.begins_with(unit_key + "/"):
			_drop_aura(_auras[key])
			_auras.erase(key)


func _drop_aura(aura: Node3D) -> void:
	if not is_instance_valid(aura):
		return
	var t := aura.create_tween()
	t.tween_property(aura, "scale", Vector3.ONE * 0.01, 0.15)  # tune-ok
	t.tween_callback(aura.queue_free)


## A shield soaked a hit: the bubble flashes bright and jolts.
func shield_hit(unit_key: String) -> void:
	if _vfx == null:
		return
	for key: String in _auras:
		var aura: Node3D = _auras[key]
		if key.begins_with(unit_key + "/") and is_instance_valid(aura) and aura.has_meta(&"bubble"):
			var mat := (aura as MeshInstance3D).material_override as ShaderMaterial
			mat.set_shader_parameter("flash", _vfx.shield_flash_alpha)
			aura.scale = Vector3.ONE * 1.1  # tune-ok
			var t := aura.create_tween().set_parallel()
			t.tween_property(mat, "shader_parameter/flash", 0.0, _vfx.shield_flash_time).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
			t.tween_property(aura, "scale", Vector3.ONE, _vfx.shield_flash_time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Bleed tick: a red star flash on the unit and a few drips.
func bleed_tick(chest: Vector3) -> void:
	if _vfx == null:
		return
	_pop(chest, _tex_star(_vfx.star_points), _vfx.bleed_color, _vfx.bleed_tick_size, _vfx.bleed_tick_time, 0.3)  # tune-ok
	_burst_drips(chest, _vfx.bleed_count / 2)  # tune-ok
	_flash_screen(Color(_vfx.bleed_color, 0.12), _vfx.bleed_tick_time)  # tune-ok


func _burst_drips(at: Vector3, count: int) -> void:
	var p := _drip_particles(count, false)
	_add_temp(p, at, _vfx.bleed_time + 0.2)  # tune-ok
	p.emitting = true


func _drip_particles(count: int, loop: bool) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.one_shot = not loop
	p.explosiveness = 0.0 if loop else 0.9  # tune-ok
	p.amount = maxi(count, 1)
	p.lifetime = _vfx.bleed_time
	p.direction = Vector3.DOWN
	p.spread = 20.0  # tune-ok
	p.initial_velocity_min = 0.1  # tune-ok
	p.initial_velocity_max = 0.6  # tune-ok
	p.gravity = Vector3(0, -5, 0)  # tune-ok
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.4  # tune-ok
	var mesh := SphereMesh.new()
	mesh.radius = _vfx.bleed_size
	mesh.height = _vfx.bleed_size * 2.0  # tune-ok
	mesh.radial_segments = 6  # tune-ok
	mesh.rings = 3  # tune-ok
	p.mesh = mesh
	var mat := _mat(Color.WHITE, null, false)  # tune-ok
	mat.vertex_color_use_as_albedo = true
	p.material_override = mat
	p.color = _vfx.bleed_color
	return p


func _make_drips(local_chest: Vector3) -> Node3D:
	var p := _drip_particles(maxi(_vfx.bleed_count / 3, 2), true)  # tune-ok
	p.position = local_chest + Vector3.UP * 0.3  # tune-ok
	return p


func _make_bubble(local_chest: Vector3) -> Node3D:
	var bubble := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = _vfx.shield_radius
	mesh.height = _vfx.shield_radius * 2.0  # tune-ok
	mesh.radial_segments = 24  # tune-ok
	mesh.rings = 12  # tune-ok
	bubble.mesh = mesh
	var mat := ShaderMaterial.new()
	mat.shader = BUBBLE_SHADER
	mat.set_shader_parameter("color", _vfx.shield_color)
	mat.set_shader_parameter("base_alpha", _vfx.shield_alpha)
	bubble.material_override = mat
	bubble.position = local_chest
	bubble.set_meta(&"bubble", true)
	bubble.scale = Vector3.ONE * 0.2  # tune-ok
	var pop := bubble.create_tween()
	pop.tween_property(bubble, "scale", Vector3.ONE, _vfx.shield_pop_time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var pulse := bubble.create_tween().set_loops()
	pulse.tween_property(mat, "shader_parameter/base_alpha", _vfx.shield_alpha + _vfx.shield_pulse, _vfx.shield_pulse_time * 0.5).set_trans(Tween.TRANS_SINE)  # tune-ok
	pulse.tween_property(mat, "shader_parameter/base_alpha", _vfx.shield_alpha, _vfx.shield_pulse_time * 0.5).set_trans(Tween.TRANS_SINE)  # tune-ok
	return bubble


## Taunt: a ring on the floor that keeps pulsing outward.
func _make_taunt_ring() -> Node3D:
	var quad := _flat_ring(_vfx.taunt_color, _vfx.taunt_ring_radius * 2.0)  # tune-ok
	var mat := quad.material_override as StandardMaterial3D
	quad.position = Vector3.UP * 0.05  # tune-ok
	var t := quad.create_tween().set_loops()
	t.set_parallel()
	t.tween_property(quad, "scale", Vector3.ONE, _vfx.taunt_pulse_time).from(Vector3.ONE * 0.5).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)  # tune-ok
	t.tween_property(mat, "albedo_color:a", 0.0, _vfx.taunt_pulse_time).from(_vfx.taunt_alpha).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	return quad


func _flat_ring(color: Color, diameter: float) -> MeshInstance3D:
	var quad := MeshInstance3D.new()
	var mesh := QuadMesh.new()
	mesh.size = Vector2.ONE * diameter
	quad.mesh = mesh
	quad.rotation_degrees.x = -90.0  # tune-ok
	quad.material_override = _mat(color, _tex_ring())
	return quad


## A one-off flat ring on the floor (the taunt shout).
func _pop_flat(feet: Vector3, color: Color, diameter: float, time: float) -> void:
	var quad := _flat_ring(color, diameter)
	var mat := quad.material_override as StandardMaterial3D
	add_child(quad)
	quad.global_position = feet + Vector3.UP * 0.05  # tune-ok
	quad.scale = Vector3.ONE * 0.2  # tune-ok
	var t := create_tween().set_parallel()
	t.tween_property(quad, "scale", Vector3.ONE, time).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	t.tween_property(mat, "albedo_color:a", 0.0, time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.chain().tween_callback(quad.queue_free)


## Particles of a textured billboard (sparkles, arrows).
func _quad_particles(tex: Texture2D, color: Color, count: int, life: float, size: float, dir: Vector3, speed: float, spread: float, gravity: Vector3, loop: bool) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.one_shot = not loop
	p.explosiveness = 0.0 if loop else 0.6  # tune-ok
	p.amount = maxi(count, 1)
	p.lifetime = life
	p.direction = dir
	p.spread = spread
	p.initial_velocity_min = speed * 0.6  # tune-ok
	p.initial_velocity_max = speed
	p.gravity = gravity
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.4  # tune-ok
	var mesh := QuadMesh.new()
	mesh.size = Vector2.ONE * size
	p.mesh = mesh
	var mat := _mat(Color.WHITE, tex)  # tune-ok
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.particles_anim_h_frames = 1
	mat.particles_anim_v_frames = 1
	mat.particles_anim_loop = false
	mat.vertex_color_use_as_albedo = true
	p.material_override = mat
	p.color = color
	var ramp := Gradient.new()
	ramp.set_color(0, Color.WHITE)  # tune-ok
	ramp.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = ramp
	return p


# --- Procedural textures -----------------------------------------------------

func _make_tex(key: String, shade: Callable) -> Texture2D:
	if _textures.has(key):
		return _textures[key]
	var n := 128  # tune-ok
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var p := (Vector2(x, y) + Vector2(0.5, 0.5)) / float(n) * 2.0 - Vector2.ONE  # tune-ok
			img.set_pixel(x, y, Color(1, 1, 1, clampf(shade.call(p), 0.0, 1.0)))
	var tex := ImageTexture.create_from_image(img)
	_textures[key] = tex
	return tex


## Hard-edged spiky star with `points` spikes.
func _tex_star(points: int) -> Texture2D:
	return _make_tex("star%d" % points, func(p: Vector2) -> float:
		var edge := 0.16 + 0.84 * pow(absf(cos(atan2(p.y, p.x) * points * 0.5)), 5.0)  # tune-ok
		return (edge - p.length()) * 40.0)  # tune-ok


## Thin hard ring.
func _tex_ring() -> Texture2D:
	return _make_tex("ring", func(p: Vector2) -> float:
		var r := p.length()
		return minf((r - 0.8) * 40.0, (1.0 - r) * 40.0))  # tune-ok


## Up arrow (or down when flipped): a head and a stem.
func _tex_arrow(down: bool) -> Texture2D:
	return _make_tex("arrow_down" if down else "arrow_up", func(q: Vector2) -> float:
		var p := Vector2(q.x, -q.y if down else q.y)
		var head := minf((p.y + 0.95) * 30.0, (( p.y + 0.95) * 0.9 - absf(p.x)) * 30.0) if p.y < 0.0 else -1.0  # tune-ok
		var stem := minf((0.25 - absf(p.x)) * 30.0, minf((p.y + 0.01) * 30.0, (0.9 - p.y) * 30.0))  # tune-ok
		return maxf(head, stem))  # tune-ok

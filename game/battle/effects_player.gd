class_name EffectsPlayer
extends Node3D
## Builds and plays the battle's placeholder visual effects from primitives:
## muzzle flashes, tracers, sparks, slashes, rings, globs, screen flash, camera
## shake and hit-stop. Everything is sized and colored by an EffectStyle
## (content/presentation/styles/*.tres). Presentation only; the battle scene
## calls it while it plays back events.

enum Weight { NORMAL, HEAVY, ULTIMATE }

## True while autoplaying fast: hit-stop is skipped (by the battle) so it stays quick.
var fast := false
## The camera director: every camera move (shake, punch, the ultimate's zoom) goes through it.
## The battle sets it; without one (a test) setup() makes its own.
var director: CameraDirector

var _camera: Camera3D
var _config: BattlePresentationConfig
var _flash_rect: ColorRect
var _flash_tween: Tween
var _open_flashes := 0  # layers of this player's large flash that are still on screen (see _claim_flash)
var _layers_off := false  # an impact frame is showing
var _vfx: VfxConfig
var _cine_rect: ColorRect
var _lines_rect: ColorRect
var _lines_tween: Tween
var _cine_tween: Tween
var _banner_tween: Tween
var _cine_id := 0
var _banner_bar: ColorRect
var _banner_layer: CanvasLayer
var _banner_label: Label
var _banner_fill: ColorRect  # the coloured part of a caption card's bar
var _cine_chest := Vector3.ZERO
var _spread: NumberSpread  # keeps the floating numbers off each other
var number_keep_off: Array[Rect2] = []  # faces and panels the next number must not cover (the battle fills it)
var _game_time := 0.0  # seconds of game time since the battle started (not the wall clock, so captures repeat exactly)
var _num_times: Array[float] = []  # when the last damage numbers started, for staggering
var _marker: Node3D  # the red ring under the hero a boss attack is aimed at
var _auras := {}  # "unit key/status id" -> the looping Node3D on that unit
var _warming := false  # a warm-up copy: everything it spawns is tiny and silent (see warm_up)

var _element_looks := {}  # [shared look, hero palette] -> the tinted copy

static var _glow_texture: Texture2D
static var _crescent_texture: Texture2D
static var _textures := {}  # cache of star / ring / arrow textures by name
## How small a warm-up copy of the player is (invisible, but still drawn so its pipelines compile).
const WARM_SCALE := SceneFx.WARM_SCALE
const WARM_FRAMES := 4  # tune-ok
const OVERLAY_SHADER := preload("res://game/battle/vfx_overlay.gdshader")
const BUBBLE_SHADER := preload("res://game/battle/vfx_bubble.gdshader")
const SHIELD_MARK_SHADER := preload("res://game/battle/vfx_shield_mark.gdshader")
const TRAIL_SHADER := preload("res://game/battle/vfx_trail.gdshader")


func setup(camera: Camera3D, config: BattlePresentationConfig) -> void:
	_camera = camera
	_config = config
	_vfx = config.vfx  # re-read on every F9 reload
	_cine_id += 1  # drops a cinematic that was still running
	if director == null:
		director = CameraDirector.new()
		add_child(director)
		director.setup(camera, config.camera_rig)
	director.zoom = 0.0
	_num_times.clear()
	_spread = null
	_auras.clear()
	_marker = null
	if _cine_tween != null:
		_cine_tween.kill()
	if _banner_tween != null:
		_banner_tween.kill()
	if _lines_tween != null:
		_lines_tween.kill()
	if _flash_rect == null:
		_cine_rect = _make_overlay(4)  # tune-ok
		_lines_rect = _make_overlay(4)  # tune-ok
		var layer := CanvasLayer.new()
		layer.layer = 6  # draw order: the screen flash, over the takeover's wipe (5)  # tune-ok
		add_child(layer)
		_flash_rect = ColorRect.new()
		_flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_flash_rect.color = Color.TRANSPARENT
		layer.add_child(_flash_rect)
		var banner_layer := CanvasLayer.new()
		_banner_layer = banner_layer
		banner_layer.layer = 7  # draw order: the name banner, over the flash  # tune-ok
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
		_banner_fill = ColorRect.new()
		_banner_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_banner_fill.visible = false
		_banner_bar.add_child(_banner_fill)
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


## A quick jolt of the picture (trauma and a small kick along `dir`, the world direction of the
## blow) and a small field-of-view tightening, both by the camera director. Presentation only.
func camera_punch(power: float, dir := Vector3.ZERO) -> void:
	if _camera == null or director == null or _vfx == null or power <= 0.0 or fast or _warming:
		return
	var v := director.to_camera_dir(dir)
	if v == Vector2.ZERO:
		v = Vector2(0.0, -1.0)
	director.add_trauma(power * director.rig.legacy_trauma_scale, v)
	director.fov_kick(-_vfx.punch_fov * clampf(power / maxf(_vfx.crit_punch, 0.001), 0.0, 1.0), _vfx.punch_time)  # tune-ok


# --- Public ------------------------------------------------------------------

## One hit landing: `from` is the muzzle (or the attacker's chest), `to` the
## target's chest, `feet` the target's feet. Waits for travelling effects (a glob).
## `with_shake` false leaves the camera shake to a `shake` cue of a move timeline. `with_flash` false drops a
## crit's screen flash: the hit asks for an impact frame instead.
func hit(style: EffectStyle, from: Vector3, to: Vector3, feet: Vector3, weight: Weight, crit: bool, damage_share := 0.0, with_shake := true, with_flash := true, size := 1.0) -> void:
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
	var weight_scale := s  # the shake keeps the blow's weight when `size` shrinks what is drawn
	s *= size
	if style.scene_only:
		_hit_scene(style, to, s)
		if with_shake:
			shake(style.shake * weight_scale)
		return
	var away := to - from  # the way the blow travels: sparks and shards fly this way
	away = away.normalized() if away.length() > 0.01 else Vector3.UP  # tune-ok
	match style.kind:
		EffectStyle.Kind.GUN:
			_flash(from, style.core_color, style.flash_size * s, style.flash_time, style.light_energy * s, style.color)
			_muzzle_flare(style, from, away, s)
			_sparks(from, style.color, int(style.spark_count * 0.5), style.spark_speed, style.spark_size, style.spark_time * 0.6, away, 25.0)  # tune-ok
			_tracer(style, from, to, s)
			_impact(style, to, s, -away)
		EffectStyle.Kind.SLASH:
			_slash(style, to, s, style.color)
			_trail(style, to, s, style.color)
			_impact(style, to, s, away)
		EffectStyle.Kind.BITE:
			_slash(style, to, s * 0.7, style.core_color)  # tune-ok
			_trail(style, to, s * 0.7, style.core_color)  # tune-ok
			_impact(style, to, s * 0.6, away)  # tune-ok
		EffectStyle.Kind.SLAM:
			_flash(to, style.core_color, style.flash_size * s * 1.6, style.flash_time * 1.5, style.light_energy * s, style.color)  # tune-ok
			_impact(style, to, s, away)
			_ring(feet, style.color, style.ring_radius * 0.5 * s, style.ring_time)  # tune-ok
		EffectStyle.Kind.STOMP:
			_ring(feet, style.color, style.ring_radius * s, style.ring_time)
			dust(feet, style.color, style.dust_count)
			_impact(style, to, s * 0.6, Vector3.UP)  # tune-ok
		EffectStyle.Kind.SPIT:
			await _glob(style, from, to)
			_impact(style, to, s, away)
			_flash(to, style.core_color, style.flash_size * s, style.flash_time, style.light_energy * 0.5, style.color)  # tune-ok
	_hit_scene(style, to, s)
	var gain := 1.0
	if _vfx != null:
		_anime_hit(style, to, s, weight, crit, away, with_shake, with_flash, size)
		gain += _vfx.shake_damage_gain * minf(damage_share, _vfx.shake_share_cap)
	if with_shake:
		shake(style.shake * weight_scale * gain)


## The style's own effect scene, if it has one, at `to`; `s` is the hit's size.
func _hit_scene(style: EffectStyle, to: Vector3, s: float) -> void:
	if style.hit_scene == null:
		return
	var fx := style.hit_scene.instantiate() as Node3D
	if fx == null:
		return
	if "size_scale" in fx:
		fx.size_scale = style.hit_scene_scale * s
	if "strength" in fx and not SaveStore.flashes_on():
		fx.strength = _soft_strength()  # flashes off: dim every layer of the skin's own effect, per spawn
	if _warming and "warming" in fx:
		fx.warming = true
	add_child(fx)
	fx.global_position = to


## A shared element effect (ElementFxLook) in a hero's colours, standing at `at`. Each pair of look and
## palette gets its own copy once, so the layers' shared materials keep their colour.
func element_burst(look: SceneFxLook, palette: SceneFxPalette, at: Vector3, size := 1.0) -> void:
	if look == null or palette == null:
		return
	var key := [look, palette]
	if not _element_looks.has(key):
		var tinted := look.duplicate() as SceneFxLook
		tinted.palette = palette
		var layers: Array[SceneFxLayer] = []
		for layer in look.layers:
			layers.append(layer.duplicate() as SceneFxLayer)
		tinted.layers = layers
		_element_looks[key] = tinted
	var node := SceneFx.new()
	node.look = _element_looks[key]
	node.size_scale = size * _view_scale(at)
	if not SaveStore.flashes_on():
		node.strength = _soft_strength()
	add_child(node)
	node.global_position = at


## The big effect when an ultimate starts: screen flash, ring, glow on the caster.
func ultimate(style: EffectStyle, feet: Vector3, chest: Vector3) -> void:
	if style == null:
		return
	var c := style.color
	_flash_screen(Color(c.r, c.g, c.b, style.ult_flash_alpha), style.ult_flash_time)
	_ring(feet, c, style.ult_ring_radius, style.ult_ring_time)
	_flash(chest, style.core_color, style.flash_size * 3.0, style.ult_glow_time, style.light_energy * 2.0, c)  # tune-ok
	_sparks(feet, c, style.spark_count * 3, style.spark_speed * 0.8, style.spark_size, style.ult_glow_time, Vector3.UP, 35.0)  # tune-ok
	shake(style.ult_shake)


## A puff of dust or smoke.
func dust(at: Vector3, color: Color, count: int) -> void:
	_sparks(at + Vector3.UP * 0.1, color, count, 1.6, 0.18, 0.7, Vector3.UP, 70.0, Vector3(0, 0.3, 0), true)  # tune-ok


## A hit effect's own shake (the old path); the tier shakes of a timeline go to the director directly.
func shake(power: float) -> void:
	if _warming:
		return
	if director != null and director.rig != null:
		director.add_trauma(power * director.rig.legacy_trauma_scale)


## Plays every style's hit once, tiny and silent, a few metres in front of the camera, so each shader
## pipeline the hits need is compiled during battle setup and not on the first real hit. Pipelines
## only compile for things that are really drawn, so the pieces sit inside the camera's view at
## 0.001 scale. A scaled-down copy of this player does the playing (no shake, no screen flash, lights
## at energy 0, speed lines at alpha 0) and is freed a few frames later. Normal hits and a heavy
## crit are both played, so every piece (rings, cross slash, shards) is covered.
func warm_up(styles: Array) -> void:
	if _camera == null or _config == null or not is_inside_tree() or styles.is_empty():
		return
	var w := EffectsPlayer.new()
	w._warming = true
	w.director = director
	w.fast = true
	add_child(w)
	w.scale = Vector3.ONE * WARM_SCALE
	w.setup(_camera, _config)
	var basis := _camera.global_basis
	var to := _camera.global_position - basis.z * 6.0 + basis.x * 0.5  # a few metres ahead  # tune-ok
	var from := to - basis.x * 1.0  # tune-ok
	var feet := to - basis.y * 0.8  # tune-ok
	for style in styles:
		if style == null:
			continue
		w.hit(style, from, to, feet, Weight.NORMAL, false, 0.0, false)
		w.hit(style, from, to, feet, Weight.HEAVY, true, 0.0, false)
	for i in WARM_FRAMES:
		await get_tree().process_frame
	if is_instance_valid(w):
		w.queue_free()


# --- Building blocks ---------------------------------------------------------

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
	_effect_tween(node, life).tween_callback(node.queue_free).set_delay(life)


## A tween of the effect `node` itself, so both hang still while time is stopped (WorldStop). `life` = its seconds.
func _effect_tween(node: Node3D, life: float) -> Tween:
	node.set_meta(WorldStop.LIFE, life)
	return node.create_tween()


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
	if not SaveStore.flashes_on():
		color.a *= _soft_strength()
		energy *= _soft_strength()
	var quad := MeshInstance3D.new()
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mesh := QuadMesh.new()
	mesh.size = Vector2.ONE * size
	if _warming:  # this billboard drops the node's scale, so the mesh itself has to be tiny
		mesh.size *= WARM_SCALE
	quad.mesh = mesh
	var mat := _mat(color, _glow())
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	quad.material_override = mat
	_add_temp(quad, at, time + 0.05)  # tune-ok
	var t := _effect_tween(quad, time).set_parallel()
	t.tween_property(quad, "scale", Vector3.ONE * 1.6, time)  # tune-ok
	t.tween_property(mat, "albedo_color:a", 0.0, time)
	if energy > 0.0:
		var light := OmniLight3D.new()
		light.light_color = light_color
		light.light_energy = 0.0 if _warming else energy
		light.omni_range = size * 6.0 + 1.0  # tune-ok
		_add_temp(light, at, time + 0.05)  # tune-ok
		t.tween_property(light, "light_energy", 0.0, time)


func _sparks(at: Vector3, color: Color, count: int, speed: float, size: float, life: float, dir: Vector3, spread: float, gravity := Vector3(0, -6, 0), soft := false) -> void:  # tune-ok
	if count <= 0:
		return
	var p := CPUParticles3D.new()
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emitting = false
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = count
	if _warming:  # world-space particles ignore the player's scale, so shrink the particles themselves
		p.scale_amount_min = WARM_SCALE
		p.scale_amount_max = WARM_SCALE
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
	if from.distance_to(to) < 0.01:  # tune-ok
		return
	var line := PackedVector3Array()
	for i in 8:  # tune-ok
		line.append(from.lerp(to, float(i) / 7.0))  # tune-ok
	var width := style.tracer_width * s
	var time := style.tracer_time * 2.0  # tune-ok
	if _vfx != null:
		_ribbon(line, width * _vfx.tracer_glow_mult, style.color, style.color, time, 0.5)  # tune-ok
	_ribbon(line, width, style.core_color, style.core_color, time, 0.6)  # tune-ok


## The star flare at the muzzle when a gun fires: a spiky pop pointing along the shot.
func _muzzle_flare(style: EffectStyle, from: Vector3, away: Vector3, s: float) -> void:
	if _vfx == null:
		return
	var size := style.flash_size * _vfx.muzzle_flare_size * s * 2.0  # tune-ok
	_pop(from, _tex_star(4), style.color, size, _vfx.muzzle_flare_time, 0.3)  # tune-ok
	_pop(from, _tex_star(4), style.core_color, size * 0.5, _vfx.muzzle_flare_time * 0.8, 0.3)  # tune-ok
	_pop(from + away * size * 0.3, _glow(), style.core_color, size * 0.6, _vfx.muzzle_flare_time, 0.4)  # tune-ok


## A camera-facing ribbon along `points` whose bright head sweeps from the first point to the last
## while the tail fades. Used by weapon trails and tracers.
func _ribbon(points: PackedVector3Array, width: float, color: Color, core: Color, time: float, tail: float) -> void:
	var n := points.size()
	if n < 2 or _camera == null or not is_inside_tree():  # tune-ok
		return
	if _warming:  # tiny, and squeezed toward its first point: the player itself is scaled down, to_local scales points back up
		width *= WARM_SCALE
		points = points.duplicate()
		for i in n:
			points[i] = points[0] + (points[i] - points[0]) * WARM_SCALE
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var cam := _camera.global_position
	for i in n:
		var tangent := (points[mini(i + 1, n - 1)] - points[maxi(i - 1, 0)]).normalized()
		var side := tangent.cross((cam - points[i]).normalized()).normalized()
		var k := float(i) / float(n - 1)
		var w := width * 0.5 * (0.15 + 0.85 * pow(sin(k * PI), 0.6))  # tune-ok
		verts.append(to_local(points[i] - side * w))
		verts.append(to_local(points[i] + side * w))
		uvs.append(Vector2(k, 0.0))
		uvs.append(Vector2(k, 1.0))
		if i < n - 1:
			var o := i * 2  # tune-ok
			idx.append_array(PackedInt32Array([o, o + 1, o + 2, o + 1, o + 3, o + 2]))  # tune-ok
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = TRAIL_SHADER
	mat.set_shader_parameter("color", color)
	mat.set_shader_parameter("core_color", core)
	mat.set_shader_parameter("tail", tail)
	mat.set_shader_parameter("progress", 0.0)
	node.material_override = mat
	add_child(node)
	var t := _effect_tween(node, time)
	t.tween_property(mat, "shader_parameter/progress", 1.0 + tail, time)
	t.tween_callback(node.queue_free)


## A curved swipe across the target, in the screen plane, for melee hits.
func _trail(style: EffectStyle, at: Vector3, s: float, color: Color) -> void:
	if _vfx == null or _camera == null:
		return
	var half := _vfx.trail_radius * style.slash_size * s
	var tilt := deg_to_rad(randf_range(0.5, 1.0) * _vfx.trail_tilt_degrees) * (1.0 if randf() < 0.5 else -1.0)  # tune-ok
	var right := _camera.global_basis.x.rotated(_camera.global_basis.z, tilt)
	var up := _camera.global_basis.y.rotated(_camera.global_basis.z, tilt)
	var toward := (_camera.global_position - at).normalized() * 0.25  # tune-ok
	var line := PackedVector3Array()
	var n := maxi(_vfx.trail_points, 4)  # tune-ok
	for i in n:
		var k := float(i) / float(n - 1)
		var x := (k - 0.5) * 2.0 * half  # tune-ok
		var y := -sin(k * PI) * half * 0.45 + half * 0.2  # tune-ok
		line.append(at + right * x + up * y + toward)
	_ribbon(line, _vfx.trail_width * s, color, style.core_color, _vfx.trail_time, _vfx.trail_tail)


func _slash(style: EffectStyle, at: Vector3, s: float, color: Color) -> void:
	var quad := MeshInstance3D.new()
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
	var t := _effect_tween(quad, style.slash_time).set_parallel()
	t.tween_property(quad, "scale", Vector3.ONE, style.slash_time * 0.5).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)  # tune-ok
	t.tween_property(quad, "rotation:z", quad.rotation.z + 1.6, style.slash_time).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)  # tune-ok
	t.tween_property(mat, "albedo_color:a", 0.0, style.slash_time).set_delay(style.slash_time * 0.4)  # tune-ok
	t.chain().tween_callback(quad.queue_free)


func _ring(feet: Vector3, color: Color, radius: float, time: float) -> void:
	var ring := MeshInstance3D.new()
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mesh := TorusMesh.new()
	mesh.inner_radius = 0.88  # tune-ok
	mesh.outer_radius = 1.0
	ring.mesh = mesh
	var mat := _mat(color)
	ring.material_override = mat
	add_child(ring)
	ring.global_position = feet + Vector3.UP * 0.06  # tune-ok
	ring.scale = Vector3(0.2, 0.15, 0.2)  # tune-ok
	var t := _effect_tween(ring, time).set_parallel()
	t.tween_property(ring, "scale", Vector3(radius, 0.15, radius), time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)  # tune-ok
	t.tween_property(mat, "albedo_color:a", 0.0, time)
	t.chain().tween_callback(ring.queue_free)


func _glob(style: EffectStyle, from: Vector3, to: Vector3) -> void:
	var ball := MeshInstance3D.new()
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
	t.tween_method(step, 0.0, 1.0, 0.01 if _warming else style.glob_time)  # tune-ok
	await t.finished
	if is_instance_valid(ball):
		ball.queue_free()


## Asks FlashLimiter for a large flash that is on screen for `seconds` of game time. False: don't show it.
## Everything asked for in the same frame is one flash, and it ends with its longest layer.
## `finisher` = an ultimate's last hit, which may use the room FlashLimiter keeps for it.
func _claim_flash(seconds: float, finisher := false) -> bool:
	if _warming or _layers_off or not SaveStore.flashes_on():
		return false
	if not FlashLimiter.begin(self, _config.feedback.flash_min_gap if _config != null and _config.feedback != null else 0.0, finisher):
		return false
	_open_flashes += 1
	create_tween().tween_callback(_flash_layer_over).set_delay(seconds)
	return true


func _flash_layer_over() -> void:
	_open_flashes -= 1
	if _open_flashes == 0:
		FlashLimiter.end(self)


func _exit_tree() -> void:
	FlashLimiter.end(self)


## What is left of a bright effect when flashes are switched off, or of a big burst the limiter refused.
func _soft_strength() -> float:
	return FlashLimiter.soft(_config.feedback.flash_off_strength if _config != null and _config.feedback != null else 0.0)


func _flash_screen(color: Color, time: float) -> void:
	if _flash_rect == null or not _claim_flash(time):
		return
	_flash_rect.color = color
	_flash_tween = create_tween()
	_flash_tween.tween_property(_flash_rect, "color:a", 0.0, time)


## The white-gold flash of an ultimate's last hit (a `finisher` cue), instead of the impact frame. Like every
## large flash it asks FlashLimiter first; refused, or with flashes switched off, nothing is shown.
func finisher_flash() -> void:
	var look: BodyCueConfig = _config.body_cues if _config != null else null
	if _flash_rect == null or look == null:
		return
	var hold := float(look.finisher_hold_frames) / FeedbackLibrary.FPS
	var fade := float(look.finisher_fade_frames) / FeedbackLibrary.FPS
	if not _claim_flash(hold + fade, true):
		return
	if _flash_tween != null:
		_flash_tween.kill()
	_flash_rect.color = look.finisher_white
	_flash_tween = create_tween()
	_flash_tween.tween_property(_flash_rect, "color", look.finisher_gold, hold)
	_flash_tween.tween_property(_flash_rect, "color:a", 0.0, fade)


## An impact frame takes the whole screen: the dim and the speed lines hide until it ends.
func set_screen_layers_off(off: bool) -> void:
	_layers_off = off
	if _flash_rect == null:
		return
	if off:
		if _flash_tween != null:
			_flash_tween.kill()
		_flash_rect.color.a = 0.0
	for rect: ColorRect in [_cine_rect, _lines_rect]:
		(rect.get_parent() as CanvasLayer).visible = not off


# --- Anime look: impacts -----------------------------------------------------

## Layered impact on top of the kind's own effect: bright core, spiky star, shock ring facing the
## camera, shards thrown along `away`, speed lines, and for a crit a color-shifted burst, flash and
## camera punch. Light, heavy (or ultimate) and crit hits get more of each.
func _anime_hit(style: EffectStyle, to: Vector3, s: float, weight: Weight, crit: bool, away: Vector3, with_punch := true, with_flash := true, size_share := 1.0) -> void:
	var color := _vfx.crit_star_color if crit else style.color
	var core := _vfx.crit_core_color if crit else style.core_color
	var k := _view_scale(to)
	var size := style.flash_size * _vfx.star_size * s * k * (_vfx.crit_star_scale if crit else 1.0)
	var big := crit or weight != Weight.NORMAL
	var shards := _vfx.hit_shards_crit if crit else (_vfx.hit_shards_heavy if big else _vfx.hit_shards_light)
	var star := _tex_star(_vfx.star_points)
	# A crit's big star and rings are a burst: they ask the flash limiter like the ultimate's. A hit that wants an
	# impact frame (`with_flash` false) leaves the budget to it, so its burst is dim. Refused: drawn dim, not removed.
	# The glow under the star is part of the burst (a big hit makes it several metres wide), so it follows the same answer.
	var soft := crit and not (with_flash and _claim_flash(maxf(_vfx.star_time, _vfx.hit_ring_time * 1.5)))  # tune-ok
	_pop(to, _glow(), core, style.flash_size * _vfx.core_flash_size * s * k * 2.0, _vfx.core_flash_time, 0.2, soft)  # tune-ok
	_pop(to, star, color, size, _vfx.star_time, 0.3, soft)  # tune-ok
	_pop(to, star, core, size * 0.5, _vfx.star_time * 0.8, 0.3, soft)  # tune-ok
	_pop(to, _tex_ring(), color if crit else style.color, style.flash_size * _vfx.hit_ring_size * s * k, _vfx.hit_ring_time, 0.1, soft)  # tune-ok
	if big:
		_pop(to, _tex_ring(), core, style.flash_size * _vfx.hit_ring_size * s * k * 1.5, _vfx.hit_ring_time * 1.5, 0.1, soft)  # tune-ok
	_shards(to, away, core.lerp(color, 0.5), shards, s)  # tune-ok
	if big and (style.kind == EffectStyle.Kind.SLASH or style.kind == EffectStyle.Kind.BITE):
		_slash(style, to, s * _vfx.cross_slash_scale, style.core_color)
	# The punch (shake + field-of-view kick) is the old path: a timeline's shake cue owns the shake.
	if crit:
		if with_flash:
			_flash_screen(Color(_vfx.crit_core_color, _vfx.crit_flash_alpha * size_share), _vfx.crit_flash_time)
		if with_punch:
			camera_punch(_vfx.crit_punch, away)
	elif big and with_punch:
		camera_punch(_vfx.heavy_punch, away)
	if big or shards > 0:
		_lines_pulse(to, color, _vfx.hit_lines_alpha * (1.0 if big else 0.5) * size_share, _vfx.hit_lines_count, _vfx.hit_lines_time)  # tune-ok


## Billboards for far targets are scaled up so they read from the HSR camera's distance.
func _view_scale(at: Vector3) -> float:
	if _camera == null or _vfx == null or _vfx.view_ref_distance <= 0.0:
		return 1.0
	return clampf(_camera.global_position.distance_to(at) / _vfx.view_ref_distance, 1.0, _vfx.view_scale_max)


## Thin glowing streaks that fly out along `dir` and shrink away.
func _shards(at: Vector3, dir: Vector3, color: Color, count: int, s: float, spread := 38.0, speed_mult := 1.0, gravity := Vector3(0, -5, 0)) -> void:  # tune-ok
	if count <= 0 or _vfx == null:
		return
	var p := CPUParticles3D.new()
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emitting = false
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = count
	if _warming:  # world-space particles ignore the player's scale, so shrink the particles themselves
		p.scale_amount_min = WARM_SCALE
		p.scale_amount_max = WARM_SCALE
	p.lifetime = _vfx.shard_time
	p.direction = dir if dir != Vector3.ZERO else Vector3.UP
	p.spread = spread
	p.initial_velocity_min = _vfx.shard_speed * s * speed_mult * 0.45  # tune-ok
	p.initial_velocity_max = _vfx.shard_speed * s * speed_mult
	p.damping_min = _vfx.shard_speed * 0.5  # tune-ok
	p.damping_max = _vfx.shard_speed
	p.gravity = gravity
	p.particle_flag_align_y = true
	var mesh := BoxMesh.new()
	mesh.size = Vector3(_vfx.shard_width, _vfx.shard_length * s, _vfx.shard_width)
	p.mesh = mesh
	var mat := _mat(Color.WHITE)  # tune-ok
	mat.vertex_color_use_as_albedo = true
	p.material_override = mat
	p.color = color
	var shrink := Curve.new()
	shrink.add_point(Vector2(0.0, 1.0))
	shrink.add_point(Vector2(1.0, 0.1))  # tune-ok
	p.scale_amount_curve = shrink
	var ramp := Gradient.new()
	ramp.set_color(0, Color.WHITE)  # tune-ok
	ramp.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = ramp
	_add_temp(p, at, _vfx.shard_time + 0.2)  # tune-ok
	p.emitting = true


## Hook for later boss moments: plays the style registered under `effect_id` in the vfx config at `at`.
func play_named_effect(effect_id: StringName, at: Vector3) -> void:
	if _vfx == null or not _vfx.named_effects.has(effect_id):
		return
	var style: EffectStyle = _vfx.named_effects[effect_id]
	hit(style, at, at, at, Weight.HEAVY, false)


## A hard-edged billboard that pops out fast and fades slowly. `soft` = a big burst the flash limiter refused.
## With flashes switched off every pop is as soft, so the hit can still be read.
func _pop(at: Vector3, tex: Texture2D, color: Color, size: float, time: float, start: float, soft := false) -> void:
	if soft or not SaveStore.flashes_on():
		color.a *= _soft_strength()
	var quad := MeshInstance3D.new()
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
	var t := _effect_tween(quad, time).set_parallel()
	t.tween_property(quad, "scale", Vector3.ONE, time * 0.6).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)  # tune-ok
	t.tween_property(mat, "albedo_color:a", 0.0, time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.chain().tween_callback(quad.queue_free)


func _process(delta: float) -> void:
	_game_time += delta
	if _banner_layer != null:  # a splash card with its own title is not covered by the name bar
		_banner_layer.visible = get_tree().get_nodes_in_group(SplashCard.TITLED_GROUP).is_empty()


func _screen_uv(at: Vector3) -> Vector2:
	return _camera.unproject_position(at) / get_viewport().get_visible_rect().size


func _set_amount(value: float, mat: ShaderMaterial) -> void:
	mat.set_shader_parameter("amount", value)
	mat.set_shader_parameter("t", _game_time)


## Radial speed lines around a world point, fading out. None when the player switched flashes off.
func _lines_pulse(at: Vector3, color: Color, alpha: float, count: float, time: float) -> void:
	if not SaveStore.flashes_on() or _lines_rect == null or _camera == null or _camera.is_position_behind(at):
		return
	var mat := _lines_rect.material as ShaderMaterial
	mat.set_shader_parameter("center", _screen_uv(at))
	mat.set_shader_parameter("dim_color", Color(0, 0, 0, 0))  # tune-ok
	mat.set_shader_parameter("line_color", color)
	mat.set_shader_parameter("line_count", count)
	mat.set_shader_parameter("line_alpha", 0.0 if _warming else alpha)
	_lines_rect.visible = true
	if _lines_tween != null:
		_lines_tween.kill()
	_lines_tween = create_tween()
	_lines_tween.tween_method(_set_amount.bind(mat), 1.0, 0.0, time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_lines_tween.tween_callback(func() -> void: _lines_rect.visible = false)


# --- Anime look: ultimate cinematic ------------------------------------------

## The whole ultimate opening in one call, for the boss phase and the `--vfx=ult` preview (a hero's
## ultimate plays the same pieces from the cues of `ultimate_template.tres`): the hero charges
## (`ult_charge`), a freeze-frame flash on release (`ult_burst`), then the screen dims around the
## hero with colored radial lines and the field of view zooms (`ult_overlay_in`) while the name
## sweeps in as a banner (`ult_banner_in`). Returns when the hold is over; the ease-out then runs.
## Only the field of view moves, never the camera, so it works with the behind-the-hero camera and
## its glides. Just the old burst while autoplaying fast.
func ultimate_cinematic(style: EffectStyle, hero_name: String, feet: Vector3, chest: Vector3, tint := Color(0, 0, 0, 0), view: CombatantView = null) -> void:
	if style == null:
		return
	if tint.a > 0.0:  # a boss phase: same cinematic, its own color
		style = style.duplicate()
		style.color = tint
		style.core_color = tint.lightened(0.6)  # tune-ok
	if _vfx == null or fast or _camera == null or not is_inside_tree():
		ultimate(style, feet, chest)
		return
	_cine_id += 1
	var id := _cine_id
	if _cine_tween != null:
		_cine_tween.kill()
	if _vfx.ult_charge_time > 0.0:
		ult_charge(style, feet, chest)
		await get_tree().create_timer(_vfx.ult_charge_time, true, false, false).timeout
		if id != _cine_id:
			return
	ult_burst(style, feet, chest, view)
	ult_overlay_in(style, chest)
	ult_banner_in(style, hero_name)
	id = _cine_id
	await get_tree().create_timer(_vfx.ult_in_time + _vfx.ult_hold_time, true, false, false).timeout
	if id == _cine_id:
		ult_overlay_out()
		ult_banner_out()


## The release: a white freeze flash, the hero's body held for the ultimate's hit-stop, the burst
## (`ultimate`) and four pops behind the hero. The big flash asks the flash limiter for room.
func ult_burst(style: EffectStyle, feet: Vector3, chest: Vector3, view: CombatantView = null) -> void:
	if style == null:
		return
	if _vfx == null or fast or _camera == null or not is_inside_tree():
		ultimate(style, feet, chest)
		return
	var soft := not _claim_flash(_vfx.ult_burst_time * 1.3)  # the burst's slowest ring  # tune-ok
	_flash_screen(Color(1, 1, 1, _vfx.ult_freeze_flash_alpha), _vfx.ult_freeze_flash_time)
	if view != null and _config != null and _config.feedback != null:
		view.freeze_body(_config.feedback.hitstop_seconds(FeedbackLibrary.Tier.ULTIMATE))
	ultimate(style, feet, chest)
	var behind := chest + (chest - _camera.global_position).normalized() * 0.6  # tune-ok
	var star := _tex_star(_vfx.ult_star_points)
	_pop(behind, star, style.color, _vfx.ult_burst_size, _vfx.ult_burst_time, 0.1, soft)  # tune-ok
	_pop(behind, star, style.core_color, _vfx.ult_burst_size * 0.45, _vfx.ult_burst_time * 0.8, 0.1, soft)  # tune-ok
	_pop(behind, _tex_ring(), style.color, _vfx.ult_burst_size * 1.3, _vfx.ult_burst_time, 0.1, soft)  # tune-ok
	_pop(behind, _tex_ring(), style.core_color, _vfx.ult_burst_size * 2.0, _vfx.ult_burst_time * 1.3, 0.1, soft)  # tune-ok


## The dim around the hero with colored radial lines, and the field-of-view zoom, easing in. Starts a
## new cinematic: whatever one was still easing out stops touching the screen.
func ult_overlay_in(style: EffectStyle, chest: Vector3) -> void:
	if style == null or _vfx == null or fast or _camera == null or not is_inside_tree():
		return
	_cine_id += 1
	if _cine_tween != null:
		_cine_tween.kill()
	_cine_chest = chest
	var mat := _cine_rect.material as ShaderMaterial
	mat.set_shader_parameter("center", _screen_uv(chest))
	mat.set_shader_parameter("dim_color", _vfx.ult_dim_color)
	mat.set_shader_parameter("spot_radius", _vfx.ult_spot_radius)
	mat.set_shader_parameter("spot_soft", _vfx.ult_spot_soft)
	mat.set_shader_parameter("line_color", style.core_color)
	mat.set_shader_parameter("tint_color", style.color)
	mat.set_shader_parameter("tint_amount", 0.7)  # tune-ok
	mat.set_shader_parameter("line_count", _vfx.ult_line_count)
	mat.set_shader_parameter("line_alpha", _vfx.ult_line_alpha if SaveStore.flashes_on() else 0.0)
	mat.set_shader_parameter("amount", 0.0)
	_cine_rect.visible = true
	var t := create_tween().set_parallel()
	t.tween_method(_cine_step.bind(mat), 0.0, 1.0, _vfx.ult_in_time).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	t.tween_property(director, "zoom", _vfx.ult_fov_zoom, _vfx.ult_in_time).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	_cine_tween = t


## The hero's name as a tilted banner sweeping in from the left.
func ult_banner_in(style: EffectStyle, hero_name: String) -> void:
	if style == null or _vfx == null or fast or _camera == null or not is_inside_tree():
		return
	if _banner_tween != null:
		_banner_tween.kill()
	var size := get_viewport().get_visible_rect().size
	if style.banner_title != "":
		_banner_caption_in(style, size)
		return
	_banner_fill.visible = false
	_banner_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_banner_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_banner_bar.modulate = Color.WHITE  # tune-ok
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
	_banner_tween = create_tween()
	_banner_tween.tween_property(_banner_bar, "position", rest, _vfx.ult_in_time).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)


## The caption card of a style with a `banner_title`: the title in plain white text and a thin bar under it
## (part white, part coloured), fading in where the style's numbers put it. No tilted band.
func _banner_caption_in(style: EffectStyle, size: Vector2) -> void:
	var bar_w := size.x * style.banner_caption_width
	var text_h := float(style.banner_caption_font_size) * 2.6  # room for two lines  # tune-ok
	_banner_bar.size = Vector2(bar_w, style.banner_caption_bar_height)
	_banner_bar.pivot_offset = Vector2.ZERO
	_banner_bar.rotation_degrees = 0.0
	_banner_bar.position = Vector2(size.x * style.banner_caption_position.x, size.y * style.banner_caption_position.y)
	_banner_bar.color = style.banner_caption_bar_color
	_banner_fill.size = Vector2(bar_w * style.banner_caption_fill_share, style.banner_caption_bar_height)
	_banner_fill.position = Vector2.ZERO
	_banner_fill.color = style.banner_caption_fill_color
	_banner_fill.visible = true
	_banner_label.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_banner_label.size = Vector2(bar_w, text_h)
	_banner_label.position = Vector2(0.0, -text_h - style.banner_caption_bar_height)
	_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_banner_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_banner_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_banner_label.text = style.banner_title
	_banner_label.add_theme_font_size_override("font_size", style.banner_caption_font_size)
	_banner_label.add_theme_color_override("font_color", Color.WHITE)  # tune-ok
	_banner_label.add_theme_color_override("font_outline_color", style.color.darkened(0.7))  # tune-ok
	_banner_label.add_theme_constant_override("outline_size", _vfx.ult_banner_outline)
	_banner_bar.modulate = Color(1, 1, 1, 0)
	_banner_bar.visible = true
	_banner_tween = create_tween()
	_banner_tween.tween_property(_banner_bar, "modulate:a", 1.0, _vfx.ult_in_time)


## One step of the dim and lines: the amount, and the spotlight follows the hero as the view zooms.
func _cine_step(value: float, mat: ShaderMaterial) -> void:
	_set_amount(value, mat)
	if _camera != null and not _camera.is_position_behind(_cine_chest):
		mat.set_shader_parameter("center", _screen_uv(_cine_chest))


## The charge-up: a glow that swells on the hero, motes rising from the floor and rings closing in.
func ult_charge(style: EffectStyle, feet: Vector3, chest: Vector3) -> void:
	if style == null or _vfx == null or fast or not is_inside_tree() or _vfx.ult_charge_time <= 0.0:
		return
	var time := _vfx.ult_charge_time
	var aura := MeshInstance3D.new()
	var mesh := QuadMesh.new()
	mesh.size = Vector2.ONE * style.flash_size * 6.0  # tune-ok
	aura.mesh = mesh
	var mat := _mat(Color(style.color, 0.0), _glow())
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	aura.material_override = mat
	add_child(aura)
	aura.global_position = chest
	aura.scale = Vector3.ONE * 0.4  # tune-ok
	var t := _effect_tween(aura, time).set_parallel()
	t.tween_property(aura, "scale", Vector3.ONE * 1.4, time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)  # tune-ok
	t.tween_property(mat, "albedo_color:a", _vfx.ult_aura_alpha, time * 0.8)  # tune-ok
	t.chain().tween_callback(aura.queue_free)
	var motes := _quad_particles(_glow(), style.core_color, _vfx.ult_charge_count, time * 1.4, _vfx.heal_mote_size, Vector3.UP, _vfx.ult_charge_rise, 6.0, Vector3.ZERO, true)  # tune-ok
	_ring_emission(motes, _vfx.ult_charge_radius)
	_add_temp(motes, feet + Vector3.UP * 0.1, time + 0.8)  # tune-ok
	motes.emitting = true
	var sparks := _quad_particles(_tex_star(4), style.color, _vfx.ult_charge_count / 2, time * 1.2, _vfx.heal_mote_size, Vector3.UP, _vfx.ult_charge_rise * 1.4, 10.0, Vector3.ZERO, true)  # tune-ok
	_ring_emission(sparks, _vfx.ult_charge_radius * 1.3)  # tune-ok
	_add_temp(sparks, feet + Vector3.UP * 0.1, time + 0.8)  # tune-ok
	sparks.emitting = true
	for i in _vfx.ult_charge_rings:
		_ring_in(feet, style.color, _vfx.ult_charge_radius * 3.5, time * 0.7, time * 0.3 * float(i) / float(maxi(_vfx.ult_charge_rings, 1)))  # tune-ok
	shake(style.ult_shake * 0.4)  # tune-ok


## An enemy's wind-up warning: a glow that swells on its body and a floor ring that closes in, both over
## `time` (the blow comes as they end). The style gives colour (alpha = strength), size and ring radius.
func windup_tell(style: EffectStyle, feet: Vector3, chest: Vector3, time: float) -> void:
	if style == null or fast or not is_inside_tree() or time <= 0.0:
		return
	if style.flash_size <= 0.0:  # a ring only, no glow on the body
		_ring_in(feet, style.color, style.ring_radius, time, 0.0)
		return
	var aura := MeshInstance3D.new()
	aura.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mesh := QuadMesh.new()
	mesh.size = Vector2.ONE * style.flash_size
	aura.mesh = mesh
	var mat := _mat(Color(style.color, 0.0), _glow())
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	aura.material_override = mat
	add_child(aura)
	aura.global_position = chest
	aura.scale = Vector3.ONE * 0.4  # tune-ok
	var t := _effect_tween(aura, time).set_parallel()
	t.tween_property(aura, "scale", Vector3.ONE, time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(mat, "albedo_color:a", style.color.a, time * 0.7)  # tune-ok
	t.chain().tween_callback(aura.queue_free)
	_ring_in(feet, style.color, style.ring_radius, time, 0.0)


## A flat floor ring that starts wide and closes in on the hero, fading in as it goes.
func _ring_in(feet: Vector3, color: Color, radius: float, time: float, delay: float) -> void:
	var quad := _flat_ring(color, 2.0)  # tune-ok
	var mat := quad.material_override as StandardMaterial3D
	mat.albedo_color.a = 0.0
	add_child(quad)
	quad.global_position = feet + Vector3.UP * 0.07  # tune-ok
	quad.scale = Vector3.ONE * radius
	var t := _effect_tween(quad, delay + time).set_parallel()
	t.tween_property(quad, "scale", Vector3.ONE * 0.25, time).set_delay(delay).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)  # tune-ok
	t.tween_property(mat, "albedo_color:a", color.a, time * 0.7).set_delay(delay)  # tune-ok
	t.chain().tween_callback(quad.queue_free)


## The dim, the lines and the zoom ease out and the overlay hides (unless a newer cinematic began). It starts
## from where they are, so it also works while they are still easing in.
func ult_overlay_out() -> void:
	if _vfx == null or _cine_rect == null or not _cine_rect.visible:
		return
	var id := _cine_id
	if _cine_tween != null:
		_cine_tween.kill()
	var mat := _cine_rect.material as ShaderMaterial
	var t := create_tween().set_parallel()
	t.tween_method(_cine_step.bind(mat), float(mat.get_shader_parameter("amount")), 0.0, _vfx.ult_out_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(director, "zoom", 0.0, _vfx.ult_out_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	t.chain().tween_callback(_overlay_done.bind(id))
	_cine_tween = t


## The name banner sweeps out to the right and hides.
func ult_banner_out() -> void:
	if _vfx == null or _banner_bar == null or not _banner_bar.visible:
		return
	if _banner_tween != null:
		_banner_tween.kill()
	var id := _cine_id
	var size := get_viewport().get_visible_rect().size
	var t := create_tween()
	if _banner_fill.visible:  # a caption card fades instead of sliding
		t.tween_property(_banner_bar, "modulate:a", 0.0, _vfx.ult_out_time)
	else:
		t.tween_property(_banner_bar, "position:x", _banner_bar.position.x + size.x * 1.6, _vfx.ult_out_time).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)  # tune-ok
	t.tween_callback(_banner_done.bind(id))
	_banner_tween = t


func _overlay_done(id: int) -> void:
	if id != _cine_id:
		return
	_cine_rect.visible = false
	director.zoom = 0.0


func _banner_done(id: int) -> void:
	if id == _cine_id:
		_banner_bar.visible = false


# --- Boss moments --------------------------------------------------------------

## The boss starts charging: a red pulsing aura, a light and rising sparks on it, and a ring on
## the floor under the marked hero. Call again for a new target to move the marker.
func telegraph_start(boss_view: Node3D, boss_key: String, hero_view: Node3D) -> void:
	if _vfx == null:
		return
	if not (_auras.has(boss_key + "/telegraph") and is_instance_valid(_auras[boss_key + "/telegraph"])):
		var fighter := boss_view as CombatantView
		if fighter != null and fighter.warning_color().a > 0.0:
			_warning_ring(fighter, boss_key)
			_move_marker(hero_view)
			return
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
		_flash(boss_view.to_global(local_chest), _vfx.telegraph_color, _config.chest_height * 2.0 * _view_scale(boss_view.global_position), 0.3, 0.0, _vfx.telegraph_color)  # tune-ok
	_move_marker(hero_view)


## The light charge warning (SkinData.telegraph_rim): a turning ring on the floor under the boss and its own
## edge glow pulsing. Both end when the ring is dropped.
func _warning_ring(boss_view: CombatantView, boss_key: String) -> void:
	var color := boss_view.warning_color()
	var ring := BossMarks.sigil(_vfx.telegraph_aura_radius * 2.0, _vfx.telegraph_marker_blades, color)  # tune-ok
	ring.position = Vector3.UP * 0.06  # tune-ok
	boss_view.add_child(ring)
	BossMarks.spin(ring, _vfx.telegraph_marker_spin_time)
	var pulse := ring.create_tween().set_loops()
	pulse.tween_method(boss_view.set_warning_glow, 0.4, 1.0, _vfx.telegraph_pulse_time * 0.5).set_trans(Tween.TRANS_SINE)  # tune-ok
	pulse.tween_method(boss_view.set_warning_glow, 1.0, 0.4, _vfx.telegraph_pulse_time * 0.5).set_trans(Tween.TRANS_SINE)  # tune-ok
	ring.tree_exiting.connect(boss_view.set_warning_glow.bind(0.0))
	_auras[boss_key + "/telegraph"] = ring


func _move_marker(hero_view: Node3D) -> void:
	if _marker != null and is_instance_valid(_marker):
		_marker.queue_free()
	_marker = null
	if hero_view == null or not is_instance_valid(hero_view):
		return
	var quad := BossMarks.sigil(_vfx.telegraph_marker_diameter, _vfx.telegraph_marker_blades, _vfx.telegraph_color)
	var mat := quad.material_override as StandardMaterial3D
	quad.position = Vector3.UP * 0.07  # tune-ok
	hero_view.add_child(quad)
	BossMarks.spin(quad, _vfx.telegraph_marker_spin_time)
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
func boss_break(boss_view: Node3D, boss_key: String, tint := Color(0, 0, 0, 0)) -> void:
	if _vfx == null:
		return
	var color := _vfx.break_color if tint.a == 0.0 else tint  # the breaker's element
	var chest := boss_view.global_position + Vector3.UP * _config.chest_height * boss_view.scale.y
	telegraph_clear(boss_key)
	var shards := _quad_particles(_tex_star(5), color, _vfx.break_shatter_count, 0.7, _vfx.break_shatter_size, Vector3.UP, _vfx.break_shatter_speed, 180.0, Vector3(0, -9, 0), false)  # tune-ok
	shards.explosiveness = 1.0
	_add_temp(shards, chest, 1.0)  # tune-ok
	shards.emitting = true
	var soft := not _claim_flash(_vfx.ult_burst_time * 1.2)  # the ring below  # tune-ok
	_flash_screen(Color(color.r, color.g, color.b, _vfx.break_flash_alpha), _vfx.break_flash_time)
	_ring(boss_view.global_position, _vfx.telegraph_color, _vfx.telegraph_aura_radius * 1.6, 0.5)  # tune-ok
	var k := _view_scale(chest)  # a screen-facing burst, so it reads from the far camera
	_pop(chest, _tex_star(_vfx.ult_star_points), color, _vfx.telegraph_aura_radius * 3.0 * k, _vfx.ult_burst_time, 0.2, soft)  # tune-ok
	_pop(chest, _tex_ring(), color, _vfx.telegraph_aura_radius * 4.5 * k, _vfx.ult_burst_time * 1.2, 0.1, soft)  # tune-ok
	camera_punch(_vfx.crit_punch, Vector3.UP)
	if tint.a == 0.0:
		play_named_effect(&"boss_break", boss_view.global_position)
	shake(_vfx.break_shake)


# --- Anime look: heal and status effects --------------------------------------

## Soft motes and sparkles rising from the healed unit, a ring that climbs the body and a glow.
func heal(feet: Vector3, chest: Vector3) -> void:
	if _vfx == null:
		return
	var sparkles := _quad_particles(_tex_star(4), _vfx.heal_color, _vfx.heal_count, _vfx.heal_time, _vfx.heal_size, Vector3.UP, _vfx.heal_rise, 25.0, Vector3.ZERO, false)  # tune-ok
	_add_temp(sparkles, feet + Vector3.UP * 0.2, _vfx.heal_time + 0.2)  # tune-ok
	sparkles.emitting = true
	var motes := _quad_particles(_glow(), _vfx.heal_color, _vfx.heal_mote_count, _vfx.heal_time * 1.2, _vfx.heal_mote_size, Vector3.UP, _vfx.heal_rise * 0.6, 10.0, Vector3.ZERO, false)  # tune-ok
	_ring_emission(motes, _vfx.taunt_ring_radius * 0.5)  # tune-ok
	motes.explosiveness = 0.3  # tune-ok
	_add_temp(motes, feet + Vector3.UP * 0.1, _vfx.heal_time * 1.2 + 0.2)  # tune-ok
	motes.emitting = true
	_ring(feet, _vfx.heal_color, _vfx.taunt_ring_radius, _vfx.heal_time * 0.5)  # tune-ok
	_rising_ring(feet, _vfx.heal_color, _vfx.taunt_ring_radius * 0.8, _vfx.heal_ring_height, _vfx.heal_time)  # tune-ok
	_flash(chest, _vfx.heal_color, _config.chest_height, _vfx.heal_time * 0.4, 0.0, _vfx.heal_color)  # tune-ok


## A soft flat ring that climbs from the feet up the body, shrinking and fading.
func _rising_ring(feet: Vector3, color: Color, radius: float, height: float, time: float) -> void:
	var quad := _flat_ring(color, radius * 2.0)  # tune-ok
	var mat := quad.material_override as StandardMaterial3D
	mat.albedo_texture = _tex_soft_ring()
	add_child(quad)
	quad.global_position = feet + Vector3.UP * 0.1  # tune-ok
	var t := _effect_tween(quad, time).set_parallel()
	t.tween_property(quad, "global_position:y", feet.y + height, time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_property(quad, "scale", Vector3.ONE * 0.6, time)  # tune-ok
	t.tween_property(mat, "albedo_color:a", 0.0, time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.chain().tween_callback(quad.queue_free)


## Makes a particle emitter spawn on a ring around the unit instead of in a ball.
func _ring_emission(p: CPUParticles3D, radius: float) -> void:
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_radius = radius
	p.emission_ring_inner_radius = radius * 0.6  # tune-ok
	p.emission_ring_height = 0.1  # tune-ok


## The unit falls apart: shards fly out, motes drift up, a star and a ring pop.
func defeat(feet: Vector3, chest: Vector3, color: Color) -> void:
	if _vfx == null:
		return
	var k := _view_scale(chest)
	_shards(chest, Vector3.UP, color.lerp(Color.WHITE, 0.4), _vfx.defeat_shard_count, 0.8, 170.0, 0.7, Vector3(0, -7, 0))  # tune-ok
	var motes := _quad_particles(_glow(), color, _vfx.defeat_mote_count, _vfx.defeat_time, _vfx.defeat_size, Vector3.UP, _vfx.defeat_rise, 35.0, Vector3(0, 0.6, 0), false)  # tune-ok
	motes.explosiveness = 0.5  # tune-ok
	motes.emission_sphere_radius = _config.chest_height * 0.5  # tune-ok
	_add_temp(motes, chest, _vfx.defeat_time + 0.2)  # tune-ok
	motes.emitting = true
	_pop(chest, _tex_star(_vfx.star_points), color, _vfx.defeat_size * 14.0 * k, _vfx.star_time * 1.4, 0.3)  # tune-ok
	_pop(chest, _tex_ring(), color, _vfx.defeat_size * 20.0 * k, _vfx.hit_ring_time * 1.6, 0.1)  # tune-ok
	_ring(feet, color, _vfx.taunt_ring_radius * 1.4, _vfx.hit_ring_time * 1.6)  # tune-ok
	_flash(chest, Color.WHITE, _config.chest_height * 1.6, 0.18, 0.0, color)  # tune-ok


## A soft dark blob on the floor under a unit, so it stands on the ground. Safe to call twice.
func add_blob_shadow(view: Node3D) -> void:
	if _vfx == null or _vfx.shadow_alpha <= 0.0 or not is_instance_valid(view) or view.has_meta(&"blob_shadow"):
		return
	var quad := MeshInstance3D.new()
	var mesh := QuadMesh.new()
	mesh.size = Vector2.ONE * _vfx.shadow_radius * 2.0  # tune-ok
	quad.mesh = mesh
	quad.rotation_degrees.x = -90.0  # tune-ok
	quad.position = Vector3.UP * 0.02  # tune-ok
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	quad.material_override = _mat(Color(0, 0, 0, _vfx.shadow_alpha), _glow(), false)
	view.add_child(quad)
	view.set_meta(&"blob_shadow", quad)  # the view fades it out when the body dissolves


## Animates one floating damage (or heal, or status) number that the battle already added to the
## screen at `start`: pops with an overshoot, drifts along a slight arc, fades. Numbers landing
## together stagger and fan out; a crit settles from a hot color. Outline and soft shadow included.
func animate_number(label: Label, start: Vector2, pop: float, rise: float, time: float, drift_sideways := true) -> void:
	if _vfx == null:
		label.position = start
		label.create_tween().tween_property(label, "modulate:a", 0.0, time).finished.connect(label.queue_free)
		return
	var crit := pop >= _vfx.crit_number_pop - 0.001  # tune-ok
	start = _style_number(label, start, crit, drift_sideways)
	crit = crit and (_vfx.number_look == null or label.text != _vfx.number_look.blocked_text)
	var now := _game_time
	_num_times = _num_times.filter(func(x: float) -> bool: return now - x < _vfx.number_stagger_window)
	var n := _num_times.size()
	_num_times.append(now)
	var delay := float(n) * _vfx.number_stagger
	var side := -1.0 if n % 2 == 0 else 1.0  # tune-ok
	var drift := side * (_vfx.number_arc + _vfx.number_jitter * float(n) * 0.5) + randf_range(-_vfx.number_jitter, _vfx.number_jitter)  # tune-ok
	if not drift_sideways:
		drift = 0.0
	if _vfx.number_look != null:
		if _spread == null:
			_spread = NumberSpread.new(_vfx.number_look)
		start = _spread.place(start, label.get_combined_minimum_size(), drift, rise, now + delay, time, _vfx.number_look.area.intersection(get_viewport().get_visible_rect()) if is_inside_tree() else Rect2(), number_keep_off)
	var final_color := label.get_theme_color("font_color")
	label.add_theme_color_override("font_shadow_color", _vfx.number_shadow_color)
	label.add_theme_constant_override("shadow_offset_x", int(_vfx.number_shadow_offset.x))
	label.add_theme_constant_override("shadow_offset_y", int(_vfx.number_shadow_offset.y))
	label.add_theme_constant_override("shadow_outline_size", label.get_theme_constant("outline_size") + 2)  # tune-ok
	var half := label.get_combined_minimum_size() / 2.0  # tune-ok
	label.pivot_offset = half
	label.position = start
	label.scale = Vector2.ONE * 0.3  # tune-ok
	if crit:
		label.add_theme_color_override("font_color", _vfx.number_crit_start_color)
	var go := func() -> void:
		if not is_instance_valid(label):
			return
		label.show()
		var peak := maxf(pop, 1.0) * 1.12  # tune-ok
		var ts := label.create_tween()
		ts.tween_property(label, "scale", Vector2.ONE * peak, _vfx.number_pop_time * 0.5).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)  # tune-ok
		ts.tween_property(label, "scale", Vector2.ONE, _vfx.number_pop_time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		var tw := label.create_tween().set_parallel()
		tw.tween_property(label, "position:y", start.y - rise, time).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(label, "position:x", start.x + drift, time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(label, "modulate:a", 0.0, time * 0.5).set_delay(time * 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)  # tune-ok
		if crit:
			tw.tween_method(func(k: float) -> void:
				if is_instance_valid(label):
					label.add_theme_color_override("font_color", _vfx.number_crit_start_color.lerp(final_color, k)),
				0.0, 1.0, _vfx.number_crit_settle_time)
		tw.tween_callback(label.queue_free).set_delay(time)
	if delay > 0.0 and is_inside_tree():
		label.hide()
		get_tree().create_timer(delay, true, false, false).timeout.connect(go)
	else:
		go.call()


## Dresses a floating number by its kind (content/presentation/number_look.tres) and turns a
## hit for nothing into the "Blocked" pop. Returns the start position that keeps it centred.
func _style_number(label: Label, start: Vector2, crit: bool, drift_sideways: bool) -> Vector2:
	var look := _vfx.number_look
	if look == null:
		return start
	var center := start + label.get_combined_minimum_size() / 2.0  # tune-ok
	var style := look.damage
	if not drift_sideways:
		style = look.status  # only status words stay put
	elif label.text == "0" or label.text == "0!":
		style = look.blocked
		label.text = look.blocked_text
		label.add_theme_color_override("font_color", look.blocked_color)
		label.add_theme_font_size_override("font_size", look.blocked_font_size)
	elif crit:
		style = look.crit
	elif label.text.begins_with("+"):
		style = look.heal
	elif label.get_theme_color("font_color") == _config.shield_number_color:
		style = look.shield
	elif label.get_theme_color("font_color") == _config.dot_color:
		style = look.dot
	label.add_theme_font_override("font", style.font)
	label.add_theme_constant_override("outline_size", style.outline_size)
	label.add_theme_color_override("font_outline_color", style.outline_color)
	label.reset_size()
	return center - label.get_combined_minimum_size() / 2.0  # tune-ok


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
	var mark := (effect as ShieldEffect).mark if effect is ShieldEffect else null
	if mark != null:
		color = mark.color
		var same := _same_mark(unit_key, mark)
		if same != null:  # two shields with the same look share one mark, so they never lie on top of each other
			_auras[key] = same
			shield_hit(unit_key)
		else:
			aura = _make_shield_mark(mark, local_chest)
	elif effect is ShieldEffect:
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
		var up := change.helps_holder()  # "takes more damage" falls, like every bad status
		color = _vfx.down_color
		if up:
			var guards: bool = change.stat in [StatChangeEffect.Stat.DEFENSE, StatChangeEffect.Stat.SPEED, StatChangeEffect.Stat.DAMAGE_TAKEN]
			color = _vfx.defense_up_color if guards else _vfx.attack_up_color
		var origin := feet + Vector3.UP * 0.1 if up else chest + Vector3.UP * _config.chest_height * 0.6  # tune-ok
		var arrows := _quad_particles(_tex_arrow(not up), color, _vfx.arrow_count, _vfx.arrow_time, _vfx.arrow_size, Vector3.UP if up else Vector3.DOWN, _vfx.arrow_speed, 8.0, Vector3.ZERO, false)  # tune-ok
		_add_temp(arrows, origin, _vfx.arrow_time + 0.2)  # tune-ok
		arrows.emitting = true
		var motes := _quad_particles(_glow(), color, _vfx.buff_mote_count, _vfx.arrow_time, _vfx.buff_mote_size, Vector3.UP if up else Vector3.DOWN, _vfx.arrow_speed * 0.8, 10.0, Vector3.ZERO, false)  # tune-ok
		_ring_emission(motes, _config.chest_height * 0.5)  # tune-ok
		motes.explosiveness = 0.2  # tune-ok
		_add_temp(motes, origin, _vfx.arrow_time + 0.2)  # tune-ok
		motes.emitting = true
		if up:
			_rising_ring(feet, color, _vfx.taunt_ring_radius * 0.8, _vfx.heal_ring_height, _vfx.arrow_time * 0.8)  # tune-ok
		else:
			_rising_ring(chest + Vector3.UP * _config.chest_height, color, _vfx.taunt_ring_radius * 0.8, -_vfx.heal_ring_height, _vfx.arrow_time * 0.8)  # tune-ok
		if not had:
			var loop := _quad_particles(_tex_arrow(not up), color, _vfx.aura_arrow_count, _vfx.aura_arrow_time, _vfx.arrow_size * 0.8, Vector3.UP if up else Vector3.DOWN, _vfx.arrow_speed * 0.6, 8.0, Vector3.ZERO, true)  # tune-ok
			loop.position = Vector3.UP * 0.1 if up else local_chest + Vector3.UP * _config.chest_height * 0.6  # tune-ok
			_ring_emission(loop, _config.chest_height * 0.5)  # tune-ok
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
	if mark == null:  # a thin mark comes quietly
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
		var aura: Variant = _auras[key]
		_auras.erase(key)
		if is_instance_valid(aura) and not _auras.values().has(aura):  # another shield may still show this mark
			_drop_aura(aura)


## The mark with this look that the unit already wears, for whichever shield. Null when there is none.
func _same_mark(unit_key: String, look: ShieldMarkLook) -> Node3D:
	for key: String in _auras:
		if key.begins_with(unit_key + "/") and is_instance_valid(_auras[key]) and _auras[key].has_meta(&"mark") and _auras[key].get_meta(&"mark") == look:
			return _auras[key]
	return null


## The unit is gone: all its auras go.
func clear_auras(unit_key: String) -> void:
	for aura: Node3D in _auras_of(unit_key):
		_drop_aura(aura)
	for key: String in _auras.keys():
		if key.begins_with(unit_key + "/"):
			_auras.erase(key)


## The auras a unit wears, each one once: two shields with the same look share one mark.
func _auras_of(unit_key: String) -> Array[Node3D]:
	var worn: Array[Node3D] = []
	for key: String in _auras:
		if key.begins_with(unit_key + "/") and is_instance_valid(_auras[key]) and not worn.has(_auras[key]):
			worn.append(_auras[key])
	return worn


func _drop_aura(aura: Node3D) -> void:
	if not is_instance_valid(aura):
		return
	var t := aura.create_tween()
	t.tween_property(aura, "scale", Vector3.ONE * 0.01, 0.15)  # tune-ok
	t.tween_callback(aura.queue_free)


## A shield soaked a hit: the bubble (or the thin mark) flashes bright and jolts.
func shield_hit(unit_key: String) -> void:
	if _vfx == null:
		return
	for aura in _auras_of(unit_key):
		if aura.has_meta(&"mark"):
			_flash_shield_mark(aura as MeshInstance3D, aura.get_meta(&"mark") as ShieldMarkLook)
		elif aura.has_meta(&"bubble"):
			var mat := (aura as MeshInstance3D).material_override as ShaderMaterial
			mat.set_shader_parameter("flash", _vfx.shield_flash_alpha)
			aura.scale = Vector3.ONE * 1.1  # tune-ok
			var t := aura.create_tween().set_parallel()
			t.tween_property(mat, "shader_parameter/flash", 0.0, _vfx.shield_flash_time).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
			mat.set_shader_parameter("hex_alpha", 1.0)  # tune-ok
			t.tween_property(mat, "shader_parameter/hex_alpha", _vfx.shield_alpha * 2.0, _vfx.shield_flash_time * 2.0)  # tune-ok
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
	p.emission_sphere_radius = _vfx.bleed_drop_spread
	# A thin falling drop (capsule pointing along its fall), not a blob: reads as blood, not a polygon.
	var mesh := CapsuleMesh.new()
	mesh.radius = _vfx.bleed_drop_radius
	mesh.height = _vfx.bleed_drop_length
	mesh.radial_segments = 10  # tune-ok
	mesh.rings = 3  # tune-ok
	p.mesh = mesh
	p.particle_flag_align_y = true
	var fade := Gradient.new()
	fade.set_color(0, Color.WHITE)  # tune-ok
	fade.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = fade
	var mat := _mat(Color.WHITE, null, false)  # tune-ok
	mat.vertex_color_use_as_albedo = true
	p.material_override = mat
	p.color = _vfx.bleed_drop_color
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
	mat.set_shader_parameter("rim_alpha", _vfx.shield_rim_alpha)
	mat.set_shader_parameter("hex_scale", _vfx.shield_hex_scale)
	mat.set_shader_parameter("hex_alpha", _vfx.shield_alpha * 2.0)  # tune-ok
	mat.set_shader_parameter("wave_speed", _vfx.shield_wave_speed)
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


## The thin mark of a shield that has one (ShieldEffect.mark), in place of the bubble.
func _make_shield_mark(look: ShieldMarkLook, local_chest: Vector3) -> Node3D:
	# The quad is this much larger than the hexagon, for the shine.
	const ROOM := 1.6  # tune-ok
	var mark := MeshInstance3D.new()
	var mesh := QuadMesh.new()
	mesh.size = Vector2.ONE * look.width * ROOM
	mark.mesh = mesh
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = SHIELD_MARK_SHADER
	for field in ["color", "line", "strength", "crest_share", "shine", "toward_camera"]:
		mat.set_shader_parameter(field, look.get(field))
	mat.set_shader_parameter("room", ROOM)
	mat.set_shader_parameter("flash", 0.0)
	mark.material_override = mat
	mark.position = local_chest + Vector3.UP * look.lift
	mark.set_meta(&"mark", look)
	mark.scale = Vector3.ONE * look.pop_scale
	mark.create_tween().tween_property(mark, "scale", Vector3.ONE, look.pop_time).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	var breath := mark.create_tween().set_loops()
	for share: float in [1.0 - look.breath, 1.0]:  # tune-ok
		breath.tween_property(mat, "shader_parameter/strength", look.strength * share, look.breath_time * 0.5).set_trans(Tween.TRANS_SINE)  # tune-ok
	return mark


func _flash_shield_mark(mark: MeshInstance3D, look: ShieldMarkLook) -> void:
	var mat := mark.material_override as ShaderMaterial
	mat.set_shader_parameter("flash", look.flash)
	mark.scale = Vector3.ONE * look.flash_scale
	var t := mark.create_tween().set_parallel()
	t.tween_property(mat, "shader_parameter/flash", 0.0, look.flash_time).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	t.tween_property(mark, "scale", Vector3.ONE, look.flash_time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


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
	var t := _effect_tween(quad, time).set_parallel()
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
	if loop:
		p.preprocess = life  # a looping aura starts already full, no ramp-up
	var mat := _mat(Color.WHITE, tex)  # tune-ok
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.particles_anim_h_frames = 1
	mat.particles_anim_v_frames = 1
	mat.particles_anim_loop = false
	mat.vertex_color_use_as_albedo = true
	p.material_override = mat
	p.color = color
	var ramp := Gradient.new()  # fades in and out, so loops are smooth
	ramp.offsets = PackedFloat32Array([0.0, 0.15, 1.0])  # tune-ok
	ramp.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color(1, 1, 1, 0)])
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
		var edge := 0.12 + 0.88 * pow(absf(cos(atan2(p.y, p.x) * points * 0.5)), 9.0)  # tune-ok
		return (edge - p.length()) * 40.0)  # tune-ok


## Thin hard ring.
func _tex_ring() -> Texture2D:
	return _make_tex("ring", func(p: Vector2) -> float:
		var r := p.length()
		return minf((r - 0.8) * 40.0, (1.0 - r) * 40.0))  # tune-ok


## Soft glowing ring (no hard edge).
func _tex_soft_ring() -> Texture2D:
	return _make_tex("softring", func(p: Vector2) -> float:
		return pow(clampf(1.0 - absf(p.length() - 0.75) * 4.0, 0.0, 1.0), 2.0))  # tune-ok


## Up arrow (or down when flipped): a head and a stem.
func _tex_arrow(down: bool) -> Texture2D:
	return _make_tex("arrow_down" if down else "arrow_up", func(q: Vector2) -> float:
		var p := Vector2(q.x, -q.y if down else q.y)
		var head := minf((p.y + 0.95) * 30.0, (( p.y + 0.95) * 0.9 - absf(p.x)) * 30.0) if p.y < 0.0 else -1.0  # tune-ok
		var stem := minf((0.25 - absf(p.x)) * 30.0, minf((p.y + 0.01) * 30.0, (0.9 - p.y) * 30.0))  # tune-ok
		return maxf(head, stem))  # tune-ok

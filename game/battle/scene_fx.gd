class_name SceneFx
extends Node3D
## Plays a SceneFxLook at its own position: camera-facing glows, meshes and spark bursts that
## grow, peak and fade, then removes itself. Runs on game time, so slow motion and pause apply.
## Instantiating the scene again restarts it (replay in rehearsal mode does that).

@export var look: SceneFxLook

const RING_SHADER := preload("res://game/battle/scene_fx_ring.gdshader")
const SLASH_SHADER := preload("res://game/battle/scene_fx_slash.gdshader")
const COLUMN_SHADER := preload("res://game/battle/scene_fx_column.gdshader")
const MASK_SHADER := preload("res://game/battle/scene_fx_mask.gdshader")
const MASK_BLEND_SHADER := preload("res://game/battle/scene_fx_mask_blend.gdshader")
## Extra size multiplier set by whoever plays the effect (the effect style's hit_scene_scale).
var size_scale := 1.0
## How bright the whole effect may be, 0 to 1. 1 normally; the player sets the soft strength (flash_off_strength)
## when "Screen flashes and impact frames" is off. It is applied per spawn (the instance uniform `strength`, the
## node's transparency, the particles' tint), never to a shared material, so switching flashes back on needs no rebuild.
var strength := 1.0
## The size of everything the warm-up draws. It lives here, not in EffectsPlayer: the headless tools load
## this script without the autoloads, and EffectsPlayer needs them.
const WARM_SCALE := 0.001  # tune-ok
## Set by EffectsPlayer.warm_up before the node enters the tree: draw every layer at once, never fade.
var warming := false
## Plays the look in these colours instead of its own (FxPreset picks). Set before the node enters the tree.
var palette: SceneFxPalette
## Weight of a preset: how much longer everything takes and how many more particles there are.
var life_scale := 1.0
var count_scale := 1.0
## Which way the hit goes on the screen, in degrees (up = 90). NAN = the way the effect's own +Z points.
var aim_degrees := NAN
## Height of the floor under the effect, for smoke. NAN = where the effect stands.
var floor_y := NAN
## Where the attacker stands; debris may keep clear of it (SceneFxRampLayer.hero_gap_degrees). INF = nobody.
var hero_at := Vector3.INF
## The weapon a BLADE layer draws its ribbon behind. Set before the node enters the tree; null = no ribbon.
var blade: BladeHold
## Two plays look exactly the same (the test bench).
var repeatable := false

var _t := 0.0
var _items: Array[Dictionary] = []
var _ramps: Array[SceneFxRamp] = []
var _flash_open := false  # this effect holds FlashLimiter's one flash slot (SceneFxLook.flash_gated)


func _ready() -> void:
	if look == null:
		queue_free()
		return
	if look.flash_gated and not warming:
		_ask_for_the_flash()
	var rng := RandomNumberGenerator.new()
	if repeatable:
		rng.seed = hash(look.id)
	if blade != null and not blade.is_gone():
		blade.skeleton.skeleton_updated.connect(_settle_blade)  # goes with this node
	for layer in look.layers:
		if layer is SceneFxRampLayer:
			_ramps.append(SceneFxRamp.new(self, layer as SceneFxRampLayer, rng))
			if warming:
				_ramps.back().warm()
		elif layer != null:
			_build(layer)


## A gated look is a big flash: it asks FlashLimiter once, now. No (or the player has flashes off): it plays
## at the soft strength. The save settings are an autoload the headless tools don't have, so it is looked up.
func _ask_for_the_flash() -> void:
	var save := get_node_or_null("/root/SaveStore") if is_inside_tree() else null
	var allowed: bool = save == null or save.flashes_on()
	if allowed and FlashLimiter.begin(self, look.flash_min_gap, look.flash_finisher):
		_flash_open = true
	else:
		strength = minf(strength, FlashLimiter.soft(look.flash_off_strength))


func _end_flash() -> void:
	if _flash_open:
		_flash_open = false
		FlashLimiter.end(self)


func _exit_tree() -> void:
	_end_flash()


func _build(layer: SceneFxLayer) -> void:
	var node: Node3D
	if _is_particles(layer):
		node = _sparks(layer)
	else:
		var mi := MeshInstance3D.new()
		mi.mesh = _layer_mesh(layer)
		if warming and layer.shape == SceneFxLayer.Shape.QUAD:
			mi.mesh = _tiny_quad(mi.mesh as QuadMesh)
		if _is_shader(layer):
			mi.material_override = _shader_material(layer)
		else:
			mi.material_override = _layer_material(layer)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node = mi
	node.visible = false
	if node is GeometryInstance3D and _is_shader(layer):
		(node as GeometryInstance3D).set_instance_shader_parameter("strength", strength)
	var cam := camera_of(self)
	var off := layer.offset * look.scale * size_scale
	if layer.offset_in_view and cam != null:
		off = cam.global_transform.basis * off  # the camera's own axes; the node itself is not rotated
	if layer.shape == SceneFxLayer.Shape.COLUMN:
		off.y += layer.column_height * look.scale * size_scale * 0.5  # the tube stands on its place  # tune-ok
	node.position = off
	node.rotation_degrees = layer.rotation_degrees
	add_child(node)
	_items.append({"layer": layer, "node": node})
	if warming:
		_show_for_warm_up(layer, node)


static func _is_particles(layer: SceneFxLayer) -> bool:
	return layer.shape == SceneFxLayer.Shape.SPARKS or layer.shape == SceneFxLayer.Shape.SHARDS


static func _is_shader(layer: SceneFxLayer) -> bool:
	if layer.texture_channel >= 0 and not _is_particles(layer):
		return true
	return layer.shape == SceneFxLayer.Shape.RING or layer.shape == SceneFxLayer.Shape.SLASH or layer.shape == SceneFxLayer.Shape.COLUMN


## The layer's mesh, built once and shared by every spawn.
func _layer_mesh(layer: SceneFxLayer) -> Mesh:
	if layer.runtime_mesh == null:
		match layer.shape:
			SceneFxLayer.Shape.QUAD, SceneFxLayer.Shape.RING, SceneFxLayer.Shape.SLASH:
				var q := QuadMesh.new()
				q.size = Vector2.ONE
				layer.runtime_mesh = q
			SceneFxLayer.Shape.SPHERE:
				var s := SphereMesh.new()
				s.radius = 0.5  # unit sphere, sized by the layer  # tune-ok
				s.height = 1.0
				layer.runtime_mesh = s
			SceneFxLayer.Shape.COLUMN:
				var c := CylinderMesh.new()
				c.top_radius = 0.5  # unit tube, sized by the layer  # tune-ok
				c.bottom_radius = 0.5  # tune-ok
				c.height = 1.0
				c.cap_top = false
				c.cap_bottom = false
				layer.runtime_mesh = c
			SceneFxLayer.Shape.MESH:
				layer.runtime_mesh = layer.mesh if layer.mesh != null else _first_mesh(layer.mesh_scene)
	return layer.runtime_mesh


## Warm-up only: a private copy of `quad` too small to see. Billboards and particles ignore the
## warm-up player's tiny scale, so the mesh has to be tiny itself; the shared mesh is not touched.
func _tiny_quad(quad: QuadMesh) -> QuadMesh:
	var tiny := quad.duplicate() as QuadMesh
	tiny.size *= WARM_SCALE
	return tiny


## The layer's material, built once and shared by every spawn. Its colour is the layer colour times
## the brightness; the fade runs per instance on `GeometryInstance3D.transparency`, so two effects
## playing at once do not touch each other.
func _layer_material(layer: SceneFxLayer) -> StandardMaterial3D:
	var made := cached_material(layer)
	if made == null:
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		if layer.additive:
			mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		if layer.texture != null:
			mat.albedo_texture = layer.texture
		if layer.atlas_cell >= 0:
			mat.uv1_scale = Vector3(0.5, 0.5, 1.0)  # one quarter of a 2x2 texture  # tune-ok
			mat.uv1_offset = Vector3(0.5 * (layer.atlas_cell % 2), 0.5 * floorf(layer.atlas_cell / 2.0), 0.0)  # tune-ok
		if layer.billboard and layer.shape == SceneFxLayer.Shape.QUAD:
			mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
			mat.billboard_keep_scale = layer.billboard_scales
		var tint := _palette_pick(layer.palette_color, layer.color)
		mat.albedo_color = Color(tint.r * layer.brightness, tint.g * layer.brightness, tint.b * layer.brightness, tint.a)
		made = mat
		store_material(layer, made)
	return made as StandardMaterial3D


## The shared material of a RING, SLASH or COLUMN layer: one ShaderMaterial per layer, every number from the
## layer data (colours come from the look's palette when the layer names one). Only `progress` is
## set per spawn, as an instance uniform on the node, so spawns never touch each other.
func _shader_material(layer: SceneFxLayer) -> ShaderMaterial:
	if layer.texture_channel >= 0:
		return _mask_material(layer)
	var made := cached_material(layer)
	if made == null:
		var mat := ShaderMaterial.new()
		var ring := layer.shape == SceneFxLayer.Shape.RING
		var column := layer.shape == SceneFxLayer.Shape.COLUMN
		mat.shader = RING_SHADER if ring else (COLUMN_SHADER if column else SLASH_SHADER)
		var start := _palette_pick(layer.palette_color, layer.color)
		var end := _palette_pick(layer.end_palette_color, layer.end_color)
		mat.set_shader_parameter("color_start", start)
		mat.set_shader_parameter("color_end", end)
		mat.set_shader_parameter("color_mix_from", layer.color_mix_from)
		mat.set_shader_parameter("brightness", layer.brightness)
		if not column:
			mat.set_shader_parameter("billboard", layer.billboard)
		if column:
			mat.set_shader_parameter("fade_in_end", maxf(layer.peak, 0.001))  # avoid dividing by zero  # tune-ok
			mat.set_shader_parameter("hold_until", maxf(layer.hold_until, layer.peak))
			mat.set_shader_parameter("edge_soft", layer.ring_edge_soft)
			mat.set_shader_parameter("fade_from", layer.column_fade_from)
		elif ring:
			mat.set_shader_parameter("fade_in_end", maxf(layer.peak, 0.001))  # avoid dividing by zero  # tune-ok
			mat.set_shader_parameter("hold_until", maxf(layer.hold_until, layer.peak))
			mat.set_shader_parameter("band_width", layer.ring_band_width)
			mat.set_shader_parameter("edge_soft", layer.ring_edge_soft)
			mat.set_shader_parameter("noise_amount", layer.ring_noise_amount)
			mat.set_shader_parameter("noise_scale", layer.ring_noise_scale)
			mat.set_shader_parameter("noise_speed", layer.ring_noise_speed)
			mat.set_shader_parameter("sides", layer.ring_sides)
		else:
			mat.set_shader_parameter("hold_until", maxf(layer.hold_until, layer.peak))
			mat.set_shader_parameter("core_color", _palette_pick(layer.core_palette_color, layer.core_color))
			mat.set_shader_parameter("roll_degrees", layer.rotation_degrees.z)
			mat.set_shader_parameter("arc_degrees", layer.arc_degrees)
			mat.set_shader_parameter("arc_width", layer.arc_width)
			mat.set_shader_parameter("tail", layer.slash_tail)
			mat.set_shader_parameter("sweep_end", layer.sweep_end)
			mat.set_shader_parameter("sweep_power", layer.sweep_power)
			mat.set_shader_parameter("flicker", layer.flicker)
			mat.set_shader_parameter("flicker_speed", layer.flicker_speed)
		made = mat
		store_material(layer, made)
	return made as ShaderMaterial


## The shared material of a layer that draws one channel of its texture as a tinted mask.
func _mask_material(layer: SceneFxLayer) -> ShaderMaterial:
	var made := cached_material(layer)
	if made == null:
		var mat := ShaderMaterial.new()
		mat.shader = MASK_SHADER if layer.additive else MASK_BLEND_SHADER
		mat.set_shader_parameter("mask", layer.texture)
		mat.set_shader_parameter("channel", layer.texture_channel)
		mat.set_shader_parameter("color_start", _palette_pick(layer.palette_color, layer.color))
		var changes := layer.end_palette_color != &"" or layer.end_color != Color.WHITE  # tune-ok
		mat.set_shader_parameter("color_end", _palette_pick(layer.end_palette_color, layer.end_color) if changes else _palette_pick(layer.palette_color, layer.color))
		mat.set_shader_parameter("color_mix_from", layer.color_mix_from)
		mat.set_shader_parameter("brightness", layer.brightness)
		# Particles fade by their own colour ramp and are turned by the engine, so the shader leaves both alone.
		var particles := _is_particles(layer)
		mat.set_shader_parameter("timed", not particles)
		mat.set_shader_parameter("billboard", layer.billboard or particles)
		mat.set_shader_parameter("roll", deg_to_rad(layer.rotation_degrees.z))
		mat.set_shader_parameter("fade_in_end", layer.peak)
		mat.set_shader_parameter("hold_until", maxf(layer.hold_until, layer.peak))
		mat.set_shader_parameter("edge_fade", layer.mask_edge_fade)
		if layer.uses_scroll():
			mat.set_shader_parameter("scrolled", true)
			mat.set_shader_parameter("mask_wrap", layer.texture)
			mat.set_shader_parameter("scroll_total", layer.scroll * layer.life)
			mat.set_shader_parameter("tiles", layer.scroll_tiles)
			mat.set_shader_parameter("scroll_from", layer.scroll_from)
		if layer.erode_texture != null:
			mat.set_shader_parameter("erode", true)
			mat.set_shader_parameter("erode_noise", layer.erode_texture)
			mat.set_shader_parameter("erode_from", layer.erode_from)
		made = mat
		store_material(layer, made)
	return made as ShaderMaterial


func _palette_pick(color_name: StringName, fallback: Color) -> Color:
	var used := _used_palette()
	return used.pick(color_name, fallback) if used != null else fallback


func _used_palette() -> SceneFxPalette:
	return palette if palette != null or look == null else look.palette


## A colour role of a ramp layer in the palette this spawn plays in.
func role(role_name: StringName) -> Color:
	return _palette_pick(role_name, Color.MAGENTA)  # a missing role must be seen  # tune-ok


## The layer's shared material for this spawn's palette, or null when it is not built yet.
func cached_material(layer: SceneFxLayer) -> Material:
	if palette == null or palette == look.palette:
		return layer.runtime_material
	return layer.runtime_by_palette.get(palette)


func store_material(layer: SceneFxLayer, made: Material) -> void:
	if palette == null or palette == look.palette:
		layer.runtime_material = made
	else:
		layer.runtime_by_palette[palette] = made


## The pieces of the DEBRIS layer called `layer_name`, once they fly (null before that).
func debris_of(layer_name: StringName) -> FxDebris:
	for ramp in _ramps:
		if ramp.layer.name == layer_name:
			return ramp.debris
	return null


## The camera that sees `node`, or null. A node taken out of the tree (the battle closes, an effect ends) has no
## viewport, but signals and waits can still call it before it is freed.
static func camera_of(node: Node) -> Camera3D:
	return node.get_viewport().get_camera_3d() if node.is_inside_tree() else null


## The light of the place the effect plays in, or null (a scene without any).
func surroundings() -> Environment:
	return get_viewport().find_world_3d().environment


func floor_height() -> float:
	return global_position.y if is_nan(floor_y) else floor_y


## Radians `at` must turn so a picture's right side points along the hit as the camera sees it.
func aim_turn(at: Node3D) -> float:
	if not is_nan(aim_degrees):
		return deg_to_rad(aim_degrees)
	var camera := camera_of(self)
	if camera == null:
		return 0.0
	var seen := camera.global_basis.inverse() * global_basis.z
	return atan2(seen.y, seen.x) if Vector2(seen.x, seen.y).length() > 0.01 else at.rotation.z  # tune-ok


## 1, or -1 when a picture turned by `turn` radians has to be mirrored to bulge away from the attacker (the way the
## effect's own +Z points on the screen).
func bulge_side(turn: float) -> float:
	var camera := camera_of(self)
	if camera == null:
		return 1.0
	var seen := camera.global_basis.inverse() * global_basis.z
	return -1.0 if Vector2(-sin(turn), cos(turn)).dot(Vector2(seen.x, seen.y)) < -0.01 else 1.0  # tune-ok


func _settle_blade() -> void:
	for ramp in _ramps:
		ramp.settle_blade()


## Warm-up mode: every layer is drawn at once (and the sparks emit) so each pipeline compiles; the
## player frees the effect a few frames later. It never fades or finishes by itself.
func _show_for_warm_up(layer: SceneFxLayer, node: Node3D) -> void:
	node.visible = true
	if node is CPUParticles3D:
		(node as CPUParticles3D).emitting = true
	else:
		node.scale = Vector3.ONE * maxf(layer.size_start * look.scale * size_scale, 0.001)  # avoid a zero scale  # tune-ok
		if _is_shader(layer):
			(node as GeometryInstance3D).set_instance_shader_parameter("progress", 0.5)  # a mid-life state to draw  # tune-ok
		else:
			(node as GeometryInstance3D).transparency = 0.5  # a fade state to draw, not gameplay  # tune-ok


func _first_mesh(scene: PackedScene) -> Mesh:
	if scene == null:
		return null
	var root := scene.instantiate()
	var found: Mesh = null
	var stack: Array = [root]
	while not stack.is_empty() and found == null:
		var n: Node = stack.pop_back()
		if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
			found = (n as MeshInstance3D).mesh
		stack.append_array(n.get_children())
	root.free()
	return found


func _sparks(layer: SceneFxLayer) -> Node3D:
	var k := look.scale * size_scale
	var p := CPUParticles3D.new()
	p.emitting = false
	p.one_shot = true
	p.explosiveness = layer.spark_explosiveness
	p.amount = layer.spark_count
	p.lifetime = layer.life
	p.direction = Vector3.UP
	p.spread = layer.spark_spread_degrees
	p.initial_velocity_min = layer.spark_speed * layer.spark_speed_min_share * k
	p.initial_velocity_max = layer.spark_speed * k
	p.gravity = Vector3.DOWN * layer.spark_gravity * k
	if layer.spark_emit_radius > 0.0:
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = layer.spark_emit_radius * k
	p.damping_min = layer.spark_speed * layer.spark_damping_min_share * k
	p.damping_max = layer.spark_speed * layer.spark_damping_max_share * k
	if layer.shape == SceneFxLayer.Shape.SHARDS:
		var sliver := PrismMesh.new()
		sliver.size = Vector3(layer.spark_size, layer.shard_length, layer.spark_size * 0.4) * k * (WARM_SCALE if warming else 1.0)  # a flat sliver  # tune-ok
		p.mesh = sliver
		p.particle_flag_align_y = true
	else:
		var m := QuadMesh.new()
		m.size = Vector2.ONE * layer.spark_size * k
		if warming:
			m = _tiny_quad(m)
		p.mesh = m
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.material_override = _mask_material(layer) if layer.texture_channel >= 0 else _spark_material(layer)
	var tint := _palette_pick(layer.palette_color, layer.color)
	p.color = Color(tint.r, tint.g, tint.b, tint.a * strength)
	var ramp := Gradient.new()
	ramp.set_color(0, Color.WHITE)  # fade ramp; the tint is layer.color  # tune-ok
	ramp.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = ramp
	return p


## The spark material is the same for every spawn of the layer, so it is built once.
func _spark_material(layer: SceneFxLayer) -> StandardMaterial3D:
	var made := cached_material(layer)
	if made == null:
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		if layer.shape == SceneFxLayer.Shape.SHARDS:
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		else:
			mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		if layer.additive:
			mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.albedo_texture = layer.texture
		mat.vertex_color_use_as_albedo = true
		# The boost goes in the material (a float), so it multiplies the particle tint and is not clamped.
		mat.albedo_color = Color(layer.brightness, layer.brightness, layer.brightness, 1.0)
		made = mat
		store_material(layer, made)
	return made as StandardMaterial3D


func _process(delta: float) -> void:
	if warming:
		return
	_t += delta / life_scale
	if _flash_open and _t >= look.flash_seconds:
		_end_flash()
	var done := true
	var k := look.scale * size_scale
	for it in _items:
		var layer: SceneFxLayer = it.layer
		var node: Node3D = it.node
		var local := _t - layer.delay
		if local < 0.0:
			done = false
			continue
		if local >= layer.life:
			if node.visible and not it.get("sparks_started", false):
				node.visible = false
			if _is_particles(layer) and local < layer.life * (2.0 - layer.spark_explosiveness) + 0.05:  # grace frames before cleanup  # tune-ok
				done = false
			continue
		done = false
		var f := local / layer.life
		if _is_particles(layer):
			if not it.get("sparks_started", false):
				it["sparks_started"] = true
				node.visible = true
				(node as CPUParticles3D).emitting = true
			continue
		node.visible = true
		var grow := 1.0 - pow(1.0 - minf(f / layer.grow_share, 1.0), layer.grow_power)
		var size := lerpf(layer.size_start, layer.size_end, grow) * k
		var wide := maxf(size, 0.001)  # avoid a zero scale  # tune-ok
		node.scale = Vector3(wide, layer.column_height * k if layer.shape == SceneFxLayer.Shape.COLUMN else wide, wide) * layer.squash
		if layer.moves:
			var m := pow(minf(f / layer.move_share, 1.0), layer.move_power)
			node.position = layer.offset.lerp(layer.offset_end, m) * k
			if layer.turn_degrees != Vector3.ZERO:
				var turned := node.scale  # setting the rotation keeps the size set above
				node.rotation_degrees = layer.rotation_degrees + layer.turn_degrees * m
				node.scale = turned
		if _is_shader(layer):
			(node as GeometryInstance3D).set_instance_shader_parameter("progress", f)
			if (layer.shape == SceneFxLayer.Shape.RING or layer.texture_channel >= 0) and layer.spin_degrees_per_second != 0.0:
				if layer.texture_channel >= 0 and not layer.billboard:
					node.rotate_object_local(Vector3.UP, deg_to_rad(layer.spin_degrees_per_second) * delta)  # a mesh turns itself
				else:
					(node as GeometryInstance3D).set_instance_shader_parameter("spin", deg_to_rad(layer.spin_degrees_per_second) * local)
			continue
		var hold := maxf(layer.hold_until, layer.peak)
		var a := f / layer.peak if (layer.peak > 0.0 and f < layer.peak) else 1.0 - maxf(f - hold, 0.0) / maxf(1.0 - hold, 0.001)  # avoid dividing by zero  # tune-ok
		(node as GeometryInstance3D).transparency = 1.0 - clampf(a, 0.0, 1.0) * strength
		if layer.spin_degrees_per_second != 0.0 and not layer.billboard:
			node.rotate_object_local(Vector3.UP, deg_to_rad(layer.spin_degrees_per_second) * delta)
	for ramp in _ramps:
		if ramp.step(_t):
			done = false
	if done and _t > 0.0:
		queue_free()

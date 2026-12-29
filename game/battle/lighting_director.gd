class_name LightingDirector
extends Node
## The one owner of the battle's lighting. It puts a LightingPreset on the screen (ambient, sun, rim
## light, exposure, saturation, glow, sky and floor brightness, and the toon shader's global rim and
## ambient values), and blends from one preset to another and back over a given time.
## Nothing else writes those values: not the stage builder, not the effects player.
##
## How it stays safe: it only writes the numbers of the WorldEnvironment's own Environment and of the
## lights, never swaps the Environment, so the impact frame (which lends the camera a copy for two
## frames and then puts the original back) sees the current numbers whenever it ends. A new stage, a
## restart or F9 calls `set_base`, which ends any blend. A blend started in the middle of another one
## starts from what is on screen, so nothing jumps. Presentation only.

signal blend_finished

var _env: Environment
var _sun: DirectionalLight3D
var _rim: DirectionalLight3D
var _floor_material: StandardMaterial3D
var _base: LightingPreset  # the stage's own look: what "back" means
var _live := LightingPreset.new()  # what is on screen now
var _from: LightingPreset
var _to: LightingPreset
var _seconds := 0.0
var _elapsed := 0.0
var _blending := false
var _dim_arena := 0.0  # the share of the arena's light a dim cue takes away right now
var _dim_bodies := 0.0  # the same for the lights that shape the fighters
var _over: LightingPreset  # the light of a move's backdrop, laid over whatever look is on
var _over_share := 0.0
var _grey := 0.0  # the share of the picture's colour that stopped time takes away right now
var _special: LightingPreset  # the last look blended to, whose blend_out_seconds the way back uses


## Points the director at the nodes of the stage just built. `stage_root` holds the "RimLight" and
## "Floor" nodes StageBuilder made (either may be missing: the plain look has neither).
func bind(world_env: WorldEnvironment, sun: DirectionalLight3D, stage_root: Node3D) -> void:
	_env = world_env.environment
	_sun = sun
	_rim = stage_root.get_node_or_null("RimLight") as DirectionalLight3D
	_floor_material = null
	var floor_node := stage_root.get_node_or_null("Floor") as MeshInstance3D
	if floor_node != null and floor_node.mesh != null:
		_floor_material = floor_node.mesh.surface_get_material(0) as StandardMaterial3D
	if _floor_material != null:
		# The floor glows in its own colour: the plain colour, or the mean of a checker's two.
		var texture := _floor_material.albedo_texture
		var tint := _floor_material.albedo_color
		if texture != null:
			var image := texture.get_image()
			tint = image.get_pixel(0, 0).lerp(image.get_pixel(1, 0), 0.5)  # tune-ok
		_floor_material.emission = tint
	_blending = false


## The stage's own look. Ends any blend and shows `preset` at once.
func set_base(preset: LightingPreset) -> void:
	_base = preset
	_special = null
	_blending = false
	_dim_arena = 0.0
	_dim_bodies = 0.0
	_over = null
	_over_share = 0.0
	_grey = 0.0
	_show(preset)


func base() -> LightingPreset:
	return _base


## What is on screen now (a copy; changing it changes nothing).
func current() -> LightingPreset:
	var copy := LightingPreset.new()
	copy.copy_from(_live)
	return copy


func is_blending() -> bool:
	return _blending


## Blends to `preset` over `seconds` (below 0: the preset's own `blend_in_seconds`). From any point,
## including the middle of another blend.
func blend_to(preset: LightingPreset, seconds := -1.0) -> void:
	_special = preset
	_start(preset, preset.blend_in_seconds if seconds < 0.0 else seconds)


## Blends back to the stage's look over `seconds` (below 0: the `blend_out_seconds` of the look being left).
func blend_back(seconds := -1.0) -> void:
	if _base == null:
		return
	var left := _special if _special != null else _base
	_start(_base, left.blend_out_seconds if seconds < 0.0 else seconds)
	_special = null


## Shows the stage's preset again after an edit to it (the F10 panel), unless a blend is running.
func refresh() -> void:
	if not _blending and _base != null:
		_show(_special if _special != null else _base)


## Darkens whatever look is on, blend or not: takes the share `arena` of the ambient light, the sky and the floor's
## glow away, and `bodies` of the sun and the rim light. 0, 0 = as the look says. `current` stays the undimmed look.
func set_dim(arena: float, bodies: float) -> void:
	if is_equal_approx(arena, _dim_arena) and is_equal_approx(bodies, _dim_bodies):
		return
	_dim_arena = arena
	_dim_bodies = bodies
	_write()


## Lays `preset` over whatever look is on, by `share` (1 = only the preset shows; null or 0 = the look alone). Blends
## and dims go on underneath, so taking it off shows the right look at once. A dim cue still darkens the result.
func set_overlay(preset: LightingPreset, share: float) -> void:
	_over = preset
	_over_share = share if preset != null else 0.0
	_write()


## Takes the share `share` of the colour out of the whole 3D picture, whatever look is on (WorldStop). 0 = as the
## look says. The battle display is not part of the picture and keeps its colour.
func set_grey(share: float) -> void:
	if share == _grey:
		return
	_grey = share
	_write()


func _start(target: LightingPreset, seconds: float) -> void:
	if seconds <= 0.0:
		_blending = false
		_show(target)
		blend_finished.emit()
		return
	_from = current()
	_to = target
	_seconds = seconds
	_elapsed = 0.0
	_blending = true


func _process(delta: float) -> void:
	if not _blending:
		return
	_elapsed += delta
	if _elapsed >= _seconds:
		_blending = false
		_show(_to)  # exactly the target, no leftover rounding
		blend_finished.emit()
		return
	_show(LightingPreset.mix(_from, _to, smoothstep(0.0, 1.0, _elapsed / _seconds)))


func _show(p: LightingPreset) -> void:
	_live.copy_from(p)
	_write()


## Writes the look to the screen. The only place lighting numbers are written.
func _write() -> void:
	var p := _live if _over_share <= 0.0 else LightingPreset.mix(_live, _over, _over_share)
	if _dim_arena > 0.0 or _dim_bodies > 0.0:
		if p == _live:
			p = current()
		p.ambient_energy *= 1.0 - _dim_arena
		p.sky_energy *= 1.0 - _dim_arena
		p.floor_glow *= 1.0 - _dim_arena
		p.key_energy *= 1.0 - _dim_bodies
		p.rim_energy *= 1.0 - _dim_bodies
	if _grey > 0.0:
		if p == _live:
			p = current()
		p.saturation *= 1.0 - _grey
	if _env != null:
		_env.ambient_light_color = p.ambient_color
		_env.ambient_light_energy = p.ambient_energy
		_env.background_energy_multiplier = p.sky_energy
		_env.tonemap_exposure = p.exposure
		_env.tonemap_agx_white = p.agx_white
		_env.tonemap_agx_contrast = p.agx_contrast
		_env.adjustment_enabled = absf(p.saturation - 1.0) > 0.0005  # tune-ok
		_env.adjustment_saturation = p.saturation
		_env.glow_enabled = p.glow_intensity > 0.0
		_env.glow_intensity = p.glow_intensity
		_env.glow_strength = p.glow_strength
		_env.glow_bloom = p.glow_bloom
		_env.glow_hdr_threshold = p.glow_hdr_threshold
	if _sun != null:
		_sun.light_color = p.key_color
		_sun.light_energy = p.key_energy
		_sun.rotation_degrees = Vector3(p.key_angle_degrees.x, p.key_angle_degrees.y, 0.0)
	if is_instance_valid(_rim):
		_rim.visible = p.rim_energy * p.rim_on_surfaces > 0.0
		_rim.light_color = p.rim_color
		_rim.light_energy = p.rim_energy * p.rim_on_surfaces
		_rim.light_specular = p.rim_specular
		_rim.rotation_degrees = Vector3(p.rim_angle_degrees.x, p.rim_angle_degrees.y, 0.0)
	if _floor_material != null:
		_floor_material.emission_enabled = p.floor_glow > 0.0
		_floor_material.emission_energy_multiplier = p.floor_glow
	ToonLook.set_light_globals(p)

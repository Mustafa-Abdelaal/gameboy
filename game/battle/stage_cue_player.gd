class_name StageCuePlayer
extends Node3D
## The light and the dimming that timeline cues put on the stage (CuePlayer makes one). A light is two lamps: one for
## the arena, and a weak one for the fighters, so they catch the colour and keep their own. Both swell and fade on
## game time (with a glow on the floor), and `stop` puts everything back at once (skip, restart, next move, end of the battle). Presentation only.

## The visual layer of fighters without toon materials, so a lamp can tell them from the arena (1-based).
const FIGHTER_LAYER := 3  # tune-ok

## Returns true once the player pressed skip: everything stops.
var skipped := Callable()
## The battle's lighting, which does the dimming (null = no dimming).
var lighting: LightingDirector

var _live: Array[Dictionary] = []  # {id, t, times, lamps, peaks, dim, bodies}
var _last_id := 0


func is_running(id: int) -> bool:
	return _live.any(func(item: Dictionary) -> bool: return item["id"] == id)


## Lights the stage around each of `spots` (points on the floor). `times` = seconds to come, stay and go.
## Returns the number to ask is_running() with.
func light(config: StageCueConfig, color: Color, strength: float, spots: Array[Vector3], times: Vector3, fighters: Array) -> int:
	_mark(fighters)
	var bodies := ToonLook.layer_mask() | _fighter_mask()
	var lamps: Array[OmniLight3D] = []
	var peaks: Array[float] = []
	var glows: Array[MeshInstance3D] = []
	for spot in spots:
		for on_bodies: bool in [false, true]:
			var lamp := OmniLight3D.new()
			lamp.light_color = color
			lamp.light_energy = 0.0
			lamp.light_specular = 0.0
			lamp.omni_range = config.light_range
			lamp.omni_attenuation = config.light_attenuation
			lamp.light_cull_mask = bodies if on_bodies else 0xFFFFFFFF ^ bodies  # tune-ok
			add_child(lamp)
			lamp.global_position = spot + Vector3.UP * config.light_height
			lamps.append(lamp)
			peaks.append(config.light_energy * strength * (config.light_body_share if on_bodies else 1.0))
		var glow := _floor_glow(config, color)
		add_child(glow)
		glow.global_position = spot + Vector3.UP * config.floor_glow_height
		glows.append(glow)
	return _start({"times": times, "lamps": lamps, "peaks": peaks, "glows": glows, "glow": config.floor_glow * strength})


## Takes `share` of the arena's light away for a moment.
func dim(config: StageCueConfig, share: float, times: Vector3) -> int:
	return _start({"times": times, "lamps": [] as Array[OmniLight3D], "peaks": [] as Array[float], "dim": share, "bodies": share * config.dim_body_share})


func stop() -> void:
	for item in _live:
		_remove(item)
	_live.clear()
	_show_dim()


## How much of a light shows `t` seconds after it began: 0 to 1 and back to 0.
static func level(t: float, times: Vector3) -> float:
	if t < times.x:
		return smoothstep(0.0, times.x, t)
	return 1.0 - smoothstep(0.0, times.z, t - times.x - times.y) if times.z > 0.0 else 0.0


func _start(item: Dictionary) -> int:
	_last_id += 1
	item["id"] = _last_id
	item["t"] = 0.0
	_live.append(item)
	return _last_id


func _process(delta: float) -> void:
	if _live.is_empty():
		return
	if skipped.is_valid() and skipped.call():
		stop()
		return
	for item: Dictionary in _live.duplicate():
		item["t"] += delta
		var times: Vector3 = item["times"]
		if item["t"] >= times.x + times.y + times.z:
			_remove(item)
			_live.erase(item)
			continue
		for i in item["lamps"].size():
			item["lamps"][i].light_energy = item["peaks"][i] * level(item["t"], times)
		for glow in item.get("glows", []):
			((glow as MeshInstance3D).material_override as StandardMaterial3D).albedo_color.a = item["glow"] * level(item["t"], times)
	_show_dim()


## The strongest dimming that runs.
func _show_dim() -> void:
	if not is_instance_valid(lighting):
		return
	var arena := 0.0
	var bodies := 0.0
	for item in _live:
		if item.has("dim"):
			var share := level(item["t"], item["times"])
			arena = maxf(arena, item["dim"] * share)
			bodies = maxf(bodies, item["bodies"] * share)
	lighting.set_dim(arena, bodies)


func _remove(item: Dictionary) -> void:
	for lamp in item["lamps"]:
		lamp.queue_free()
	for glow in item.get("glows", []):
		glow.queue_free()


## A round patch of light on the floor that adds its colour and fades out to its edge.
static func _floor_glow(config: StageCueConfig, color: Color) -> MeshInstance3D:
	var fade := Gradient.new()
	fade.set_color(0, Color.WHITE)  # tune-ok
	fade.set_color(1, Color.TRANSPARENT)
	fade.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CUBIC
	var spot := GradientTexture2D.new()
	spot.gradient = fade
	spot.fill = GradientTexture2D.FILL_RADIAL
	spot.fill_from = Vector2(0.5, 0.5)  # tune-ok
	spot.fill_to = Vector2(1.0, 0.5)  # tune-ok
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_texture = spot
	material.albedo_color = Color(color, 0.0)
	var mesh := PlaneMesh.new()
	mesh.size = Vector2.ONE * config.floor_glow_radius * 2.0  # tune-ok
	var glow := MeshInstance3D.new()
	glow.mesh = mesh
	glow.material_override = material
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return glow


static func _fighter_mask() -> int:
	return 1 << (FIGHTER_LAYER - 1)


## Fighters without toon materials share the arena's layer: they move to their own. Cameras and all other lights see
## every layer, so nothing else changes.
func _mark(fighters: Array) -> void:
	for view in fighters:
		if is_instance_valid(view) and view is CombatantView:
			for mesh in (view as CombatantView).body_meshes():
				if mesh.layers == 1:
					mesh.layers = _fighter_mask()

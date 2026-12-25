class_name StageAmbienceView
extends Node3D
## Draws a stage's StageAmbience: drifting motes, light shafts and a slowly turning sky. StageBuilder adds it under the
## stage, so whatever hides the arena's meshes hides these too. When the arena only goes dark (an ultimate's
## light, a dim cue) it reads that from the sky light on screen and fades with it. Presentation only.

const MOTES_SHADER := preload("res://game/battle/stage_motes.gdshader")
const SHAFTS_SHADER := preload("res://game/battle/stage_shafts.gdshader")
const SKY_TURN := &"stage_sky_turn"  # global shader parameter: moving it does not work out the sky's light again
const PRIORITY := -20  # before every effect, so an effect is always drawn over it  # tune-ok
const FULL_CIRCLE := 360.0  # tune-ok
const EVERYWHERE := AABB(Vector3.ONE * -500.0, Vector3.ONE * 1000.0)  # the shaders place them: never cull  # tune-ok

var _data: StageAmbience
var _lighting: LightingPreset
var _world_env: WorldEnvironment
var _materials: Array[ShaderMaterial] = []
var _clock := 0.0


func setup(stage: StageData, world_env: WorldEnvironment) -> void:
	_data = stage.ambience
	_lighting = stage.lighting
	_world_env = world_env
	for motes in _data.motes:
		if motes != null and motes.count > 0:
			_add(_motes_material(motes), _randoms(motes))
	if _data.shafts != null and not _data.shafts.spots.is_empty():
		_add(_shafts_material(_data.shafts), _spots(_data.shafts))
	for material in _materials:
		material.render_priority = PRIORITY
		material.set_shader_parameter("clear_reach", clear_reach(stage))
	_show()


## How far from the arena centre the fight can reach: the battle circle and the room around the enemies.
static func clear_reach(stage: StageData) -> float:
	var reach := stage.battle_radius
	for circle in stage.clear_circles:
		reach = maxf(reach, Vector2(circle.x, circle.y).length() + circle.z)
	return reach


## How much of the ambience shows with the light on screen now: 1 = all, 0 = the arena is dark.
func level() -> float:
	if _lighting == null or _lighting.sky_energy <= 0.0 or not is_instance_valid(_world_env) or _world_env.environment == null:
		return 1.0
	var share := _world_env.environment.background_energy_multiplier / _lighting.sky_energy
	return smoothstep(_data.hidden_at_light, _data.full_at_light, share)


## Degrees the sky has turned since the stage was built.
func sky_turn() -> float:
	return fposmod(_clock * _data.sky_turn_degrees_per_second, FULL_CIRCLE)


func _process(delta: float) -> void:
	_clock += delta
	_show()


func _exit_tree() -> void:
	RenderingServer.global_shader_parameter_set(SKY_TURN, 0.0)


func _show() -> void:
	var now := level()
	for material in _materials:
		material.set_shader_parameter("clock", _clock)
		material.set_shader_parameter("level", now)
	RenderingServer.global_shader_parameter_set(SKY_TURN, sky_turn())


func _add(material: ShaderMaterial, many: MultiMesh) -> void:
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	node.custom_aabb = EVERYWHERE
	_materials.append(material)
	add_child(node)


static func _many(count: int) -> MultiMesh:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE + Vector2.ONE  # from -1 to 1
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.use_custom_data = true
	many.mesh = quad
	many.instance_count = count
	for i in count:
		many.set_instance_transform(i, Transform3D.IDENTITY)
	return many


static func _randoms(motes: StageMotes) -> MultiMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = motes.random_seed
	var many := _many(motes.count)
	for i in motes.count:
		many.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
		many.set_instance_color(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	return many


static func _spots(shafts: StageShafts) -> MultiMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = shafts.random_seed
	var many := _many(shafts.spots.size())
	for i in shafts.spots.size():
		var spot := shafts.spots[i]
		many.set_instance_custom_data(i, Color(spot.x, spot.y, spot.z, rng.randf()))
		many.set_instance_color(i, Color(1, 1, 1))
	return many


static func _motes_material(motes: StageMotes) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = MOTES_SHADER
	m.set_shader_parameter("radius", Vector2(motes.radius_min, motes.radius_max))
	m.set_shader_parameter("height", Vector2(motes.height_min, motes.height_max))
	m.set_shader_parameter("wind_way", Vector2.from_angle(deg_to_rad(motes.wind_degrees)))
	m.set_shader_parameter("size", Vector2(motes.size_min, motes.size_max))
	for field: StringName in [&"near_camera", &"near_box", &"near_fade", &"wind_speed", &"rise_speed", &"speed_spread", &"sway",
			&"sway_seconds", &"color", &"color_2", &"energy", &"glow", &"softness", &"stretch", &"twinkle", &"twinkle_seconds"]:
		m.set_shader_parameter(field, motes.get(field))
	return m


func _shafts_material(shafts: StageShafts) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHAFTS_SHADER
	if _lighting != null:  # a sun shines down its own -Z
		var angle := _lighting.key_angle_degrees
		m.set_shader_parameter("to_light", Basis.from_euler(Vector3(deg_to_rad(angle.x), deg_to_rad(angle.y), 0.0)).z)
	m.set_shader_parameter("beam_length", shafts.length)
	for field: StringName in [&"color", &"strength", &"breathe", &"breathe_seconds", &"streaks", &"near_fade"]:
		m.set_shader_parameter(field, shafts.get(field))
	return m

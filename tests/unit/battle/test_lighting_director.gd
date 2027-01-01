extends GdUnitTestSuite
## Lighting presets (D01): a blend reaches its target and returns exactly, an interrupted blend does not
## jump, the impact frame during a blend puts the right environment back, glow has one writer, the validator
## rejects bad data, and every stage has a preset. No look tests: the owner judges those.

const BATTLE_SCENE := "res://game/battle/battle.tscn"
const SAVE := "user://test_lighting_director.cfg"
const ULTIMATE := "res://content/lighting/ultimate.tres"
const STAGE := "res://content/stages/marsh.tres"
const STEP := 0.05
const EPS := 0.0001


func before_test() -> void:
	SaveStore.path_override = SAVE
	SaveStore._flashes.clear()
	RunSetup.rehearse_hero = &"raiden_mei"  # her ultimate brings no light of its own
	FlashLimiter.reset_for_test()


func after_test() -> void:
	DirAccess.remove_absolute(SAVE)
	SaveStore.path_override = ""
	SaveStore._flashes.clear()
	RunSetup.rehearse_hero = &""
	FlashLimiter.reset_for_test()


## A director on a stage built from `path`, ticked by hand.
func _rig(path: String = STAGE) -> Dictionary:
	var root := Node3D.new()
	var world_env := WorldEnvironment.new()
	var sun := DirectionalLight3D.new()
	var director := LightingDirector.new()
	for node in [root, world_env, sun, director]:
		add_child(node)
		auto_free(node)
	director.set_process(false)
	var stage := load(path) as StageData
	StageBuilder.build(stage, root, world_env, sun)
	director.bind(world_env, sun, root)
	director.set_base(stage.lighting)
	return {"director": director, "env": world_env.environment, "sun": sun, "root": root, "stage": stage}


func _tick(director: LightingDirector, seconds: float) -> void:
	var left := seconds
	while left > 0.0:
		director._process(minf(STEP, left))
		left -= STEP


## Every number a preset sets, read back from the screen's own objects.
func _screen(rig: Dictionary) -> Array:
	var env: Environment = rig["env"]
	var sun: DirectionalLight3D = rig["sun"]
	var rim := (rig["root"] as Node3D).get_node("RimLight") as DirectionalLight3D
	return [
		env.ambient_light_color, env.ambient_light_energy, env.background_energy_multiplier, env.tonemap_exposure,
		env.tonemap_agx_white, env.tonemap_agx_contrast, env.adjustment_saturation, env.glow_enabled, env.glow_intensity,
		env.glow_strength, env.glow_bloom, env.glow_hdr_threshold, sun.light_color, sun.light_energy, sun.rotation_degrees,
		rim.light_color, rim.light_energy, rim.rotation_degrees, rim.visible,
	]


func _distance(a: Array, b: Array) -> float:
	var worst := 0.0
	for i in a.size():
		if a[i] is Color:
			worst = maxf(worst, maxf(maxf(absf(a[i].r - b[i].r), absf(a[i].g - b[i].g)), absf(a[i].b - b[i].b)))
		elif a[i] is Vector3:
			worst = maxf(worst, (a[i] - b[i]).length())
		elif a[i] is bool:
			worst = maxf(worst, 0.0 if a[i] == b[i] else 1.0)
		else:
			worst = maxf(worst, absf(float(a[i]) - float(b[i])))
	return worst


# --- Blending ---------------------------------------------------------------------

func test_mix_gives_exact_ends_and_the_middle_between() -> void:
	var a := (load(STAGE) as StageData).lighting
	var b := load(ULTIMATE) as LightingPreset
	var start := LightingPreset.mix(a, b, 0.0)
	var end := LightingPreset.mix(a, b, 1.0)
	var middle := LightingPreset.mix(a, b, 0.5)
	for field in LightingPreset.BLENDED:
		assert_that(start.get(field)).is_equal(a.get(field))
		assert_that(end.get(field)).is_equal(b.get(field))
	assert_float(middle.key_energy).is_equal_approx((a.key_energy + b.key_energy) / 2.0, EPS)
	assert_float(middle.ambient_color.r).is_equal_approx((a.ambient_color.r + b.ambient_color.r) / 2.0, EPS)


func test_grey_takes_colour_from_any_look_and_gives_it_back() -> void:
	var rig := _rig()
	var director: LightingDirector = rig.values().filter(func(v: Variant) -> bool: return v is LightingDirector)[0]
	var colour := director.current().saturation
	director.set_grey(0.75)
	assert_float(director._env.adjustment_saturation).is_equal_approx(colour * 0.25, EPS)
	assert_float(director.current().saturation).is_equal_approx(colour, EPS)  # the look itself is not changed
	director.set_grey(0.0)
	assert_float(director._env.adjustment_saturation).is_equal_approx(colour, EPS)
	director.set_grey(1.0)
	director.set_base(director.base())
	assert_float(director._env.adjustment_saturation).is_equal_approx(colour, EPS)


func test_a_blend_reaches_the_target_and_comes_back_exactly() -> void:
	var rig := _rig()
	var director: LightingDirector = rig["director"]
	var before := _screen(rig)
	var ult := load(ULTIMATE) as LightingPreset
	director.blend_to(ult)
	assert_bool(director.is_blending()).is_true()
	_tick(director, 0.1)
	assert_float(_distance(_screen(rig), before)).is_greater(0.01)  # on its way
	_tick(director, ult.blend_in_seconds)
	assert_bool(director.is_blending()).is_false()
	assert_float((rig["env"] as Environment).ambient_light_energy).is_equal_approx(ult.ambient_energy, EPS)
	assert_float((rig["sun"] as DirectionalLight3D).light_energy).is_equal_approx(ult.key_energy, EPS)
	assert_float((rig["env"] as Environment).glow_intensity).is_equal_approx(ult.glow_intensity, EPS)
	director.blend_back()
	_tick(director, ult.blend_out_seconds + 0.2)
	assert_bool(director.is_blending()).is_false()
	assert_float(_distance(_screen(rig), before)).is_equal(0.0)  # not "close": the same numbers


func test_the_toon_shader_values_follow_the_blend() -> void:
	var rig := _rig()
	var director: LightingDirector = rig["director"]
	var ult := load(ULTIMATE) as LightingPreset
	director.blend_to(ult)
	_tick(director, 0.1)
	var halfway := ToonLook.last_globals  # the values sent to the shader move with the blend
	assert_float(halfway.ambient_energy).is_greater(ult.ambient_energy)
	assert_float(halfway.ambient_energy).is_less((rig["stage"] as StageData).lighting.ambient_energy)
	_tick(director, ult.blend_in_seconds)
	assert_float(ToonLook.last_globals.ambient_energy).is_equal_approx(ult.ambient_energy, EPS)
	assert_float(ToonLook.last_globals.rim_energy).is_equal_approx(ult.rim_energy, EPS)
	assert_object(ToonLook.last_globals.rim_color).is_equal(ult.rim_color)


func test_interrupting_a_blend_does_not_jump() -> void:
	var rig := _rig()
	var director: LightingDirector = rig["director"]
	var ult := load(ULTIMATE) as LightingPreset
	director.blend_to(ult)
	_tick(director, 0.1)
	var at_interrupt := _screen(rig)
	director.blend_back()  # from any point: back to the stage
	assert_float(_distance(_screen(rig), at_interrupt)).is_equal(0.0)  # nothing moved when it was asked
	director._process(STEP)
	var step_back := _distance(_screen(rig), at_interrupt)
	assert_float(step_back).is_less(0.35)  # a normal small step, not a jump to either end
	director.blend_to(ult, 1.0)  # and again, from the middle of the way back
	var again := _screen(rig)
	director._process(STEP)
	assert_float(_distance(_screen(rig), again)).is_less(0.35)


func test_a_new_stage_ends_any_blend() -> void:
	var rig := _rig()
	var director: LightingDirector = rig["director"]
	director.blend_to(load(ULTIMATE) as LightingPreset)
	_tick(director, 0.1)
	var other := load("res://content/stages/cave.tres") as StageData
	director.set_base(other.lighting)
	assert_bool(director.is_blending()).is_false()
	assert_float((rig["env"] as Environment).ambient_light_energy).is_equal_approx(other.lighting.ambient_energy, EPS)


# --- The impact frame during a blend --------------------------------------------------

func test_the_impact_frame_during_a_blend_puts_the_right_environment_back() -> void:
	var battle: Node3D = load(BATTLE_SCENE).instantiate()
	add_child(battle)
	auto_free(battle)
	battle._impact.stop()
	battle._impact.set_process(false)
	var director: LightingDirector = battle.lighting
	var world_env := battle.get_node("WorldEnvironment") as WorldEnvironment
	var ult := load(ULTIMATE) as LightingPreset
	var camera_before: Environment = battle._camera.environment
	var env_before := world_env.environment
	director.blend_to(ult, 1.0)
	director._process(0.3)
	assert_bool(battle._impact.play(battle.config.feedback, battle.views.values(), Vector2.ONE / 2.0)).is_true()
	assert_bool(battle._camera.environment.glow_enabled).is_false()  # the paper look
	director._process(0.3)  # the blend goes on underneath
	battle._impact.stop()
	assert_object(battle._camera.environment).is_same(camera_before)
	assert_object(world_env.environment).is_same(env_before)  # the director never swaps it
	assert_float(world_env.environment.ambient_light_energy).is_equal_approx(director.current().ambient_energy, EPS)
	director._process(1.0)
	assert_float(world_env.environment.ambient_light_energy).is_equal_approx(ult.ambient_energy, EPS)
	assert_bool(world_env.environment.glow_enabled).is_true()


# --- One owner for glow ---------------------------------------------------------------

func test_glow_has_one_writer() -> void:
	var writers := PackedStringArray()
	var finder := RegEx.create_from_string("\\.glow_\\w+\\s*=[^=]")
	for path in _scripts_under("res://game"):
		if finder.search(FileAccess.get_file_as_string(path)) != null:
			writers.append(path.get_file())
	writers.sort()
	# The director owns the world's glow; the impact frame only switches it off on its own copy for the paper look.
	assert_array(Array(writers)).is_equal(["impact_frame.gd", "lighting_director.gd"])
	var fields := (VfxConfig.new() as Object).get_property_list().map(func(p: Dictionary) -> String: return p["name"])
	for field: String in fields:
		assert_bool(field.begins_with("glow_")).override_failure_message("vfx.tres still has " + field).is_false()


func _scripts_under(dir: String) -> PackedStringArray:
	var out := PackedStringArray()
	for file in DirAccess.get_files_at(dir):
		if file.ends_with(".gd"):
			out.append(dir.path_join(file))
	for sub in DirAccess.get_directories_at(dir):
		out.append_array(_scripts_under(dir.path_join(sub)))
	return out


# --- Data -------------------------------------------------------------------------------

func test_every_stage_has_a_preset_and_the_plain_look_too() -> void:
	var stages := Content.registry.all_of(&"StageData")
	assert_int(stages.size()).is_greater(5)
	for stage: StageData in stages:
		assert_object(stage.lighting).override_failure_message("%s has no preset" % stage.id).is_not_null()
	assert_object((load("res://content/presentation/battle_presentation.tres") as BattlePresentationConfig).plain_lighting).is_not_null()


func test_the_validator_rejects_bad_light_data() -> void:
	var good := load(ULTIMATE) as LightingPreset
	assert_array(Array(ContentValidator.validate([good]))).is_empty()
	var bad := good.duplicate() as LightingPreset
	bad.glow_intensity = -0.5
	bad.key_energy = -1.0
	bad.blend_in_seconds = -1.0
	bad.id = &""
	var problems := ContentValidator.validate([bad])
	assert_int(problems.size()).is_greater(3)
	var stage := (load(STAGE) as StageData).duplicate() as StageData
	stage.lighting = null
	assert_array(Array(ContentValidator.validate([stage]))).is_not_empty()

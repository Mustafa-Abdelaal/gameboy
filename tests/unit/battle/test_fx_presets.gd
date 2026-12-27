extends GdUnitTestSuite
## Ready-made effects (FxPreset, picked by name in an FxScheduleEntry): the shipped files are sound, wrong words
## are caught, each palette has its own materials, and time, place and landing follow from the picked words.

const FRAME := 1.0 / 60.0
const SHELF: Array[StringName] = [
	&"glint", &"bolt_small", &"hit_burst", &"embers", &"dust_puff", &"blast", &"shock_floor", &"ground_slam",
	&"charge_gather", &"magic_circle", &"pillar", &"aftermath_smoke",
	&"slash_arc", &"blade_trail", &"hit_blunt", &"dash_lines", &"vanish_mark", &"appear_mark", &"aura", &"launch_streak", &"mega_blast", &"soot_cloud", &"debris_rocks", &"ground_crack",
	&"ground_press", &"lump_burst", &"spark_shower", &"glitter", &"ember_drift", &"mote_gather", &"drops", &"air_streaks", &"lens_cinders", &"afterglow", &"paper_dust", &"body_trail",
	&"splinters", &"stamp_rim", &"drips", &"lens_lumps", &"blade_afterimage",
]

var _actor: Node3D
var _target: Node3D
var _camera: Camera3D
var _player: FxSchedulePlayer


func before_test() -> void:
	_actor = _fighter(Vector3(-3, 0, 0))
	var skeleton := Skeleton3D.new()
	skeleton.add_bone("hand")
	skeleton.set_bone_rest(0, Transform3D(Basis.IDENTITY, Vector3(0, 1, 0)))
	skeleton.reset_bone_poses()
	_actor.add_child(skeleton)
	_target = _fighter(Vector3(3, 0, 0))
	_camera = Camera3D.new()
	_camera.position = Vector3(0, 2, 8)
	add_child(_camera)
	auto_free(_camera)
	_player = FxSchedulePlayer.new()
	add_child(_player)
	auto_free(_player)
	_player.set_process(false)  # stepped by hand


func _fighter(at: Vector3) -> Node3D:
	var node := Node3D.new()
	add_child(node)
	auto_free(node)
	node.position = at
	return node


func _picks() -> FxPicks:
	return load(FxPicks.PATH) as FxPicks


func _preset(id: StringName) -> FxPreset:
	return load(FxPreset.path_for(id)) as FxPreset


func _entry(id: StringName, at := "contact") -> FxScheduleEntry:
	var e := FxScheduleEntry.new()
	e.preset = id
	e.at = at
	e.bone = &"hand"
	return e


func _play(entries: Array[FxScheduleEntry], contact_in: float) -> void:
	var schedule := FxSchedule.new()
	schedule.entries = entries
	_player.play(schedule, _actor, _target, [_target] as Array[Node3D], _camera, [] as Array[Node], contact_in)


func _step(seconds: float) -> void:
	for i in roundi(seconds / FRAME):
		_player._process(FRAME)


func _spawn(look: SceneFxLook, palette: SceneFxPalette) -> SceneFx:
	var fx := SceneFx.new()
	fx.look = look
	fx.palette = palette
	add_child(fx)
	auto_free(fx)
	return fx


func _material(fx: SceneFx) -> Material:
	for ramp in fx._ramps:
		if ramp.layer.kind == SceneFxRampLayer.Kind.CARD:
			return (ramp.node as GeometryInstance3D).material_override
	return null


func _layer(look: SceneFxLook, id: StringName) -> SceneFxRampLayer:
	for layer: SceneFxRampLayer in look.layers:
		if layer.name == id:
			return layer
	return null


func _ramp(fx: SceneFx, id: StringName) -> SceneFxRamp:
	for ramp in fx._ramps:
		if ramp.layer.name == id:
			return ramp
	return null


func test_shipped_presets_and_words_are_sound() -> void:
	var picks := _picks()
	assert_array(picks.validate()).is_empty()
	assert_array(picks.palettes.keys()).contains([&"light", &"fire", &"crimson", &"steel"])
	for id: StringName in SHELF:
		assert_array(_preset(id).validate(picks)).override_failure_message(str(id)).is_empty()


func test_the_battle_start_warms_every_preset() -> void:
	var registry := ContentRegistry.new()  # ShaderWarmup draws every FxPreset the registry holds
	registry.load_all()
	for id in SHELF:
		assert_array(registry.ids_of(&"FxPreset")).contains([id])


func test_the_blast_asks_before_it_flashes_and_stays_solid_when_refused() -> void:
	var look := _preset(&"blast").look
	assert_bool(look.flash_gated).is_true()
	for id: StringName in [&"burst", &"cloud", &"dark_cloud"]:
		assert_bool(_layer(look, id).dims_heat_only).override_failure_message(str(id)).is_true()
		assert_int(_layer(look, id).draw_order).is_less(0)


func test_the_holes_of_a_big_cloud_stay_where_they_opened() -> void:
	var fx := _spawn(_preset(&"blast").look, _picks().palettes[&"crimson"])
	var cloud := _ramp(fx, &"cloud")
	var layer := cloud.layer
	cloud.step(layer.delay + layer.life * 0.5)
	var node := cloud.node as GeometryInstance3D
	var holes: float = node.get_instance_shader_parameter(&"holes_at")
	var outline: float = node.get_instance_shader_parameter(&"variant")
	var cell: float = node.get_instance_shader_parameter(&"cell")
	cloud.step(layer.delay + layer.life * 0.8)
	assert_float(node.get_instance_shader_parameter(&"holes_at")).is_equal(holes)
	assert_float(node.get_instance_shader_parameter(&"variant")).is_not_equal(outline)
	assert_float(node.get_instance_shader_parameter(&"cell")).is_greater(cell)


func test_gathered_bits_start_outside_and_fly_in() -> void:
	var fx := _spawn(_preset(&"charge_gather").look, _picks().palettes[&"light"])
	var bits := _ramp(fx, &"in_1").node as CPUParticles3D
	assert_int(bits.emission_shape).is_equal(CPUParticles3D.EMISSION_SHAPE_SPHERE_SURFACE)
	assert_float(bits.radial_accel_max).is_less(0.0)


func test_validator_names_the_wrong_word() -> void:
	var e := _entry(&"no_such_preset", "contact*3")
	e.palette = &"pink"
	e.size = &"XXXL"
	e.weight = &"huge"
	e.direction = &"sideways"
	var schedule := FxSchedule.new()
	schedule.entries = [e]
	var problems := "\n".join(ContentValidator.validate([_picks(), schedule]))
	for word: String in ["no_such_preset", "pink", "XXXL", "huge", "sideways", "contact*3"]:
		assert_str(problems).contains(word)


func test_validator_rejects_unknown_roles_and_layers_that_start_together() -> void:
	var preset := _preset(&"hit_burst").duplicate(true) as FxPreset
	for layer: SceneFxRampLayer in preset.look.layers:
		layer.delay = 0.0
	(preset.look.layers[0] as SceneFxRampLayer).tone_mid = &"purple"
	var problems := "\n".join(preset.validate(_picks()))
	assert_str(problems).contains("'purple' is not a colour role").contains("start at 1")


func test_a_palette_has_its_own_material_and_shares_it() -> void:
	var look := _preset(&"hit_burst").look.duplicate(true) as SceneFxLook
	var light: SceneFxPalette = _picks().palettes[&"light"]
	var fire: SceneFxPalette = _picks().palettes[&"fire"]
	var first := _material(_spawn(look, light))
	assert_object(first).is_not_null()
	assert_object(_material(_spawn(look, light))).is_same(first)
	assert_object(_material(_spawn(look, fire))).is_not_same(first)
	assert_object(_material(_spawn(look, light))).is_same(first)
	for layer in look.layers:
		layer.drop_runtime()
		assert_dict(layer.runtime_by_palette).is_empty()


func test_moments_count_from_the_contact() -> void:
	var picks := _picks()
	assert_float(picks.offset_of("contact", 14)).is_equal_approx(-14 / 60.0, 0.0001)
	assert_float(picks.offset_of("contact-24", 14)).is_equal_approx(-24 / 60.0, 0.0001)
	assert_float(picks.offset_of("contact+6", 0)).is_equal_approx(6 / 60.0, 0.0001)


func test_it_stays_until_its_last_piece_is_gone() -> void:
	var preset := _preset(&"hit_burst")
	for layer: SceneFxRampLayer in preset.look.layers:
		assert_float(preset.seconds()).is_greater_equal(layer.end_time() - 0.0001)
	_play([_entry(&"hit_burst")], 0.5)
	_step(0.4)
	assert_int(_player.get_child_count()).is_equal(0)
	_step(0.2)
	assert_int(_player.get_child_count()).is_equal(1)
	_step(preset.seconds() - 0.2)
	assert_bool(_player.is_playing()).is_true()
	_step(0.3)
	assert_bool(_player.is_playing()).is_false()


func test_a_crater_lies_on_after_the_move_and_then_goes() -> void:
	var preset := _preset(&"ground_crack")
	assert_float(preset.after_seconds).is_greater(0.0)
	_play([_entry(&"ground_crack")], 0.0)
	_step(preset.seconds() - preset.after_seconds + 0.05)
	assert_bool(_player.is_playing()).is_false()  # the move does not wait for it
	assert_int(_player.get_child_count()).is_equal(1)
	_play([_entry(&"hit_burst")], 0.0)  # the next move does not take it away
	assert_int(_player.get_child_count()).is_equal(2)
	_step(preset.after_seconds)
	assert_int(_player.get_child_count()).is_equal(0)


func test_a_restart_and_a_skip_take_the_crater_away() -> void:
	_play([_entry(&"ground_crack")], 0.0)
	_step(0.5)
	_player.stop()  # broken off in the middle: nothing stays
	assert_int(_player.get_child_count()).is_equal(0)
	var preset := _preset(&"ground_crack")
	_play([_entry(&"ground_crack")], 0.0)
	_step(preset.seconds() - preset.after_seconds + 0.05)
	_player.sweep()
	assert_int(_player.get_child_count()).is_equal(0)


func test_a_bolt_leaves_the_hand_and_lands_on_the_blow() -> void:
	var chest := _target.position + Vector3.UP * _picks().reference_height * _picks().chest_share
	for contact_in: float in [0.5, 0.1]:  # the second is shorter than its flight
		_play([_entry(&"bolt_small")], contact_in)
		var fly := minf(_preset(&"bolt_small").fly_frames / _picks().fps, contact_in)
		_step(contact_in - fly + FRAME)
		var bolt := _player.get_child(0) as Node3D
		assert_float(bolt.global_position.distance_to(Vector3(-3, 1, 0))).is_less(1.5)
		_step(fly)
		assert_float(bolt.global_position.distance_to(chest)).is_less(0.05)
		_player.stop()
		assert_bool(_player.is_playing()).is_false()


func test_flashes_off_reaches_the_effect() -> void:
	_player.flash_strength = func() -> float: return 0.3
	_play([_entry(&"hit_burst")], 0.0)
	_player._process(FRAME)
	var fx := _player.get_child(0).get_child(0) as SceneFx
	assert_float(fx.strength).is_equal_approx(0.3, 0.0001)


## A closing battle takes effects out of the tree while the skeleton still calls them: no camera, no error.
func test_an_effect_out_of_the_tree_asks_for_no_camera() -> void:
	var skeleton := _actor.get_child(0) as Skeleton3D
	var fx := SceneFx.new()
	fx.look = _preset(&"blade_trail").look
	fx.palette = _picks().palettes[&"steel"]
	fx.blade = BladeHold.find(_actor, [&"hand"] as Array[StringName])
	add_child(fx)
	auto_free(fx)
	for i in 3:
		skeleton.set_bone_pose_rotation(0, Quaternion(Vector3.BACK, i * 0.4))
		fx._process(FRAME)
	remove_child(fx)
	await assert_error(func() -> void: skeleton.skeleton_updated.emit()).is_success()
	await assert_error(func() -> void: fx.aim_turn(fx)).is_success()
	await assert_error(func() -> void: fx.bulge_side(0.0)).is_success()
	var cues := CuePlayer.new()  # never added: a look cue's head still asks it where the camera is
	auto_free(cues)
	await assert_error(func() -> void: cues._seen_by(TimelineCue.LOOK_AT_CAMERA, null)).is_success()

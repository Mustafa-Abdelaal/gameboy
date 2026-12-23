extends GdUnitTestSuite
## Ready-made effects (FxPreset, picked by name in an FxScheduleEntry): the shipped files are sound, wrong words
## are caught, each palette has its own materials, and time, place and landing follow from the picked words.

const FRAME := 1.0 / 60.0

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


func test_shipped_presets_and_words_are_sound() -> void:
	var picks := _picks()
	assert_array(picks.validate()).is_empty()
	assert_array(picks.palettes.keys()).contains([&"light", &"fire"])
	for id: StringName in [&"glint", &"bolt_small", &"hit_burst", &"embers", &"dust_puff"]:
		assert_array(_preset(id).validate(picks)).is_empty()


func test_validator_names_the_wrong_word() -> void:
	var e := _entry(&"no_such_preset", "contact*3")
	e.palette = &"pink"
	e.size = &"XXL"
	e.weight = &"huge"
	e.direction = &"sideways"
	var schedule := FxSchedule.new()
	schedule.entries = [e]
	var problems := "\n".join(ContentValidator.validate([_picks(), schedule]))
	for word: String in ["no_such_preset", "pink", "XXL", "huge", "sideways", "contact*3"]:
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

extends GdUnitTestSuite
## A hero's mouth moves with the voice line: open only while one of the hero's own lines plays, closed after it,
## laid over the expression of the moment, and shut when the line is cut off. The test puts its own clock in
## (FacePlayer.voice_now), so nothing has to sound.

const VIEW_SCENE := preload("res://game/battle/combatant_view.tscn")
const CONFIG_PATH := "res://content/presentation/battle_presentation.tres"
const STEP := 1.0 / 60.0

var _line := ["", 0.0]


func _view(who := "alice") -> CombatantView:
	var view: CombatantView = VIEW_SCENE.instantiate()
	view.auto_tick = false  # this test drives the clock
	add_child(view)
	auto_free(view)
	view.setup(Combatant.from_character(load("res://content/characters/%s.tres" % who), 0), load(CONFIG_PATH))
	view._face.set_process(false)
	view._face.voice_now = func() -> Array: return _line
	_line = ["", 0.0]
	_tick(view, 0.5)
	return view


func _tick(view: CombatantView, seconds: float) -> void:
	for i in roundi(seconds / STEP):
		view.tick(STEP)
		view._face.speak(STEP)


func _mouth() -> FaceMouth:
	return FaceExpressions.load_all().set_for(&"alice_default").mouth


## A file of hers and the second at which its mouth is widest.
func _widest() -> Array:
	var t := _mouth().timings
	var file: String = t.lines.keys()[0]
	var list := t.lines[file]
	var best := 0
	for i in list.size():
		if list[i] > list[best]:
			best = i
	return ["%s%s.wav" % [t.folder, file], best * t.step]


## Name of a mouth shape -> its value on the model now.
func _shapes(view: CombatantView) -> Dictionary:
	var out := {}
	for mesh: MeshInstance3D in view.find_children("*", "MeshInstance3D", true, false):
		for i in mesh.get_blend_shape_count():
			var shape: String = mesh.mesh.get_blend_shape_name(i)
			if shape.begins_with(_mouth().mouth_prefix):
				out[shape] = snappedf(mesh.get_blend_shape_value(i), 0.001)
	return out


func test_open_while_she_speaks_and_the_expression_again_after() -> void:
	var view := _view()
	view.hold_face(&"half_smile")
	_tick(view, 0.5)
	var smile := _shapes(view)
	_line = _widest()
	_tick(view, STEP)
	var speaking := _shapes(view)
	for shape in _mouth().open_shapes:
		assert_float(speaking[shape]).is_greater(smile[shape] + 0.1)
	assert_float(speaking[&"Mouth_Smile01"]).is_greater(0.0)  # still smiling
	assert_str(String(view._face.current_expression())).is_equal("half_smile")
	_line = [_line[0], 1000.0]  # the line has run out
	_tick(view, _mouth().close_seconds + STEP)
	assert_dict(_shapes(view)).is_equal(smile)


func test_a_wide_smile_closes_between_two_words() -> void:
	var view := _view()
	view.hold_face(&"innocent")
	_tick(view, 0.5)
	var smile := _shapes(view)
	_line = [_widest()[0], 0.0]  # the line has begun, no sound yet
	_tick(view, _mouth().close_seconds + STEP)
	var closed := _shapes(view)
	var wide := 0
	for shape: String in smile:
		if absf(smile[shape]) > 0.1:
			wide += 1
			assert_float(absf(closed[shape])).is_less(absf(smile[shape]))
	assert_int(wide).is_greater(0)


func test_a_cut_line_closes_the_mouth_softly_and_soon() -> void:
	var view := _view()
	var closed := _shapes(view)
	_line = _widest()
	_tick(view, STEP)
	_line = ["", 0.0]
	_tick(view, STEP)
	assert_dict(_shapes(view)).is_not_equal(closed)  # no jump
	_tick(view, _mouth().close_seconds + STEP)
	assert_dict(_shapes(view)).is_equal(closed)


func test_the_mouth_goes_on_while_a_hit_stop_holds_the_body() -> void:
	var view := _view()
	var closed := _shapes(view)
	_line = _widest()
	view._face.speak(STEP)  # no tick of the body
	assert_dict(_shapes(view)).is_not_equal(closed)
	_line = ["", 0.0]
	view._face.speak(1.0)
	assert_dict(_shapes(view)).is_equal(closed)


func test_another_voice_leaves_her_mouth_shut() -> void:
	var view := _view()
	var closed := _shapes(view)
	_line = ["res://assets/audio/saber/voice/Ev_vo_avatar_atk_cast_saber_01.wav", 0.2]
	_tick(view, STEP)
	assert_dict(_shapes(view)).is_equal(closed)


func test_a_face_without_a_mouth_is_never_asked() -> void:
	var view := _view()
	var plain := FaceExpressions.load_all().set_for(&"alice_default").duplicate() as FaceSet
	plain.mouth = null
	var model := view._face.get_parent()
	var body := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var face := FacePlayer.new()
	model.add_child(face)
	face._setup(plain, body.get_node(body.root_node))
	assert_bool(face.is_processing()).is_false()


## Every mesh that has the shape opens: Gintoki's is in his skin and his lower teeth, the others' in one face.
func test_a_hero_opens_the_mouth_for_his_own_line(who: String, test_parameters := [["gintoki"], ["mydei"], ["jotaro"]]) -> void:
	var view := _view(who)
	var mouth: FaceMouth = FaceExpressions.load_all().set_for(StringName(who + "_default")).mouth
	var shape: StringName = mouth.open_shapes.keys()[0]
	var file: String = mouth.timings.lines.keys()[0]
	var list := mouth.timings.lines[file]
	var best := 0
	for i in list.size():
		if list[i] > list[best]:
			best = i
	var open := func() -> Array:
		var out := []
		for mesh: MeshInstance3D in view.find_children("*", "MeshInstance3D", true, false):
			var i := mesh.find_blend_shape_by_name(shape)
			if i >= 0:
				out.append(snappedf(mesh.get_blend_shape_value(i), 0.001))
		return out
	var closed: Array = open.call()
	assert_array(closed).is_not_empty()
	_line = ["%s%s.wav" % [mouth.timings.folder, file], best * mouth.timings.step]
	_tick(view, STEP)
	for i in closed.size():
		assert_float(open.call()[i]).is_greater(closed[i] + 0.3)
	_line = ["", 0.0]
	_tick(view, 1.0)
	assert_array(open.call()).is_equal(closed)


## "Ora" is Star Platinum's cry: its lines are in the timings, all closed.
func test_jotaro_keeps_his_mouth_shut_while_star_platinum_shouts() -> void:
	var view := _view("jotaro")
	var timings := FaceExpressions.load_all().set_for(&"jotaro_default").mouth.timings
	var closed := view._face.get_parent().find_child("Face", true, false) as MeshInstance3D
	var i := closed.find_blend_shape_by_name(&"Mouth_Open")
	var shut := closed.get_blend_shape_value(i)
	var shouts := 0
	for file: String in timings.lines:
		if file.begins_with("jotaro_ora_"):
			shouts += 1
			_line = ["%s%s.wav" % [timings.folder, file], 0.3]
			_tick(view, STEP)
			assert_float(closed.get_blend_shape_value(i)).is_equal(shut)
	assert_int(shouts).is_greater(0)


## The real sound player: the clock runs with the sound and stops with it.
func test_the_hub_tells_which_line_sounds_and_for_how_long() -> void:
	var hub := AudioHub.new()
	add_child(hub)
	auto_free(hub)
	hub.map = AudioMap.load_all()
	assert_float(hub.voice_seconds()).is_equal(0.0)
	hub.play_sfx(&"alice_vo_ult_once")
	assert_bool(_mouth().timings.has_file(hub.voice_path())).is_true()
	await get_tree().create_timer(0.3).timeout
	assert_float(hub.voice_seconds()).is_greater(0.0)
	hub._voice.stop()
	assert_str(hub.voice_path()).is_empty()
	assert_float(hub.voice_seconds()).is_equal(0.0)


func test_the_validator_names_broken_timings() -> void:
	var good := _mouth().timings
	assert_array(good.validate()).is_empty()
	var bad := good.duplicate() as MouthTimings
	var file: String = good.lines.keys()[0]
	bad.lines = {file: PackedFloat32Array([0.0, 1.5, 0.2]), "no_such_file": PackedFloat32Array([0.0])} as Dictionary[String, PackedFloat32Array]
	var said := "\n".join(bad.validate())
	for part in ["start and end closed", "outside 0 to 1", "another length", "no sound file"]:
		assert_str(said).contains(part)


func test_the_validator_wants_a_mouth_for_every_line_in_the_heros_folder() -> void:
	var map := AudioMap.new()
	var line := AudioEntry.new()
	line.key = &"alice_vo_new"
	line.bus = AudioHub.VOICE_BUS
	line.path = _mouth().timings.folder + "new.wav"
	map.sounds = [line] as Array[AudioEntry]
	var problems := PackedStringArray()
	ContentValidator._check_mouths([map, _mouth().timings], problems)
	assert_str("\n".join(problems)).contains("new.wav")


func test_a_mouth_shape_must_be_on_the_face() -> void:
	var mouth := _mouth().duplicate() as FaceMouth
	mouth.open_shapes = {&"Mouth_Nowhere": 1.0} as Dictionary[StringName, float]
	var library: AnimationLibrary = FaceExpressions.load_all().set_for(&"alice_default").library
	assert_str("\n".join(mouth.validate(library))).contains("Mouth_Nowhere")

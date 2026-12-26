extends GdUnitTestSuite
## The clip words at the end of a cue's line, and what a creature (a prop with a skeleton) does with them.

const CONFIG := "res://content/presentation/prop_cues.tres"
const CREATURE := "res://game/dev/props/stand_in_creature.tscn"
const LOOK := "res://game/dev/companions/stand_in_look.tres"
const NAMES: Array = [&"imported/Ani_StandBy", &"custom/Slash", &"Idle"]
const LINES: Array[String] = ["-60 appear beside_hero 1 clip Ani_Skill02_Ready", "-40 fly straight 1 clip Ani_MazeAttack01",
		"-20 hover front_of_target 1 clip Ani_Skill01 hit 30", "20>30 fade front_of_target 1"]
const HEIGHT := 1.7

var _frame := 0.0
var _player: PropPlayer
var _views: Array[CombatantView] = []


func before_test() -> void:
	_views.clear()
	for at: Vector3 in [Vector3.ZERO, Vector3(0, 0, 6)]:
		var view: CombatantView = auto_free(preload("res://game/battle/combatant_view.tscn").instantiate())
		view.auto_tick = false
		add_child(view)
		view.home_position = at
		view.position = at
		_views.append(view)
	_player = auto_free(PropPlayer.new())
	_player.height_of = func(_view: CombatantView) -> float: return HEIGHT
	add_child(_player)
	_player.set_process(false)


func _read(text: String) -> ClipWords:
	return ClipWords.read(text.split(" "))


func _launch() -> PropPlayer.Prop:
	_frame = -60.0
	_player.launch(load(CREATURE), PropPath.parse(PackedStringArray(LINES)), load(CONFIG), func() -> float: return _frame, _views[0], _views[1])
	return _player._live[0]


func _go_to(frame: float) -> void:
	_player._process((frame - _frame) / ClipWords.FPS)
	while _frame < frame:
		_frame = minf(_frame + 1.0, frame)
		_player._process(1.0 / ClipWords.FPS)


func _body(prop: PropPlayer.Prop) -> CompanionBody:
	return (prop.own as CreatureProp).body


func test_the_words_are_read() -> void:
	var clip := _read("clip Slash hit 12 on 3 x1.5")
	assert_str(clip.problem).is_empty()
	assert_str(String(clip.name)).is_equal("Slash")
	assert_array([clip.hit, clip.on, clip.speed]).is_equal([12.0, 3.0, 1.5])
	for wrong: String in ["clip", "clip Slash hit", "clip Slash on 3", "clip Slash fast", "clip Slash x0", "clip Slash hit -2"]:
		assert_str(_read(wrong).problem).override_failure_message(wrong).is_not_empty()


func test_a_clip_with_a_hit_shows_that_frame_on_the_hit() -> void:
	var clip := _read("clip Slash hit 12")
	assert_float(clip.second_at(0.0, -30.0, 2.0, false)).is_equal_approx(0.4, 0.0001)
	assert_float(clip.second_at(-20.0, -30.0, 2.0, false)).is_less(0.0)  # not begun yet
	assert_float(clip.second_at(900.0, -30.0, 2.0, false)).is_equal(2.0)
	assert_float(_read("clip Slash hit 12 on 6 x2").second_at(3.0, -30.0, 2.0, false)).is_equal_approx(0.2, 0.0001)
	assert_float(_read("clip Idle").second_at(45.0, 0.0, 1.0, true)).is_equal_approx(0.5, 0.0001)


func test_a_short_name_finds_the_clip_in_its_folder() -> void:
	assert_str(String(ClipWords.full_name(&"Slash", NAMES))).is_equal("custom/Slash")
	assert_str(String(ClipWords.full_name(&"imported/Ani_StandBy", NAMES))).is_equal("imported/Ani_StandBy")
	assert_str(String(ClipWords.full_name(&"Ani", NAMES))).is_empty()


func test_a_prop_line_may_end_in_a_clip() -> void:
	var path := PropPath.parse(PackedStringArray(LINES))
	assert_array(Array(path.problems)).is_empty()
	assert_str(String(path.clips[2].name)).is_equal("Ani_Skill01")
	assert_that(path.clips[3]).is_null()
	assert_int(path.clip_line(3)).is_equal(2)
	assert_str("\n".join(PropPath.parse(PackedStringArray(["0 hover floor 1 clip"])).problems)).contains("clip <name>")


func test_the_creature_plays_its_clips_and_stands_on_the_floor() -> void:
	var prop := _launch()
	var body := _body(prop)
	assert_float(body.gone).is_equal(1.0)
	_go_to(-50.0)
	assert_float(body.gone).is_between(0.3, 0.7)
	assert_str(body.anim.current_animation).is_equal("imported/Ani_Skill02_Ready")
	assert_float(prop.node.global_position.y).is_equal(0.0)
	assert_float(absf(prop.node.global_position.x)).is_greater(0.5)
	_go_to(-25.0)
	assert_float(body.gone).is_equal(0.0)
	assert_str(body.anim.current_animation).is_equal("imported/Ani_MazeAttack01")
	assert_float(body.anim.current_animation_position).is_equal_approx(0.5, 0.01)
	_go_to(0.0)
	assert_str(body.anim.current_animation).is_equal("imported/Ani_Skill01")
	assert_float(body.anim.current_animation_position).is_equal_approx(1.0, 0.01)
	assert_float(prop.node.global_position.z).is_between(3.5, 5.5)
	_go_to(25.0)
	assert_float(body.gone).is_equal_approx(0.5, 0.01)
	_go_to(30.0)
	assert_array(_player._live).is_empty()


## The hero of the same model must not break up when the creature does.
func test_the_creatures_materials_are_its_own() -> void:
	var look: CompanionLook = load(LOOK)
	var body := CompanionBody.create(look)
	add_child(auto_free(body))
	var shared := ToonLook.material_for(look.toon_preset, 0)
	for mesh in body._meshes:
		for i in mesh.mesh.get_surface_count():
			assert_that(mesh.get_active_material(i)).is_not_same(shared)
	body.set_gone(0.5)
	assert_that(shared.get_shader_parameter("dissolve_edge_color")).is_not_equal(look.edge_color)
	body.set_gone(1.0)
	assert_bool(body.visible).is_false()
	body.set_gone(0.0)
	assert_bool(body.visible).is_true()


func test_the_look_and_the_lines_are_checked() -> void:
	var look: CompanionLook = (load(LOOK) as CompanionLook).duplicate()
	assert_array(Array(look.validate())).is_empty()
	look.hurt_clip = &"Dance"
	look.scale = 0.0
	assert_str("\n".join(look.validate())).contains("'Dance'").contains("scale")
	var cue := TimelineCue.new()
	cue.kind = &"prop"
	cue.name = &"stand_in_creature"
	cue.path = PackedStringArray(["0 hover floor 1 clip Dance", "9 hover floor 1 clip Ani_Skill01"])
	assert_int(PropCueConfig.clip_problems(cue, CREATURE).size()).is_equal(1)
	assert_str(PropCueConfig.clip_problems(cue, CREATURE)[0]).contains("'Dance'")

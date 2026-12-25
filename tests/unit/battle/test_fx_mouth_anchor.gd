extends GdUnitTestSuite
## Effects a fighter breathes out (FxPreset.Place.ACTOR_MOUTH): where the mouth is on any body (FxPicks.mouth_spots), and
## that a look drawn for one distance (reach_metres) ends on the enemy line from wherever the fighter stands.

const FRAME := 1.0 / 60.0
const PRESETS: Array[StringName] = [&"twin_fire_breath", &"fire_wall"]
const MADARA := "res://assets/characters/madara/madara_model.tscn"

var _actor: Node3D
var _foes: Array[Node3D] = []
var _camera: Camera3D
var _player: FxSchedulePlayer


func before_test() -> void:
	_actor = _fighter(Vector3(-4, 0, 0))
	_actor.rotation.y = PI / 2.0  # its front (+Z) towards +X, where the enemies stand
	_foes = [_fighter(Vector3(5, 0, -2)), _fighter(Vector3(5, 0, 2))]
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


## A skeleton on the attacker with these bones, each at its height and depth in the body.
func _bones(spots: Dictionary) -> Skeleton3D:
	var skeleton := Skeleton3D.new()
	for bone: String in spots:
		var index := skeleton.add_bone(bone)
		skeleton.set_bone_rest(index, Transform3D(Basis.IDENTITY, spots[bone]))
	skeleton.reset_bone_poses()
	_actor.add_child(skeleton)
	return skeleton


func _picks() -> FxPicks:
	return load(FxPicks.PATH) as FxPicks


func _preset(id: StringName) -> FxPreset:
	return load(FxPreset.path_for(id)) as FxPreset


func _play(preset: StringName) -> void:
	var e := FxScheduleEntry.new()
	e.preset = preset
	e.palette = &"fire"
	var schedule := FxSchedule.new()
	schedule.entries = [e]
	_player.play(schedule, _actor, _foes[0], _foes, _camera, [] as Array[Node], 0.0)
	_player._process(FRAME)


func _mouth() -> Vector3:
	_player._actor = _actor  # play() sets it; most tests ask before anything plays
	return (_player._mouth().call() as Transform3D).origin


func test_the_shipped_breaths_and_the_mouth_words_are_sound() -> void:
	var picks := _picks()
	assert_array(picks.validate()).is_empty()
	for id in PRESETS:
		assert_array(_preset(id).validate(picks)).override_failure_message(str(id)).is_empty()
		assert_int(_preset(id).place).is_equal(FxPreset.Place.ACTOR_MOUTH)
		assert_float(_preset(id).reach_metres).is_greater(0.0)
	assert_int(FxPreset.PLACES[&"mouth"]).is_equal(FxPreset.Place.ACTOR_MOUTH)


func test_a_body_with_only_a_head_breathes_from_in_front_of_it() -> void:
	_bones({"Head": Vector3(0, 1.6, 0)})
	var head := _actor.global_position + Vector3(0, 1.6, 0)
	var offset: Vector3 = _picks().mouth_spots[&"Head"]
	assert_float(offset.z).is_greater(0.0)
	# the fighter faces +X: "out of the face" is +X, the fighter's left is -Z
	assert_vector(_mouth()).is_equal_approx(head + Vector3(offset.z, offset.y, -offset.x), Vector3.ONE * 0.001)


func test_a_lip_bone_wins_over_the_jaw_and_the_head() -> void:
	_bones({"Head": Vector3(0, 1.6, 0), "Jaw": Vector3(0, 1.55, 0.02), "LipMouthUpCenter": Vector3(0, 1.53, 0.1)})
	var lips := _actor.global_position + Vector3(0.1, 1.53, 0)
	var offset: Vector3 = _picks().mouth_spots[&"LipMouthUpCenter"]
	assert_vector(_mouth()).is_equal_approx(lips + Vector3(offset.z, offset.y, -offset.x), Vector3.ONE * 0.001)


func test_the_mouth_turns_with_the_head() -> void:
	var skeleton := _bones({"Head": Vector3(0, 1.6, 0)})
	var level := _mouth()
	skeleton.set_bone_pose_rotation(0, Quaternion(Vector3.RIGHT, deg_to_rad(40.0)))  # chin down
	var bowed := _mouth()
	assert_float(bowed.y).is_less(level.y - 0.03)
	assert_float(bowed.x).is_less(level.x)


func test_a_breath_is_turned_and_stretched_to_the_enemy_line() -> void:
	_bones({"Head": Vector3(0, 1.6, 0)})
	var middle := (_foes[0].global_position + _foes[1].global_position) / 2.0
	for gap: float in [9.0, 14.0]:  # near and far places of the party
		_actor.global_position = Vector3(5.0 - gap, 0, 0)
		_play(&"twin_fire_breath")
		var holder := _player.get_child(0) as Node3D
		var preset := _preset(&"twin_fire_breath")
		assert_vector(holder.global_position).is_equal_approx(_mouth(), Vector3.ONE * 0.001)
		var far := holder.global_transform * Vector3(0, 0, preset.reach_metres * preset.look.scale)
		assert_float(Vector2(far.x - middle.x, far.z - middle.z).length()).is_less(0.05)
		assert_float(far.y).is_equal_approx(holder.global_position.y, 0.001)  # flat along the floor, not up or down
		_player.stop()


func test_a_body_without_a_head_bone_is_skipped() -> void:
	_bones({"hand": Vector3(0, 1, 0)})
	assert_bool(_player._mouth().is_valid()).is_false()
	_play(&"fire_wall")
	assert_int(_player.get_child_count()).is_equal(0)


func test_on_the_real_madara_the_mouth_is_at_the_front_of_his_face() -> void:
	var model: Node3D = (load(MADARA) as PackedScene).instantiate()
	_actor.add_child(model)
	var skeleton := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var head := skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("Head")).origin
	var from_head := _mouth() - head
	var ahead := model.global_basis.z.normalized()
	assert_float(from_head.dot(ahead)).is_between(0.05, 0.2)
	assert_float(from_head.y).is_between(-0.1, 0.08)

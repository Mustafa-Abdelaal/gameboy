extends GdUnitTestSuite
## The things of prop cues that move by themselves (PropScene): what they may do differently from the shared rules,
## and that no clip in content/presentation/props/ points at a part that is not there.

const CONFIG := "res://content/presentation/prop_cues.tres"
const SEAL: Array[String] = ["0 hover above_target 0.9", "10 burst on_target 0.6 1.2", "20 fade on_target 0.6 0"]
const HEIGHT := 1.7

var _frame := 0.0
var _player: PropPlayer
var _views: Array[CombatantView] = []


func before_test() -> void:
	_views.clear()
	for at: Vector3 in [Vector3.ZERO, Vector3(0, 0, 4)]:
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


## Starts `prop` of Alice on its first line.
func _launch(prop: StringName, lines: Array[String]) -> PropPlayer.Prop:
	_frame = float(lines[0].get_slice(" ", 0))
	var scene: PackedScene = load(PropCueConfig.scene_path(prop, &"alice"))
	_player.launch(scene, PropPath.parse(PackedStringArray(lines)), load(CONFIG), func() -> float: return _frame, _views[0], _views[1])
	return _player._live[0]


func _go_to(frame: float) -> void:
	_frame = frame
	_player._process(0.1)


func _fade_of(prop: PropPlayer.Prop) -> float:
	var shards := prop.node.find_child("Shards", true, false) as MeshInstance3D
	return shards.get_instance_shader_parameter(&"fade")


func test_only_the_last_line_makes_a_thing_see_through() -> void:
	var prop := _launch(&"sigil", SEAL)
	_go_to(19.0)
	assert_float(_fade_of(prop)).is_equal(0.0)
	_go_to(30.0)
	assert_float(_fade_of(prop)).is_greater(0.0)


func test_a_scene_can_keep_its_size_while_its_clip_makes_it_smaller() -> void:
	var prop := _launch(&"sigil", SEAL)
	_go_to(19.9)
	var before := prop.size
	assert_float(before).is_greater(1.1)
	_go_to(30.0)
	assert_float(prop.size).is_equal(before)
	assert_float(prop.node.scale.x).is_equal_approx(before, 0.001)


func test_a_scene_that_turns_itself_keeps_its_front_to_the_target() -> void:
	var seal := _launch(&"sigil", SEAL)
	_go_to(5.0)
	assert_vector(seal.node.global_basis.z.normalized()).is_equal_approx(Vector3.BACK, Vector3.ONE * 0.001)
	_player.stop()
	var spark := _launch(&"spark", SEAL)
	_go_to(5.0)
	assert_float(spark.turned).is_greater(0.0)


## One long frame (a stutter) steps over the whole burst: its start still shows, for one picture.
func test_one_long_frame_cannot_jump_over_a_short_line() -> void:
	var bomb := _launch(&"bomb", ["-9 appear above_target 0.1 0.9", "-7 fly low_arc 0.9", "0 burst on_target 0.9 0"])
	_go_to(-1.0)
	_go_to(60.0)
	assert_array(_player._live).contains([bomb])
	assert_int(bomb.line).is_equal(2)
	assert_float(bomb.share).is_equal(0.0)
	assert_float(bomb.size).is_equal_approx(0.9, 0.001)
	assert_str(bomb.anim.current_animation).is_equal("burst")
	assert_float(bomb.anim.current_animation_position).is_equal(0.0)
	assert_vector(bomb.node.global_position).is_equal_approx(_player._spot(bomb, PropPath.ON_TARGET, 0.0), Vector3.ONE * 0.001)
	_go_to(60.1)
	assert_array(_player._live).is_empty()


func test_every_line_shows_even_when_one_frame_jumps_over_several() -> void:
	var seal := _launch(&"sigil", SEAL)
	var seen: Array[int] = [seal.line]
	for i in SEAL.size():
		_go_to(500.0 + i)
		if not _player._live.is_empty():
			seen.append(seal.line)
	assert_array(seen).is_equal([0, 1, 2])
	assert_array(_player._live).is_empty()


func test_a_last_line_with_its_own_end_lasts_until_then() -> void:
	var seal := _launch(&"sigil", ["0 burst on_target 0.6 1.2", "8>50 fade on_target 0.6 0"])
	_go_to(8.0)
	_go_to(49.0)
	assert_array(_player._live).contains([seal])
	assert_float(seal.share).is_equal_approx(41.0 / 42.0, 0.001)
	_go_to(50.0)
	assert_array(_player._live).is_empty()


## The big seal lands on the floor in the middle of the enemies; when nobody says where that is, under the target.
func test_between_enemies_is_the_floor_in_their_middle() -> void:
	var lines := ["0 lock between_enemies 4", "4>10 fade between_enemies 4"]
	var up := (load(CONFIG) as PropCueConfig).floor_height
	assert_vector(_launch(&"seal", Array(lines, TYPE_STRING, &"", null)).node.global_position).is_equal_approx(_views[1].global_position + Vector3.UP * up, Vector3.ONE * 0.001)
	_player.stop()
	var middle := Vector3(1.0, 0.0, 3.0)
	_player.launch(load(PropCueConfig.scene_path(&"seal", &"alice")), PropPath.parse(PackedStringArray(lines)), load(CONFIG), func() -> float: return _frame, _views[0], _views[1], middle)
	assert_vector(_player._live[0].node.global_position).is_equal_approx(middle + Vector3.UP * up, Vector3.ONE * 0.001)


func test_every_clip_of_every_thing_finds_its_parts() -> void:
	for file in ResourceLoader.list_directory(PropCueConfig.SCENES):
		if file.get_extension() != "tscn":
			continue
		var thing: Node = auto_free((load(PropCueConfig.SCENES.path_join(file)) as PackedScene).instantiate())
		for player: AnimationPlayer in thing.find_children("*", "AnimationPlayer", true, false):
			for clip in player.get_animation_list():
				var animation := player.get_animation(clip)
				for track in animation.get_track_count():
					var path := animation.track_get_path(track)
					var target := thing.get_node_or_null(NodePath(path.get_concatenated_names()))
					var is_there := target != null
					if target is Skeleton3D:  # a bone is not a property, so get_node_and_resource never finds it
						is_there = (target as Skeleton3D).find_bone(path.get_concatenated_subnames()) >= 0
					elif is_there:
						is_there = thing.get_node_and_resource(path)[0] != null
					assert_bool(is_there).override_failure_message("%s, clip %s: nothing at %s" % [file, clip, path]).is_true()

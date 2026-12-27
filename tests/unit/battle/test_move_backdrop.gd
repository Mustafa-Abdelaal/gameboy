extends GdUnitTestSuite
## A move's backdrop (MoveBackdrop, BackdropPlayer): the arena and its light go away for a part of the schedule and
## always come back: at its end, when the move is stopped, when another move starts, when the battle goes away.

const STEP := 0.25

var _fx: FxSchedulePlayer
var _light: LightingDirector
var _environment: Environment
var _sun: DirectionalLight3D
var _arena: Node3D
var _floor: MeshInstance3D
var _off: MeshInstance3D  # was hidden before the move
var _lamp: OmniLight3D
var _actor: Node3D
var _camera: Camera3D


func before_test() -> void:
	_arena = auto_free(Node3D.new())
	add_child(_arena)
	_floor = MeshInstance3D.new()
	_off = MeshInstance3D.new()
	_off.visible = false
	_lamp = OmniLight3D.new()
	for node: Node3D in [_floor, _off, _lamp]:
		_arena.add_child(node)
	_actor = auto_free(Node3D.new())
	add_child(_actor)
	_camera = auto_free(Camera3D.new())
	add_child(_camera)
	_sun = auto_free(DirectionalLight3D.new())
	add_child(_sun)
	_environment = Environment.new()
	_light = _director()
	_fx = FxSchedulePlayer.new()
	add_child(_fx)
	_fx.set_process(false)  # the tests step its time by hand
	_fx.lighting = _light


func after_test() -> void:
	if is_instance_valid(_fx):
		_fx.free()


func _director() -> LightingDirector:
	var world: WorldEnvironment = auto_free(WorldEnvironment.new())
	world.environment = _environment
	add_child(world)
	var root: Node3D = auto_free(Node3D.new())
	add_child(root)
	var out: LightingDirector = auto_free(LightingDirector.new())
	add_child(out)
	out.bind(world, _sun, root)
	out.set_base(_preset(2.0))
	return out


func _preset(key_energy: float) -> LightingPreset:
	var out := LightingPreset.new()
	out.id = &"test"
	out.key_energy = key_energy
	return out


func _key(at: float, stars: float) -> BackdropKey:
	var out := BackdropKey.new()
	out.at = at
	out.stars = stars
	out.light = _preset(0.5)
	return out


## Shown from 0.5 to 1.5 s, without a fade.
func _backdrop() -> MoveBackdrop:
	var out := MoveBackdrop.new()
	out.start = 0.5
	out.end = 1.5
	out.in_seconds = 0.0
	out.out_seconds = 0.0
	out.keys = [_key(0.5, 1.0)]
	return out


func _schedule(backdrop: MoveBackdrop, seconds := 2.0) -> FxSchedule:
	var mesh := MeshInstance3D.new()
	var packed := PackedScene.new()
	packed.pack(mesh)
	mesh.free()
	var entry := FxScheduleEntry.new()
	entry.scene = packed
	entry.seconds = seconds
	var out := FxSchedule.new()
	out.entries = [entry]
	out.backdrop = backdrop
	return out


func _play(schedule: FxSchedule) -> void:
	_fx.play(schedule, _actor, _actor, [_actor], _camera, [_arena], 1.0)


func _go(steps: int) -> void:
	for i in steps:
		_fx._process(STEP)


func _expect_arena(there: bool) -> void:
	assert_bool(_floor.visible).is_equal(there)
	assert_bool(_lamp.visible).is_equal(there)
	assert_bool(_off.visible).is_false()
	assert_float(_sun.light_energy).is_equal_approx(2.0 if there else 0.5, 0.001)


func test_it_replaces_the_arena_and_gives_it_back_at_its_end() -> void:
	_play(_schedule(_backdrop()))
	_expect_arena(true)
	_go(2)
	_expect_arena(false)
	_go(4)
	_expect_arena(true)
	assert_bool(_fx.is_playing()).is_true()


func test_a_stopped_move_gives_the_arena_back() -> void:
	_play(_schedule(_backdrop()))
	_go(3)
	_expect_arena(false)
	_fx.stop()
	_expect_arena(true)


func test_the_same_move_again_starts_from_the_whole_arena() -> void:
	_play(_schedule(_backdrop()))
	_go(3)
	_play(_schedule(_backdrop()))
	_expect_arena(true)
	_go(3)
	_expect_arena(false)
	_fx.stop()
	_expect_arena(true)


func test_the_next_move_gets_the_whole_arena() -> void:
	_play(_schedule(_backdrop()))
	_go(3)
	_play(_schedule(null))
	_expect_arena(true)


func test_the_arena_is_back_when_the_player_goes_away_in_the_middle() -> void:
	_play(_schedule(_backdrop()))
	_go(3)
	_expect_arena(false)
	_fx.free()
	_expect_arena(true)


func test_the_battle_can_go_away_first() -> void:
	_play(_schedule(_backdrop()))
	_go(3)
	_floor.free()
	_light.free()
	_fx.stop()
	assert_bool(_lamp.visible).is_true()


func test_a_new_base_light_ends_the_overlay() -> void:
	_light.set_overlay(_preset(0.5), 1.0)
	_light.set_base(_preset(3.0))
	assert_float(_sun.light_energy).is_equal_approx(3.0, 0.001)


func test_the_arena_stays_until_the_backdrop_covers_it() -> void:
	var backdrop := _backdrop()
	backdrop.in_seconds = 0.5
	_play(_schedule(backdrop))
	_go(3)  # half way in
	assert_bool(_floor.visible).is_true()
	assert_float(_sun.light_energy).is_equal_approx(1.25, 0.001)
	_go(1)
	_expect_arena(false)


func test_colours_blend_between_keys_and_cut_on_the_same_second() -> void:
	var backdrop := _backdrop()
	backdrop.keys = [_key(0.5, 0.0), _key(1.0, 1.0), _key(1.0, 3.0)]
	assert_float(backdrop.look_at(0.0).stars).is_equal_approx(0.0, 0.001)
	assert_float(backdrop.look_at(0.75).stars).is_equal_approx(0.5, 0.001)
	assert_float(backdrop.look_at(1.0).stars).is_equal_approx(3.0, 0.001)
	assert_float(backdrop.look_at(9.0).stars).is_equal_approx(3.0, 0.001)


func test_wrong_data_is_reported() -> void:
	assert_array(_schedule(_backdrop()).validate()).is_empty()
	var backdrop := _backdrop()
	backdrop.keys = [_key(1.0, 0.0), _key(0.5, 0.0)]
	backdrop.keys[1].light = null
	backdrop.in_seconds = 2.0
	assert_array(backdrop.validate()).has_size(3)
	assert_array(_schedule(_backdrop(), 1.0).validate()).has_size(1)
	assert_array(MoveBackdrop.new().validate()).contains(["backdrop: no keys"])

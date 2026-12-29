extends GdUnitTestSuite
## Camera moves (B18): CameraKey / CameraMove sampling, the director playing a move, the rig's named
## shots and moves, and the validator's checks of camera cues.

const F := preload("res://tests/helpers/combat_fixtures.gd")
const RIG_PATH := "res://content/presentation/camera/camera_rig.tres"
const RADIUS := 3.0
const TURN := 160.0
const FPS := 30  # key frames per second of the test moves
const HERO_AT := Vector3(-2, 0, 1.5)
const FOE_AT := Vector3(8, 0, 0)
const OTHER_FOE_AT := Vector3(4, 0, -6)

## A stand-in for CombatantView: the director only reads home_position.
class FakeView extends RefCounted:
	var home_position := Vector3.ZERO


class StandingView extends Node3D:
	var home_position := Vector3.ZERO


func _key(frame: int, back: float, side: float, fov := 40.0, path := CameraKey.Path.LINE) -> CameraKey:
	var k := CameraKey.new()
	k.frame = frame
	k.anchor = CameraKey.Anchor.ACTOR
	k.look_at = CameraKey.Anchor.TARGET
	k.back = back
	k.side = side
	k.height = 1.5
	k.look_height = 1.0
	k.look_share = 0.5
	k.fov = fov
	k.path = path
	k.ease = CameraShot.Ease.LINEAR
	return k


## An orbit: from straight behind the actor, round TURN degrees at RADIUS metres, over 30 frames.
func _orbit_move(path := CameraKey.Path.ORBIT, return_shot := &"") -> CameraMove:
	var m := CameraMove.new()
	m.fps = FPS
	var a := deg_to_rad(TURN)
	m.keys.assign([_key(0, RADIUS, 0.0), _key(30, RADIUS * cos(a), RADIUS * sin(a), 50.0, path)])
	m.return_shot = return_shot
	return m


## Resolved poses of a move's keys for an actor at the origin and enemies on +x.
func _resolved(m: CameraMove) -> Array[CameraPose]:
	var out: Array[CameraPose] = []
	for k in m.keys:
		out.append(k.pose_for(Vector3.ZERO, Vector3(8, 0, 0), Vector3.RIGHT))
	return out


func _pivots(m: CameraMove) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for k in m.keys:
		out.append(Vector3.ZERO)
	return out


func _flat(p: Vector3) -> float:
	return Vector2(p.x, p.z).length()


func _closest(m: CameraMove) -> float:
	var poses := _resolved(m)
	var pivots := _pivots(m)
	var start := poses[0]
	var closest := INF
	for i in 31:
		var pose := CameraMove.sample(m.keys, poses, pivots, start, float(i) / FPS, FPS)
		closest = minf(closest, _flat(pose.position))
	return closest


# --- Sampling maths ------------------------------------------------------------

func test_an_orbit_stays_on_its_circle_the_whole_turn() -> void:
	var m := _orbit_move()
	var poses := _resolved(m)
	var pivots := _pivots(m)
	for i in 31:
		var pose := CameraMove.sample(m.keys, poses, pivots, poses[0], float(i) / FPS, FPS)
		assert_float(_flat(pose.position)).is_equal_approx(RADIUS, 0.01)
	# The last sample is the last key.
	var end := CameraMove.sample(m.keys, poses, pivots, poses[0], 1.0, FPS)
	assert_vector(end.position).is_equal_approx(poses[1].position, Vector3(0.001, 0.001, 0.001))
	assert_float(end.fov).is_equal_approx(50.0, 0.001)


func test_the_same_turn_as_a_line_dips_through_the_subject() -> void:
	assert_float(_closest(_orbit_move(CameraKey.Path.LINE))).is_less(0.6)
	assert_float(_closest(_orbit_move(CameraKey.Path.ORBIT))).is_greater(RADIUS - 0.01)


func test_two_keys_on_one_frame_are_a_cut() -> void:
	var m := CameraMove.new()
	m.fps = FPS
	m.keys.assign([_key(0, 4.0, 0.0, 30.0), _key(10, 4.0, 0.0, 30.0), _key(10, 2.0, 1.0, 50.0)])
	var poses := _resolved(m)
	var pivots := _pivots(m)
	var before := CameraMove.sample(m.keys, poses, pivots, poses[0], 9.9 / FPS, FPS)
	var after := CameraMove.sample(m.keys, poses, pivots, poses[0], 10.0 / FPS, FPS)
	assert_float(before.fov).is_equal_approx(30.0, 0.001)
	assert_float(after.fov).is_equal_approx(50.0, 0.001)
	assert_vector(after.position).is_equal_approx(poses[2].position, Vector3(0.001, 0.001, 0.001))


func test_a_move_that_flows_passes_its_middle_keys_without_stopping() -> void:
	var m := CameraMove.new()
	m.fps = FPS
	m.keys.assign([_key(0, 8.0, 0.0, 40.0), _key(10, 6.0, 0.0, 34.0), _key(20, 5.0, 0.0, 30.0), _key(20, 3.0, 1.0, 50.0), _key(40, 2.0, 1.0, 44.0)])
	for k in m.keys:
		k.ease = CameraShot.Ease.SINE_IN_OUT
	var poses := _resolved(m)
	var pivots := _pivots(m)
	var fov_at := func(f: float, flows: bool) -> float: return CameraMove.sample(m.keys, poses, pivots, poses[0], f / FPS, FPS, flows).fov
	assert_float(fov_at.call(9.5, false) - fov_at.call(10.5, false)).is_less(0.1)  # as every other move: it stops at a key
	assert_float(fov_at.call(9.5, true) - fov_at.call(10.5, true)).is_greater(0.3)
	assert_float(fov_at.call(10.0, true)).is_equal_approx(34.0, 0.01)
	assert_float(fov_at.call(20.0, true)).is_equal_approx(50.0, 0.01)  # a cut stays a cut
	assert_float(fov_at.call(20.0, true) - fov_at.call(21.0, true)).is_greater(0.2)  # under way right after it
	var last: float = fov_at.call(0.0, true)
	for i in range(1, 20):
		var now: float = fov_at.call(float(i), true)
		assert_float(now).is_less_equal(last)  # never past a key and back
		last = now


func test_before_the_first_key_the_camera_blends_from_where_it_was() -> void:
	var m := CameraMove.new()
	m.fps = FPS
	m.keys.assign([_key(20, 4.0, 0.0, 50.0), _key(40, 3.0, 1.0, 50.0)])
	var poses := _resolved(m)
	var start := CameraPose.make(Vector3(0, 10, 0), Vector3(1, 0, 0), 0.0, 30.0)
	var pivots := _pivots(m)
	var at0 := CameraMove.sample(m.keys, poses, pivots, start, 0.0, FPS)
	assert_vector(at0.position).is_equal_approx(start.position, Vector3(0.001, 0.001, 0.001))
	var half := CameraMove.sample(m.keys, poses, pivots, start, 10.0 / FPS, FPS)
	assert_float(half.fov).is_equal_approx(40.0, 0.001)
	assert_vector(half.position).is_equal_approx(start.position.lerp(poses[0].position, 0.5), Vector3(0.001, 0.001, 0.001))
	var at_key := CameraMove.sample(m.keys, poses, pivots, start, 20.0 / FPS, FPS)
	assert_vector(at_key.position).is_equal_approx(poses[0].position, Vector3(0.001, 0.001, 0.001))


func test_a_face_close_up_faces_the_actor_when_anchor_and_look_are_the_same_point() -> void:
	var k := _key(0, -1.0, 0.0)
	k.look_at = CameraKey.Anchor.ACTOR
	k.look_share = 0.0
	var pose := k.pose_for(Vector3(2, 0, 0), Vector3(2, 0, 0), Vector3.RIGHT)
	assert_vector(pose.position).is_equal_approx(Vector3(3, 1.5, 0), Vector3(0.001, 0.001, 0.001))
	assert_vector(pose.look).is_equal_approx(Vector3(2, 1, 0), Vector3(0.001, 0.001, 0.001))


func test_every_ease_reaches_both_ends() -> void:
	for kind in CameraShot.Ease.values():
		assert_float(CameraShot.ease_value(kind, 0.0)).is_equal_approx(0.0, 0.001)
		assert_float(CameraShot.ease_value(kind, 1.0)).is_equal_approx(1.0, 0.001)
	assert_float(CameraShot.ease_value(CameraShot.Ease.SINE_IN_OUT, 0.5)).is_equal_approx(0.5, 0.001)


# --- The director ----------------------------------------------------------------

## Returns [director, camera, actor, target enemy]. The hero stands off the origin and a second
## enemy stands elsewhere, so the enemies' centre is not the target.
func _director() -> Array:
	var hero := F.hero(&"hero")
	var foe := F.enemy(&"foe", 100000)
	var other := F.enemy(&"other", 100000)
	var sim := BattleSim.new([hero], [foe, other], F.balance(), 1)
	var cam := Camera3D.new()
	add_child(cam)
	auto_free(cam)
	var dir := CameraDirector.new()
	add_child(dir)
	auto_free(dir)
	dir.setup(cam, load(RIG_PATH) as CameraRig)
	dir.set_sway(false)
	dir.sim = sim
	var actor_view := FakeView.new()
	actor_view.home_position = HERO_AT
	var foe_view := FakeView.new()
	foe_view.home_position = FOE_AT
	var other_view := FakeView.new()
	other_view.home_position = OTHER_FOE_AT
	dir.views = {sim.party[0].key: actor_view, sim.enemies[0].key: foe_view, sim.enemies[1].key: other_view}
	dir.show_actor(sim.party[0], &"actor_idle", false, null, sim.enemies[0])
	return [dir, cam, sim.party[0], sim.enemies[0]]


## `along_body`: the camera keeps to where the hero's own body looks, not to the middle of the enemies.
func test_a_move_along_the_body_goes_where_the_body_looks() -> void:
	var made := _director()
	var dir: CameraDirector = made[0]
	var view := StandingView.new()
	add_child(view)
	auto_free(view)
	view.home_position = HERO_AT
	view.look_at_from_position(HERO_AT, HERO_AT + Vector3(0.0, 0.0, 1.0), Vector3.UP)
	dir.views[(made[2] as Combatant).key] = view
	var m := CameraMove.new()
	m.fps = FPS
	var key := _key(0, -2.0, 0.0)
	key.look_at = CameraKey.Anchor.ACTOR
	m.keys.assign([key])
	m.along_body = true
	dir.play_move(m, made[2], null, made[3])
	assert_float(dir.base_pose().position.z - HERO_AT.z).is_equal_approx(2.0, 0.001)
	assert_float(dir.base_pose().position.x - HERO_AT.x).is_equal_approx(0.0, 0.001)


func test_a_move_is_aimed_from_the_actor_and_the_target_not_the_enemy_centre() -> void:
	var made := _director()
	var dir: CameraDirector = made[0]
	var m := _orbit_move()
	dir.play_move(m, made[2], null, made[3])
	var expected := m.keys[0].pose_for(HERO_AT, FOE_AT, Vector3.RIGHT)
	assert_vector(dir.base_pose().position).is_equal_approx(expected.position, Vector3(0.001, 0.001, 0.001))
	assert_vector(dir.base_pose().look).is_equal_approx(expected.look, Vector3(0.001, 0.001, 0.001))
	var centre_pose := m.keys[0].pose_for(HERO_AT, (FOE_AT + OTHER_FOE_AT) * 0.5, Vector3.RIGHT)
	assert_bool(dir.base_pose().position.is_equal_approx(centre_pose.position)).is_false()


func test_a_move_with_an_empty_key_slot_is_skipped() -> void:
	var made := _director()
	var dir: CameraDirector = made[0]
	var m := _orbit_move()
	m.keys.append(null)
	var before := dir.base_pose().position
	dir.play_move(m, made[2], null, made[3])
	assert_bool(dir.is_moving()).is_false()
	assert_vector(dir.base_pose().position).is_equal(before)


func test_a_shot_asked_for_during_a_holding_move_waits_for_its_end() -> void:
	var made := _director()
	var dir: CameraDirector = made[0]
	var m := _orbit_move()
	m.holds_camera = true
	dir.play_move(m, made[2], null, made[3])
	dir.show_turn(made[2], true)
	assert_bool(dir.is_holding()).is_true()
	for i in 40:
		dir.advance(1.0 / FPS)
	assert_bool(dir.is_holding()).is_false()
	assert_object(dir.current_shot()).is_same(load(RIG_PATH).shot(dir.idle_shot_name()))


func test_a_move_drives_the_base_pose_around_the_circle() -> void:
	var made := _director()
	var dir: CameraDirector = made[0]
	dir.play_move(_orbit_move(), made[2], null, made[3])
	assert_bool(dir.is_moving()).is_true()
	for i in 29:
		dir.advance(1.0 / FPS)
		assert_float(_flat(dir.base_pose().position - HERO_AT)).is_equal_approx(RADIUS, 0.01)
	dir.advance(1.0 / FPS)
	dir.advance(1.0 / FPS)
	assert_bool(dir.is_moving()).is_false()
	assert_float(dir.base_pose().fov).is_equal_approx(50.0, 0.001)
	dir.advance(1.0)  # no return shot: it holds the last key
	assert_float(dir.base_pose().fov).is_equal_approx(50.0, 0.001)


func test_shake_and_fov_kick_still_layer_on_top_of_a_move() -> void:
	var made := _director()
	var dir: CameraDirector = made[0]
	dir.play_move(_orbit_move(), made[2], null, made[3])
	for i in 15:
		dir.advance(1.0 / FPS)
	dir.add_trauma(1.0, Vector2.RIGHT)
	dir.fov_kick(-6.0, 0.5)
	var turn := 0.0
	var fov_gap := 0.0
	for i in 10:
		dir.advance(1.0 / FPS)
		assert_float(_flat(dir.base_pose().position - HERO_AT)).is_equal_approx(RADIUS, 0.01)
		var base := dir.base_pose()
		var fin := dir.final_pose()
		var a := (base.look - base.position).normalized()
		var b := (fin.look - fin.position).normalized()
		turn = maxf(turn, rad_to_deg(a.angle_to(b)))
		fov_gap = maxf(fov_gap, absf(fin.fov - base.fov))
	assert_float(turn).is_greater(0.1)
	assert_float(fov_gap).is_greater(1.0)


func test_face_moves_hide_the_name_tags_until_the_next_view() -> void:
	var made := _director()
	var dir: CameraDirector = made[0]
	var rig := dir.rig
	for name: StringName in [&"face_front", &"face_close", &"face_beside"]:
		var face := load("res://content/presentation/camera/moves/%s.tres" % name) as CameraMove
		assert_bool(dir.hides_tags()).is_false()
		dir.play_move(face, made[2], null, made[3])
		dir.advance(2.0)  # long past its last key: the camera still holds the face
		assert_bool(dir.hides_tags()).override_failure_message(name).is_true()
		dir.play_move(_orbit_move(), made[2], null, made[3])
		assert_bool(dir.hides_tags()).is_false()
		dir.play_move(face, made[2], null, made[3])
		dir.blend_to(rig.shot(&"overview"), CameraDirector.Context.make(Vector3.ZERO, Vector3(8, 0, 0)))
		assert_bool(dir.hides_tags()).is_false()


func test_a_new_shot_cancels_a_running_move() -> void:
	var made := _director()
	var dir: CameraDirector = made[0]
	var rig := dir.rig
	dir.play_move(_orbit_move(), made[2], null, made[3])
	for i in 10:
		dir.advance(1.0 / FPS)
	var mid := dir.base_pose().position
	dir.blend_to(rig.shot(&"overview"), CameraDirector.Context.make(Vector3.ZERO, Vector3(8, 0, 0)))
	assert_bool(dir.is_moving()).is_false()
	dir.advance(0.001)
	assert_vector(dir.base_pose().position).is_equal_approx(mid, Vector3(0.05, 0.05, 0.05))  # leaves from where the move got to
	dir.advance(2.0)
	assert_vector(dir.base_pose().position).is_equal_approx(CameraDirector.pose_for(rig.shot(&"overview"), CameraDirector.Context.make(Vector3.ZERO, Vector3(8, 0, 0))).position, Vector3(0.01, 0.01, 0.01))


func test_after_the_last_key_it_blends_to_the_return_shot() -> void:
	var made := _director()
	var dir: CameraDirector = made[0]
	dir.play_move(_orbit_move(CameraKey.Path.ORBIT, &"actor_idle"), made[2], null, made[3])
	for i in 31:
		dir.advance(1.0 / FPS)
	assert_bool(dir.is_moving()).is_false()
	assert_bool(dir.is_blending()).is_true()
	assert_object(dir.current_shot()).is_same(dir.rig.shot(&"actor_idle"))
	dir.advance(2.0)
	assert_bool(dir.is_blending()).is_false()
	var ctx := CameraDirector.Context.make(HERO_AT, (FOE_AT + OTHER_FOE_AT) * 0.5, FOE_AT, true)
	assert_vector(dir.base_pose().position).is_equal_approx(CameraDirector.pose_for(dir.rig.shot(&"actor_idle"), ctx).position, Vector3(0.01, 0.01, 0.01))


func test_fast_mode_jumps_to_the_end_of_a_move() -> void:
	var made := _director()
	var dir: CameraDirector = made[0]
	dir.fast = true
	dir.play_move(_orbit_move(), made[2], null, made[3])
	assert_bool(dir.is_moving()).is_false()
	assert_float(dir.base_pose().fov).is_equal_approx(50.0, 0.001)
	dir.play_move(_orbit_move(CameraKey.Path.ORBIT, &"overview"), made[2], null, made[3])
	assert_bool(dir.is_moving()).is_false()
	assert_bool(dir.is_blending()).is_false()
	assert_object(dir.current_shot()).is_same(dir.rig.shot(&"overview"))


func test_an_unstaged_camera_ignores_a_move() -> void:
	var made := _director()
	var dir: CameraDirector = made[0]
	dir.staged = false
	dir.play_move(_orbit_move(), made[2], null, made[3])
	assert_bool(dir.is_moving()).is_false()


# --- The rig and the validator ---------------------------------------------------

func test_the_rig_gives_all_six_shots_by_name() -> void:
	var rig := load(RIG_PATH) as CameraRig
	for n in [&"overview", &"actor_idle", &"target_pick", &"attack_track", &"contact_punch", &"enemy_turn"]:
		assert_object(rig.shot(n)).is_not_null()
	assert_object(rig.shot(&"nope")).is_null()
	assert_array(rig.validate()).is_empty()


func _rig_with(move: CameraMove) -> CameraRig:
	var rig := (load(RIG_PATH) as CameraRig).duplicate() as CameraRig
	var moves: Dictionary[StringName, CameraMove] = {}
	moves[&"swoop"] = move
	rig.moves = moves
	for slot: String in ["stagger_move", "kill_move", "wave_move", "victory_move", "boss_move", "opening_move"]:
		rig.set(slot, &"")  # they name shipped moves
	return rig


func _timeline_with(kind: StringName, cue_name: StringName) -> MoveTimeline:
	var tl := load("res://content/presentation/timelines/basic_melee.tres").duplicate(true) as MoveTimeline
	# basic_melee already plays a shipped move; this test rig only knows its own moves
	tl.cues = tl.cues.filter(func(c: TimelineCue) -> bool: return c.kind != &"camera_move")
	var cue := TimelineCue.new()
	cue.kind = kind
	cue.name = cue_name
	tl.cues.append(cue)
	return tl


func _problems(resources: Array) -> String:
	return "\n".join(ContentValidator.validate(resources))


func test_a_rig_with_a_good_move_is_fine() -> void:
	var rig := _rig_with(_orbit_move(CameraKey.Path.ORBIT, &"actor_idle"))
	assert_array(rig.validate()).is_empty()


func test_the_validator_rejects_a_move_that_returns_to_an_unknown_shot() -> void:
	var rig := _rig_with(_orbit_move(CameraKey.Path.ORBIT, &"no_such_shot"))
	assert_str(_problems([rig])).contains("return_shot 'no_such_shot'")


func test_the_validator_rejects_bad_keys() -> void:
	var m := _orbit_move()
	m.keys[1].frame = -3
	m.keys[1].fov = 5.0
	var rig := _rig_with(m)
	m.keys[0].roll_degrees = rig.max_total_roll_degrees + 1.0
	var text := "\n".join(rig.validate())
	assert_str(text).contains("frame must not be negative")
	assert_str(text).contains("fov must be between 10 and 90")
	assert_str(text).contains("is past max_total_roll_degrees")
	var empty := CameraMove.new()
	assert_array(empty.validate()).is_not_empty()
	var no_fps := _orbit_move()
	no_fps.fps = 0
	assert_str("\n".join(no_fps.validate())).contains("fps must be above 0")
	var backwards := CameraMove.new()
	backwards.fps = FPS
	backwards.keys.assign([_key(10, 3.0, 0.0), _key(5, 3.0, 0.0)])
	assert_array(backwards.validate()).is_not_empty()


func test_the_validator_rejects_an_unknown_camera_move_cue() -> void:
	var rig := _rig_with(_orbit_move())
	assert_str(_problems([rig, _timeline_with(&"camera_move", &"swoop")])).not_contains("unknown move")
	assert_str(_problems([rig, _timeline_with(&"camera_move", &"nope")])).contains("unknown move 'nope'")


func test_the_validator_rejects_an_unknown_camera_shot_cue() -> void:
	var rig := load(RIG_PATH) as CameraRig
	assert_str(_problems([rig, _timeline_with(&"camera_shot", &"contact_punch")])).not_contains("unknown shot")
	assert_str(_problems([rig, _timeline_with(&"camera_shot", &"nope")])).contains("unknown shot 'nope'")


# --- The camera_move cue ----------------------------------------------------------

## Just what CuePlayer._fire reads from the battle for a camera cue.
class FakeBattle extends RefCounted:
	var views := {}
	var _director: CameraDirector


## Fires a camera_move cue through the cue player's own branch. Returns [director, player].
func _fire_cue(cue_name: StringName) -> Array:
	var made := _director()
	var dir: CameraDirector = made[0]
	var rig := dir.rig.duplicate() as CameraRig
	var moves: Dictionary[StringName, CameraMove] = {}
	moves[&"swoop"] = _orbit_move()
	rig.moves = moves
	dir.rig = rig
	var battle := FakeBattle.new()
	battle._director = dir
	battle.views = dir.views
	var player := CuePlayer.new()
	add_child(player)
	auto_free(player)
	player.setup(battle)
	var cue := TimelineCue.new()
	cue.kind = &"camera_move"
	cue.name = cue_name
	var ev := BattleEvent.new(BattleEvent.Type.ACTION_USED)
	ev.source = made[2]
	ev.target = made[3]
	await player._fire(cue, ev, 0)
	return [dir, player]


func test_a_camera_move_cue_starts_the_move_on_the_director() -> void:
	var out: Array = await _fire_cue(&"swoop")
	assert_bool((out[0] as CameraDirector).is_moving()).is_true()


func test_a_camera_move_cue_with_an_unknown_name_is_skipped() -> void:
	var out: Array = await _fire_cue(&"nope")
	assert_bool((out[0] as CameraDirector).is_moving()).is_false()


# --- The ultimate's three moves (G27) ----------------------------------------------

const ULT_MOVES: Array[StringName] = [&"ult_face", &"ult_sweep", &"ult_impact"]
const ULT_TIMELINE := "res://content/presentation/timelines/ultimate_template.tres"


func test_the_ultimate_timeline_plays_the_three_moves_and_then_goes_home() -> void:
	var tl := load(ULT_TIMELINE) as MoveTimeline
	var played: Array[StringName] = []
	var home: TimelineCue = null
	for cue in MoveTimeline.in_order(tl.cues):
		if cue.kind == &"camera_move":
			played.append(cue.name)
		elif cue.kind == &"camera_shot":
			home = cue
	assert_array(played).is_equal(ULT_MOVES)
	assert_str(String(home.name)).is_equal(String(CameraRig.IDLE_NAME))
	assert_int(home.scope).is_equal(TimelineCue.Scope.LAST_HIT)


func test_the_face_close_up_aims_just_above_the_head_and_from_in_front() -> void:
	var rig := load(RIG_PATH) as CameraRig
	var head := Vector3(0.0, 1.1, 0.0)  # a crouch: the head is what counts, not the standing height
	for key: CameraKey in rig.move(&"ult_face").keys:
		assert_bool(key.from_head).is_true()
		var pose := key.pose_for(head, head, Vector3.RIGHT)
		assert_float(pose.look.y - head.y).is_between(0.0, 0.2)
		assert_float(pose.position.x).is_greater(0.0)  # in front of the hero


func test_a_reset_in_the_middle_of_an_ultimate_move_drops_it() -> void:
	var made := _director()
	var dir: CameraDirector = made[0]
	dir.play_move(dir.rig.move(&"ult_sweep"), made[2], null, made[3])
	dir.advance(0.3)
	dir.reset()
	assert_bool(dir.is_moving()).is_false()
	dir.show_turn(made[2], false)
	assert_object(dir.current_shot()).is_same(dir.rig.shot(dir.idle_shot_name()))


func test_the_ultimate_zoom_waits_while_a_move_has_the_camera() -> void:
	var made := _director()
	var dir: CameraDirector = made[0]
	dir.zoom = 0.2
	assert_float(dir.final_pose().fov).is_less(dir.base_pose().fov)
	dir.play_move(dir.rig.move(&"ult_face"), made[2], null, made[3])
	assert_float(dir.final_pose().fov).is_equal_approx(dir.base_pose().fov, 0.001)


## A reaction shot: "there 0" cuts to its first key, "there 12" glides there in 12 frames.
func test_there_says_how_long_the_way_in_takes() -> void:
	var m := CameraMove.new()
	m.fps = FPS
	m.keys.assign([_key(10, -1.0, 0.5), _key(30, -0.9, 0.5)])
	m.marks = {&"there": 10}
	var problems := PackedStringArray()
	assert_int(m.timed(CameraMove.times_of(PackedStringArray(["there 0"]), problems)).keys[0].frame).is_equal(0)
	assert_int(m.timed(CameraMove.times_of(PackedStringArray(["there 12"]), problems)).keys[0].frame).is_equal(12)
	assert_array(Array(problems)).is_empty()

extends GdUnitTestSuite
## FxSchedule played by FxSchedulePlayer through the cue player: start times, attach points, the
## hidden arena, skip, restart and the validator. The effect scene is a plain box mesh.

const DIR := "user://test_fx_schedules"
const STEP := 0.25


## A stand-in battle with the members the cue player uses for an fx_schedule cue.
class FakeBattle:
	extends Node3D
	var views := {}
	var _generation := 0
	var _pending_hits := 0
	var fx := EffectsPlayer.new()
	var _camera: Camera3D
	var _stage_root: Node3D
	var _pace: UltimatePace


var _battle: FakeBattle
var _player: CuePlayer
var _fx: FxSchedulePlayer
var _actor: Node3D
var _foes: Array[Node3D] = []
var _skeleton: Skeleton3D
var _arena_mesh: MeshInstance3D
var _ev: BattleEvent


func before_test() -> void:
	_battle = FakeBattle.new()
	add_child(_battle)
	_battle._camera = Camera3D.new()
	_battle._camera.position = Vector3(0, 3, 9)
	_battle.add_child(_battle._camera)
	_battle._stage_root = Node3D.new()
	_battle.add_child(_battle._stage_root)
	_arena_mesh = MeshInstance3D.new()
	_battle._stage_root.add_child(_arena_mesh)
	var clock := BattleClock.new()
	_battle.add_child(clock)
	_battle._pace = UltimatePace.new()
	_battle.add_child(_battle._pace)
	_battle._pace.setup(clock)

	_actor = _view("a", Vector3(-3, 0, 0))
	_skeleton = Skeleton3D.new()
	_skeleton.add_bone("hand")
	_skeleton.set_bone_rest(0, Transform3D(Basis.IDENTITY, Vector3(0, 1, 0)))
	_skeleton.reset_bone_poses()
	_actor.add_child(_skeleton)
	_foes = [_view("b", Vector3(3, 0, 0)), _view("c", Vector3(3, 0, 2))]

	_player = CuePlayer.new()
	_battle.add_child(_player)
	_player.setup(_battle)
	_player.schedule_dir = DIR
	_fx = _player.schedule_player
	_fx.set_process(false)  # the tests step its time by hand

	_ev = BattleEvent.new(BattleEvent.Type.ACTION_USED)
	_ev.source = _combatant("a", Combatant.Team.PARTY)
	_ev.target = _combatant("b", Combatant.Team.ENEMY)
	_ev.targets = [_ev.target, _combatant("c", Combatant.Team.ENEMY)]


func after_test() -> void:
	_battle._pace.end()
	_battle.fx.free()
	_battle.free()


func _view(key: String, at: Vector3) -> CombatantView:
	var node: CombatantView = load("res://game/battle/combatant_view.tscn").instantiate()
	node.auto_tick = false
	_battle.add_child(node)
	node.position = at
	_battle.views[key] = node
	return node


func _combatant(key: String, team: Combatant.Team) -> Combatant:
	var unit := Combatant.new()
	unit.key = key
	unit.team = team
	return unit


func _scene() -> PackedScene:
	var mesh := MeshInstance3D.new()
	mesh.mesh = BoxMesh.new()
	var packed := PackedScene.new()
	packed.pack(mesh)
	mesh.free()
	return packed


func _entry(attach: FxScheduleEntry.Attach, start := 0.0, seconds := 1.0, offset := Vector3.ZERO) -> FxScheduleEntry:
	var e := FxScheduleEntry.new()
	e.scene = _scene()
	e.attach = attach
	e.start = start
	e.seconds = seconds
	e.offset = offset
	e.bone = &"hand"
	return e


## Saves a schedule of `entries` and fires an fx_schedule cue that names it.
func _fire(entries: Array[FxScheduleEntry], hide_arena := false) -> void:
	var schedule := FxSchedule.new()
	schedule.entries = entries
	schedule.hide_arena = hide_arena
	DirAccess.make_dir_recursive_absolute(DIR)
	assert_int(ResourceSaver.save(schedule, FxSchedule.path_for(&"test", DIR))).is_equal(OK)
	var cue := TimelineCue.new()
	cue.kind = &"fx_schedule"
	cue.name = &"test"
	cue.scope = TimelineCue.Scope.MOVE
	_player._fire(cue, _ev, 0)


func _spawned() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for holder: Node3D in _fx.get_children():
		out.append(holder.global_position)
	return out


func test_entries_start_and_end_at_their_seconds() -> void:
	_fire([_entry(FxScheduleEntry.Attach.ACTOR, 0.0, 0.5), _entry(FxScheduleEntry.Attach.TARGET, 0.5, 0.5)])
	assert_int(_battle._pending_hits).is_equal(1)
	assert_array(_spawned()).contains_exactly([_actor.global_position])
	_fx._process(STEP)
	assert_array(_spawned()).contains_exactly([_actor.global_position])
	_fx._process(STEP)
	assert_array(_spawned()).contains_exactly([_foes[0].global_position])
	_fx._process(STEP)
	_fx._process(STEP)
	assert_array(_spawned()).is_empty()
	assert_bool(_fx.is_playing()).is_false()
	assert_int(_battle._pending_hits).is_equal(0)


func test_a_ready_made_effect_can_end_early_behind_a_cut() -> void:
	var e := FxScheduleEntry.new()
	e.preset = &"mega_blast"
	var whole := _fx._resolve(e, 0.0).seconds
	assert_float(whole).is_greater(2.0)
	e.most_frames = 60  # 60 frames a second
	assert_float(_fx._resolve(e, 0.0).seconds).is_equal_approx(1.0, 0.001)
	e.most_frames = 6000
	assert_float(_fx._resolve(e, 0.0).seconds).is_equal_approx(whole, 0.001)


func test_attach_points_are_followed() -> void:
	var up := Vector3(0, 0.5, 0)
	_fire([
		_entry(FxScheduleEntry.Attach.ACTOR, 0.0, 9.0, up),
		_entry(FxScheduleEntry.Attach.EACH_ENEMY, 0.0, 9.0),
		_entry(FxScheduleEntry.Attach.STAGE_CENTRE, 0.0, 9.0, up),
		_entry(FxScheduleEntry.Attach.BONE, 0.0, 9.0),
		_entry(FxScheduleEntry.Attach.CAMERA, 0.0, 9.0, Vector3(0, 0, -2)),
	])
	assert_array(_spawned()).contains_exactly([Vector3(-3, 0.5, 0), Vector3(3, 0, 0), Vector3(3, 0, 2), up, Vector3(-3, 1, 0), Vector3(0, 3, 7)])
	_actor.position.x = 1.0
	_battle._camera.position.y = 5.0
	_fx._process(STEP)
	assert_array(_spawned()).contains_exactly([Vector3(1, 0.5, 0), Vector3(3, 0, 0), Vector3(3, 0, 2), up, Vector3(1, 1, 0), Vector3(0, 5, 7)])
	_foes[0].free()  # its effect stays where it was
	_fx._process(STEP)
	assert_int(_spawned().size()).is_equal(6)


## The words of a row can put an effect elsewhere than its own place, and metres away from there.
func test_a_picked_place_and_offset_win_over_the_effects_own() -> void:
	_fx.height_of = Callable()
	var entries: Array[FxScheduleEntry] = []
	for pick: Array in [[&"hero", Vector3(0, 1, 0)], [&"floor", Vector3.ZERO], [&"lens", Vector3.ZERO], [&"hand", Vector3.ZERO]]:
		var e := FxScheduleEntry.new()
		e.preset = &"spark_shower"
		e.palette = &"light"
		e.size = &"S"
		e.at = "contact"
		e.bone = &"hand"
		e.on = pick[0]
		e.offset = pick[1]
		entries.append(e)
	_fire(entries)
	assert_array(_spawned()).contains_exactly([Vector3(-3, 1, 0), Vector3(3, 0, 0), Vector3(0, 3, 9), Vector3(-3, 1, 0)])
	entries[0].on = &"roof"
	var picks: FxPicks = load(FxPicks.PATH)
	assert_str("\n".join(picks.problems_of(entries[0]))).contains("roof")


func test_a_charge_gathers_around_the_thing_in_the_hands_and_ends_where_it_was() -> void:
	var held := {"at": null}
	_fx.thing_held = func(_who: Node3D) -> Variant: return held.at
	_fx.height_of = Callable()  # the stand-in battle has no body heights
	var charge := FxScheduleEntry.new()
	charge.preset = &"charge_gather"
	charge.palette = &"crimson"
	charge.size = &"L"
	charge.bone = &"hand"
	charge.at = "contact"
	_fire([charge])
	assert_array(_spawned()).contains_exactly([Vector3(-3, 1, 0)])  # empty hands: at the hand
	held.at = Transform3D(Basis.from_scale(Vector3.ONE * 0.9), Vector3(-2.4, 1.2, 0.3))
	_fx._process(STEP / 4.0)
	assert_array(_spawned()).contains_exactly([Vector3(-2.4, 1.2, 0.3)])
	held.at = null  # it flew off
	_fx._process(STEP / 4.0)
	assert_array(_spawned()).contains_exactly([Vector3(-2.4, 1.2, 0.3)])


func test_skip_stops_it_and_shows_the_arena() -> void:
	_battle._pace.begin("a", null, UltimateTakeover.new())
	_fire([_entry(FxScheduleEntry.Attach.ACTOR, 0.0, 9.0), _entry(FxScheduleEntry.Attach.TARGET, 5.0)], true)
	assert_bool(_arena_mesh.visible).is_false()
	_battle._pace.skip()
	_fx._process(STEP)
	assert_bool(_fx.is_playing()).is_false()
	assert_array(_spawned()).is_empty()
	assert_bool(_arena_mesh.visible).is_true()
	assert_int(_battle._pending_hits).is_equal(0)
	_fire([_entry(FxScheduleEntry.Attach.ACTOR)])  # a later cue of the skipped ultimate
	assert_bool(_fx.is_playing()).is_false()


func test_restart_stops_it_and_shows_the_arena() -> void:
	_fire([_entry(FxScheduleEntry.Attach.ACTOR, 0.0, 9.0), _entry(FxScheduleEntry.Attach.TARGET, 5.0)], true)
	_battle._generation += 1  # as battle.gd's _stop_move does
	_battle._pending_hits = 0
	_player.clear()
	assert_bool(_fx.is_playing()).is_false()
	assert_array(_spawned()).is_empty()
	assert_bool(_arena_mesh.visible).is_true()
	assert_int(_battle._pending_hits).is_equal(0)


## A wave along the own party: a copy stands at every hero the move reaches, the farther ones later.
func test_each_ally_gets_a_copy_when_the_wave_reaches_him() -> void:
	var friend := _view("d", _actor.position + Vector3(2, 0, 0))
	_ev.targets = [_ev.source, _combatant("d", Combatant.Team.PARTY), _ev.target]
	var entry := _entry(FxScheduleEntry.Attach.EACH_ALLY, 0.0, 1.0)
	entry.delay_per_metre = STEP  # tune-ok
	_fire([entry])
	assert_array(_spawned()).contains_exactly([_actor.global_position])
	_fx._process(STEP)
	assert_int(_fx.get_child_count()).is_equal(1)
	_fx._process(STEP)
	assert_array(_spawned()).contains_exactly([_actor.global_position, friend.global_position])
	for i in 6:  # the last copy still gets its full time
		_fx._process(STEP)
	assert_bool(_fx.is_playing()).is_false()
	entry.delay_per_metre = -STEP  # tune-ok
	var schedule := FxSchedule.new()
	schedule.entries = [entry]
	assert_str("\n".join(schedule.validate())).contains("delay_per_metre")


## A scene that wants to know its hero (`set_ally`) is told: each copy gets its own.
func test_each_copy_is_told_whose_it_is() -> void:
	var friend := _view("d", _actor.position + Vector3(2, 0, 0))
	_ev.targets = [_ev.source, _combatant("d", Combatant.Team.PARTY)]
	var entry := _entry(FxScheduleEntry.Attach.EACH_ALLY)
	entry.scene = load("res://assets/effects/mash/heavy/ward_outline.tscn")
	_fire([entry])
	var told: Array = _fx.get_children().map(func(copy: Node) -> Node: return copy.get_child(0).get("_ally"))
	assert_array(told).contains_exactly([_actor, friend])


func test_validator_rejects_bad_schedules_and_cues() -> void:
	var schedule := FxSchedule.new()
	schedule.entries = [FxScheduleEntry.new()]
	var cue := TimelineCue.new()
	cue.kind = &"fx_schedule"
	cue.name = &"no_such_schedule"
	var timeline := MoveTimeline.new()
	timeline.cues = [cue]
	var problems := "\n".join(ContentValidator.validate([schedule, timeline]))
	assert_str(problems).contains("has no scene").contains("seconds and scale above 0") \
			.contains("names no schedule file").contains("restart at every hit")


func test_a_move_with_ready_made_effects_brings_its_own_hit() -> void:
	var schedule := FxSchedule.new()
	var entry := FxScheduleEntry.new()
	schedule.entries = [entry]
	assert_bool(schedule.has_presets()).is_false()
	entry.preset = &"hit_blunt"
	assert_bool(schedule.has_presets()).is_true()

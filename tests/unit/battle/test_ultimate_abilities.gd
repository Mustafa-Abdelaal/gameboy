extends GdUnitTestSuite
## What an ultimate's shot card needs from the game: a camera key that puts the hero off-centre or follows a body,
## a hand or a thing, an ease that starts slowly, a thing above all the enemies, and the stage's own light coming
## back before the end of the move.

const F := preload("res://tests/helpers/combat_fixtures.gd")
const RIG_PATH := "res://content/presentation/camera/camera_rig.tres"
const BATTLE_SCENE := "res://game/battle/battle.tscn"
const NEAR := Vector3(0.001, 0.001, 0.001)
const FPS := 60
const HERO_AT := Vector3(-2, 0, 1)
const FOES_AT: Array[Vector3] = [Vector3(8, 0, 0), Vector3(6, 0, -4)]
const SAVE_FILE := "user://test_ultimate_abilities_tmp.cfg"


## A stand-in for CombatantView: a body that can be lifted.
class FakeView extends RefCounted:
	var home_position := Vector3.ZERO
	var now := {}

	func follow_point(part: StringName) -> Vector3:
		return now.get(part, home_position)


func before_test() -> void:
	SaveStore.path_override = SAVE_FILE


func after_test() -> void:
	RunSetup.rehearse_hero = &""
	FlashLimiter.reset_for_test()
	Engine.time_scale = 1.0
	DirAccess.remove_absolute(SAVE_FILE)
	SaveStore.path_override = ""


func _key(frame: int, anchor := CameraKey.Anchor.ACTOR) -> CameraKey:
	var k := CameraKey.new()
	k.frame = frame
	k.anchor = anchor
	k.look_at = anchor
	k.back = -4.0
	k.side = 1.0
	k.height = 1.0
	k.look_height = 1.0
	k.look_share = 0.0
	k.fov = 40.0
	return k


## Where a point stands on the screen of `pose`: x and y from -1 to 1.
func _on_screen(pose: CameraPose, at: Vector3) -> Vector2:
	var to := Basis.looking_at(pose.look - pose.position).inverse() * (at - pose.position)
	var high := -to.z * tan(deg_to_rad(pose.fov) / 2.0)
	return Vector2(to.x / high / CameraKey.SCREEN_SHAPE, to.y / high)


## [director, the hero's view, the enemies' views, the action]
func _stage() -> Array:
	var sim := BattleSim.new([F.hero(&"hero")], [F.enemy(&"foe", 1000), F.enemy(&"other", 1000)], F.balance(), 1)
	var cam := Camera3D.new()
	add_child(cam)
	auto_free(cam)
	var dir := CameraDirector.new()
	add_child(dir)
	auto_free(dir)
	dir.setup(cam, load(RIG_PATH) as CameraRig)
	dir.set_sway(false)
	dir.sim = sim
	var hero := FakeView.new()
	hero.home_position = HERO_AT
	dir.views = {sim.party[0].key: hero}
	var foes: Array[FakeView] = []
	for i in FOES_AT.size():
		foes.append(FakeView.new())
		foes[i].home_position = FOES_AT[i]
		dir.views[sim.enemies[i].key] = foes[i]
	dir.show_actor(sim.party[0], &"actor_idle", false, null, sim.enemies[0])
	var action := BattleEvent.new(BattleEvent.Type.ACTION_USED)
	action.source = sim.party[0]
	action.target = sim.enemies[0]
	action.targets.assign(sim.enemies)
	return [dir, hero, foes, action]


func _play(stage: Array, keys: Array) -> CameraDirector:
	var m := CameraMove.new()
	m.fps = FPS
	m.keys.assign(keys)
	stage[0].play_move(m, stage[3].source, stage[3], stage[3].target)
	return stage[0]


# --- The camera ------------------------------------------------------------------

func test_the_slow_start_ease_is_behind_at_first_and_fast_at_the_end() -> void:
	var at := func(t: float) -> float: return CameraShot.ease_value(CameraShot.Ease.CUBIC_IN, t)
	assert_float(at.call(0.25)).is_less(0.05)
	assert_float(at.call(1.0) - at.call(0.75)).is_greater(0.5)


func test_a_key_puts_the_hero_where_it_says_on_the_screen() -> void:
	for place: Vector2 in [Vector2.ZERO, Vector2(-0.4, 0), Vector2(0.5, -0.3), Vector2(0, 0.4)]:
		var k := _key(0)
		k.screen_place = place
		assert_array(Array(k.validate())).is_empty()
		var pose := k.pose_for(HERO_AT, HERO_AT, Vector3.RIGHT)
		var seen := _on_screen(pose, HERO_AT + Vector3.UP * k.look_height)
		assert_vector(seen).is_equal_approx(place, Vector2(0.02, 0.02))
		assert_vector(pose.position).is_equal_approx(_key(0).pose_for(HERO_AT, HERO_AT, Vector3.RIGHT).position, NEAR)


func test_a_key_follows_the_body_a_hand_and_the_middle_of_the_enemies() -> void:
	var stage := _stage()
	var k := _key(0)
	k.follow = &"body"
	var dir := _play(stage, [k, _follow_key(30, &"R_hand")])
	stage[1].now = {&"body": HERO_AT + Vector3.UP * 2.0, &"R_hand": HERO_AT + Vector3(0.5, 3, 0)}
	dir.advance(0.0)
	assert_vector(dir.base_pose().look).is_equal_approx(HERO_AT + Vector3.UP * 3.0, NEAR)
	for i in 31:
		dir.advance(1.0 / FPS)
	assert_vector(dir.base_pose().look).is_equal_approx(HERO_AT + Vector3(0.5, 4, 0), NEAR)
	var middle := _key(0, CameraKey.Anchor.ENEMIES_CENTRE)
	middle.follow = &"body"
	stage = _stage()
	dir = _play(stage, [middle, _key(30, CameraKey.Anchor.ENEMIES_CENTRE)])
	for i in FOES_AT.size():
		stage[2][i].now = {&"body": FOES_AT[i] + Vector3(3, 0, 0)}
	dir.advance(0.0)
	assert_vector(dir.base_pose().look).is_equal_approx(Vector3(10, 1, -2), NEAR)


func _follow_key(frame: int, what: StringName) -> CameraKey:
	var k := _key(frame)
	k.follow = what
	return k


func test_a_key_follows_a_thing_and_stays_where_it_was_last() -> void:
	var stage := _stage()
	var spot := [null]
	stage[0].thing_spot = func(what: StringName) -> Variant: return spot[0] if what == &"seal" else null
	var k := _follow_key(0, &"seal")
	k.look_height = 0.0
	k.follow_look_only = true
	var later: CameraKey = k.duplicate()
	later.frame = FPS
	var dir := _play(stage, [k, later])
	dir.advance(0.0)
	var camera_at := dir.base_pose().position
	assert_vector(dir.base_pose().look).is_equal_approx(HERO_AT, NEAR)  # not on the stage yet
	spot[0] = Vector3(4, 5, 0)
	dir.advance(0.0)
	assert_vector(dir.base_pose().look).is_equal_approx(Vector3(4, 5, 0), NEAR)
	assert_vector(dir.base_pose().position).is_equal_approx(camera_at, NEAR)
	spot[0] = null
	dir.advance(0.0)
	assert_vector(dir.base_pose().look).is_equal_approx(Vector3(4, 5, 0), NEAR)


func test_mistakes_in_the_new_fields_are_reported() -> void:
	var outside := _key(0)
	outside.screen_place = Vector2(1.2, 0)
	var both := _follow_key(0, &"body")
	both.from_head = true
	var nothing := _key(0)
	nothing.follow_look_only = true
	for k: CameraKey in [outside, both, nothing]:
		assert_array(Array(k.validate())).is_not_empty()


# --- The dark ends before the move does ------------------------------------------

func _dark_timeline() -> MoveTimeline:
	var tl: MoveTimeline = (load("res://content/presentation/timelines/ultimate_template.tres") as MoveTimeline).duplicate(true)
	var cue := TimelineCue.new()
	cue.kind = &"lights_up"
	cue.frame = 0
	cue.scope = TimelineCue.Scope.FIRST_HIT
	tl.cues.append(cue)
	return tl


func test_lights_up_needs_a_takeover_and_one_moment() -> void:
	var tl := _dark_timeline()
	assert_array(Array(tl.validate())).is_empty()
	tl.cues[-1].scope = TimelineCue.Scope.EACH_HIT
	assert_array(Array(tl.validate())).is_not_empty()
	tl = _dark_timeline()
	tl.cues = tl.cues.filter(func(c: TimelineCue) -> bool: return c.kind != &"takeover")
	assert_str("\n".join(tl.validate())).contains("takeover")


func test_the_light_comes_back_first_and_the_bars_at_the_end(timeout := 300000) -> void:
	RunSetup.rehearse_hero = &"welt"
	var battle: Node3D = load(BATTLE_SCENE).instantiate()
	add_child(battle)
	auto_free(battle)
	await get_tree().process_frame
	var skin: SkinData = battle.sim.party[0].skin
	var kept := skin.timelines
	skin.timelines = kept.duplicate()
	skin.timelines[battle.sim.ultimate_of(battle.sim.party[0]).id] = _dark_timeline()
	Engine.time_scale = 2.0
	battle._rehearsal_fire("ultimate")
	var dark := false
	var light_without_bars := false
	for i in 3000:
		await get_tree().process_frame
		dark = dark or battle._takeover.is_on()
		light_without_bars = light_without_bars or (dark and not battle._takeover.is_on() and not battle.hud.visible)
		if dark and not battle._takeover.is_on() and battle.hud.visible:
			break
	skin.timelines = kept
	assert_bool(dark).is_true()
	assert_bool(light_without_bars).is_true()
	assert_bool(battle.hud.visible).is_true()
	assert_bool(battle._taken_over).is_false()


# --- The arena comes back while the set still breaks ------------------------------

func test_the_arena_is_back_from_the_state_the_set_names() -> void:
	var arena := MeshInstance3D.new()
	add_child(arena)
	auto_free(arena)
	var player := StageSetPlayer.new()
	add_child(player)
	auto_free(player)
	var now := [-20.0]
	var path := SetPath.parse(PackedStringArray(["-20>-10 unfold", "-10>0 idle", "0>30 shatter"]))
	var scene: PackedScene = load("res://content/presentation/stage_sets/storybook.tscn")
	assert_array(Array(StageSet.problems_of(scene, path))).is_empty()
	var hidden: Array[Node] = [arena]
	var id := player.launch(scene, path, func() -> float: return now[0], Vector3.ZERO, Vector3(-8, 0, 0), 4.0, hidden)
	now[0] = -5.0
	player._advance(player._live[0], 0.0)
	assert_bool(arena.visible).is_false()
	for frame: float in [1.0, 20.0]:  # a pit glows where the floor was, until half the shatter is over
		now[0] = frame
		player._advance(player._live[0], 0.0)
		assert_bool(arena.visible).is_equal(frame > 15.0)
		assert_bool(player.is_running(id)).is_true()
	now[0] = 31.0
	player._advance(player._live[0], 0.0)
	assert_bool(player.is_running(id)).is_false()
	assert_bool(arena.visible).is_true()


# --- The head of a hero without a toon preset -------------------------------------

func test_the_head_rises_with_the_hero_whatever_the_skin_has(timeout := 120000) -> void:
	RunSetup.rehearse_hero = &"alice"
	var battle: Node3D = load(BATTLE_SCENE).instantiate()
	add_child(battle)
	auto_free(battle)
	for i in 3:
		await get_tree().process_frame
	var view: CombatantView = battle.views[battle.sim.party[0].key]
	var nowhere := Vector3(99, 99, 99)
	var before := view.head_position(nowhere)
	assert_float(before.distance_to(view.global_position)).is_less(3.0)  # a real bone, not the fallback
	view._set_path_offset(Vector3.UP * 2.0)
	for i in 3:
		await get_tree().process_frame
	assert_float(view.head_position(nowhere).y - before.y).is_between(1.7, 2.3)
	view._set_path_offset(Vector3.ZERO)


# --- The light on her ---------------------------------------------------------------

func test_the_lamps_go_where_her_body_goes_and_energy_0_is_no_lamp() -> void:
	var hero := Node3D.new()
	add_child(hero)
	auto_free(hero)
	var director := LightingDirector.new()
	add_child(director)
	auto_free(director)
	var takeover := TakeoverStage.new()
	add_child(takeover)
	auto_free(takeover)
	var data: UltimateTakeover = (load("res://content/presentation/alice_ultimate_takeover.tres") as UltimateTakeover).duplicate()
	data.back_light_energy = 0.0
	data.front_light_energy = 1.0
	data.front_light_at = Vector3(0, 2, 3)
	takeover.enter(hero, data, director)
	assert_int(takeover._lamps.get_child_count()).is_equal(1)
	var lamp: SpotLight3D = takeover._lamps.get_child(0)
	var before := lamp.global_position
	hero.position = Vector3(1, 4, 0)
	takeover._process(0.0)
	assert_vector(lamp.global_position - before).is_equal_approx(Vector3(1, 4, 0), NEAR)
	takeover.stop()
	assert_object(takeover._lamps).is_null()


func test_the_rim_can_draw_the_edge_line_without_staining_the_bodies() -> void:
	var look := LightingPreset.new()
	look.rim_energy = 1.5
	assert_float(look.rim_on_surfaces).is_equal(1.0)  # every other look stays as it was
	var none := look.duplicate() as LightingPreset
	none.rim_on_surfaces = 0.0
	assert_float(LightingPreset.mix(look, none, 0.5).rim_on_surfaces).is_equal_approx(0.5, 0.001)
	assert_float(LightingPreset.mix(look, none, 1.0).rim_energy).is_equal_approx(1.5, 0.001)

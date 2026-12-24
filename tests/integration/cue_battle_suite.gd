extends GdUnitTestSuite
## The helpers of the tests that play cues in the real battle scene (test_body_cues_battle, test_prop_cues_battle):
## a battle whose practising hero has a changed timeline, a way to fire it, and the check that all is settled after.

const BATTLE_SCENE := "res://game/battle/battle.tscn"
const HEAVY := "res://content/presentation/timelines/heavy_melee.tres"
const ULTIMATE := "res://content/presentation/timelines/ultimate_template.tres"
const HERO := &"ashbrand"
const SAVE := "user://test_body_cues.cfg"
const LAST := TimelineCue.Scope.LAST_HIT
const TARGET := TimelineCue.Who.TARGET
const ACTOR := TimelineCue.Who.ACTOR
const FLIGHT: Array[String] = ["8 up 1.2 away 0.4 rise", "20 up 1.2 away 1", "30 away 3 fall", "50 home"]
const HIGH := 1.0  # metres: the body really flew
const HOME := 0.05  # metres
const GIVE_UP := 6000  # frames
const SPEED := 2.0

var _skin: SkinData
var _kept: Dictionary
var _undo: Array[Callable] = []  # puts back what a test changed in the loaded content


func before_test() -> void:
	SaveStore.path_override = SAVE
	SaveStore._flashes.clear()
	FlashLimiter.reset_for_test()


func after_test() -> void:
	if _skin != null:
		_skin.timelines = _kept
		_skin = null
	for put_back in _undo:
		put_back.call()
	_undo.clear()
	RunSetup.rehearse_hero = &""
	RunSetup.fixed_encounter = &""
	FlashLimiter.reset_for_test()
	Engine.time_scale = 1.0
	DirAccess.remove_absolute(SAVE)
	SaveStore.path_override = ""
	SaveStore._flashes.clear()


func _cue(kind: StringName, frame: int, scope := LAST, cue_name := &"", who := TARGET) -> TimelineCue:
	var cue := TimelineCue.new()
	cue.kind = kind
	cue.frame = frame
	cue.scope = scope
	cue.name = cue_name
	cue.who = who
	return cue


func _path(lines: Array[String], frame := 0, scope := LAST, who := TARGET) -> TimelineCue:
	var cue := _cue(&"path", frame, scope, &"", who)
	cue.path = PackedStringArray(lines)
	return cue


func _slow(amount: float, frames: int) -> TimelineCue:
	var cue := _cue(&"speed", 0)
	cue.amount = amount
	cue.frames = frames
	return cue


## A launch, a fly-back, the way home, and the attacker blinking before the blow.
func _everything() -> Array[TimelineCue]:
	return [_path(FLIGHT), _cue(&"react", 0, LAST, &"launch"), _cue(&"react", 36, LAST, &"get_up"), _slow(0.5, 6),
			_cue(&"hide", 2, LAST, &"", ACTOR), _cue(&"show", 8, LAST, &"", ACTOR)]


## The battle of the practising hero, whose move of that kind plays `base` with `cues` added.
func _battle(which: String, cues: Array[TimelineCue]) -> Node3D:
	RunSetup.rehearse_hero = HERO
	var battle: Node3D = load(BATTLE_SCENE).instantiate()
	add_child(battle)
	auto_free(battle)
	_use(battle, which, cues)
	Engine.time_scale = SPEED
	return battle


func _use(battle: Node3D, which: String, cues: Array[TimelineCue]) -> void:
	var tl: MoveTimeline = (load(ULTIMATE if which == "ultimate" else HEAVY) as MoveTimeline).duplicate(true)
	tl.cues.append_array(cues)
	assert_array(Array(tl.validate())).is_empty()
	var hero: Combatant = battle.sim.party[0]
	_skin = hero.skin
	_kept = _skin.timelines
	_skin.timelines = {_move(battle, which).id: tl}


func _move(battle: Node3D, which: String) -> MoveData:
	var hero: Combatant = battle.sim.party[0]
	return battle.sim.ultimate_of(hero) if which == "ultimate" else hero.move_of_kind(MoveData.Kind.HEAVY)


## Starts the move; the returned array gets one entry when the battle has played it to its end.
func _fire(battle: Node3D, which := "heavy") -> Array:
	var over := []
	var hero: Combatant = battle.sim.party[0]
	var events: Array[BattleEvent]
	if which == "ultimate":
		hero.energy = hero.max_energy
		assert_bool(battle.sim.queue_ultimate(hero, battle.sim.enemies[0])).is_true()
		events = battle.sim.resolve_all()
	else:
		events = battle.sim.perform(_move(battle, which), battle.sim.enemies[0])
	assert_bool(events.is_empty()).is_false()
	var run := func() -> void:
		await battle._play(events)
		over.append(true)
	run.call()
	return over


func _foe(battle: Node3D, index := 0) -> CombatantView:
	return battle.views[battle.sim.enemies[index].key]


func _hero(battle: Node3D) -> CombatantView:
	return battle.views[battle.sim.party[0].key]


## Waits until `done` says true. False when it never did.
func _until(done: Callable) -> bool:
	for i in GIVE_UP:
		if done.call():
			return true
		await get_tree().process_frame
	return false


func _is_over(over: Array) -> bool:
	return await _until(func() -> bool: return not over.is_empty())


func _in_the_air(view: CombatantView) -> bool:
	return await _until(func() -> bool: return view.path_offset().y > HIGH)


func _check_settled(battle: Node3D) -> void:
	for key: String in battle.views:
		var view: CombatantView = battle.views[key]
		assert_vector(view.path_offset()).override_failure_message("%s is not at home" % key).is_equal(Vector3.ZERO)
		assert_float(view.position.distance_to(view.home_position)).override_failure_message("%s stands elsewhere" % key).is_less(HOME)
		assert_bool(view.is_cue_hidden()).override_failure_message("%s is hidden" % key).is_false()
		assert_bool(view.is_reaction_held()).override_failure_message("%s still lies or hangs" % key).is_false()
	assert_bool(battle._clock.is_punching()).is_false()
	assert_int(battle._pending_hits).is_equal(0)

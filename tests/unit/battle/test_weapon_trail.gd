extends GdUnitTestSuite
## The weapon trail (B23): the basic attack's cues switch the ribbon behind the blade on and off, a
## hero without trail data ignores them, the ribbon freezes in hit-stop and drops its old slices
## when the fighter jumps, and the validator rejects bad trail data.

const VIEW_SCENE := preload("res://game/battle/combatant_view.tscn")
const CONFIG_PATH := "res://content/presentation/battle_presentation.tres"
const TIMELINE_PATH := "res://content/presentation/timelines/basic_melee.tres"
const TRAIL_PATH := "res://content/presentation/weapon_trails/blade_ember.tres"
const STEP := 1.0 / 60.0


## A stand-in battle: the cue player only reads `views` from it for the trail cues.
class FakeBattle:
	extends Node
	var views := {}
	var _generation := 0


## The hero with this ribbon behind the weapon (a copy of the skin, so any hero can be given any look).
func _view(hero_id: String, trail: WeaponTrailLook = load(TRAIL_PATH)) -> CombatantView:
	var data := (load("res://content/characters/%s.tres" % hero_id) as CharacterData).duplicate() as CharacterData
	data.default_skin = data.default_skin.worn().duplicate() as SkinData
	data.default_skin.weapon_trail = trail
	var view: CombatantView = VIEW_SCENE.instantiate()
	view.auto_tick = false
	add_child(view)
	view.setup(Combatant.from_character(data, 0), load(CONFIG_PATH) as BattlePresentationConfig)
	auto_free(view)
	return view


## The view with its warm-up ribbon (a few frames of a tiny draw at the start) already over.
func _ready_view(hero_id: String) -> CombatantView:
	var view := _view(hero_id)
	for i in WeaponTrail.WARM_FRAMES + 2:
		await get_tree().process_frame
	return view


func _frame(view: CombatantView) -> void:
	view.tick(STEP)
	await get_tree().process_frame


func _cue(kind: StringName) -> TimelineCue:
	var cue := TimelineCue.new()
	cue.kind = kind
	return cue


## Fires `kind` on `actor` through the real cue player and a stand-in battle.
func _fire(kind: StringName, actor: CombatantView, foe: CombatantView) -> void:
	var battle := FakeBattle.new()
	add_child(battle)
	auto_free(battle)
	battle.views["a"] = actor
	battle.views["b"] = foe
	var player := CuePlayer.new()
	add_child(player)
	auto_free(player)
	player.setup(battle)
	var ev := BattleEvent.new(BattleEvent.Type.ACTION_USED)
	ev.source = Combatant.new()
	ev.source.key = "a"
	ev.target = Combatant.new()
	ev.target.key = "b"
	await player._fire(_cue(kind), ev, 0)


func test_the_basic_attack_timeline_turns_the_trail_on_at_frame_6_and_off_at_the_blow() -> void:
	var timeline := load(TIMELINE_PATH) as MoveTimeline
	var on := -99
	var off := -99
	for cue in timeline.cues:
		if cue.kind == &"trail_on":
			on = cue.frame
		elif cue.kind == &"trail_off":
			off = cue.frame
	# the blow is at frame 12: the trail runs over frames 6 to 12 (the travel beat)
	assert_int(timeline.contact_frame + on).is_equal(6)
	assert_int(timeline.contact_frame + off).is_equal(12)


func test_the_shared_light_and_heavy_moves_run_the_trail_over_every_hit() -> void:
	for id in ["light_melee", "heavy_melee"]:
		var timeline := load("res://content/presentation/timelines/%s.tres" % id) as MoveTimeline
		var trail_cues := timeline.cues.filter(func(c: TimelineCue) -> bool: return c.kind in [&"trail_on", &"trail_off"])
		assert_int(trail_cues.size()).is_equal(2)
		for cue: TimelineCue in trail_cues:
			# on once before the first blow, off once just after the last one
			if cue.kind == &"trail_on":
				assert_int(cue.scope).is_equal(TimelineCue.Scope.MOVE)
				assert_int(cue.frame).is_less(0)
			else:
				assert_int(cue.scope).is_equal(TimelineCue.Scope.LAST_HIT)
				assert_int(cue.frame).is_between(0, 4)


func test_the_blade_heroes_build_a_ribbon_from_their_own_skin() -> void:
	for id in ["acheron", "jingliu", "kafka", "phainon"]:
		var skin := (load("res://content/characters/%s.tres" % id) as CharacterData).default_skin
		assert_object(skin.weapon_trail).override_failure_message("%s has no trail" % id).is_not_null()
		assert_array(skin.weapon_trail.validate()).is_empty()
		assert_bool(_view(id, skin.weapon_trail).has_trail()).override_failure_message("%s builds no ribbon" % id).is_true()


func test_a_hero_with_no_weapon_plays_the_shared_trail_cues_without_a_ribbon() -> void:
	var skin := (load("res://content/characters/himeko.tres") as CharacterData).default_skin
	assert_object(skin.weapon_trail).is_null()
	var hero := _view("himeko", skin.weapon_trail)
	var foe := _view("saber")
	await _fire(&"trail_on", hero, foe)
	await _frame(hero)
	await _fire(&"trail_off", hero, foe)
	assert_bool(hero.has_trail()).is_false()


func test_the_cues_switch_the_trail_on_and_off() -> void:
	var hero := await _ready_view("saber")
	var foe := _view("saber")
	assert_bool(hero.has_trail()).is_true()
	await _fire(&"trail_on", hero, foe)
	assert_bool(hero._trail.is_emitting()).is_true()
	for i in 6:
		await _frame(hero)
	assert_int(hero._trail.slice_count()).is_greater(1)
	await _fire(&"trail_off", hero, foe)
	assert_bool(hero._trail.is_emitting()).is_false()


func test_a_hero_without_trail_data_ignores_the_cues() -> void:
	var hero := _view("mydei", null)
	var foe := _view("saber")
	assert_bool(hero.has_trail()).is_false()
	await _fire(&"trail_on", hero, foe)
	await _frame(hero)
	assert_bool(hero.has_trail()).is_false()
	assert_object(hero.find_child("WeaponTrail", true, false)).is_null()


func test_the_ribbon_freezes_in_hit_stop() -> void:
	var hero := await _ready_view("saber")
	hero.set_trail(true)
	for i in 4:
		await _frame(hero)
	var before: int = hero._trail.slice_count()
	hero.freeze_body(0.2)
	for i in 6:
		await _frame(hero)
	assert_int(hero._trail.slice_count()).is_equal(before)
	var ages_frozen: Array = hero._trail._ages.duplicate()
	for i in 3:
		await _frame(hero)
	assert_array(hero._trail._ages).is_equal(ages_frozen)


func test_a_jump_drops_the_old_slices() -> void:
	var hero := await _ready_view("saber")
	hero.set_trail(true)
	for i in 5:
		await _frame(hero)
	assert_int(hero._trail.slice_count()).is_greater(2)
	hero.position += Vector3(5, 0, 0)  # teleported, farther than the look's break distance
	await _frame(hero)
	assert_int(hero._trail.slice_count()).is_equal(1)
	hero.place(Vector3(1, 0, 0), Vector3(0, 0, 5))
	assert_int(hero._trail.slice_count()).is_equal(0)
	assert_bool(hero._trail.is_emitting()).is_false()


func test_slices_age_out_after_the_lifetime() -> void:
	var hero := await _ready_view("saber")
	hero.set_trail(true)
	for i in 4:
		await _frame(hero)
	hero.set_trail(false)
	var frames := int(ceil(hero._trail.look.lifetime / STEP)) + 2
	for i in frames:
		await _frame(hero)
	assert_int(hero._trail.slice_count()).is_equal(0)


func test_the_material_is_shared_by_every_ribbon_of_a_look() -> void:
	var a := _view("saber")
	var b := _view("saber")
	assert_object(a._trail.material_override).is_same(b._trail.material_override)


func test_the_shipped_trail_data_is_valid() -> void:
	var look := load(TRAIL_PATH) as WeaponTrailLook
	assert_array(look.validate()).is_empty()


func test_the_validator_rejects_bad_trail_data() -> void:
	var look := WeaponTrailLook.new()
	look.id = &"bad"
	look.lifetime = 0.0
	look.max_samples = 1
	look.base_point = Vector3.ONE
	look.tip_point = Vector3.ONE
	look.brightness = -1.0
	look.fade_power = 0.0
	look.break_distance = 0.0
	look.subdivisions = -1
	look.taper_power = 0.0
	look.edge_softness = 0.9
	look.base_color = Color(1, 1, 1, 0)
	look.tip_color = Color(1, 1, 1, 0)
	assert_int(look.validate().size()).is_equal(10)
	var problems := ContentValidator.validate([look])
	assert_int(problems.size()).is_equal(10)


## The cause of the old gap: the move tween and the skeleton update after the fighter's tick, so the
## newest slice sat one frame behind the blade. Before the frame is drawn it is rewritten.
func test_the_newest_slice_is_joined_to_the_blade_at_draw_time() -> void:
	var hero := await _ready_view("saber")
	hero.set_trail(true)
	for i in 4:
		await _frame(hero)
	hero.tick(STEP)
	hero.position += Vector3(2, 0, 0)  # the move tween runs after the tick: the body is now 2 m on
	var trail: WeaponTrail = hero._trail
	trail._on_pre_draw()
	var weapon: Node3D = trail._weapon
	var head: Vector3 = trail._bases[trail._bases.size() - 1]
	assert_float(head.distance_to(weapon.global_transform * trail.look.base_point)).is_less(0.01)


func test_the_ribbon_narrows_to_nothing_at_the_old_end() -> void:
	var hero := await _ready_view("saber")
	hero.set_trail(true)
	for i in 6:
		await _frame(hero)
	var mesh: ImmediateMesh = hero._trail._mesh
	assert_int(mesh.get_surface_count()).is_equal(1)
	var verts: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	assert_int(verts.size()).is_greater(12)  # in-between slices were added

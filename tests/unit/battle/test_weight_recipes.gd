extends GdUnitTestSuite
## WeightRecipes: the ready-made effects of a move on a shared sheet. Which moves get one (never a hand-made one), its
## colours, a wind-up that ends on the blow, effects nobody waits for, and the content check.

const SHEETS: Array[StringName] = [&"basic_melee", &"light_melee", &"heavy_melee", &"light_projectile", &"heavy_projectile",
		&"ultimate", &"sonic_basic", &"sonic_light", &"sonic_heavy", &"sonic_ultimate"]
const FAR := 1000.0


## A stand-in battle with the members the cue player uses for a move without a clip.
class FakeBattle:
	extends Node3D
	var views := {}
	var _generation := 0
	var _pending_hits := 0
	var fx := EffectsPlayer.new()
	var config: BattlePresentationConfig = load("res://content/presentation/battle_presentation.tres")
	var _camera: Camera3D
	var _stage_root: Node3D
	var _pace: UltimatePace

	func is_impact_showing() -> bool:
		return false

	func _impact_frame(_ev: BattleEvent) -> void:
		pass

	func _show_damage(_ev: BattleEvent, _as_one := false) -> void:
		pass


var _battle: FakeBattle
var _player: CuePlayer
var _hero: Combatant
var _foes: Array[Combatant] = []


func before_test() -> void:
	_battle = FakeBattle.new()
	add_child(_battle)
	_battle._camera = Camera3D.new()
	_battle.add_child(_battle._camera)
	_battle._camera.position = Vector3(0, 3, 9)
	_battle._stage_root = Node3D.new()
	_battle.add_child(_battle._stage_root)
	var clock := BattleClock.new()
	_battle.add_child(clock)
	_battle._pace = UltimatePace.new()
	_battle.add_child(_battle._pace)
	_battle._pace.setup(clock)
	_hero = _unit("a", Combatant.Team.PARTY, Vector3(-3, 0, 0))
	_foes = [_unit("b", Combatant.Team.ENEMY, Vector3(3, 0, 0)), _unit("c", Combatant.Team.ENEMY, Vector3(3, 0, 2))]
	var skeleton := Skeleton3D.new()
	skeleton.add_bone("hand_r")
	_battle.views["a"].add_child(skeleton)
	_player = CuePlayer.new()
	_battle.add_child(_player)
	_player.setup(_battle)


func after_test() -> void:
	_battle._pace.end()
	_battle.fx.free()
	_battle.free()


func _unit(key: String, team: Combatant.Team, at: Vector3) -> Combatant:
	var view: CombatantView = load("res://game/battle/combatant_view.tscn").instantiate()
	view.auto_tick = false
	_battle.add_child(view)
	view.position = at
	_battle.views[key] = view
	var unit := Combatant.new()
	unit.key = key
	unit.team = team
	return unit


func _recipes() -> WeightRecipes:
	return load(WeightRecipes.PATH) as WeightRecipes


func _picks() -> FxPicks:
	return load(FxPicks.PATH) as FxPicks


func _sheet(contact_frame := 12) -> MoveTimeline:
	var sheet := MoveTimeline.new()
	sheet.contact_frame = contact_frame
	sheet.one_clip = true
	sheet.weight_recipe = true
	return sheet


func _move(kind: MoveData.Kind) -> MoveData:
	var move := MoveData.new()
	move.id = &"m"
	move.kind = kind
	return move


func _action(move: MoveData, targets: Array[Combatant]) -> BattleEvent:
	var ev := BattleEvent.new(BattleEvent.Type.ACTION_USED)
	ev.source = _hero
	ev.move = move
	ev.targets = targets
	return ev


func _blow(move: MoveData, target: Combatant) -> BattleEvent:
	var ev := BattleEvent.new(BattleEvent.Type.DAMAGE_DEALT)
	ev.source = _hero
	ev.move = move
	ev.target = target
	return ev


func _presets(entries: Array[FxScheduleEntry]) -> Array:
	return entries.map(func(e: FxScheduleEntry) -> StringName: return e.preset)


func _entry(preset: StringName, at := "contact") -> FxScheduleEntry:
	var e := FxScheduleEntry.new()
	e.preset = preset
	e.at = at
	return e


# --- Who gets one -----------------------------------------------------------------

func test_a_move_with_its_own_effects_never_gets_a_recipe() -> void:
	var own := 0
	var shared := 0
	for who: CharacterData in Content.registry.all_of(&"CharacterData"):
		for skin: SkinData in who.skins + [who.default_skin]:
			for move: MoveData in [who.basic, who.light, who.heavy, who.ultimate]:
				for repeat: bool in [false, true]:
					var sheet := Content.registry.timeline_for(skin, move, false, repeat) if skin != null and move != null else null
					var recipe := _recipes().recipe_for(sheet, move)
					if sheet != null and sheet.has_schedule():
						own += 1
						assert_object(recipe).override_failure_message("%s %s" % [skin.id, move.id]).is_null()
					elif recipe != null:
						shared += 1
						assert_bool(SHEETS.has(sheet.id)).override_failure_message("%s %s plays on %s" % [skin.id, move.id, sheet.id]).is_true()
	assert_int(own).is_greater(0)
	assert_int(shared).is_greater(0)


func test_only_the_shared_sheets_ask_for_a_recipe() -> void:
	var asking: Array = Content.registry.all_of(&"MoveTimeline").filter(func(t: MoveTimeline) -> bool: return t.weight_recipe) \
			.map(func(t: MoveTimeline) -> StringName: return t.id)
	assert_array(asking).contains_exactly_in_any_order(SHEETS)


func test_acherons_heavy_gathers_bursts_and_leaves_embers_in_violet() -> void:
	var acheron := Content.registry.find(&"CharacterData", &"acheron") as CharacterData
	var recipe := _recipes().recipe_for(Content.registry.timeline_for(acheron.default_skin, acheron.heavy), acheron.heavy)
	assert_array(_presets(recipe.windup)).contains([&"charge_gather", &"release_burst"])
	assert_array(_presets(recipe.each_hit)).contains([&"hit_burst"])
	assert_array(_presets(recipe.settle)).contains([&"ember_drift"])
	assert_str(_recipes().palette_for(acheron.default_skin, acheron.heavy, acheron.elements)).is_equal("violet")


func test_the_element_spark_gives_way_only_while_the_recipe_plays() -> void:
	var acheron := Content.registry.find(&"CharacterData", &"acheron") as CharacterData
	_hero.skin = acheron.default_skin
	var blow := _blow(acheron.heavy, _foes[0])
	assert_bool(_player.brings_own_hit(blow)).is_false()  # no move has begun
	_player.begin(_action(acheron.heavy, [_foes[0]]), _sheet(), &"")
	assert_bool(_player.brings_own_hit(blow)).is_true()
	assert_bool(_player.plays_recipe(_blow(acheron.light, _foes[0]))).is_false()  # another move's blow
	_battle.fx.fast = true  # hurried: no recipe, so the spark is all there is
	assert_bool(_player.brings_own_hit(blow)).is_false()


func test_a_sheet_with_its_own_effects_plays_as_before() -> void:
	var sheet := _sheet()
	var own := TimelineCue.new()
	own.kind = &"fx_schedule"
	sheet.cues = [own]
	var move := _move(MoveData.Kind.HEAVY)
	for asks: bool in [true, false]:  # asking for one as well changes nothing
		sheet.weight_recipe = asks
		_player.begin(_action(move, [_foes[0]]), sheet, &"")
		_player._recipe_blow(_blow(move, _foes[0]), 0)
		assert_array(_player._recipe_players).is_empty()


func test_no_enemy_no_recipe_and_none_while_hurrying() -> void:
	_player.begin(_action(_move(MoveData.Kind.HEAVY), [_hero]), _sheet(), &"")
	assert_array(_player._recipe_players).is_empty()
	_battle.fx.fast = true
	_player.begin(_action(_move(MoveData.Kind.HEAVY), [_foes[0]]), _sheet(), &"")
	assert_array(_player._recipe_players).is_empty()


func test_the_skins_colour_wins_then_the_moves_element_then_the_heros() -> void:
	var recipes := _recipes()
	var skin := SkinData.new()
	var move := _move(MoveData.Kind.LIGHT)
	assert_str(recipes.palette_for(skin, move, [])).is_equal(String(recipes.default_palette))
	assert_str(recipes.palette_for(skin, move, [&"fire"])).is_equal("fire")
	move.elements = [&"wind"]
	assert_str(recipes.palette_for(skin, move, [&"fire"])).is_equal("teal")
	skin.recipe_palette = &"steel"
	assert_str(recipes.palette_for(skin, move, [&"fire"])).is_equal("steel")


# --- The wind-up --------------------------------------------------------------------

func test_a_copy_is_painted_and_the_file_stays_as_it_is() -> void:
	var recipe := _recipes().recipes[&"heavy"] as WeightRecipe
	var before := recipe.windup.map(func(e: FxScheduleEntry) -> StringName: return e.palette)
	var made := recipe.made_for(&"violet", FAR, _recipes().least_pace, _picks())
	for e in made.windup + made.each_hit + made.settle:
		assert_str(e.palette).is_equal("violet")
	for cue in made.lights:
		assert_str(cue.name).is_equal("violet")
	assert_array(recipe.windup.map(func(e: FxScheduleEntry) -> StringName: return e.palette)).is_equal(before)
	assert_int(made.lights.size()).is_equal(recipe.lights.size())


func test_a_wind_up_that_cannot_fit_is_left_out_and_the_blow_stays() -> void:
	var recipe := _recipes().recipes[&"heavy"] as WeightRecipe
	var gather := WeightRecipe.lead_seconds(recipe.windup[0], _picks())
	var least := _recipes().least_pace
	assert_array(_presets(recipe.made_for(&"fire", gather * least + 0.01, least, _picks()).windup)).contains([&"charge_gather"])
	var made := recipe.made_for(&"fire", gather * least - 0.01, least, _picks())
	assert_array(_presets(made.windup)).not_contains([&"charge_gather"])
	assert_int(made.each_hit.size()).is_equal(recipe.each_hit.size())


func test_a_short_wind_up_runs_faster_and_still_ends_on_the_blow() -> void:
	var gather := _entry(&"charge_gather")
	var normal := WeightRecipe.lead_seconds(gather, _picks())
	var recipe := WeightRecipe.new()
	recipe.windup = [gather, _entry(&"release_burst", "contact-4")]
	assert_float(recipe.pace(normal * 2.0, _picks())).is_equal(1.0)  # never slower than made
	assert_float(recipe.pace(normal * 0.5, _picks())).is_equal_approx(0.5, 0.001)
	var player := FxSchedulePlayer.new()
	_battle.add_child(player)
	var plain := player._resolve(gather, normal * 0.5)
	player.windup_pace = 0.5
	var squeezed := player._resolve(gather, normal * 0.5)
	assert_float(squeezed.start).is_equal_approx(0.0, 0.001)
	assert_float(squeezed.seconds).is_equal_approx(plain.seconds * 0.5, 0.001)
	var burst := player._resolve(_entry(&"hit_burst"), normal * 0.5)  # from the blow on: its own time
	assert_float(burst.seconds).is_equal_approx((load(FxPreset.path_for(&"hit_burst")) as FxPreset).seconds(), 0.001)


# --- In a move ------------------------------------------------------------------------

func test_the_move_goes_on_while_the_embers_still_fall_and_a_restart_takes_them_away() -> void:
	var move := _move(MoveData.Kind.HEAVY)
	_player.begin(_action(move, [_foes[0]]), _sheet(), &"")
	assert_int(_player._recipe_players.size()).is_equal(1)
	await _player.hit(_blow(move, _foes[0]))
	assert_int(_player._recipe_players.size()).is_equal(2)
	var settling := _player._recipe_players[1]
	assert_bool(settling.is_playing()).is_true()
	await get_tree().create_timer(0.6).timeout  # the glow is over, and only the glow was waited for
	assert_int(_battle._pending_hits).is_equal(0)
	assert_bool(is_instance_valid(settling) and settling.get_child_count() > 0).is_true()
	_player.begin(_action(move, [_foes[1]]), _sheet(), &"")  # the next move leaves them
	assert_bool(is_instance_valid(settling) and settling.get_child_count() > 0).is_true()
	_player.clear()
	_player.sweep_floor()
	assert_array(_player._recipe_players).is_empty()
	assert_bool(settling.is_queued_for_deletion()).is_true()
	assert_object(_player._recipes).is_null()  # read again after a restart, so an edit shows after F9


func test_a_late_blow_after_the_floor_was_swept_plays_nothing() -> void:
	var move := _move(MoveData.Kind.HEAVY)
	_player.begin(_action(move, [_foes[0]]), _sheet(), &"")
	_player.sweep_floor()
	_player._recipe_blow(_blow(move, _foes[0]), 0)
	assert_array(_player._recipe_players).is_empty()


func test_a_blow_on_everyone_bursts_on_each_and_gathers_once() -> void:
	var move := _move(MoveData.Kind.LIGHT)
	_player.begin(_action(move, _foes), _sheet(), &"")
	for foe in _foes:
		_player._recipe_blow(_blow(move, foe), 0)
	assert_int(_player._recipe_players.size()).is_equal(1 + _foes.size())
	assert_object(_player._recipe_players[1]._target).is_same(_battle.views["b"])
	assert_object(_player._recipe_players[2]._target).is_same(_battle.views["c"])


func test_the_last_blow_settles_and_the_ones_before_do_not() -> void:
	var move := _move(MoveData.Kind.HEAVY)
	_player.begin(_action(move, [_foes[0]]), _sheet(), &"")
	_player._last_on = {_foes[0]: 1}
	_player._last_landing = 1
	var recipe := _player._recipe
	_player._recipe_blow(_blow(move, _foes[0]), 0)
	assert_int(_player._recipe_players[-1]._schedule.entries.size()).is_equal(recipe.each_hit.size())
	_player._recipe_blow(_blow(move, _foes[0]), 1)
	assert_int(_player._recipe_players[-1]._schedule.entries.size()).is_equal(recipe.each_hit.size() + recipe.settle.size())


func test_an_ultimate_that_plays_one_thing_after_another_has_its_blow_too() -> void:
	var sheet := _sheet()
	sheet.hits_in_turn = true
	var move := _move(MoveData.Kind.ULTIMATE)
	_player.begin(_action(move, [_foes[0]]), sheet, &"")
	await _player.hit(_blow(move, _foes[0]))
	assert_int(_player._recipe_players.size()).is_equal(2)


func test_a_player_for_one_schedule_goes_when_nothing_of_it_is_left() -> void:
	var player := FxSchedulePlayer.new()
	player.one_off = true
	_battle.add_child(player)
	player.set_process(false)
	var schedule := FxSchedule.new()
	schedule.entries = [_entry(&"ground_crack")]
	player.play(schedule, _battle.views["a"], _battle.views["b"], [], _battle._camera, [])
	var preset := load(FxPreset.path_for(&"ground_crack")) as FxPreset
	player._process(preset.seconds() - preset.after_seconds + 0.05)
	assert_bool(player.is_playing()).is_false()
	player._process(0.01)
	assert_bool(player.is_queued_for_deletion()).override_failure_message("the crater still lies").is_false()
	player._process(preset.after_seconds)
	assert_bool(player.is_queued_for_deletion()).is_true()


func test_a_missing_effect_or_hand_is_left_out_told_once_and_holds_nothing_back() -> void:
	_battle.views["a"].find_children("*", "Skeleton3D", true, false).map(func(rig: Node) -> void: rig.free())
	var move := _move(MoveData.Kind.HEAVY)
	for turn in 2:
		_player.begin(_action(move, [_foes[0]]), _sheet(), &"")
		_player._recipe.each_hit = [_entry(&"no_such_effect")]
		_player._recipe.settle = []
		_player._recipe.lights = []
		await _player.hit(_blow(move, _foes[0]))
		assert_int(_player._recipe_players.size()).is_greater(0)
		assert_bool(_player._recipe_players[-1].is_playing()).is_false()  # nothing to play, so it is over at once
	assert_array(_player._recipe_warned.keys()).contains([&"no_such_effect"])
	var told := _player._recipe_warned.size()
	await get_tree().create_timer(1.0).timeout
	assert_int(_battle._pending_hits).is_equal(0)
	assert_bool(_player._recipe_warned.has(_picks().hand_bones[0])).is_true()
	assert_int(told).is_less_equal(2)
	assert_array(_player._recipe_players.filter(func(p) -> bool: return is_instance_valid(p) and p.is_playing())).is_empty()


func test_an_unknown_colour_plays_nothing_and_holds_nothing_back() -> void:
	var skin := SkinData.new()
	skin.recipe_palette = &"no_such_colour"
	_hero.skin = skin
	var move := _move(MoveData.Kind.HEAVY)
	_player.begin(_action(move, [_foes[0]]), _sheet(), &"")
	await _player.hit(_blow(move, _foes[0]))
	for player in _player._recipe_players:
		assert_bool(player.is_playing()).is_false()
	await get_tree().create_timer(1.0).timeout
	assert_int(_battle._pending_hits).is_equal(0)


# --- The content check ------------------------------------------------------------------

func _limits() -> StageCueConfig:
	return _battle.config.stage_cues


func test_the_shipped_recipes_are_valid() -> void:
	assert_array(Array(_recipes().validate(_picks(), _limits()))).is_empty()


func test_the_check_names_what_is_wrong() -> void:
	var recipes := WeightRecipes.new()
	var recipe := WeightRecipe.new()
	recipe.windup = [_entry(&"release_burst", "contact+5"), _entry(&"no_such_effect"), FxScheduleEntry.new()]
	recipe.settle = [_entry(&"dust_puff", "contact-5")]
	var lamp := TimelineCue.new()
	lamp.kind = &"light"
	lamp.scope = TimelineCue.Scope.MOVE
	recipe.lights = [lamp, TimelineCue.new()]
	recipes.recipes = {&"heavy": recipe, &"shove": recipe}
	recipes.element_palettes = {&"fire": &"pink"}
	recipes.least_pace = 0.0
	var found := " | ".join(recipes.validate(_picks(), _limits()))
	for text: String in ["least_pace", "no recipe for a basic move", "'shove' is not a kind of move", "each_hit is empty", "starts after the blow",
			"starts before the blow", "no preset named 'no_such_effect'", "windup entry 2 must be a ready-made effect", "starts before the blow, any other light",
			"above 0", "place ACTOR", "not a light cue", "palette 'pink'"]:
		assert_str(found).contains(text)


func test_a_sheet_cannot_have_both() -> void:
	var sheet := _sheet()
	assert_str(" | ".join(sheet.validate())).not_contains("weight_recipe")
	var own := TimelineCue.new()
	own.kind = &"fx_schedule"
	sheet.cues = [own]
	assert_str(" | ".join(sheet.validate())).contains("weight_recipe")

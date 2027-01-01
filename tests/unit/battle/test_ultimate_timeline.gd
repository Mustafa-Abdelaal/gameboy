extends GdUnitTestSuite
## A hero's ultimate on the cue player (D02): the template holds every step of the old cinematic, every
## hero gets it, the blows land when they did before, and a restart in the middle puts everything back.
## The old numbers follow the old fixed steps: the first blow at frame 107, then one every 12 frames.

const BATTLE_SCENE := "res://game/battle/battle.tscn"
const TEMPLATE := "res://content/presentation/timelines/ultimate_template.tres"
const DARK := "res://content/lighting/ultimate.tres"
const OLD_FPS := 60.0
## Frames at 60 fps from the start of the old ultimate to each damage or heal number.
const OLD_HITS := {
	&"kenshiro": [107],
	&"raiden_mei": [107, 119, 131, 143],
	&"kiana": [107, 119, 131, 143, 155, 167, 179, 191, 203, 215],
}
## How far the gap between two numbers may be off, whatever number of the ultimate it is (seconds).
const GAP_TOLERANCE := 0.05
const GIVE_UP := 3000  # frames
## Ultimates that open without the dim and the name band, because the film they are rebuilt from has none
## (docs/plans/archer-ultimate.md, "Ours before this work", shot A), or because the design has none: Jotaro's only title
## belongs to his splash picture (docs/plans/jotaro-moves.md, "Ultimate"). Every other hero must show both.
const NO_BANNER: Array[StringName] = [&"archer", &"jotaro"]
## Their ultimates bring their own darkness (a backdrop, Madara's grey sky, Mash's castle night, or the stopped grey world of Jotaro and DIO), so the general screen dim stays off.
const NO_DIM: Array[StringName] = [&"archer", &"welt", &"madara", &"mash", &"jotaro", &"dio"]
const SPEED := 2.0
const SAVE_FILE := "user://test_ultimate_tmp.cfg"


## Writes down when each blow begins and ends.
class LoggingCues extends CuePlayer:
	var log_lines: Array[String] = []
	var hitting := -1  # the blow that began last

	func _blow(ev: BattleEvent) -> void:
		hitting = ev.hit_index
		log_lines.append("%s %d begins" % [ev.target.key, ev.hit_index])
		await super(ev)
		log_lines.append("%s %d ends" % [ev.target.key, ev.hit_index])


func before_test() -> void:
	SaveStore.path_override = SAVE_FILE  # giving up saves a result: never the player's own file


func after_test() -> void:
	RunSetup.rehearse_hero = &""
	FlashLimiter.reset_for_test()
	Engine.time_scale = 1.0
	DirAccess.remove_absolute(SAVE_FILE)
	SaveStore.path_override = ""


func _battle(hero: StringName) -> Node3D:
	RunSetup.rehearse_hero = hero
	var battle: Node3D = load(BATTLE_SCENE).instantiate()
	add_child(battle)
	auto_free(battle)
	return battle


func _template() -> MoveTimeline:
	return (load(TEMPLATE) as MoveTimeline).duplicate(true)


## Adds a cue to the template copy `tl`.
func _add(tl: MoveTimeline, kind: StringName, frame: int, cue_name := &"", scope := TimelineCue.Scope.MOVE) -> TimelineCue:
	var cue := TimelineCue.new()
	cue.kind = kind
	cue.frame = frame
	cue.name = cue_name
	cue.scope = scope
	tl.cues.append(cue)
	return cue


## The seconds (on the cue player's game clock) from the start of the ultimate to each new number, and the
## longest frame on the way.
func _play(battle: Node3D, count: int) -> Dictionary:
	var cues: CuePlayer = battle._cues
	var seen := {}
	for label in battle._number_layer.get_children():
		seen[label.get_instance_id()] = true
	var times: Array[float] = []
	var longest := 0.0
	var before := cues._t
	battle._rehearsal_fire("ultimate")
	for i in GIVE_UP:
		await get_tree().process_frame
		longest = maxf(longest, cues._t - before)
		before = cues._t
		for label in battle._number_layer.get_children():
			if not seen.has(label.get_instance_id()):
				seen[label.get_instance_id()] = true
				times.append(cues._t - cues._t0)
		if times.size() >= count:
			break
	return {"times": times, "longest": longest}


# --- The template ----------------------------------------------------------------

func test_the_template_has_every_step_of_the_old_cinematic_at_its_old_time() -> void:
	var tl := _template()
	assert_array(Array(tl.validate())).is_empty()
	assert_array(Array(tl.warnings())).is_empty()
	assert_bool(tl.hits_in_turn).is_true()
	var steps: Array[String] = []
	for cue in MoveTimeline.in_order(tl.cues):
		if cue.kind in [&"camera_move", &"camera_shot"]:
			continue  # not part of the old cinematic (test_camera_move.gd checks them)
		var at := CuePlayer.seconds(tl.contact_frame + cue.frame, tl.fps)
		if cue.scope == TimelineCue.Scope.MOVE:
			steps.append(("%.2f %s %s" % [at, cue.kind, cue.name]).strip_edges())
		elif cue.kind == &"return":  # the walk home after the last blow, when its reaction is over
			assert_int(cue.scope).is_equal(TimelineCue.Scope.LAST_HIT)
			assert_int(cue.frame).is_equal(tl.beat(&"reaction").end_frame - tl.contact_frame)
			steps.append("return")
		else:
			assert_int(cue.scope).is_equal(TimelineCue.Scope.EACH_HIT)
			assert_int(cue.frame).is_equal(0)
			steps.append(String(cue.kind))
	assert_array(steps).is_equal([
		"0.00 charge", "0.00 takeover",
		"0.50 burst", "0.50 overlay in", "0.50 banner in",
		"1.47 overlay out", "1.47 banner out", "1.47 swing", "1.47 travel",
		"number", "hitstop", "sfx", "vfx", "flash", "return"] as Array[String])


func test_the_template_keeps_the_waits_a_boss_phase_takes_from_the_effect_numbers() -> void:
	var vfx := Content.registry.presentation().vfx
	var tl := _template()
	assert_float(tl.beat_seconds(&"charge", 0.0)).is_equal_approx(vfx.ult_charge_time, 0.001)
	assert_float(tl.beat_seconds(&"hold", 0.0)).is_equal_approx(vfx.ult_in_time + vfx.ult_hold_time, 0.001)
	assert_float(tl.beat_seconds(&"travel", 0.0)).is_equal_approx(Content.registry.presentation().lunge_duration, 0.001)


func test_mistakes_in_an_opening_are_reported() -> void:
	var cases := {
		"outside the opening": func(tl: MoveTimeline) -> void: _add(tl, &"charge", 5),
		"cannot come before its blow": func(tl: MoveTimeline) -> void: _add(tl, &"sfx", -5, &"", TimelineCue.Scope.EACH_HIT),
		"needs scope MOVE": func(tl: MoveTimeline) -> void: _add(tl, &"burst", 0, &"", TimelineCue.Scope.EACH_HIT),
		"needs the name in or out": func(tl: MoveTimeline) -> void: _add(tl, &"banner", -50, &"up"),
		"never followed by show": func(tl: MoveTimeline) -> void: _add(tl, &"hud", -50, &"hide"),
		"changes nothing": func(tl: MoveTimeline) -> void: _add(tl, &"duck", -50, &"off"),
		"must be the last one": func(tl: MoveTimeline) -> void: _add(tl, &"charge", 0),
		"own_shake belongs to vfx": func(tl: MoveTimeline) -> void: _add(tl, &"charge", -50).own_shake = true,
		"a timeline with hits_in_turn": func(tl: MoveTimeline) -> void: tl.hits_in_turn = false,
	}
	for problem: String in cases:
		var tl := _template()
		cases[problem].call(tl)
		assert_str("\n".join(tl.validate())).contains(problem)


# --- Who gets it -----------------------------------------------------------------

func test_every_hero_ultimate_plays_from_a_timeline_and_an_enemy_one_does_not() -> void:
	for delivery: int in MoveData.Delivery.values():
		var move := MoveData.new()
		move.id = &"any"
		move.kind = MoveData.Kind.ULTIMATE
		move.delivery = delivery
		assert_object(Content.registry.timeline_for(null, move)).is_not_null()
	for hero: StringName in OLD_HITS:
		var battle := _battle(hero)
		var ev := BattleEvent.new(BattleEvent.Type.ACTION_USED)
		ev.source = battle.sim.party[0]
		ev.move = battle.sim.ultimate_of(ev.source)
		var tl: MoveTimeline = battle._cues.timeline_for(ev)
		assert_object(tl).override_failure_message("%s's ultimate has no timeline" % hero).is_not_null()
		assert_bool(tl.hits_in_turn).is_true()
		ev.source = battle.sim.enemies[0]
		assert_object(battle._cues.timeline_for(ev)).is_null()


func test_the_ultimate_of_every_hero_in_the_game_plays_to_its_end(timeout := 900000) -> void:  # tune-ok
	var files := DirAccess.get_files_at("res://content/characters")
	assert_int(files.size()).is_greater(0)
	for file in files:
		var hero: StringName = (load("res://content/characters/" + file) as CharacterData).id
		var battle := _battle(hero)
		await get_tree().process_frame
		var cues := LoggingCues.new()
		battle.add_child(cues)
		cues.setup(battle)
		battle._cues = cues
		var unit: Combatant = battle.sim.party[0]
		if unit.is_locked(MoveData.Kind.ULTIMATE):  # a hero who gets it by changing
			unit.transform()
		unit.energy = unit.max_energy
		var ult: MoveData = battle.sim.ultimate_of(unit)
		assert_object(ult).override_failure_message("%s has no ultimate" % hero).is_not_null()
		battle.sim.queue_ultimate(unit, battle._default_target(ult, battle.sim.valid_targets_for(unit, ult)) if ult.needs_target_choice() else null)
		var events: Array[BattleEvent] = battle.sim.resolve_all()
		var want: Array[String] = []
		var last := {}  # target -> its hit so far
		var blows := {}  # [target, hit] -> blows so far: a move with two damage parts (a hit and a splash) gives one each
		var parts := ult.effects.filter(func(e: EffectData) -> bool: return e is DamageEffect).size()
		for ev in events:
			if ev.type != BattleEvent.Type.DAMAGE_DEALT or ev.move != ult or ev.source != unit:
				continue
			assert_int(ev.hit_index).override_failure_message("%s: a hit out of order" % hero).is_greater_equal(last.get(ev.target.key, 0))
			var blow := [ev.target.key, ev.hit_index]
			blows[blow] = blows.get(blow, 0) + 1
			assert_int(blows[blow]).override_failure_message("%s: a hit played twice" % hero).is_less_equal(parts)
			last[ev.target.key] = ev.hit_index
			want.append("%s %d begins" % [ev.target.key, ev.hit_index])
			want.append("%s %d ends" % [ev.target.key, ev.hit_index])
		Engine.time_scale = SPEED
		var done := [false]
		var play := func() -> void:
			await battle._play(events)
			done[0] = true
		play.call()
		var dimmed := false
		var bannered := false
		var taken_over := false
		for i in GIVE_UP:
			await get_tree().process_frame
			dimmed = dimmed or battle.fx._cine_rect.visible
			bannered = bannered or battle.fx._banner_bar.visible
			taken_over = taken_over or (battle._takeover.is_on() and not battle.hud.visible)
			if battle._impact.is_showing():
				assert_int(cues.hitting).override_failure_message("%s: an impact frame before the last hit" % hero).is_equal(ult.hit_count() - 1)
			if done[0] and not battle.fx._cine_rect.visible and not battle.fx._banner_bar.visible:
				break
		assert_bool(done[0]).override_failure_message("%s: the ultimate never ended" % hero).is_true()
		assert_bool(dimmed).override_failure_message("%s: the dim shows: %s" % [hero, dimmed]).is_equal(not hero in NO_DIM)
		assert_bool(bannered).override_failure_message("%s: the banner shows: %s" % [hero, bannered]).is_equal(not hero in NO_BANNER)
		assert_array(cues.log_lines).override_failure_message("%s: %s, not %s" % [hero, cues.log_lines, want]).is_equal(want)
		assert_bool(battle.fx._cine_rect.visible).override_failure_message("%s: the dim stays" % hero).is_false()
		assert_bool(battle.fx._banner_bar.visible).override_failure_message("%s: the banner stays" % hero).is_false()
		assert_bool(taken_over).override_failure_message("%s: no takeover" % hero).is_true()
		assert_bool(battle._takeover.is_on()).override_failure_message("%s: the takeover stays" % hero).is_false()
		assert_bool(battle.hud.visible).override_failure_message("%s: the HUD stays hidden" % hero).is_true()
		battle.restart()


# --- Timing ----------------------------------------------------------------------

func test_the_blows_land_when_they_did_before() -> void:
	for hero: StringName in OLD_HITS:
		var battle := _battle(hero)
		await get_tree().process_frame
		Engine.time_scale = SPEED
		var want: Array = OLD_HITS[hero]
		var got: Dictionary = await _play(battle, want.size())
		assert_int(got["times"].size()).override_failure_message("%s: %s" % [hero, got]).is_equal(want.size())
		for i in mini(want.size(), got["times"].size()):
			# Each wait on the way (three before the first blow, then about two per blow) ends on a frame, so
			# a slow test machine may be late, but never early.
			var off: float = got["times"][i] - want[i] / OLD_FPS
			assert_float(off).override_failure_message("%s, number %d is %.3f s off" % [hero, i, off]) \
					.is_between(-2.0 / OLD_FPS * (i + 1), 2.0 / OLD_FPS + got["longest"] * (3 + 2 * i))
			if i > 0:  # and no lateness may pile up from blow to blow
				var gap: float = got["times"][i] - got["times"][i - 1]
				assert_float(gap).override_failure_message("%s: %.3f s between numbers %d and %d" % [hero, gap, i - 1, i]) \
						.is_equal_approx((want[i] - want[i - 1]) / OLD_FPS, GAP_TOLERANCE)
		battle.restart()


func test_autoplaying_fast_skips_the_waits_of_the_opening() -> void:
	var battle := _battle(&"raiden_mei")
	await get_tree().process_frame
	battle.autoplay_time_scale = 1.0
	battle._set_fast(true)
	var got: Dictionary = await _play(battle, 1)
	assert_int(got["times"].size()).is_equal(1)
	assert_float(got["times"][0]).is_less(0.5 + got["longest"])  # only the dash, 0.3 s
	assert_bool(battle.fx._cine_rect.visible).is_false()
	assert_bool(battle.fx._banner_bar.visible).is_false()


# --- Broken off in the middle ------------------------------------------------------

func test_giving_up_in_the_middle_clears_the_screen() -> void:
	for easing_in: bool in [true, false]:
		RunSetup.rehearse_hero = &""
		RunSetup.squad.assign([Content.registry.character(&"kiana")])  # a run hero with the plain opening (dim and banner)
		var battle: Node3D = load(BATTLE_SCENE).instantiate()  # an endless fight
		add_child(battle)
		auto_free(battle)
		for i in GIVE_UP:
			await get_tree().process_frame
			if battle._choosing:
				break
		assert_bool(battle._choosing).is_true()
		var unit: Combatant = battle.sim.party[0]
		if unit.is_locked(MoveData.Kind.ULTIMATE):  # a hero who gets it by changing
			unit.transform()
		unit.energy = unit.max_energy
		var ult: MoveData = battle.sim.ultimate_of(unit)
		battle.sim.queue_ultimate(unit, battle._default_target(ult, battle.sim.valid_targets_for(unit, ult)) if ult.needs_target_choice() else null)
		battle._play(battle.sim.resolve_all())
		var zoomed: float = battle.config.vfx.ult_fov_zoom
		for i in GIVE_UP:
			await get_tree().process_frame
			if battle.fx._cine_rect.visible and (easing_in or is_equal_approx(battle._director.zoom, zoomed)):
				break
		assert_bool(battle.fx._cine_rect.visible).is_true()
		assert_bool(battle.fx._banner_bar.visible).is_true()
		battle._cues._fire(_add(_template(), &"hud", -50, &"hide"), battle._cues.action(), 0)
		assert_bool(battle.hud.visible).is_false()

		battle._open_pause()
		battle._give_up()
		assert_bool(battle.is_end_screen_visible()).is_true()
		assert_bool(battle.hud.visible).is_false()  # the end screen stands alone
		assert_object(battle._cues.active).is_null()
		var until: float = battle._cues._t + battle.config.vfx.ult_out_time + 0.3
		while battle._cues._t < until:
			await get_tree().process_frame
		assert_bool(battle.fx._cine_rect.visible).override_failure_message("the dim stays over the end screen").is_false()
		assert_bool(battle.fx._banner_bar.visible).override_failure_message("the name banner stays over the end screen").is_false()
		assert_float(battle._director.zoom).is_equal(0.0)

		battle.play_again()
		for i in GIVE_UP:
			await get_tree().process_frame
			if battle._choosing:
				break
		assert_bool(battle.hud.visible).override_failure_message("the next fight has no HUD").is_true()
	RunSetup.squad.clear()


func test_a_restart_in_the_middle_puts_everything_back() -> void:
	var battle := _battle(&"raiden_mei")
	await get_tree().process_frame
	var music := AudioServer.get_bus_index(AudioHub.MUSIC_BUS)
	var volume := func() -> float:  # without the short dip a loud sound gives
		battle._hub._duck_until = 0
		battle._hub.apply_volumes()
		return AudioServer.get_bus_volume_db(music)
	var loud: float = volume.call()
	var wave_label: bool = battle._wave_label.visible
	battle._rehearsal_fire("ultimate")
	for i in GIVE_UP:
		await get_tree().process_frame
		if battle.fx._cine_rect.visible and battle._director.zoom != 0.0:
			break
	assert_bool(battle.fx._cine_rect.visible).is_true()
	assert_bool(battle.fx._banner_bar.visible).is_true()
	# The cues the template has no use for yet, and a darker stage.
	var tl := _template()
	for cue in [_add(tl, &"hud", -50, &"hide"), _add(tl, &"duck", -50, &"on")]:
		battle._cues._fire(cue, battle._cues.action(), 0)
	battle.lighting.blend_to(load(DARK), 0.0)
	assert_bool(battle.hud.visible).is_false()
	assert_float(volume.call()).is_less(loud)
	assert_float(battle.lighting.current().ambient_energy).is_not_equal(battle.lighting.base().ambient_energy)

	assert_bool(battle._takeover.is_on()).is_true()
	battle.restart()
	var old_numbers: int = battle._number_layer.get_child_count()
	assert_bool(battle._takeover.is_on()).is_false()
	assert_bool(battle._director.is_moving()).is_false()
	assert_bool(battle.hud.visible).is_true()
	assert_bool(battle._wave_label.visible).is_equal(wave_label)
	assert_bool(battle.fx._cine_rect.visible).is_false()
	assert_bool(battle.fx._banner_bar.visible).is_false()
	assert_float(volume.call()).is_equal_approx(loud, 0.001)
	assert_float(battle._director.zoom).is_equal(0.0)
	assert_bool(battle.lighting.is_blending()).is_false()
	assert_float(battle.lighting.current().ambient_energy).is_equal(battle.lighting.base().ambient_energy)
	assert_object(battle._cues.active).is_null()
	# The rest of the old ultimate must not play on in the new battle.
	Engine.time_scale = SPEED
	var until: float = battle._cues._t + 2.5
	while battle._cues._t < until:
		await get_tree().process_frame
		assert_bool(battle.fx._cine_rect.visible).is_false()
	assert_int(battle._number_layer.get_child_count()).is_less_equal(old_numbers)
	assert_int(battle.sim.enemies[0].hp).is_equal(battle.sim.enemies[0].max_hp)
	var hero: CombatantView = battle.views[battle.sim.party[0].key]
	assert_float(hero.position.distance_to(hero.home_position)).is_less(0.05)
	assert_float(battle._director.zoom).is_equal(0.0)

extends GdUnitTestSuite
## CuePlayer timing maths and the timeline lookup (spec 07 job 3). Plain classes, no scene.


func _cue(kind: StringName, frame: int, scope: TimelineCue.Scope) -> TimelineCue:
	var cue := TimelineCue.new()
	cue.kind = kind
	cue.frame = frame
	cue.scope = scope
	return cue


func _timeline() -> MoveTimeline:
	var tl := MoveTimeline.new()
	tl.id = &"t"
	tl.fps = 30  # tune-ok
	tl.contact_frame = 12  # tune-ok
	tl.fallback_hit_gap_frames = 6  # tune-ok
	tl.cues.append(_cue(&"travel", -6, TimelineCue.Scope.MOVE))  # tune-ok
	tl.cues.append(_cue(&"vfx", 0, TimelineCue.Scope.EACH_HIT))
	tl.cues.append(_cue(&"number", 0, TimelineCue.Scope.EACH_HIT))
	tl.cues.append(_cue(&"return", 15, TimelineCue.Scope.LAST_HIT))  # tune-ok
	return tl


func _count(plan: Array[Dictionary], kind: StringName) -> int:
	var n := 0
	for item in plan:
		if (item["cue"] as TimelineCue).kind == kind:
			n += 1
	return n


func test_frames_become_seconds() -> void:
	assert_float(CuePlayer.seconds(15, 30)).is_equal_approx(0.5, 0.0001)  # tune-ok
	assert_float(CuePlayer.seconds(-6, 30)).is_equal_approx(-0.2, 0.0001)  # tune-ok
	assert_float(CuePlayer.seconds(3, 60)).is_equal_approx(0.05, 0.0001)  # tune-ok


func test_contact_times_come_from_the_clip_marks() -> void:
	var t := CuePlayer.contact_times(_timeline(), 3, PackedFloat32Array([0.3, 0.6, 0.9]), 1.5, 0.1)  # tune-ok
	assert_int(t.size()).is_equal(3)
	assert_float(t[0]).is_equal_approx(0.3, 0.0001)  # tune-ok
	assert_float(t[2]).is_equal_approx(0.9, 0.0001)  # tune-ok


func test_without_marks_the_contact_frame_and_the_fallback_gap_decide() -> void:
	var t := CuePlayer.contact_times(_timeline(), 3, PackedFloat32Array(), 0.0, 0.0)
	assert_float(t[0]).is_equal_approx(12.0 / 30.0, 0.0001)  # tune-ok
	assert_float(t[1]).is_equal_approx(18.0 / 30.0, 0.0001)  # tune-ok
	assert_float(t[2]).is_equal_approx(24.0 / 30.0, 0.0001)  # tune-ok


func test_scopes_on_a_three_hit_move() -> void:
	var contacts := CuePlayer.contact_times(_timeline(), 3, PackedFloat32Array([0.3, 0.6, 0.9]), 1.5, 0.1)  # tune-ok
	var plan := CuePlayer.schedule(_timeline(), contacts)
	assert_int(_count(plan, &"travel")).is_equal(1)  # MOVE: once
	assert_int(_count(plan, &"vfx")).is_equal(3)  # EACH_HIT: every hit
	assert_int(_count(plan, &"return")).is_equal(1)  # LAST_HIT: only the final one
	var last_return: Dictionary = plan.filter(func(i: Dictionary) -> bool: return i["cue"].kind == &"return")[0]
	assert_int(last_return["hit"]).is_equal(2)  # tune-ok
	assert_float(last_return["at"]).is_equal_approx(0.9 + 0.5, 0.0001)  # tune-ok


func test_move_cues_are_timed_from_the_first_contact() -> void:
	var plan := CuePlayer.schedule(_timeline(), PackedFloat32Array([0.3, 0.6, 0.9]))  # tune-ok
	var travel: Dictionary = plan.filter(func(i: Dictionary) -> bool: return i["cue"].kind == &"travel")[0]
	assert_float(travel["at"]).is_equal_approx(0.3 - 0.2, 0.0001)  # tune-ok


func test_negative_frames_fire_before_the_contact_and_the_plan_is_sorted() -> void:
	var plan := CuePlayer.schedule(_timeline(), PackedFloat32Array([0.5]))  # tune-ok
	assert_str(String(plan[0]["cue"].kind)).is_equal("travel")
	assert_float(plan[0]["at"]).is_less(0.5)  # tune-ok
	for i in range(1, plan.size()):
		assert_float(plan[i]["at"]).is_greater_equal(plan[i - 1]["at"])


func test_a_single_hit_move_runs_each_hit_and_last_hit_cues_once() -> void:
	var cues := CuePlayer.cues_for_hit(_timeline(), 0, 1, false)
	assert_int(cues.size()).is_equal(4)  # tune-ok


func test_the_move_cue_does_not_start_again_on_a_later_hit() -> void:
	var cues := CuePlayer.cues_for_hit(_timeline(), 1, 3, true)  # tune-ok
	assert_bool(cues.any(func(c: TimelineCue) -> bool: return c.kind == &"travel")).is_false()
	assert_bool(cues.any(func(c: TimelineCue) -> bool: return c.kind == &"return")).is_false()


# --- A kill that ends a move early ---------------------------------------------

func _fighter(slot: int) -> Combatant:
	return auto_free(Combatant.from_character(load("res://content/characters/welt.tres"), slot))


func _event(type: BattleEvent.Type, source: Combatant, move: MoveData, target: Combatant = null, hit := 0) -> BattleEvent:
	var ev := BattleEvent.new(type)
	ev.source = source
	ev.move = move
	ev.target = target
	ev.hit_index = hit
	return ev


## The move `move` with these blows ([target, hit index] each), and then a next move that must not count.
func _events(source: Combatant, move: MoveData, blows: Array) -> Array[BattleEvent]:
	var out: Array[BattleEvent] = [_event(BattleEvent.Type.ACTION_USED, source, move)]
	for blow: Array in blows:
		out.append(_event(BattleEvent.Type.DAMAGE_DEALT, source, move, blow[0], blow[1]))
	out.append(_event(BattleEvent.Type.ACTION_USED, source, move))
	out.append(_event(BattleEvent.Type.DAMAGE_DEALT, source, move, blows[0][0], 9))
	return out


## The kinds of the LAST_HIT cues that fire at hit `hit` on `target`: a freeze (the blow), a flash of the stage (the
## stage) and the way home (the move).
func _ends(last_on: Dictionary, target: Combatant, hit: int) -> Array:
	var tl := MoveTimeline.new()
	for kind: StringName in [&"hitstop", &"impact", &"return"]:
		tl.cues.append(_cue(kind, 0, TimelineCue.Scope.LAST_HIT))
	var last: int = last_on.values().max()
	return CuePlayer.cues_for_blow(tl, hit, hit >= last_on[target], hit >= last, true).map(func(c: TimelineCue) -> StringName: return c.kind)


func test_a_kill_on_the_first_of_three_hits_ends_the_move_there() -> void:
	var hero := _fighter(0)
	var foe := _fighter(1)
	var events := _events(hero, MoveData.new(), [[foe, 0]])
	var last_on := CuePlayer.last_hits(events, events[0])
	assert_dict(last_on).is_equal({foe: 0})
	assert_array(_ends(last_on, foe, 0)).is_equal([&"hitstop", &"impact", &"return"])
	# The blow and the stage at that hit, the way home at the planned third one.
	assert_int(CuePlayer.timed_by(_cue(&"hitstop", 0, TimelineCue.Scope.LAST_HIT), 0, 3)).is_equal(0)
	assert_int(CuePlayer.timed_by(_cue(&"impact", 0, TimelineCue.Scope.LAST_HIT), 0, 3)).is_equal(0)
	assert_int(CuePlayer.timed_by(_cue(&"return", 0, TimelineCue.Scope.LAST_HIT), 0, 3)).is_equal(2)
	var path := _cue(&"path", 0, TimelineCue.Scope.LAST_HIT)
	assert_int(CuePlayer.timed_by(path, 0, 3)).is_equal(0)
	path.who = TimelineCue.Who.ACTOR
	assert_int(CuePlayer.timed_by(path, 0, 3)).is_equal(2)


func test_one_death_in_an_area_move_ends_only_that_target_early() -> void:
	var hero := _fighter(0)
	var dies := _fighter(1)
	var lives := _fighter(2)
	var events := _events(hero, MoveData.new(), [[dies, 0], [lives, 0], [lives, 1], [lives, 2]])
	var last_on := CuePlayer.last_hits(events, events[0])
	assert_dict(last_on).is_equal({dies: 0, lives: 2})
	assert_array(_ends(last_on, dies, 0)).is_equal([&"hitstop"])
	assert_array(_ends(last_on, lives, 0)).is_empty()
	assert_array(_ends(last_on, lives, 2)).is_equal([&"hitstop", &"impact", &"return"])


func test_hits_that_go_on_to_another_enemy_end_on_both() -> void:
	var hero := _fighter(0)
	var first := _fighter(1)
	var second := _fighter(2)
	var events := _events(hero, MoveData.new(), [[first, 0], [second, 1], [second, 2]])
	var last_on := CuePlayer.last_hits(events, events[0])
	assert_array(_ends(last_on, first, 0)).is_equal([&"hitstop"])
	assert_array(_ends(last_on, second, 1)).is_empty()
	assert_array(_ends(last_on, second, 2)).is_equal([&"hitstop", &"impact", &"return"])


func test_without_a_death_the_last_hit_is_the_planned_one() -> void:
	var hero := _fighter(0)
	var foe := _fighter(1)
	var events := _events(hero, MoveData.new(), [[foe, 0], [foe, 1], [foe, 2]])
	var last_on := CuePlayer.last_hits(events, events[0])
	for hit in 3:
		assert_array(_ends(last_on, foe, hit)).is_equal([&"hitstop", &"impact", &"return"] if hit == 2 else [])
		assert_array(CuePlayer.cues_for_hit(_timeline(), hit, 3, true)).is_equal(CuePlayer.cues_for_blow(_timeline(), hit, hit == 2, hit == 2, true))
	assert_dict(CuePlayer.last_hits(events, _event(BattleEvent.Type.ACTION_USED, hero, MoveData.new()))).is_empty()


func test_the_shipped_basic_melee_timeline_is_valid() -> void:
	var tl := load("res://content/presentation/timelines/basic_melee.tres") as MoveTimeline
	assert_array(Array(tl.validate())).is_empty()
	assert_array(Array(tl.warnings())).is_empty()
	assert_int(tl.contact_frame).is_equal(12)  # tune-ok


func test_validator_catches_overlapping_beats_and_a_contact_outside_the_beats() -> void:
	var tl := _timeline()
	for span in [[0, 8], [6, 12]]:  # tune-ok
		var b := TimelineBeat.new()
		b.name = &"x"
		b.start_frame = span[0]
		b.end_frame = span[1]
		tl.beats.append(b)
	assert_bool(" | ".join(tl.validate()).contains("overlaps")).is_true()
	tl.beats.clear()
	var far := TimelineBeat.new()
	far.start_frame = 20  # tune-ok
	far.end_frame = 30  # tune-ok
	tl.beats.append(far)
	assert_bool(" | ".join(tl.validate()).contains("not inside any beat")).is_true()


func test_unknown_cue_kinds_are_warnings_not_errors() -> void:
	var tl := _timeline()
	var b := TimelineBeat.new()
	b.end_frame = 30  # tune-ok
	tl.beats.append(b)
	tl.cues.append(_cue(&"confetti", 0, TimelineCue.Scope.MOVE))
	assert_array(Array(tl.validate())).is_empty()
	assert_int(tl.warnings().size()).is_equal(1)


func test_lookup_uses_the_default_for_the_archetype_and_a_skin_override_wins() -> void:
	var move := MoveData.new()
	move.kind = MoveData.Kind.BASIC
	move.delivery = MoveData.Delivery.MELEE
	move.id = &"m"
	assert_str(String(TimelineSet.archetype_of(move))).is_equal("basic_melee")
	var default_tl := Content.registry.timeline_for(null, move)
	assert_object(default_tl).is_not_null()
	var skin := SkinData.new()
	var own := _timeline()
	skin.timelines = {&"m": own}
	assert_object(Content.registry.timeline_for(skin, move)).is_same(own)


func test_a_repeat_look_is_used_from_the_second_use_on_and_falls_back_to_the_normal_one() -> void:
	var skin := SkinData.new()
	var first := _timeline()
	var again := _timeline()
	skin.timelines = {&"m": first, &"plain": first}
	skin.repeat_timelines = {&"m": again}
	skin.move_anims = {&"m": [&"full"], &"plain": [&"full"]}
	skin.repeat_move_anims = {&"m": [&"short"]}
	assert_object(skin.timeline_for(&"m")).is_same(first)
	assert_object(skin.timeline_for(&"m", true)).is_same(again)
	assert_object(skin.timeline_for(&"plain", true)).is_same(first)
	assert_str(String(skin.move_clip(&"m", 0))).is_equal("full")
	assert_str(String(skin.move_clip(&"m", 0, true))).is_equal("short")
	assert_str(String(skin.move_clip(&"plain", 0, true))).is_equal("full")


func test_a_repeat_entry_needs_a_normal_one_and_clips_the_model_has() -> void:
	var checks := load("res://tools/validate_content.gd")
	var skin := SkinData.new()
	skin.id = &"s"
	skin.repeat_timelines = {&"m": _timeline()}
	skin.repeat_move_anims = {&"m": [&"short"]}
	var problems: Array = checks.skin_cue_problems([skin], [], {})
	assert_array(problems).has_size(2)
	assert_str("\n".join(problems)).contains("has no normal entry")
	skin.timelines = {&"m": _timeline()}
	skin.move_anims = {&"m": [&"full"]}
	assert_array(checks.skin_cue_problems([skin], [], {})).is_empty()
	var has_clip := func(clip: StringName) -> bool: return clip == &"full"
	assert_str("\n".join(checks.repeat_clip_problems(skin, has_clip))).contains("no clip 'short'")


func test_the_shipped_light_heavy_and_ranged_archetypes_have_their_own_timelines() -> void:
	var cases := [
		[MoveData.Kind.BASIC, MoveData.Delivery.MELEE, "basic_melee"],
		[MoveData.Kind.LIGHT, MoveData.Delivery.MELEE, "light_melee"],
		[MoveData.Kind.HEAVY, MoveData.Delivery.MELEE, "heavy_melee"],
		[MoveData.Kind.LIGHT, MoveData.Delivery.PROJECTILE, "light_projectile"],
		[MoveData.Kind.HEAVY, MoveData.Delivery.PROJECTILE, "heavy_projectile"],
	]
	for c in cases:
		var move := MoveData.new()
		move.id = &"m"
		move.kind = c[0]
		move.delivery = c[1]
		var tl := Content.registry.timeline_for(null, move)
		assert_object(tl).is_not_null()
		assert_str(String(tl.id)).is_equal(c[2])


func test_no_timeline_for_an_archetype_without_one() -> void:
	var move := MoveData.new()
	move.kind = MoveData.Kind.HEAVY
	move.delivery = MoveData.Delivery.AREA
	move.id = &"m"
	assert_object(Content.registry.timeline_for(null, move)).is_null()
	assert_object(Content.registry.timeline_for(null, null)).is_null()


func test_editing_a_cue_frame_in_the_shipped_timeline_moves_its_time() -> void:
	var tl: MoveTimeline = (load("res://content/presentation/timelines/basic_melee.tres") as MoveTimeline).duplicate(true)
	var contacts := PackedFloat32Array([0.4])  # tune-ok
	var stop_at := func(t: MoveTimeline) -> float:
		for item in CuePlayer.schedule(t, contacts):
			if (item["cue"] as TimelineCue).kind == &"hitstop":
				return item["at"]
		return -1.0
	var before: float = stop_at.call(tl)
	for cue in tl.cues:
		if cue.kind == &"hitstop":
			cue.frame = 2  # tune-ok
	var after: float = stop_at.call(tl)
	assert_float(after - before).is_equal_approx(CuePlayer.seconds(2, tl.fps), 0.0001)  # tune-ok


## A blast that throws the marked hero and only pushes the others: the cue skips every blow on somebody else.
func test_a_marked_only_cue_acts_on_the_one_the_move_was_aimed_at() -> void:
	var player: CuePlayer = auto_free(CuePlayer.new())
	var marked := Combatant.new()
	var other := Combatant.new()
	var view: CombatantView = auto_free(CombatantView.new())
	player._action = BattleEvent.new(BattleEvent.Type.ACTION_USED)
	player._action.targets.assign([marked, other])
	var cue := TimelineCue.new()
	cue.kind = &"path"
	cue.scope = TimelineCue.Scope.FIRST_HIT
	for only in [false, true]:
		cue.marked_only = only
		for unit: Combatant in [marked, other]:
			var blow := BattleEvent.new(BattleEvent.Type.DAMAGE_DEALT)
			blow.target = unit
			assert_int(player._bodies(cue, blow, 0, null, view).size()).is_equal(0 if only and unit == other else 1)

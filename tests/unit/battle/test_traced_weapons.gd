extends GdUnitTestSuite
## `blade` cues on the real heroes: the weapons come, stay, break and go; nothing exists before the first cue, a hit-stop
## holds them, and nothing stays after the move or a new place.

const VIEW_SCENE := preload("res://game/battle/combatant_view.tscn")
const CONFIG := preload("res://content/presentation/battle_presentation.tres")
const STEP := 1.0 / 60.0
const RIGHT := TracedWeapons.Hand.RIGHT
const LEFT := TracedWeapons.Hand.LEFT


func _view(hero: String) -> CombatantView:
	var view: CombatantView = VIEW_SCENE.instantiate()
	view.auto_tick = false
	add_child(view)
	auto_free(view)
	view.setup(Combatant.from_character(load("res://content/characters/%s.tres" % hero), 0), CONFIG)
	return view


func _run(view: CombatantView, seconds: float) -> void:
	for i in ceili(seconds / STEP):
		view.tick(STEP)
	await get_tree().process_frame


func _state(view: CombatantView, hand: TracedWeapons.Hand) -> int:
	return view._traced._blades[hand].state


func test_the_words_of_the_cue_and_of_the_weapons_are_the_same() -> void:
	assert_array(TimelineCue.BLADE_VERBS).contains_exactly_in_any_order(TracedWeapons.VERBS.keys())


func test_nothing_is_there_before_the_first_cue() -> void:
	for hero: String in ["shirou", "archer"]:
		var view := _view(hero)
		var muzzle := view._muzzle
		var meshes := view.body_meshes().size()
		await _run(view, 0.2)
		assert_object(view._traced).is_null()
		assert_array(view.find_children("Traced*", "", true, false)).is_empty()
		view.play_blades(&"trace", 0.0)
		assert_object(view._muzzle).is_same(muzzle)
		view.end_body_cues()
		await _run(view, view._traced.pair.look.leave_seconds + STEP)
		assert_int(view.body_meshes().filter(func(m: MeshInstance3D) -> bool: return m.is_visible_in_tree()).size()).is_less_equal(meshes)
		assert_bool(view._traced.holds(RIGHT)).is_false()


func test_a_traced_pair_comes_stays_and_breaks() -> void:
	var view := _view("shirou")
	assert_bool(view.play_blades(&"trace", 0.0)).is_true()
	var look := view._traced.pair.look
	await _run(view, look.trace_seconds * 0.5)
	assert_int(_state(view, RIGHT)).is_equal(TracedWeapons.Blade.State.COMING)
	await _run(view, look.trace_seconds)
	assert_int(_state(view, LEFT)).is_equal(TracedWeapons.Blade.State.HELD)
	await _run(view, 5.0)
	assert_int(_state(view, LEFT)).is_equal(TracedWeapons.Blade.State.HELD)
	view.play_blades(&"shatter_left", 0.0)
	assert_bool(view._traced.holds(LEFT)).is_false()
	assert_bool(view._traced.holds(RIGHT)).is_true()
	assert_bool(view._traced._blades[LEFT].shards[0].visible).is_true()
	await _run(view, look.shatter_seconds + STEP)
	assert_bool(view._traced._blades[LEFT].shards[0].visible).is_false()
	view.play_blades(&"trace_left", 0.2)
	await _run(view, 0.25)
	assert_int(_state(view, LEFT)).is_equal(TracedWeapons.Blade.State.HELD)
	view.play_blades(&"leave", 0.2)
	await _run(view, 0.25)
	assert_bool(view._traced.holds(LEFT) or view._traced.holds(RIGHT)).is_false()


func test_a_hit_stop_holds_the_blades() -> void:
	var view := _view("shirou")
	view.play_blades(&"trace", 1.0)
	await _run(view, 0.3)
	var before := view._traced._blades[RIGHT].t
	view.freeze_body(0.2)
	await _run(view, 0.1)
	assert_float(view._traced._blades[RIGHT].t).is_equal(before)


func test_nothing_stays_after_the_move_or_a_new_place() -> void:
	var view := _view("shirou")
	view.play_blades(&"trace", 0.1)
	await _run(view, 0.2)
	view.end_body_cues()
	await _run(view, view._traced.pair.look.leave_seconds + STEP)
	assert_bool(view._traced.holds(RIGHT) or view._traced.holds(LEFT)).is_false()
	view.play_blades(&"trace", 0.1)
	await _run(view, 0.2)
	view.place(Vector3.ZERO, Vector3(0, 0, 5))
	assert_bool(view._traced.holds(RIGHT) or view._traced.holds(LEFT)).is_false()


func test_the_blades_sit_in_the_fists_and_point_past_the_thumb() -> void:
	for hero: String in ["shirou", "archer"]:
		var view := _view(hero)
		view.play_blades(&"trace", 0.1)
		await _run(view, 0.5)
		for side: String in ["Right", "Left"]:
			var hand := RIGHT if side == "Right" else LEFT
			var weapon := view._traced._blades[hand].holder.get_child(0) as Node3D
			var sk := view._skeleton
			var to_hand := sk.get_bone_global_rest(sk.find_bone(side + "Hand")).affine_inverse()
			var across := (to_hand * sk.get_bone_global_rest(sk.find_bone(side + "IndexProximal"))).origin - (to_hand * sk.get_bone_global_rest(sk.find_bone(side + "LittleProximal"))).origin
			assert_float(weapon.transform.basis.y.normalized().dot(across.normalized())).override_failure_message("%s %s" % [hero, side]).is_greater(0.6)
			assert_float(weapon.position.length()).override_failure_message("%s %s" % [hero, side]).is_between(0.03, 0.2)


func test_a_hero_without_a_pair_has_no_blades() -> void:
	var view := _view("welt")
	assert_bool(view.play_blades(&"trace", 0.0)).is_false()
	assert_object(view._traced).is_null()


func test_only_a_look_with_a_shade_colour_changes_the_dark_side() -> void:
	for hero: String in ["shirou", "archer"]:
		var view := _view(hero)
		view.play_blades(&"trace", 0.0)
		var look := view._traced.pair.look
		var metal: MeshInstance3D = view._traced._blades[RIGHT].metal[0]
		var shade: Variant = (metal.get_surface_override_material(0) as ShaderMaterial).get_shader_parameter(&"shade_color")
		if look.shade_color.a > 0.0:
			assert_that(shade).is_equal(look.shade_color)
		else:
			assert_that(shade).is_null()  # the shader's own tone
		assert_bool(look.shade_color.a > 0.0).is_equal(hero == "shirou")
		view.end_body_cues()


func test_bare_hands_hide_his_own_weapon_until_the_move_ends() -> void:
	var view := _view("shirou")
	assert_bool(view._own_right_holder.visible).is_true()
	view.play_blades(&"bare", 0.0)
	await _run(view, STEP)
	assert_bool(view._own_right_holder.visible).is_false()
	view.end_body_cues()
	await _run(view, STEP)
	assert_bool(view._own_right_holder.visible).is_true()

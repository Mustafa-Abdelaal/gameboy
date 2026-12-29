extends GdUnitTestSuite
## The look a hero keeps after a change for good (Shirou's "Trace On"): the light on the arm and the pipe, the waiting clip,
## and the pipe that makes room for the traced swords. It is kept through swap, knockout and revival; nobody else has it.

const VIEW_SCENE := preload("res://game/battle/combatant_view.tscn")
const CONFIG := preload("res://content/presentation/battle_presentation.tres")
const STEP := 1.0 / 60.0
const BASIC := &"custom/Shirou_Basic_TraceOn"


func _unit(hero: String) -> Combatant:
	return Combatant.from_character(load("res://content/characters/%s.tres" % hero), 0)


func _view(unit: Combatant) -> CombatantView:
	var view: CombatantView = VIEW_SCENE.instantiate()
	view.auto_tick = false
	add_child(view)
	auto_free(view)
	view.setup(unit, CONFIG)
	return view


func _run(view: CombatantView, seconds: float) -> void:
	for i in ceili(seconds / STEP):
		view.tick(STEP)
	await get_tree().process_frame


## The meshes that carry a light of the changed look now: the body's lines are an overlay, the weapon's glow is a second pass on
## a copy of its own metal (its overlay is the hit flash).
func _lit(view: CombatantView) -> Array:
	return view.find_children("*", "MeshInstance3D", true, false).filter(func(mesh: MeshInstance3D) -> bool:
		var over := mesh.material_overlay as ShaderMaterial
		var glow := (mesh.material_override.next_pass if mesh.material_override != null else null) as ShaderMaterial
		return (over != null and over.shader == ChangedBody.CIRCUITS) or (glow != null and glow.shader == ChangedBody.REINFORCED)
	).map(func(mesh: MeshInstance3D) -> StringName: return mesh.name)


func _check_changed(view: CombatantView) -> void:
	var look := view._skin.changed_look
	assert_bool(view.is_changed()).is_true()
	assert_bool(view._changed.is_lit()).is_true()
	assert_array(_lit(view)).contains(look.circuits.keys())
	assert_int(_lit(view).size()).is_equal(look.circuits.size() + 1)
	assert_str(String(view._clips[&"idle"])).is_equal(String(look.idle_clip))


func test_before_the_change_there_is_a_plain_pipe_and_no_light() -> void:
	var view := _view(_unit("shirou"))
	await _run(view, 0.2)
	assert_bool(view.is_changed()).is_false()
	assert_array(_lit(view)).is_empty()
	assert_bool(view._own_right_holder.is_visible_in_tree()).is_true()
	assert_str(String(view._clips[&"idle"])).is_not_equal(String(view._skin.changed_look.idle_clip))
	view.flare_circuits(1.0, 0.2)
	assert_array(_lit(view)).is_empty()


func test_the_change_lights_the_arm_and_changes_the_waiting_clip() -> void:
	var view := _view(_unit("shirou"))
	view.set_changed(true)
	await _run(view, view._skin.changed_look.spread_seconds + 1.0)
	_check_changed(view)
	assert_str(view._anim.current_animation).is_equal(String(view._skin.changed_look.idle_clip))


func test_the_new_waiting_clip_follows_the_move_that_plays() -> void:
	var view := _view(_unit("shirou"))
	var old: StringName = view._clips[&"idle"]
	view._anim.play(BASIC)
	view._anim.queue(old)
	view.set_changed(true)
	assert_str(view._anim.current_animation).is_equal(String(BASIC))
	assert_array(Array(view._anim.get_queue())).contains_exactly([view._skin.changed_look.idle_clip])


func test_a_cue_makes_it_brighter_and_it_settles_again() -> void:
	var view := _view(_unit("shirou"))
	view.set_changed(true, true)
	await _run(view, 0.2)
	var calm := view._changed.level()
	view.flare_circuits(1.0, 0.2)
	await _run(view, 0.2)
	assert_float(view._changed.level()).is_greater(calm)
	await _run(view, 0.2 + view._skin.changed_look.flare_out_seconds + 0.1)
	assert_float(view._changed.level()).is_equal_approx(calm, 0.01)


func test_kept_through_knockout_and_revival() -> void:
	var view := _view(_unit("shirou"))
	view.set_changed(true, true)
	view.play_defeat()
	await _run(view, 0.5)
	assert_bool(view.is_changed()).is_true()
	view.restore_body()
	await _run(view, 0.2)
	_check_changed(view)
	assert_str(view._anim.current_animation).is_equal(String(view._skin.changed_look.idle_clip))


## A swap moves the same view to the back row and forward again.
func test_kept_through_a_swap_out_and_back_in() -> void:
	var view := _view(_unit("shirou"))
	var front := view.position
	view.set_changed(true, true)
	view.relocate(front + Vector3.BACK, CONFIG.back_row_scale, STEP)
	await _run(view, 0.2)
	_check_changed(view)
	view.relocate(front, 1.0, STEP)
	await _run(view, 0.2)
	_check_changed(view)
	assert_bool(view._own_right_holder.is_visible_in_tree()).is_true()


## The battle scene makes its views new (a restart, the next wave): the fighter's state in the rules brings the look back.
func test_a_new_view_of_a_changed_fighter_has_the_look_at_once() -> void:
	RunSetup.rehearse_hero = &"shirou"
	var battle: Node3D = load("res://game/battle/battle.tscn").instantiate()
	add_child(battle)
	auto_free(battle)
	RunSetup.rehearse_hero = &""
	var unit: Combatant = battle.sim.party[0]
	assert_str(String(unit.data.id)).is_equal("shirou")
	var before: CombatantView = battle.views[unit.key]
	assert_bool(before.is_changed()).is_false()
	unit.transformed = true
	battle._add_view(unit, before.position, Vector3.ZERO)
	before.queue_free()
	_check_changed(battle.views[unit.key])


func test_the_pipe_makes_room_for_the_swords_and_comes_back() -> void:
	var view := _view(_unit("shirou"))
	view.set_changed(true, true)
	view.play_blades(&"trace", 0.0)
	await _run(view, view._traced.pair.look.trace_seconds + 0.1)
	assert_bool(view._traced.holds(TracedWeapons.Hand.LEFT)).is_true()
	assert_bool(view._own_right_holder.is_visible_in_tree()).is_false()
	view.end_body_cues()
	await _run(view, view._traced.pair.look.leave_seconds + 0.1)
	assert_bool(view._traced.holds(TracedWeapons.Hand.RIGHT)).is_false()
	assert_bool(view._own_right_holder.is_visible_in_tree()).is_true()
	_check_changed(view)


func test_other_heroes_have_nothing_of_it() -> void:
	for hero: String in ["archer", "alice", "kenshiro"]:
		var view := _view(_unit(hero))
		var idle: StringName = view._clips[&"idle"]
		view.set_changed(true, true)
		view.flare_circuits(1.0, 0.2)
		await _run(view, 0.1)
		assert_bool(view.is_changed()).is_false()
		assert_array(_lit(view)).is_empty()
		assert_str(String(view._clips[&"idle"])).is_equal(String(idle))


func test_a_wrong_look_is_named() -> void:
	var look: ChangedLook = load("res://content/presentation/changed/shirou_trace.tres").duplicate()
	assert_array(Array(look.validate(PackedStringArray([look.idle_clip]), PackedStringArray(["Skin", "Shirt"])))).is_empty()
	assert_array(Array(look.validate(PackedStringArray(), PackedStringArray(["Skin", "Shirt"])))).is_not_empty()
	assert_array(Array(look.validate(PackedStringArray([look.idle_clip]), PackedStringArray(["Skin"])))).is_not_empty()


func test_the_lines_on_the_weapon_need_a_width_and_a_step() -> void:
	var look: ChangedLook = (load("res://content/presentation/changed/shirou_trace.tres") as ChangedLook).duplicate()
	var clips := PackedStringArray([String(look.idle_clip)])
	var meshes := PackedStringArray(look.circuits.keys().map(func(mesh: StringName) -> String: return String(mesh)))
	assert_array(look.validate(clips, meshes)).is_empty()
	look.weapon_line_half = 0.0
	assert_array(look.validate(clips, meshes)).is_not_empty()
	look.weapon_lines = 0.0
	assert_array(look.validate(clips, meshes)).is_empty()

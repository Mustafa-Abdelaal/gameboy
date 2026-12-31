extends GdUnitTestSuite
## The `face` cue on the two kinds of faces: Welt's moves by bones, Alice's by shapes. A chosen expression stays
## until the next one, a hit, a defeat or the end of the move; the blink keeps running.

const VIEW_SCENE := preload("res://game/battle/combatant_view.tscn")
const CONFIG_PATH := "res://content/presentation/battle_presentation.tres"
const STEP := 1.0 / 60.0
const LONGER_THAN_ANY_HOLD := 3.0  # seconds


func _view(who: String) -> CombatantView:
	var view: CombatantView = VIEW_SCENE.instantiate()
	view.auto_tick = false  # this test drives the clock
	add_child(view)
	auto_free(view)
	view.setup(Combatant.from_character(load("res://content/characters/%s.tres" % who), 0), load(CONFIG_PATH))
	return view


func _tick(view: CombatantView, seconds: float) -> void:
	for i in roundi(seconds / STEP):
		view.tick(STEP)


func _now(view: CombatantView) -> String:
	return String(view._face.current_expression())


func test_a_chosen_face_stays_through_the_attack_and_goes_at_the_end() -> void:
	for case: Array in [["alice", &"wide_smile", "delighted", "neutral"], ["alice", &"half_smile", "half_smile", "neutral"], ["welt", &"grin", "smile", "focused"]]:
		var view := _view(case[0])
		assert_bool(view.hold_face(case[1])).is_true()
		assert_str(_now(view)).is_equal(case[2])
		view._face.on_moment(&"attack")
		_tick(view, LONGER_THAN_ANY_HOLD)
		assert_str(_now(view)).override_failure_message("%s let go of %s" % [case[0], case[1]]).is_equal(case[2])
		view.end_body_cues()
		assert_str(_now(view)).is_equal(case[3])


func test_the_chosen_face_is_on_the_model() -> void:
	var alice := _view("alice")
	_tick(alice, 0.5)
	var before := _shapes(alice)
	alice.hold_face(&"grin")
	_tick(alice, 0.5)
	assert_array(_shapes(alice)).is_not_equal(before)


func _shapes(view: CombatantView) -> Array[float]:
	var out: Array[float] = []
	for mesh: MeshInstance3D in view.find_children("*", "MeshInstance3D", true, false):
		for i in mesh.get_blend_shape_count():
			out.append(mesh.get_blend_shape_value(i))
	return out


func test_the_next_face_cue_replaces_the_one_before() -> void:
	var view := _view("alice")
	view.hold_face(&"half_smile")
	view.hold_face(&"surprised")
	assert_str(_now(view)).is_equal("surprised")


func test_a_hit_or_a_defeat_takes_the_face_back() -> void:
	var view := _view("alice")
	view.hold_face(&"grin")
	view.play_hit()
	assert_str(_now(view)).is_equal("hurt")
	_tick(view, LONGER_THAN_ANY_HOLD)
	assert_str(_now(view)).is_equal("neutral")  # not the grin again
	view.hold_face(&"grin")
	view.play_defeat()
	assert_str(_now(view)).is_equal("hurt")


func test_an_unknown_expression_changes_nothing() -> void:
	var view := _view("welt")
	assert_bool(view.hold_face(&"no_such_face")).is_false()
	assert_str(_now(view)).is_equal("focused")
	view._face.on_moment(&"victory")
	assert_str(_now(view)).is_equal("smile")  # and nothing is held


func test_letting_go_without_a_face_cue_leaves_the_battle_face_alone() -> void:
	var view := _view("alice")
	view._face.on_moment(&"attack")
	view.end_body_cues()
	assert_str(_now(view)).is_equal("half_smile")


## big_grin is not in blink_in, so the battle's own grin never blinks; a chosen one does, unless the eyes are shut.
func test_the_blink_runs_on_a_chosen_face() -> void:
	for case: Array in [[&"grin", true], [&"eyes_shut_happy", false]]:
		var view := _view("alice")
		view.hold_face(case[0])
		var blinked := false
		for i in roundi(6.0 / STEP):  # longer than the longest wait
			view.tick(STEP)
			blinked = blinked or view._face.is_blinking()
		assert_bool(blinked).override_failure_message("blink on %s" % case[0]).is_equal(case[1])


func test_a_body_without_a_moving_face_takes_the_cue_quietly() -> void:
	var view := _view("kiana")  # a hero with no face data of her own
	assert_object(view._face).is_null()
	assert_bool(view.hold_face(&"grin")).is_true()
	view.end_body_cues()


## The `blink` of a face cue: one slow one, now, on top of the face that is there.
func test_a_slow_blink_leaves_the_chosen_face() -> void:
	var view := _view("alice")
	view.hold_face(&"half_smile")
	_tick(view, 0.5)
	var open := _shapes(view)
	assert_bool(view.hold_face(&"blink")).is_true()
	assert_str(_now(view)).is_equal("half_smile")
	_tick(view, view._face._set.slow_blink_seconds * 0.5)
	assert_array(_shapes(view)).is_not_equal(open)
	_tick(view, view._face._set.slow_blink_seconds * 0.5 + 0.2)
	var after := _shapes(view)
	for i in open.size():
		assert_float(after[i]).is_equal_approx(open[i], 0.01)


## Gintoki: a bone face with no eye gaze. Every face his timelines ask for is one he has.
func test_gintoki_has_every_face_his_moves_ask_for() -> void:
	var view := _view("gintoki")
	assert_object(view._face).is_not_null()
	for wanted: StringName in [&"focused", &"cold", &"neutral"]:
		assert_bool(view.hold_face(wanted)).override_failure_message(String(wanted)).is_true()
		assert_str(_now(view)).is_equal(String(wanted))
	view.play_hit({}, FeedbackLibrary.Tier.HEAVY)
	assert_str(_now(view)).is_equal("hurt_heavy")

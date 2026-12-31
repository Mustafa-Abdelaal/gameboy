extends GdUnitTestSuite
## The roster grid of team select: order, 30 heroes scrolling, moving the highlight, picking and marks.

const DUMMY_PATH := "res://assets/characters/mannequin/hero_model.tscn"
const REAL_PATH := "res://assets/characters/mash/mash_model.tscn"

var _grid: RosterGrid
# Loaded per test, not preloaded: a content reload in an earlier test makes these scenes new objects.
var _dummy: PackedScene
var _real: PackedScene


func before_test() -> void:
	_dummy = load(DUMMY_PATH)
	_real = load(REAL_PATH)
	_grid = auto_free(RosterGrid.new())
	add_child(_grid)
	_grid.size = Vector2(760, 808)


func _hero(id: String, model: PackedScene) -> CharacterData:
	var hero := CharacterData.new()
	hero.id = StringName(id)
	hero.display_name = "%s Surname" % id.to_upper()
	hero.default_skin = SkinData.new()
	hero.default_skin.model_scene = model
	hero.default_skin.move_anims = {&"basic": ["swing"]}
	return hero


## 30 heroes, ids h00..h29, all finished.
func _fill() -> void:
	var heroes: Array[CharacterData] = []
	for i in 30:
		heroes.append(_hero("h%02d" % i, _real))
	_grid.set_heroes(heroes)
	await await_idle_frame()


func _focused() -> String:
	return String(_grid.highlighted_hero().id)


func test_finished_heroes_come_before_dummies_and_heroes_without_a_model() -> void:
	var heroes: Array[CharacterData] = [_hero("a_dummy", _dummy), _hero("b_bare", null), _hero("z_done", _real), _hero("c_done", _real)]
	_grid.set_heroes(heroes)
	assert_array(_grid.heroes().map(func(h: CharacterData) -> String: return String(h.id))).contains_exactly(
			["c_done", "z_done", "a_dummy", "b_bare"])
	assert_str(RosterGrid.short_name(heroes[2])).is_equal("Z_DONE")


func test_a_hero_with_a_body_but_no_moves_is_not_finished() -> void:
	var hero := _hero("still", _real)
	assert_bool(RosterGrid.is_finished(hero)).is_true()
	hero.default_skin.move_anims = {}
	assert_bool(RosterGrid.is_finished(hero)).is_false()


func test_thirty_heroes_scroll_and_the_highlight_stays_in_view() -> void:
	await _fill()
	_grid.focus_hero()
	await await_idle_frame()
	assert_float(_grid.get_child(0).size.y).is_greater(_grid.size.y)
	assert_int(_grid.scroll_vertical).is_equal(0)
	_grid.focus_hero(&"h29")
	await await_idle_frame()
	assert_int(_grid.scroll_vertical).is_greater(0)
	assert_bool(_grid.get_global_rect().encloses(_grid.tile(&"h29").get_global_rect())).is_true()


func test_the_highlight_wraps_left_and_reports_the_right_and_bottom_edges() -> void:
	await _fill()
	var edges: Array = []
	_grid.edge_left.connect(func(side: Side) -> void: edges.append(side))
	_grid.focus_hero(&"h00")
	_grid.move_focus(SIDE_LEFT, &"h00")
	assert_str(_focused()).is_equal("h04")
	_grid.move_focus(SIDE_RIGHT, &"h04")
	assert_array(edges).contains_exactly([SIDE_RIGHT])
	assert_str(_focused()).is_equal("h04")
	_grid.move_focus(SIDE_BOTTOM, &"h04")
	assert_str(_focused()).is_equal("h09")
	_grid.focus_hero(&"h27")
	_grid.move_focus(SIDE_BOTTOM, &"h27")
	assert_array(edges).contains_exactly([SIDE_RIGHT, SIDE_BOTTOM])


func test_hover_moves_the_focus_and_keys_and_clicks_choose() -> void:
	await _fill()
	var chosen: Array = []
	var removed: Array = []
	_grid.chosen.connect(func(h: CharacterData) -> void: chosen.append(String(h.id)))
	_grid.remove_requested.connect(func(h: CharacterData) -> void: removed.append(String(h.id)))
	_grid.tile(&"h02").mouse_entered.emit()
	assert_object(_grid.highlighted_hero()).is_null()  # the grid slid under a mouse that lies still
	var motion := InputEventMouseMotion.new()
	motion.relative = Vector2.ONE
	_grid.tile(&"h02").gui_input.emit(motion)
	assert_str(_focused()).is_equal("h02")
	var accept := InputEventAction.new()
	accept.action = &"ui_accept"
	accept.pressed = true
	_grid.tile(&"h02")._gui_input(accept)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_RIGHT
	click.pressed = true
	_grid.tile(&"h02")._gui_input(click)
	assert_array(chosen).contains_exactly(["h02"])
	assert_array(removed).contains_exactly(["h02"])


func test_marks_and_a_blocked_hero() -> void:
	await _fill()
	_grid.set_badges({&"h00": "1", &"h01": "B"})
	assert_str(_grid.tile(&"h00").badge).is_equal("1")
	assert_str(_grid.tile(&"h01").badge).is_equal("B")
	_grid.set_badges({&"h01": "S"})
	assert_str(_grid.tile(&"h00").badge).is_equal("")
	assert_str(_grid.tile(&"h01").badge).is_equal("S")
	var chosen: Array = []
	var refused: Array = []
	_grid.chosen.connect(func(h: CharacterData) -> void: chosen.append(h))
	_grid.refused.connect(func(_h: CharacterData, why: String) -> void: refused.append(why))
	_grid.set_blocked(&"h03", "No support move")
	_grid.activate(&"h03")
	assert_array(chosen).is_empty()
	assert_array(refused).contains_exactly(["No support move"])
	_grid.set_blocked(&"h03", "")
	_grid.activate(&"h03")
	assert_int(chosen.size()).is_equal(1)

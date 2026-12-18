extends GdUnitTestSuite
## The panel's undo and unsaved mark (TuningFields.History), without any scene.


func _edit(history: TuningFields.History, res: Resource, field: String, value: Variant) -> void:
	var old: Variant = TuningFields.read(res, field)
	TuningFields.write(res, field, value)
	history.record(res, res, field, old, value)


func test_a_drag_is_one_undo_step() -> void:
	var history := TuningFields.History.new()
	var res := TuningRanges.new()
	_edit(history, res, "loop_gap", 1.0)
	_edit(history, res, "loop_gap", 2.0)
	history.end_step()
	_edit(history, res, "loop_gap", 3.0)
	history.undo()
	assert_float(res.loop_gap).is_equal(2.0)
	history.undo()
	assert_float(res.loop_gap).is_equal(0.0)
	assert_bool(history.can_undo()).is_false()
	assert_dict(history.dirty_roots()).is_empty()


func test_undo_past_a_save_is_unsaved_again() -> void:
	var history := TuningFields.History.new()
	var res := TuningRanges.new()
	_edit(history, res, "loop_gap", 1.0)
	history.mark_saved()
	assert_dict(history.dirty_roots()).is_empty()
	history.undo()
	assert_bool(history.dirty_roots().has(res)).is_true()


func test_undo_restores_a_palette_colour() -> void:
	var history := TuningFields.History.new()
	var palette := SceneFxPalette.new()
	palette.colors = {&"core": Color.RED}
	_edit(history, palette, TuningFields.PALETTE_PREFIX + "core", Color.BLUE)
	history.undo()
	assert_bool(palette.colors[&"core"] == Color.RED).is_true()

extends GdUnitTestSuite
## The animation assign screen's logic (spec 06 part B).


func _loaded(clips: Array = []) -> AssignModel:
	var m := AssignModel.new()
	var map := AnimationMap.new()
	for i in clips.size():
		var r := AnimationRule.new()
		r.slot = &"hit" if i < 3 else &"death"
		r.clip = clips[i]
		map.rules.append(r)
	m.load_from(&"kiana", map)
	return m


func test_add_marks_dirty_and_mark_saved_clears() -> void:
	var m := _loaded()
	assert_bool(m.is_dirty()).is_false()
	var r := m.add_rule(&"idle")
	r.clip = &"custom/A"
	assert_bool(m.is_dirty()).is_true()
	m.mark_saved()
	assert_bool(m.is_dirty()).is_false()


func test_move_up_down_stays_inside_slot() -> void:
	var m := _loaded([&"a", &"b", &"c", &"d"])  # a b c are hit, d is death
	var hits := m.rules_in(&"hit")
	assert_bool(m.move_rule(hits[0], -1)).is_false()
	assert_bool(m.move_rule(hits[0], 1)).is_true()
	assert_array(m.rules_in(&"hit").map(func(r): return r.clip)).contains_exactly([&"b", &"a", &"c"])
	assert_bool(m.move_rule(m.rules_in(&"death")[0], 1)).is_false()
	assert_bool(m.move_rule(m.rules_in(&"hit")[2], 1)).is_false()


func test_delete() -> void:
	var m := _loaded([&"a", &"b"])
	m.delete_rule(m.rules_in(&"hit")[0])
	assert_int(m.rules.size()).is_equal(1)
	assert_bool(m.is_dirty()).is_true()


func test_revert_by_reloading_discards_edits() -> void:
	var m := _loaded([&"a"])
	var map := m.to_map()
	m.add_rule(&"hit")
	m.load_from(&"kiana", map)
	assert_int(m.rules.size()).is_equal(1)
	assert_bool(m.is_dirty()).is_false()


func test_edits_do_not_touch_the_loaded_map() -> void:
	var map := AnimationMap.new()
	var r := AnimationRule.new()
	r.slot = &"hit"
	r.clip = &"a"
	map.rules.append(r)
	var m := AssignModel.new()
	m.load_from(&"kiana", map)
	m.set_clip(m.rules[0], &"b")
	assert_str(String(map.rules[0].clip)).is_equal("a")


func test_conditions_build_and_describe() -> void:
	var conds := AssignModel.build_conditions("projectile", 3, -1, "", " m1 ")
	assert_int(conds.size()).is_equal(3)
	var names: Array[StringName] = [&"flinch", &"light", &"medium", &"heavy"]
	assert_str(AssignModel.describe_condition(conds[1], names)).is_equal("tier: heavy+")
	assert_str(AssignModel.describe_condition(conds[2], names)).is_equal("move: m1")
	assert_int(AssignModel.build_conditions("", -1, -1, "", "").size()).is_equal(0)


func test_clip_list_marks_missing_and_filters() -> void:
	var catalog: Array[Dictionary] = [
		{"id": "Stock_Block", "category": "block", "gender": "neutral", "weapon": "any", "use_when": "Raise guard"},
		{"id": "Stock_Sword_Slash", "category": "sword", "gender": "neutral", "weapon": "sword", "use_when": "Cut"},
	]
	var own: Array[StringName] = [&"custom/Slash", &"stock/Stock_Block"]
	var list := AssignModel.build_clip_list(own, catalog)
	assert_int(list.size()).is_equal(3)
	assert_bool(list[2]["available"]).is_false()
	assert_str(list[2]["name"]).is_equal("stock/Stock_Sword_Slash")
	assert_int(AssignModel.filter_clips(list, "guard").size()).is_equal(1)
	assert_int(AssignModel.filter_clips(list, "", "sword").size()).is_equal(1)
	assert_int(AssignModel.filter_clips(list, "", "", "", "any").size()).is_equal(1)
	assert_int(AssignModel.filter_clips(list, "slash", "", "neutral").size()).is_equal(1)
	assert_array(AssignModel.distinct(list, "category")).contains_exactly(["block", "sword"])

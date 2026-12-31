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


func test_weapon_conditions_build_describe_and_test() -> void:
	var conds := AssignModel.build_conditions("", -1, -1, "", "", "sword", " welt_weapon ")
	assert_int(conds.size()).is_equal(2)
	assert_str(AssignModel.describe_condition(conds[0])).is_equal("weapon: sword")
	assert_bool(conds[0].matches(AssignModel.test_context("", 0, "normal", "", "sword"))).is_true()
	assert_bool(conds[0].matches(AssignModel.test_context("", 0, "normal", ""))).is_false()
	assert_str(conds[1].value).is_equal("welt_weapon")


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


func _rule_with(m: AssignModel, slot: StringName, clip: StringName, delivery := "") -> void:
	var r := m.add_rule(slot)
	r.clip = clip
	r.conditions = AssignModel.build_conditions(delivery, -1, -1, "", "")


func test_situation_first_match_wins_with_unsaved_edits() -> void:
	var m := _loaded()
	_rule_with(m, &"death", &"custom/Headshot", "projectile")
	_rule_with(m, &"death", &"custom/Fall")
	var shot := m.test_situation(&"death", AssignModel.test_context("projectile", 0, "normal", ""))
	assert_str(String(shot["clip"])).is_equal("custom/Headshot")
	assert_int(shot["rule"]).is_equal(1)
	var plain := m.test_situation(&"death", AssignModel.test_context("melee", 0, "normal", ""))
	assert_str(String(plain["clip"])).is_equal("custom/Fall")
	assert_int(plain["rule"]).is_equal(2)


func test_situation_no_match_falls_back() -> void:
	var m := _loaded()
	_rule_with(m, &"death", &"custom/Headshot", "projectile")
	var r := m.test_situation(&"death", AssignModel.test_context("melee", 0, "normal", ""))
	assert_int(r["rule"]).is_equal(0)
	assert_str(AssignModel.test_result_text(r, false)).contains("generic default")


func test_result_text_says_when_clip_is_missing() -> void:
	var text := AssignModel.test_result_text({"clip": &"stock/X", "rule": 1}, false)
	assert_str(text).contains("Plays: stock/X (rule 1)")
	assert_str(text).contains("does not have")


func test_review_flag_in_clip_list() -> void:
	var catalog: Array[Dictionary] = [{"id": "Odd", "needs_owner_review": true}]
	var list := AssignModel.build_clip_list([], catalog)
	assert_bool(list[0]["review"]).is_true()
	var panel := AssignClipPanel.new()
	assert_str(panel._tags_for(list[0])).contains("review")
	panel.free()

extends GdUnitTestSuite
## The workshop's clip swap: which skin line a moment's clip lives in, and that the patch changes only that one line
## (tried on a copy of a real skin, never on the committed file). Data and rules only, no scene.

const Swap := preload("res://tools/viewer/workshop_swap.gd")
const SKIN := "res://content/skins/mydei_default.tres"
const LOOK_PATH := "res://content/presentation/workshop_look.tres"


func _look() -> WorkshopLook:
	return load(LOOK_PATH) as WorkshopLook


func _real_text() -> String:
	return FileAccess.get_file_as_string(SKIN)


func _record() -> Dictionary:
	return {"id": "mydei_default", "character": "mydei",
			"moments": {"heavy": {"clip": "imported/Ani_Skill02", "via": "move mydei_heavy", "status": "own"}},
			"other_moves": {"mydei_assist": ["imported/Ani_MazeSkill01"], "mydei_signature": ["imported/Ani_Passive"]}}


func test_a_move_moment_changes_one_line_of_a_copy_of_the_real_skin() -> void:
	var before := _real_text()
	var target := Swap.target_for(_look(), &"heavy", _record(), {})
	assert_str(target["kind"]).is_equal("move")
	assert_str(target["key"]).is_equal("mydei_heavy")
	assert_str(Swap.current_clip(before, target)).is_equal("imported/Ani_Skill02")
	var patched := Swap.patch_text(before, target, "imported/Ani_Skill01")
	assert_bool(patched["changed"]).is_true()
	assert_int(Swap.changed_lines(before, patched["text"])).is_equal(1)
	assert_str(patched["text"]).contains('&"mydei_heavy": [&"imported/Ani_Skill01"]')
	assert_str(Swap.current_clip(patched["text"], target)).is_equal("imported/Ani_Skill01")
	# the committed file itself is untouched
	assert_str(_real_text()).is_equal(before)


func test_a_moments_table_entry_changes_one_line() -> void:
	var before := _real_text()
	var target := Swap.target_for(_look(), &"heavy_hit", _record(), {})
	assert_str(target["kind"]).is_equal("moments")
	assert_str(target["key"]).is_equal("heavy_hit")
	var patched := Swap.patch_text(before, target, "imported/Ani_Hit_L")
	assert_int(Swap.changed_lines(before, patched["text"])).is_equal(1)
	assert_str(patched["text"]).contains('&"heavy_hit": &"imported/Ani_Hit_L",')  # the comma of the middle entry stays


func test_a_plain_property_changes_one_line() -> void:
	var before := _real_text()
	var target := Swap.target_for(_look(), &"idle", _record(), {})
	assert_str(target["key"]).is_equal("anim_idle")
	var patched := Swap.patch_text(before, target, "imported/Ani_Skill01")
	assert_int(Swap.changed_lines(before, patched["text"])).is_equal(1)
	assert_str(patched["text"]).contains('anim_idle = &"imported/Ani_Skill01"')


func test_the_same_clip_changes_nothing() -> void:
	var before := _real_text()
	var target := Swap.target_for(_look(), &"heavy", _record(), {})
	var patched := Swap.patch_text(before, target, "imported/Ani_Skill02")
	assert_bool(patched["changed"]).is_false()
	assert_str(patched["text"]).is_equal(before)


func test_a_missing_entry_is_added_as_one_new_line() -> void:
	var text := 'x = 1\nmoments = {\n&"ready": &"a/b"\n}\nmove_anims = {\n&"t_basic": [&"a/c"]\n}\n'
	var moment := Swap.patch_text(text, {"kind": "moments", "key": "victory"}, "a/v")["text"] as String
	assert_str(moment).contains('&"ready": &"a/b",\n&"victory": &"a/v"\n}')
	assert_int(Swap.changed_lines(text, moment)).is_equal(2)  # the comma on the old last entry and the new line
	var move := Swap.patch_text(text, {"kind": "move", "key": "t_heavy"}, "a/h")["text"] as String
	assert_str(move).contains('&"t_basic": [&"a/c"],\n&"t_heavy": [&"a/h"]\n}')


func test_a_missing_table_or_property_is_created() -> void:
	var text := '[resource]\nid = &"t"\nanim_idle = &"a/i"\nweapon = 1\n'
	var with_table := Swap.patch_text(text, {"kind": "moments", "key": "ready"}, "a/r")["text"] as String
	assert_str(with_table).contains('moments = {\n&"ready": &"a/r"\n}')
	var with_field := Swap.patch_text(text, {"kind": "field", "key": "anim_hit"}, "a/h")["text"] as String
	assert_str(with_field).contains('anim_idle = &"a/i"\nanim_hit = &"a/h"\nweapon = 1')
	var empty_table := Swap.patch_text('moments = {}\n', {"kind": "moments", "key": "ready"}, "a/r")["text"] as String
	assert_str(empty_table).contains('moments = {\n&"ready": &"a/r"\n}')


func test_a_move_with_several_hits_keeps_the_later_clips() -> void:
	var text := 'move_anims = {\n&"t_heavy": [&"a/one", &"a/two"],\n&"t_basic": [&"a/x"]\n}\n'
	var out := Swap.patch_text(text, {"kind": "move", "key": "t_heavy"}, "a/new")["text"] as String
	assert_str(out).contains('&"t_heavy": [&"a/new", &"a/two"],')


func test_where_each_kind_of_moment_is_stored() -> void:
	var look := _look()
	assert_str(Swap.target_for(look, &"entrance", _record(), {})["kind"]).is_equal("moments")
	assert_str(Swap.target_for(look, &"stagger_start", _record(), {})["key"]).is_equal("stagger_start")
	assert_str(Swap.target_for(look, &"assist", _record(), {})["key"]).is_equal("mydei_assist")
	assert_str(Swap.target_for(look, &"defeat", _record(), {})["key"]).is_equal("anim_defeat")
	# a move the board has no entry for comes from the character's own move ids
	assert_str(Swap.target_for(look, &"basic", {"moments": {}}, {"basic": "t_basic"})["key"]).is_equal("t_basic")
	assert_bool(Swap.target_for(look, &"basic", {"moments": {}}, {}).has("error")).is_true()
	assert_bool(Swap.target_for(look, &"assist", {"other_moves": {}}, {}).has("error")).is_true()


func test_clip_choices_list_own_clips_first_then_stock_then_other_characters() -> void:
	var model := ["stock/Stock_Idle", "imported/Ani_B", "imported/Ani_A", "RESET"]
	var others := {"welt": ["imported/Ani_A", "imported/Ani_New"], "archer": ["imported/Ani_New", "imported/Ani_Z"]}
	var choices := Swap.clip_choices(model, others)
	var names: Array[String] = []
	for c in choices:
		names.append("%s:%s" % [c["group"], c["clip"]])
	assert_array(names).is_equal(["own:imported/Ani_A", "own:imported/Ani_B", "stock:stock/Stock_Idle",
			"other:imported/Ani_New", "other:imported/Ani_Z"])
	assert_str(choices[3]["owner"]).is_equal("archer")  # sorted owners: the first owner of a name keeps it
	assert_bool(choices[0]["available"]).is_true()
	assert_bool(choices[3]["available"]).is_false()


func test_clip_names_come_from_the_clips_file() -> void:
	var names := Swap.clip_names_from_json({"clips": {"Ani_A": {"library": "imported"}, "Slash": {}}})
	assert_array(names).contains_exactly_in_any_order(["imported/Ani_A", "imported/Slash"])

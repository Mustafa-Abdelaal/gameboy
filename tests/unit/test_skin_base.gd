extends GdUnitTestSuite
## A skin with a base (SkinData.base): it wears everything of the base except what it sets itself.

const F := preload("res://tests/helpers/combat_fixtures.gd")
const VIEW_SCENE := preload("res://game/battle/combatant_view.tscn")
const CONFIG_PATH := "res://content/presentation/battle_presentation.tres"
const DIR := "user://skin_base_test/skins"


func after() -> void:
	for file in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(DIR.path_join(file))
	DirAccess.remove_absolute(DIR)
	DirAccess.remove_absolute(DIR.get_base_dir())


func _on(base: SkinData, id := &"look") -> SkinData:
	var skin := SkinData.new()
	skin.id = id
	skin.base = base
	return skin


func _base() -> SkinData:
	var skin := SkinData.new()
	skin.id = &"base"
	skin.display_name = "Base"
	skin.anim_idle = &"lib/Idle"
	skin.anim_hit = &"lib/Hit"
	skin.model_scale = 2.0
	skin.tint_model = false
	skin.moments = {&"heavy_hit": &"lib/Big", &"ready": &"lib/Ready"}
	skin.move_anims = {&"a_basic": [&"lib/Punch"], "a_heavy": [&"lib/Slam"]}
	skin.move_voice_sounds = {&"a_basic": &"vo_basic"}
	return skin


func test_a_skin_without_a_base_is_worn_as_it_is() -> void:
	var skin := _base()
	assert_object(skin.worn()).is_same(skin)


func test_everything_comes_from_the_base_and_the_names_stay_its_own() -> void:
	var worn := _on(_base()).worn()
	assert_str(worn.id).is_equal("look")
	assert_str(worn.display_name).is_empty()
	assert_str(worn.anim_idle).is_equal("lib/Idle")
	assert_float(worn.model_scale).is_equal(2.0)
	assert_bool(worn.tint_model).is_false()
	assert_str(worn.moment_clip(&"heavy_hit")).is_equal("lib/Big")
	assert_str(worn.move_clip(&"a_heavy", 0)).is_equal("lib/Slam")


func test_every_saved_field_of_a_real_skin_reaches_a_skin_based_on_it() -> void:
	for id in ["mydei_default", "alice_default", "welt_default"]:
		var real := load("res://content/skins/%s.tres" % id) as SkinData
		var worn := _on(real).worn()
		for field in SkinData.fields():
			if not SkinData.OWN_FIELDS.has(field):
				assert_bool(worn.get(field) == real.get(field)).override_failure_message("%s: %s is lost" % [id, field]).is_true()


func test_a_move_added_to_the_base_also_plays_on_the_skin() -> void:
	var base := _base()
	var skin := _on(base)
	assert_str(skin.worn().move_clip(&"a_new", 0)).is_empty()
	var timeline := MoveTimeline.new()
	base.move_anims[&"a_new"] = [&"lib/New"]
	base.timelines[&"a_new"] = timeline
	assert_str(skin.worn().move_clip(&"a_new", 0)).is_equal("lib/New")
	assert_object(skin.worn().timeline_for(&"a_new")).is_same(timeline)


func test_the_skins_own_setting_wins_for_that_one_entry_only() -> void:
	var skin := _on(_base())
	skin.anim_hit = &"lib/OwnHit"
	skin.move_anims = {"a_basic": [&"lib/OwnPunch"]}  # text key against the base's name key: the same move
	skin.moments = {&"ready": &"lib/OwnReady"}
	var worn := skin.worn()
	assert_str(worn.anim_hit).is_equal("lib/OwnHit")
	assert_str(worn.move_clip(&"a_basic", 0)).is_equal("lib/OwnPunch")
	assert_str(worn.move_clip(&"a_heavy", 0)).is_equal("lib/Slam")
	assert_str(worn.moment_clip(&"ready")).is_equal("lib/OwnReady")
	assert_str(worn.moment_clip(&"heavy_hit")).is_equal("lib/Big")
	assert_int(worn.move_anims.size()).is_equal(2)


func test_an_own_move_also_replaces_the_bases_look_from_the_second_use_on() -> void:
	var base := _base()
	base.repeat_move_anims = {&"a_basic": [&"lib/Again"], &"a_heavy": [&"lib/SlamAgain"]}
	var skin := _on(base)
	skin.move_anims = {&"a_basic": [&"lib/OwnPunch"]}
	assert_str(skin.worn().move_clip(&"a_basic", 0, true)).is_equal("lib/OwnPunch")
	assert_str(skin.worn().move_clip(&"a_heavy", 0, true)).is_equal("lib/SlamAgain")


func test_a_skin_can_refuse_an_entry_or_a_whole_field_of_its_base() -> void:
	var skin := _on(_base())
	skin.moments = {&"ready": null}
	skin.keep_own = [&"model_scale", &"tint_model", &"move_voice_sounds"] as Array[StringName]
	var worn := skin.worn()
	assert_str(worn.moment_clip(&"ready")).is_empty()
	assert_bool(worn.moments.has(&"ready")).is_false()
	assert_float(worn.model_scale).is_equal(0.0)
	assert_bool(worn.tint_model).is_true()
	assert_dict(worn.move_voice_sounds).is_empty()


func test_a_base_of_a_base_counts_and_the_nearest_wins() -> void:
	var middle := _on(_base(), &"middle")
	middle.anim_hit = &"lib/MiddleHit"
	var top := _on(middle, &"top")
	var worn := top.worn()
	assert_str(worn.anim_hit).is_equal("lib/MiddleHit")
	assert_str(worn.anim_idle).is_equal("lib/Idle")
	assert_array(worn.lineage_ids()).is_equal([&"top", &"middle", &"base"])
	assert_object(worn.worn()).is_same(worn)


func test_wearing_a_skin_changes_neither_it_nor_its_base() -> void:
	var base := _base()
	var skin := _on(base)
	skin.moments = {&"ready": &"lib/OwnReady"}
	var worn := skin.worn()
	worn.moments[&"revive"] = &"lib/Up"
	worn.move_anims.clear()
	assert_dict(base.moments).is_equal({&"heavy_hit": &"lib/Big", &"ready": &"lib/Ready"})
	assert_int(base.move_anims.size()).is_equal(2)
	assert_dict(skin.moments).is_equal({&"ready": &"lib/OwnReady"})
	assert_dict(skin.move_anims).is_empty()


func test_a_unit_in_battle_wears_the_joined_skin_and_its_stats_stay() -> void:
	var hero := F.hero(&"a")
	var plain := Combatant.from_character(hero, 0)
	hero.default_skin = _on(_base())
	var unit := Combatant.from_character(hero, 0)
	assert_str(unit.skin.id).is_equal("look")
	assert_str(unit.skin.move_clip(&"a_basic", 0)).is_equal("lib/Punch")
	assert_int(unit.max_hp).is_equal(plain.max_hp)
	assert_int(unit.attack).is_equal(plain.attack)
	assert_int(unit.speed).is_equal(plain.speed)
	var enemy := F.enemy(&"e")
	enemy.skin = _on(_base())
	assert_str(Combatant.from_enemy(enemy, 0, 0).skin.anim_idle).is_equal("lib/Idle")


func test_a_skin_based_on_a_real_hero_plays_his_clips_and_wears_his_face() -> void:
	var hero := load("res://content/characters/mydei.tres") as CharacterData
	var unit := Combatant.from_character(hero, 0)
	unit.skin = _on(hero.default_skin, &"mydei_test_look")
	var view: CombatantView = VIEW_SCENE.instantiate()
	view.auto_tick = false
	add_child(view)
	view.setup(unit, load(CONFIG_PATH) as BattlePresentationConfig)
	auto_free(view)
	assert_bool(view._anim.has_animation(unit.skin.move_clip(&"mydei_basic", 0))).is_true()
	assert_object(view._face).is_not_null()
	assert_array(view._toon_meshes).is_not_empty()


func test_the_validator_names_a_circle_and_a_wrong_field_name() -> void:
	var a := _on(null, &"a")
	var b := _on(a, &"b")
	assert_array(b.base_problems()).is_empty()
	a.base = b
	assert_str("\n".join(b.base_problems())).contains("circle")
	assert_str(b.worn().id).is_equal("b")  # and it still ends
	assert_str("\n".join(ContentValidator.validate([a]))).contains("circle")
	a.base = null
	b.keep_own = [&"modell_scale", &"id"] as Array[StringName]
	assert_int(b.base_problems().size()).is_equal(2)
	a.keep_own = [&"aura"] as Array[StringName]
	assert_int(a.base_problems().size()).is_equal(1)


func test_the_validator_notes_an_own_clip_the_bases_timeline_would_hide() -> void:
	var base := _base()
	var cue := TimelineCue.new()
	cue.kind = &"clip"
	cue.name = &"lib/Punch"
	var timeline := MoveTimeline.new()
	timeline.id = &"a_basic"
	timeline.cues = [cue] as Array[TimelineCue]
	base.timelines = {&"a_basic": timeline}
	var skin := _on(base)
	skin.move_anims = {&"a_basic": [&"lib/OwnPunch"]}
	ContentValidator.validate([skin])
	assert_str("\n".join(ContentValidator.warnings)).contains("give the skin its own timeline")
	skin.timelines = {&"a_basic": MoveTimeline.new()}
	ContentValidator.validate([skin])
	assert_str("\n".join(ContentValidator.warnings)).not_contains("give the skin its own timeline")


func _write(id: String, base: String, clip := "") -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	var text := '[gd_resource type="Resource" script_class="SkinData" format=3]\n\n[ext_resource type="Script" path="res://game/content_types/skin_data.gd" id="s"]\n'
	if base != "":
		text += '[ext_resource type="Resource" path="%s/%s.tres" id="b"]\n' % [DIR, base]
	text += '\n[resource]\nscript = ExtResource("s")\nid = &"%s"\n' % id
	if base != "":
		text += 'base = ExtResource("b")\n'
	if clip != "":
		text += 'move_anims = {\n&"m": [&"%s"]\n}\n' % clip
	var file := FileAccess.open("%s/%s.tres" % [DIR, id], FileAccess.WRITE)
	file.store_string(text)
	file.close()


func test_a_hot_reload_brings_a_changed_base_to_the_skin() -> void:
	_write("one", "", "lib/Old")
	_write("two", "one")
	var registry := ContentRegistry.new(DIR.get_base_dir())
	registry.load_all()
	assert_str(registry.skin(&"two").worn().move_clip(&"m", 0)).is_equal("lib/Old")
	_write("one", "", "lib/New")
	registry.reload()
	assert_str(registry.skin(&"two").worn().move_clip(&"m", 0)).is_equal("lib/New")


func test_files_in_a_circle_are_found_without_loading_them_and_stop_a_reload() -> void:
	_write("one", "")
	_write("two", "one")
	var registry := ContentRegistry.new(DIR.get_base_dir())
	registry.load_all()
	assert_array(SkinData.file_circles(registry.skin_files())).is_empty()
	_write("one", "two")
	assert_int(SkinData.file_circles(registry.skin_files()).size()).is_equal(2)
	await assert_error(func() -> void: registry.reload()).is_push_error(any())
	assert_object(registry.skin(&"two")).is_not_null()

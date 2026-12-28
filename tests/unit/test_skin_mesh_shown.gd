extends GdUnitTestSuite
## SkinData.mesh_shown_in: a prop that is part of the model is drawn only during the clips the skin names.
## AuraEmitter.bone_end: puffs rise from the whole blade, not from the bone alone.

const VIEW_SCENE := preload("res://game/battle/combatant_view.tscn")
const CONFIG_PATH := "res://content/presentation/battle_presentation.tres"
const SKIN_PATH := "res://content/skins/flame_reaver_default.tres"
const Checks := preload("res://tools/validate_content.gd")


func _reaver() -> CombatantView:
	var unit := Combatant.from_enemy(load("res://content/enemies/flame_reaver.tres") as EnemyData, 0, 0)
	unit.skin = load(SKIN_PATH) as SkinData
	var view: CombatantView = VIEW_SCENE.instantiate()
	view.auto_tick = false
	add_child(view)
	view.setup(unit, load(CONFIG_PATH) as BattlePresentationConfig)
	auto_free(view)
	return view


func test_the_crescent_staff_shows_only_while_he_holds_it() -> void:
	var view := _reaver()
	var staff := view.find_child("Weapon_02", true, false) as Node3D
	var sword := view.find_child("Weapon_01", true, false) as Node3D
	assert_bool(staff.visible).is_false()
	view.play_attack(false, &"flame_reaver_special")
	assert_bool(staff.visible).is_true()
	for i in 200:  # past the clip's end: the queued idle takes over by itself
		view.tick(0.05)
	assert_bool(staff.visible).is_false()
	view.play_attack(false, &"flame_reaver_basic")
	assert_bool(staff.visible).is_false()
	assert_bool(sword.visible).is_true()


func test_the_blade_burns_along_its_length() -> void:
	var view := _reaver()
	view.tick(0.05)
	var aura := view.find_child("Aura", true, false) as AuraFx
	aura._process(0.05)
	var blade := aura.get_child(0) as CPUParticles3D
	assert_int(blade.emission_shape).is_equal(CPUParticles3D.EMISSION_SHAPE_BOX)
	assert_float(blade.emission_box_extents.z).is_greater(1.0)
	var calm := blade.color.a
	view.set_phase_look(1)
	assert_float(blade.color.a).is_greater(calm)


func test_a_wrong_mesh_or_clip_name_is_reported() -> void:
	var skin := SkinData.new()
	skin.id = &"x"
	skin.mesh_shown_in = {&"Staff": [&"lib/Raise"]}
	assert_array(Checks.mesh_shown_problems(skin, PackedStringArray(["lib/Raise"]), PackedStringArray(["Staff"]))).is_empty()
	assert_array(Checks.mesh_shown_problems(skin, PackedStringArray(["lib/Other"]), PackedStringArray(["Body"]))).has_size(2)

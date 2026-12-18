extends GdUnitTestSuite
## SkinData.weapon_shown_in: a skin's own weapon shows only while the clip of a listed move kind plays.

const VIEW_SCENE := preload("res://game/battle/combatant_view.tscn")
const CONFIG_PATH := "res://content/presentation/battle_presentation.tres"


func test_gilgamesh_sword_shows_for_the_ultimate_only() -> void:
	var hero := load("res://content/characters/gilgamesh.tres") as CharacterData
	var unit := Combatant.from_character(hero, 0)
	unit.skin = load("res://content/skins/gilgamesh_default.tres") as SkinData
	var view: CombatantView = VIEW_SCENE.instantiate()
	view.auto_tick = false
	add_child(view)
	view.setup(unit, load(CONFIG_PATH) as BattlePresentationConfig)
	auto_free(view)
	var sword := view.find_children("Weapon_*", "BoneAttachment3D", true, false)[0] as Node3D
	assert_bool(sword.visible).is_false()
	view.play_attack(true, &"gilgamesh_ultimate")
	assert_bool(sword.visible).is_true()
	view.play_hit()
	assert_bool(sword.visible).is_false()
	view.play_attack(true, &"gilgamesh_ultimate")
	for i in 200:  # past the clip's end: the queued idle takes over by itself
		view.tick(0.05)
	assert_bool(sword.visible).is_false()
	view.play_attack(false, &"gilgamesh_basic")
	assert_bool(sword.visible).is_false()

extends GdUnitTestSuite
## A skin's occasional idle variations: they play over the idle, move the weapon, and give way to a move.

const IDLE := &"imported/Shared_mydei_idle"


func _view(every := Vector2(100.0, 100.0)) -> CombatantView:
	var skin := (load("res://content/skins/madara_default.tres") as SkinData).duplicate() as SkinData
	var variation := IdleVariation.new()
	variation.clip = &"imported/Shared_mydei_idle_variation_test"
	variation.weapon_bone = &"Chest"
	variation.weapon_from = 0.2
	variation.weapon_until = 0.6
	variation.weapon_move_seconds = 0.1
	variation.faces = PackedStringArray(["0.1 faint_smirk target"])
	skin.idle_variations = [variation]
	skin.idle_variation_every = every
	var unit := Combatant.new()
	unit.skin = skin
	var view := auto_free((load("res://game/battle/combatant_view.tscn") as PackedScene).instantiate()) as CombatantView
	view.auto_tick = false
	add_child(view)
	view.setup(unit, load("res://content/presentation/battle_presentation.tres"))
	var player := view.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	var clip := player.get_animation(IDLE).duplicate() as Animation
	clip.length = 1.0
	player.get_animation_library(&"imported").add_animation(&"Shared_mydei_idle_variation_test", clip)
	return view


func _weapon_parent(view: CombatantView) -> String:
	for node: Node in view.find_children("*", "BoneAttachment3D", true, false):
		if node.get_child_count() > 0 and (node.name == "StowedWeapon" or String(node.name).begins_with("Weapon_Right")):
			return String(node.name)
	return ""


func _run(view: CombatantView, seconds: float) -> void:
	for i in int(seconds / 0.05):
		view.tick(0.05)


func test_variation_stows_the_weapon_and_gives_it_back() -> void:
	var view := _view()
	var held := _weapon_parent(view)
	view.tick(0.05)
	assert_bool(view.play_idle_variation(view._skin.idle_variations[0])).is_true()
	_run(view, 0.4)
	assert_str(_weapon_parent(view)).is_equal("StowedWeapon")
	_run(view, 1.2)
	assert_str(_weapon_parent(view)).is_equal(held)
	assert_object(view._variation).is_null()


func test_variation_starts_by_itself_after_the_wait() -> void:
	var view := _view(Vector2(0.3, 0.3))
	view.tick(0.05)
	assert_object(view._variation).is_null()
	_run(view, 0.4)
	assert_object(view._variation).is_not_null()


func test_a_move_ends_the_variation_and_returns_the_weapon() -> void:
	var view := _view()
	var held := _weapon_parent(view)
	view.tick(0.05)
	view.play_idle_variation(view._skin.idle_variations[0])
	_run(view, 0.4)
	view.hold_face(&"cold")
	assert_object(view._variation).is_null()
	assert_str(_weapon_parent(view)).is_equal(held)


func test_skin_reports_bad_variations() -> void:
	var skin := SkinData.new()
	skin.idle_variations = [IdleVariation.new()]
	assert_int(skin.validate_idle_variations().size()).is_equal(2)  # no clip, no waiting time

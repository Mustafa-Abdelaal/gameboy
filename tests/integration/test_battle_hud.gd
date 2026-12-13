extends GdUnitTestSuite
## The HUD scene (BattleHud): hide_all() hides every HUD element in one call, show_all() brings
## back exactly the ones that were showing.

const BATTLE_SCENE := "res://game/battle/battle.tscn"


func _controls(node: Node, into: Array[Control]) -> void:
	for child in node.get_children():
		if child is Control:
			into.append(child)
		_controls(child, into)


func test_hide_all_hides_every_hud_control_and_show_all_restores_them() -> void:
	var battle: Node3D = load(BATTLE_SCENE).instantiate()
	battle.autoplay_actions = -1
	add_child(battle)
	auto_free(battle)
	await get_tree().process_frame
	await get_tree().process_frame
	var hud: BattleHud = battle.hud
	var all: Array[Control] = []
	_controls(hud, all)
	assert_int(all.size()).is_greater(10)
	var showing: Array[Control] = []
	for control in all:
		if control.is_visible_in_tree():
			showing.append(control)
	assert_int(showing.size()).is_greater(5)
	hud.hide_all()
	for control in all:
		assert_bool(control.is_visible_in_tree()).is_false()
	hud.show_all()
	for control in all:
		assert_bool(control.is_visible_in_tree()).is_equal(showing.has(control))

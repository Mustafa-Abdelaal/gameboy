class_name UiNav
extends RefCounted
## Scene changes for menu screens: a sheet sweeps over the old screen and off the new one (UiWipe).
## Going back to the main menu sweeps the other way.

const HOME := "res://game/main/main_menu.tscn"


static func go(tree: SceneTree, path: String) -> void:
	UiWipe.run(tree, tree.change_scene_to_file.bind(path), path == HOME)


## The up and down keys go round `controls` and nothing behind them; left and right stay put.
static func keep_focus(controls: Array) -> void:
	for i in controls.size():
		var control: Control = controls[i]
		var above: NodePath = (controls[i - 1] as Control).get_path()  # -1 is the last one
		var below: NodePath = (controls[(i + 1) % controls.size()] as Control).get_path()
		control.focus_neighbor_top = above
		control.focus_previous = above
		control.focus_neighbor_bottom = below
		control.focus_next = below
		control.focus_neighbor_left = control.get_path()
		control.focus_neighbor_right = control.get_path()


## Straight to `path` with no sweep: the way into a battle, which breaks the last picture of the screen
## itself (BattleEntry's glass). After a sweep there would only be a dark screen left to break.
static func cut(tree: SceneTree, path: String) -> void:
	tree.change_scene_to_file(path)

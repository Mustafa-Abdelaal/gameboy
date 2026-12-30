class_name UiNav
extends RefCounted
## Scene changes for menu screens: a sheet sweeps over the old screen and off the new one (UiWipe).
## Going back to the main menu sweeps the other way.

const HOME := "res://game/main/main_menu.tscn"


static func go(tree: SceneTree, path: String) -> void:
	# Read from disk while the sheet sweeps in, so the covered screen does not stand still.
	var reading := not ResourceLoader.has_cached(path) and ResourceLoader.load_threaded_request(path) == OK
	UiWipe.run(tree, _arrive.bind(tree, path, reading), path == HOME)


static func _arrive(tree: SceneTree, path: String, reading: bool) -> void:
	var scene := ResourceLoader.load_threaded_get(path) as PackedScene if reading else null
	if scene != null:
		tree.change_scene_to_packed(scene)
	else:
		tree.change_scene_to_file(path)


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


## Left and right go round a row of `controls`; up and down stay put.
static func keep_focus_row(controls: Array) -> void:
	for i in controls.size():
		var control: Control = controls[i]
		var before: NodePath = (controls[i - 1] as Control).get_path()  # -1 is the last one
		var after: NodePath = (controls[(i + 1) % controls.size()] as Control).get_path()
		control.focus_neighbor_left = before
		control.focus_previous = before
		control.focus_neighbor_right = after
		control.focus_next = after
		control.focus_neighbor_top = control.get_path()
		control.focus_neighbor_bottom = control.get_path()


## Straight to `path` with no sweep: the way into a battle, which breaks the last picture of the screen
## itself (BattleEntry's glass). After a sweep there would only be a dark screen left to break.
static func cut(tree: SceneTree, path: String) -> void:
	tree.change_scene_to_file(path)

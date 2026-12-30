class_name UiNav
extends RefCounted
## Scene changes for menu screens: a sheet sweeps over the old screen and off the new one (UiWipe).
## Between the screens of the menu place nothing is swept: the camera moves (UiDrift). Going back to the main
## menu goes the other way.

const HOME := "res://game/main/main_menu.tscn"
## The screens that stand in the menu place (MenuPlace): between them the camera moves and nothing is wiped.
const PLACE_SCREENS: Array[String] = [HOME, "res://game/main/team_select.tscn", "res://game/gallery/gallery.tscn"]


static var _warmed := {}  # scene path -> PackedScene, null while it still loads in the background

static func go(tree: SceneTree, path: String) -> void:
	# Read from disk while the sheet sweeps in, so the covered screen does not stand still.
	var reading := not ResourceLoader.has_cached(path) and ResourceLoader.load_threaded_request(path) == OK
	var action := _arrive.bind(tree, path, reading)
	var wipe := tree.root.get_node_or_null(UiWipe.NODE_NAME) as UiWipe
	var now := tree.current_scene
	if now is Control and PLACE_SCREENS.has(path) and PLACE_SCREENS.has(now.scene_file_path) \
			and (wipe == null or not wipe.is_blocking()):
		UiDrift.run(tree, now as Control, action, path == HOME)
		return
	UiDrift.cancel(tree)
	UiWipe.run(tree, action, path == HOME)


static func _arrive(tree: SceneTree, path: String, reading: bool) -> void:
	if not PLACE_SCREENS.has(path):
		MenuPlace.rest_in(tree)
	var scene := ResourceLoader.load_threaded_get(path) as PackedScene if reading else null
	if scene != null:
		tree.change_scene_to_packed(scene)
	else:
		_take(path)  # warmed: the file is read already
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
	MenuPlace.rest_in(tree)
	tree.change_scene_to_file(path)


## Reads these screens' files in the background and keeps them, so that the change to one does not stop the
## picture while it loads.
static func warm(paths: PackedStringArray) -> void:
	for path in paths:
		if not _warmed.has(path) and ResourceLoader.load_threaded_request(path) == OK:
			_warmed[path] = null


static func _take(path: String) -> void:
	if _warmed.has(path) and _warmed[path] == null:
		_warmed[path] = ResourceLoader.load_threaded_get(path)

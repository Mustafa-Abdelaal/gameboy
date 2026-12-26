class_name UiNav
extends RefCounted
## Scene changes for menu screens: fade to dark, swap the scene, fade back. One overlay layer
## lives on the root window and is reused. Times from UiStyle.

const LAYER_NAME := "UiFadeLayer"


static func go(tree: SceneTree, path: String) -> void:
	var style := UiStyle.get_style()
	var layer := tree.root.get_node_or_null(LAYER_NAME) as CanvasLayer
	var rect: ColorRect
	if layer == null:
		layer = CanvasLayer.new()
		layer.name = LAYER_NAME
		layer.layer = 100  # tune-ok: above every screen
		layer.process_mode = Node.PROCESS_MODE_ALWAYS
		rect = ColorRect.new()
		rect.name = "Dark"
		rect.color = Color(0.02, 0.02, 0.05, 1.0)  # tune-ok: look only
		rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		rect.modulate.a = 0.0
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(rect)
		tree.root.add_child(layer)
	else:
		rect = layer.get_node("Dark") as ColorRect
	rect.mouse_filter = Control.MOUSE_FILTER_STOP  # no double clicks while fading
	var t := layer.create_tween()
	t.tween_property(rect, "modulate:a", 1.0, style.fade_time)
	t.tween_callback(tree.change_scene_to_file.bind(path))
	t.tween_interval(style.fade_hold)
	t.tween_property(rect, "modulate:a", 0.0, style.fade_time)
	t.tween_callback(func() -> void: rect.mouse_filter = Control.MOUSE_FILTER_IGNORE)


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


## Straight to `path` with no fade: the way into a battle, which breaks the last picture of the screen
## itself (BattleEntry's glass). After a fade there would only be a dark screen left to break.
static func cut(tree: SceneTree, path: String) -> void:
	tree.change_scene_to_file(path)

class_name FocusKeeper
extends Node
## Keeps the highlight on a screen whose parts are rebuilt or covered by pop-up windows: the top pop-up (else
## the screen) always has something highlighted, and each gets back the button it had. Add it as a child of the
## screen; a pop-up is a later child Control of the screen with buttons in it.

var _kept := {}  # instance id of a layer -> [the button, its path inside the layer, its words]


func _process(_delta: float) -> void:
	var screen := get_parent() as Control
	var layer := _top_layer(screen)
	if layer == null:
		return
	var now := get_viewport().gui_get_focus_owner()
	if now != null and (layer == now or layer.is_ancestor_of(now)):
		_kept[layer.get_instance_id()] = [now, layer.get_path_to(now), (now as Button).text if now is Button else ""]
		return
	var target := _wanted(layer)
	if target != null:
		target.grab_focus()


func _top_layer(screen: Control) -> Control:
	for i in range(screen.get_child_count() - 1, -1, -1):
		var child := screen.get_child(i) as Control
		if child != null and child.visible and not child.is_queued_for_deletion() and not _buttons(child).is_empty():
			return child
	return null


func _buttons(layer: Control) -> Array:
	return layer.find_children("*", "Button", true, false).filter(func(b: Button) -> bool:
		return b.is_visible_in_tree() and b.focus_mode != Control.FOCUS_NONE and not b.is_queued_for_deletion())


func _wanted(layer: Control) -> Control:
	var buttons := _buttons(layer)
	var kept: Array = _kept.get(layer.get_instance_id(), [])
	if not kept.is_empty():
		if is_instance_valid(kept[0]) and buttons.has(kept[0]):
			return kept[0]
		var same := layer.get_node_or_null(kept[1]) as Button
		if same != null and buttons.has(same):
			return same
		for button: Button in buttons:
			if button.text == kept[2]:
				return button
	var open := buttons.filter(func(b: Button) -> bool: return not b.disabled)
	return (open if not open.is_empty() else buttons)[0]

class_name FocusKeeper
extends Node
## Keeps the highlight on a screen whose parts are rebuilt or covered by pop-up windows: the top pop-up (else
## the screen) always has something highlighted, and each gets back the button it had. Add it as a child of the
## screen; a pop-up is a child Control of the screen with a `closed` signal, or a ChoiceBox.

var _kept := {}  # instance id of a layer -> [the button, its path inside the layer, its words]


func _ready() -> void:
	get_viewport().gui_focus_changed.connect(_keep)


## Noted as it happens, so a button highlighted and pressed within one frame is still the one come back to.
func _keep(now: Control) -> void:
	var layer := _top_layer(get_parent() as Control)
	if layer != null and (layer == now or layer.is_ancestor_of(now)):
		_kept[layer.get_instance_id()] = [now, layer.get_path_to(now), (now as Button).text if now is Button else ""]


func _process(_delta: float) -> void:
	var layer := _top_layer(get_parent() as Control)
	if layer == null:
		return
	var now := get_viewport().gui_get_focus_owner()
	if now != null and (layer == now or layer.is_ancestor_of(now)):
		return
	var target := _wanted(layer)
	if target != null:
		target.grab_focus()


## A pop-up says so by its `closed` signal or by being a ChoiceBox; the screen's own panels are not layers.
func _top_layer(screen: Control) -> Control:
	for i in range(screen.get_child_count() - 1, -1, -1):
		var child := screen.get_child(i) as Control
		if child == null or not (child is ChoiceBox or child.has_signal(&"closed")):
			continue
		if child.visible and not child.is_queued_for_deletion() and not _buttons(child).is_empty():
			return child
	return screen if not _buttons(screen).is_empty() else null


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

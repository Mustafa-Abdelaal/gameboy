class_name UiFx
extends RefCounted
## Small menu animations: fade a screen in, slide a panel in, stagger a list in. Times from UiStyle.


## Fade a whole screen in from transparent.
static func fade_in(node: Control) -> void:
	var style := UiStyle.get_style()
	node.modulate.a = 0.0
	var t := node.create_tween()
	t.tween_property(node, "modulate:a", 1.0, style.fade_time * 1.5)


## A panel or block fades in and slides up a little. Do not use on a child of a container
## (the container would reset the position): use pop_in for those.
static func panel_in(node: Control, delay := 0.0) -> void:
	var style := UiStyle.get_style()
	var end_y := node.position.y
	node.modulate.a = 0.0
	node.position.y = end_y + style.panel_in_slide
	var t := node.create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(node, "modulate:a", 1.0, style.panel_in_time).set_delay(delay)
	t.tween_property(node, "position:y", end_y, style.panel_in_time).set_delay(delay)


## Fade plus a small grow from the centre: safe for children of containers.
static func pop_in(node: Control, delay := 0.0) -> void:
	var style := UiStyle.get_style()
	node.modulate.a = 0.0
	node.scale = Vector2(0.96, 0.96)  # tune-ok: look only
	node.resized.connect(func() -> void: node.pivot_offset = node.size / 2.0)
	node.pivot_offset = node.size / 2.0
	var t := node.create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(node, "modulate:a", 1.0, style.panel_in_time).set_delay(delay)
	t.tween_property(node, "scale", Vector2.ONE, style.panel_in_time).set_delay(delay)


## The children of a container pop in one after another.
static func stagger(container: Node, start_delay := 0.0) -> void:
	var step := UiStyle.get_style().stagger_step
	var i := 0
	for child in container.get_children():
		if child is Control and (child as Control).visible:
			pop_in(child, start_delay + i * step)
			i += 1

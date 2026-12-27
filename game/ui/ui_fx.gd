class_name UiFx
extends RefCounted
## Small menu animations: fade a screen in, slide a panel in, stagger a list in, slide
## things in from a side one after another. Times from UiStyle.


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


## The controls slide in from `offset` pixels away, one after another. Safe for children of containers, and
## they can be used from the first moment. The first slow frames of a new screen are waited out.
static func enter(nodes: Array, offset: Vector2, delay := 0.0) -> void:
	var style := UiStyle.get_style()
	for i in nodes.size():
		var node: Control = nodes[i]
		node.modulate.a = 0.0
		node.offset_transform_enabled = true
		node.offset_transform_visual_only = true
		node.offset_transform_position = offset
		_enter_one(node, delay + i * style.enter_step)


static func _enter_one(node: Control, delay: float) -> void:
	var tree := node.get_tree()
	for i in UiStyle.get_style().enter_wait_frames:
		await tree.process_frame
	if not is_instance_valid(node) or not node.is_inside_tree():
		return
	var time := UiStyle.get_style().enter_time
	var t := node.create_tween().set_parallel(true).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	t.tween_property(node, "modulate:a", 1.0, time / 2.0).set_delay(delay)
	t.tween_property(node, "offset_transform_position", Vector2.ZERO, time).set_delay(delay)


## The mouse and the keys share one highlight: moving the pointer onto a button highlights it. A pointer
## that only rests where a button appears does nothing, so it can't steal the highlight from the keys.
static func focus_on_hover(button: Control) -> void:
	var entered := [false]
	button.mouse_entered.connect(func() -> void: entered[0] = true)
	button.mouse_exited.connect(func() -> void: entered[0] = false)
	button.gui_input.connect(func(event: InputEvent) -> void:
		var motion := event as InputEventMouseMotion
		if motion == null or not entered[0] or motion.relative == Vector2.ZERO:
			return
		entered[0] = false
		if not (button is BaseButton and (button as BaseButton).disabled):
			button.grab_focus())

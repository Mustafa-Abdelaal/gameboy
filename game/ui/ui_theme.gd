class_name UiTheme
extends RefCounted
## The one shared look (buttons, tabs, inputs, panels, label sizes) lives in content/ui/ui_theme.tres;
## the colors and motion times live in content/ui/ui_style.tres (class UiStyle). Set it on a screen's
## root Control (or a popup Window); children inherit it. Not project-wide on purpose.
##
## apply() also gives every button under the root a press movement and a hover/focus tween (scale,
## brightness, a sliding accent bar) and fades the root in. Set meta "no_fx" on a button to skip the tween.

const THEME := preload("res://content/ui/ui_theme.tres")


## Replaces the screen's flat "Background" ColorRect with the shared animated backdrop and lets the
## direction keys make the small tick sound. Returns the backdrop, or null without a "Background".
static func swap_background(screen: Node) -> MenuBackdrop:
	UiSounds.listen(screen)
	var old := screen.get_node_or_null("Background")
	if old == null:
		return null
	var backdrop := MenuBackdrop.new()
	screen.add_child(backdrop)
	screen.move_child(backdrop, old.get_index())
	old.queue_free()
	return backdrop


## For the screens that stand in the menu place: takes the flat "Background" away and returns the place
## behind, so the screen can claim() it.
static func swap_place(screen: Node) -> MenuPlace:
	UiSounds.listen(screen)
	var old := screen.get_node_or_null("Background") as CanvasItem
	if old != null:
		old.hide()
		old.queue_free()
	return MenuPlace.get_place(screen.get_tree())


static func apply(node: Node, fade := true) -> void:
	node.set("theme", THEME)
	if not node is Control or not node.is_inside_tree():
		return
	UiSounds.listen(node)
	_decorate_tree(node)
	var tree := node.get_tree()
	var on_added := func(added: Node) -> void:
		if added is BaseButton and node.is_ancestor_of(added):
			_decorate(added)
	tree.node_added.connect(on_added)
	node.tree_exiting.connect(func() -> void:
		if tree.node_added.is_connected(on_added):
			tree.node_added.disconnect(on_added))
	if fade:
		UiFx.fade_in(node as Control)


static func _decorate_tree(node: Node) -> void:
	for child in node.get_children():
		if child is BaseButton:
			_decorate(child)
		_decorate_tree(child)


static func _decorate(button: BaseButton) -> void:
	if button.has_meta("ui_fx") or button.has_meta("no_fx"):
		return
	button.set_meta("ui_fx", true)
	UiFx.press_on(button)  # every press answers with a small movement
	if button is OptionButton:
		return
	var style := UiStyle.get_style()
	if button is Button and (button as Button).theme_type_variation == &"MenuEntry":
		UiFx.focus_on_hover(button)  # UiHighlight draws the bar and follows the focus
		return
	var leaning := button is Button and (button as Button).theme_type_variation.begins_with("SlantButton")
	if leaning:
		UiFx.focus_on_hover(button)  # it turns gold as a whole instead of growing a bar
	var bar: ColorRect = null
	if button.get_class() == "Button" and not leaning:
		bar = ColorRect.new()
		bar.color = style.accent
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.set_anchors_preset(Control.PRESET_LEFT_WIDE)
		bar.offset_left = 3.0  # tune-ok: sits just inside the border
		bar.offset_right = 3.0
		bar.offset_top = 8.0
		bar.offset_bottom = -8.0
		bar.set_meta("no_fx", true)
		button.add_child(bar)
	var state := {"tween": null}
	var go := func(on: bool) -> void:
		if not button.is_inside_tree() or (button.disabled and on):
			on = false
		if state["tween"] != null:
			(state["tween"] as Tween).kill()
		var t := button.create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		state["tween"] = t
		button.pivot_offset = button.size / 2.0
		var s := style.hover_scale if on else 1.0
		var b := style.hover_brightness if on else 1.0
		t.tween_property(button, "scale", Vector2(s, s), style.hover_time)
		t.tween_property(button, "self_modulate", Color(b, b, b, 1.0), style.hover_time)
		if bar != null:
			t.tween_property(bar, "offset_right", 3.0 + (style.accent_bar_width if on else 0.0), style.hover_time)
	var update := func() -> void:
		go.call(button.is_hovered() or button.has_focus())
	button.mouse_entered.connect(update)
	button.mouse_exited.connect(update)
	button.focus_entered.connect(update)
	button.focus_exited.connect(update)

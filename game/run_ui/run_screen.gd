class_name RunScreen
extends Control
## Base of the run screens: dark background, a title, and a content box. Screens only call
## RunState methods; no rules in here. Under the smoke test (RunSession.auto) `_auto_step()` runs once.

var state: RunState
var _root: VBoxContainer
## How this screen goes to another (tests replace it).
var _fade_to: Callable = func(path: String) -> void: UiNav.go(get_tree(), path)


func _ready() -> void:
	UiTheme.apply(self)
	RunSession.read_args()
	AudioHub.get_hub(get_tree()).play_music(&"menu_loop")
	state = RunSession.state
	set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(MenuBackdrop.new())
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 32)  # tune-ok
	add_child(margin)
	_root = VBoxContainer.new()
	_root.add_theme_constant_override("separation", 20)  # tune-ok
	margin.add_child(_root)
	if state == null and _needs_run():
		UiNav.go.call_deferred(get_tree(), RunSession.MENU_SCENE)
		return
	_build()
	add_child(FocusKeeper.new())
	if RunSession.auto:
		_auto_wait.call_deferred()


func _auto_wait() -> void:
	await get_tree().create_timer(0.1).timeout
	_auto_step()


## Override with false for screens that work without a run (difficulty, squad pick, hub).
func _needs_run() -> bool:
	return true


## Override: fill `_root`.
func _build() -> void:
	pass


## Override: what the smoke test does on this screen.
func _auto_step() -> void:
	pass


func _go(path: String) -> void:
	_fade_to.call_deferred(path)


## Override: the scene Back (Escape, gamepad B) goes to ("" = see _on_back).
func _back_scene() -> String:
	return ""


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_back()


## What Back does. A screen with no scene behind it presses its own "Quit" button (the hub's Save and quit).
func _on_back() -> void:
	if not _back_scene().is_empty():
		AudioHub.play(get_tree(), &"ui_back")
		_go(_back_scene())
		return
	var leave := find_child("Quit", true, false) as Button
	if leave != null:
		leave.pressed.emit()


## One line for each weapon the last won fight dropped, and for each one a full bag lost.
static func drop_lines(run: RunState) -> PackedStringArray:
	var lines := PackedStringArray()
	for w in run.last_weapon_drops:
		lines.append("Weapon dropped: %s %s (%s)" % [w.data.display_name, WeaponText.stars(w.data), WeaponText.class_label(w.data.weapon_class)])
	for w in run.last_lost_drops:
		lines.append("Weapon bag full: %s %s was lost" % [w.data.display_name, WeaponText.stars(w.data)])
	return lines


func _label(text: String, size: int = 28, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:  # tune-ok
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.horizontal_alignment = align
	if size >= 48:  # tune-ok: type scale: big = title, mid = heading, small = caption
		l.theme_type_variation = &"TitleLabel"
		l.uppercase = true
	return l


func _button(text: String, size: int = 28, min_size := Vector2(0, 64)) -> Button:  # tune-ok
	var b := Button.new()
	b.theme_type_variation = &"SlantButtonRun"
	b.text = text
	b.custom_minimum_size = min_size
	b.add_theme_font_size_override("font_size", maxi(size - 4, 20))  # tune-ok: buttons read a bit smaller than headings
	return b


## One of MenuGlyph's drawn pictures, `side` pixels, in `color`.
func _picture(shape: String, side: int, color: Color) -> TextureRect:
	var picture := TextureRect.new()
	picture.texture = MenuGlyph.texture(shape, side)
	picture.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.modulate = color
	return picture


## A heading in the shared title lettering.
func _title(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.theme_type_variation = &"TitleLabel"
	l.uppercase = true
	return l


## The dark leaning strip with a gold edge that rows of numbers stand on.
static func _strip(content: Control) -> PanelContainer:
	var strip := PanelContainer.new()
	strip.theme_type_variation = &"RunStrip"
	strip.add_child(content)
	return strip


## Gold on the left, the squad on the right; shared by map and reward.
func _top_bar() -> Control:
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 40)  # tune-ok
	bar.add_child(_label("Gold: %d" % state.gold, 32))  # tune-ok
	bar.add_child(_label("Nodes cleared: %d / %d" % [state.nodes_cleared, state.map.nodes.size()], 32))  # tune-ok
	var squad := HFlowContainer.new()  # a full board and bench wraps to a second row
	squad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	squad.alignment = FlowContainer.ALIGNMENT_END
	for hero in state.owned:
		squad.add_child(_face(hero, Content.registry.hub_presentation().top_face_size))
	bar.add_child(squad)
	return _strip(bar)


## A hero as a face with rank dots under it; with a `name_width` also the name, shortened to fit.
func _face(hero: OwnedHero, side: float, name_width := 0.0) -> Control:
	var cfg := Content.registry.hub_presentation()
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	var icon := CharacterIcon.make(hero.data, side)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(icon)
	if name_width > 0.0:
		var who := _label(hero.data.display_name, cfg.card_small_font_size, HORIZONTAL_ALIGNMENT_CENTER)
		who.custom_minimum_size.x = name_width
		who.clip_text = true
		who.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		box.add_child(who)
	var dots := _label(HubCard.pips(hero.rank, state.config.max_rank), cfg.hint_font_size, HORIZONTAL_ALIGNMENT_CENTER)
	dots.add_theme_color_override("font_color", cfg.gold_color)
	box.add_child(dots)
	return box


## One line for each weapon the last won fight dropped, and for each one a full bag lost.
func _drop_lines() -> PackedStringArray:
	var lines := PackedStringArray()
	for w in state.last_weapon_drops:
		lines.append("Weapon dropped: %s %s" % [w.data.display_name, WeaponText.stars(w.data)])
	for w in state.last_lost_drops:
		lines.append("Weapon bag full: %s %s was lost" % [w.data.display_name, WeaponText.stars(w.data)])
	return lines


## Counts `label` up from nothing to `to`, ticking. `format` holds one %d.
func _count_up(label: Label, format: String, to: int) -> void:
	var cfg := Content.registry.hub_presentation()
	var shown := [0]
	label.text = format % 0
	label.create_tween().tween_method(func(value: float) -> void:
		if roundi(value) == shown[0]:
			return
		shown[0] = roundi(value)
		label.text = format % shown[0]
		AudioHub.play(get_tree(), cfg.count_up_sound), 0.0, float(to), cfg.count_up_seconds)

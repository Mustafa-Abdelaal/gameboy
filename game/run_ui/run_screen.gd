class_name RunScreen
extends Control
## Base of the run screens: dark background, a title, and a content box. Screens only call
## RunState methods; no rules in here. Under the smoke test (RunSession.auto) `_auto_step()` runs once.

var state: RunState
var _root: VBoxContainer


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
	UiNav.go.call_deferred(get_tree(), path)


## Override: the scene Escape goes back to ("" = Escape does nothing).
func _back_scene() -> String:
	return ""


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not _back_scene().is_empty():
		get_viewport().set_input_as_handled()
		_go(_back_scene())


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
	var squad := _label("Squad: " + ",  ".join(state.owned.map(RunSession.hero_text)), 24)  # tune-ok
	squad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	squad.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	squad.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bar.add_child(squad)
	return _strip(bar)

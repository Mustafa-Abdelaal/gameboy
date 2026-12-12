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
	var bg := ColorRect.new()
	bg.color = Color(0.08, 0.09, 0.13)  # tune-ok
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 32)  # tune-ok
	add_child(margin)
	_root = VBoxContainer.new()
	_root.add_theme_constant_override("separation", 20)  # tune-ok
	margin.add_child(_root)
	if state == null and _needs_run():
		get_tree().change_scene_to_file.call_deferred(RunSession.MENU_SCENE)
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
	get_tree().change_scene_to_file.call_deferred(path)


func _label(text: String, size: int = 28, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:  # tune-ok
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.horizontal_alignment = align
	return l


func _button(text: String, size: int = 28, min_size := Vector2(0, 64)) -> Button:  # tune-ok
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", size)
	b.custom_minimum_size = min_size
	return b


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
	return bar

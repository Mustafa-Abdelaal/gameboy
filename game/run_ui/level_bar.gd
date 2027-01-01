class_name LevelBar
extends HBoxContainer
## The player level of the run: a bar with the level and the XP towards the next one, then how many heroes stand on the
## board out of the team limit. The hub's top bar and the hero shop show it. Look only; the rules are in RunState.

static var _heard_run := 0  # instance id of the run whose level was last seen
static var _heard_level := 0

var _run: RunState
var _level_up_sound: StringName
var _bar: ProgressBar
var _text: Label
var _team: Label


static func make(run: RunState, cfg: HubPresentationConfig) -> LevelBar:
	var result := LevelBar.new()
	result.name = "LevelBar"
	result._run = run
	result._level_up_sound = cfg.level_up_sound
	result.ready.connect(result._hear_level)
	result._build(cfg)
	result.refresh()
	return result


func _build(cfg: HubPresentationConfig) -> void:
	add_theme_constant_override("separation", 20)  # tune-ok: look only
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.custom_minimum_size = cfg.level_bar_size
	_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for part: Array in [["background", cfg.card_empty_color], ["fill", cfg.level_bar_color]]:
		var box := StyleBoxFlat.new()
		box.bg_color = part[1]
		box.set_corner_radius_all(cfg.card_corner_radius)
		_bar.add_theme_stylebox_override(part[0], box)
	add_child(_bar)
	_text = _label("LevelText", cfg.hint_font_size, Color.WHITE)
	_text.set_anchors_preset(Control.PRESET_FULL_RECT)
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_text.add_theme_color_override("font_outline_color", Color.BLACK)
	_text.add_theme_constant_override("outline_size", 6)  # tune-ok: look only
	_bar.add_child(_text)
	_team = _label("TeamCount", cfg.body_font_size, Color.WHITE)
	add_child(_team)


func _label(node_name: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.name = node_name
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func refresh() -> void:
	var needed := _run.xp_needed()
	_bar.max_value = maxi(needed, 1)
	_bar.value = _run.xp if needed > 0 else 1
	_text.text = "Level %d    XP %d/%d" % [_run.level, _run.xp, needed] if needed > 0 else "Level %d (highest)" % _run.level
	_team.text = "Team %d/%d" % [_run.team.board.heroes().size(), _run.team_limit()]
	_hear_level()


## Plays the level-up sound once, on whichever bar first sees the higher level (the hub after a won fight,
## or after XP bought in the shop). A run seen for the first time (a loaded save) is silent.
func _hear_level() -> void:
	if not is_inside_tree():
		return
	var run_id := _run.get_instance_id()
	if run_id == _heard_run and _run.level > _heard_level:
		AudioHub.play(get_tree(), _level_up_sound)
	_heard_run = run_id
	_heard_level = _run.level

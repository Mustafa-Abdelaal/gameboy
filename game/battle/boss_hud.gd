class_name BossHud
extends Control
## The boss's screen furniture: a wide HP bar at the top (name, HP, tick marks at the phase
## thresholds) with the white toughness bar under it, the telegraph banner with its break meter, and short notices ("BROKEN!",
## "Missed: ..."). Built from code; sizes, colors and texts are in the vfx config. It only shows
## what battle.gd tells it from played-back events.

var _vfx: VfxConfig
var _bar: ProgressBar
var _toughness: ToughnessBar
var _column: VBoxContainer
var _weaknesses: WeaknessRow
var _class_mark: ClassMark
var _hp_label: Label
var _name_label: Label
var _ticks: Array[ColorRect] = []
var _tick_shares: Array[float] = []
var _tele_box: VBoxContainer
var _tele_label: Label
var _meter: ProgressBar
var _meter_label: Label
var _mark: BossMarks.Overhead
var _title: String
var _notice: Label
var _notice_id := 0
var _tele_tween: Tween
var _hp_tween: Tween
var _hp_duration := 0.35  # tune-ok
var _slide_tween: Tween


func setup(unit: Combatant, config: BattlePresentationConfig) -> void:
	_vfx = config.vfx
	_hp_duration = config.hp_bar_duration
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.alignment = BoxContainer.ALIGNMENT_BEGIN
	column.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	column.offset_top = _vfx.boss_bar_top
	column.offset_left = -_vfx.boss_bar_width / 2.0  # tune-ok
	column.offset_right = _vfx.boss_bar_width / 2.0  # tune-ok
	column.grow_horizontal = Control.GROW_DIRECTION_BOTH
	column.add_theme_constant_override("separation", 4)  # tune-ok
	add_child(column)
	_column = column

	_title = unit.display_name
	_name_label = _label(_title.to_upper(), _vfx.boss_name_font_size, Color.WHITE)  # tune-ok
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_name_label)

	_bar = ProgressBar.new()
	_bar.custom_minimum_size.y = _vfx.boss_bar_height
	_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_bar.show_percentage = false
	_bar.max_value = unit.max_hp
	_bar.value = unit.hp
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style(_bar, _vfx.boss_bar_color, config.bar_background_color)
	var hp_row := HBoxContainer.new()
	hp_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(hp_row)
	_class_mark = ClassMark.new()
	_class_mark.setup(config.hud, unit.combat_class)
	hp_row.add_child(_class_mark)
	hp_row.add_child(_bar)
	var toughness_row := HBoxContainer.new()
	toughness_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(toughness_row)
	_weaknesses = WeaknessRow.new()
	_weaknesses.setup(config.hud, unit.weaknesses)
	toughness_row.add_child(_weaknesses)
	_toughness = ToughnessBar.new()
	_toughness.setup(config.hud, config.hud.toughness_boss_height)
	_toughness.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_toughness.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	toughness_row.add_child(_toughness)
	set_layers(unit.layers, unit.layers_max)
	_hp_label = _label("", _vfx.boss_hp_font_size, Color.WHITE)  # tune-ok
	_hp_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hp_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_bar.add_child(_hp_label)
	_hp_label.text = "%d / %d" % [unit.hp, unit.max_hp]
	var enemy := unit.data as EnemyData
	if enemy != null:
		for phase in enemy.phases:
			_tick_shares.append(phase.hp_threshold / 100.0)  # a percent in the data  # tune-ok
	for share in _tick_shares:
		var tick := ColorRect.new()
		tick.color = _vfx.boss_tick_color
		tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_bar.add_child(tick)
		_ticks.append(tick)
	_hp_label.move_to_front()  # a tick never cuts through the numbers
	_bar.resized.connect(_place_ticks)
	_place_ticks.call_deferred()

	# Telegraph banner and break meter, below the bar.
	_tele_box = VBoxContainer.new()
	_tele_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tele_box.visible = false
	_tele_box.position = _vfx.telegraph_area.position
	_tele_box.size = Vector2(_vfx.telegraph_area.size.x, 0.0)
	_tele_box.alignment = BoxContainer.ALIGNMENT_BEGIN
	add_child(_tele_box)
	_tele_label = _label("", _vfx.telegraph_banner_font_size, Color.WHITE)  # tune-ok
	_tele_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tele_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tele_label.custom_minimum_size.x = _vfx.telegraph_area.size.x
	var back := StyleBoxFlat.new()
	back.bg_color = Color(_vfx.telegraph_color.darkened(0.6), 0.85)  # tune-ok
	back.border_color = _vfx.telegraph_color
	back.set_border_width_all(4)  # tune-ok
	back.set_content_margin_all(8)  # tune-ok
	_tele_label.add_theme_stylebox_override("normal", back)
	_tele_box.add_child(_tele_label)
	var meter_row := HBoxContainer.new()
	meter_row.alignment = BoxContainer.ALIGNMENT_CENTER
	meter_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tele_box.add_child(meter_row)
	_meter = ProgressBar.new()
	_meter.custom_minimum_size = Vector2(_vfx.telegraph_meter_width, _vfx.telegraph_meter_height)
	_meter.show_percentage = false
	_meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style(_meter, _vfx.telegraph_meter_color, config.bar_background_color)
	_meter.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	meter_row.add_child(_meter)
	# Beside the meter, not on it: on the bright fill the numbers cannot be read.
	_meter_label = _label("", _vfx.telegraph_hint_font_size, Color.WHITE)  # tune-ok
	meter_row.add_child(_meter_label)

	_notice = _label("", _vfx.notice_font_size, _vfx.notice_color)
	_notice.position = Vector2(_vfx.telegraph_area.position.x, _vfx.notice_top)
	_notice.size = Vector2(_vfx.telegraph_area.size.x, 0.0)
	_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_notice.visible = false
	add_child(_notice)


## The boss arrives: the whole bar waits above the screen for `delay`, then slides down into place.
func slide_in(delay: float, time: float, distance: float) -> void:
	position.y = -distance
	_slide_tween = create_tween()
	_slide_tween.tween_property(self, "position:y", 0.0, time).set_delay(delay).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## Puts a slide_in() still under way straight at its end.
func finish_slide() -> void:
	if _slide_tween != null:
		_slide_tween.kill()
	position.y = 0.0


func set_hp(value: int, max_hp: int) -> void:
	_hp_label.text = "%d / %d" % [value, max_hp]
	if _hp_tween != null:
		_hp_tween.kill()
	_hp_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_hp_tween.tween_property(_bar, "value", float(value), _hp_duration)


## The boss's plate shakes when its toughness breaks.
func _process(_delta: float) -> void:
	if _toughness == null:
		return
	var aside := _toughness.shake_offset()
	_column.offset_left = aside - _vfx.boss_bar_width / 2.0  # tune-ok
	_column.offset_right = aside + _vfx.boss_bar_width / 2.0  # tune-ok


## The white bar under the HP: the shield layers left before the boss is broken (staggered).
func set_layers(left: int, most: int, broken := false) -> void:
	_toughness.visible = most > 0
	_toughness.set_layers(left, most, broken)


## While a move is picked that can target the boss: see UnitStatus.set_match.
func set_match(picking: bool, elements: Array[StringName] = [], multiplier := 1.0, removes := 0) -> void:
	_weaknesses.set_match(picking, elements)
	_class_mark.set_multiplier(multiplier)
	_toughness.set_preview(removes)


## A later phase: its own bar color and the phase's name next to the boss's.
func set_phase(phase_name: String) -> void:
	_name_label.text = _vfx.phase_bar_title.replace("{name}", _title).replace("{phase}", phase_name).to_upper()
	var fill := StyleBoxFlat.new()
	fill.bg_color = _vfx.phase_bar_color
	_bar.add_theme_stylebox_override("fill", fill)


## Hangs the fang mark over the marked hero's head (it replaces an earlier one).
func mark_hero(camera: Camera3D, view: CombatantView) -> void:
	_clear_mark()
	if view == null:
		return
	_mark = BossMarks.Overhead.new()
	_mark.setup(_vfx, camera, view)
	add_child(_mark)


func _clear_mark() -> void:
	if _mark != null:
		_mark.queue_free()
		_mark = null


## Shows the charge warning for `move_name` on `hero_name`; `threshold` is the damage that breaks it.
func show_telegraph(move_name: String, threshold: int, dealt := 0, hero_name := "") -> void:
	_tele_label.text = telegraph_words(_vfx, _title, move_name, hero_name)
	_tele_box.visible = true
	_meter.max_value = maxi(threshold, 1)
	set_meter(dealt)
	if _tele_tween != null:
		_tele_tween.kill()
	_tele_label.modulate = Color.WHITE  # tune-ok
	_tele_tween = create_tween().set_loops()
	_tele_tween.tween_property(_tele_label, "modulate", Color(1.0, 0.55, 0.5), _vfx.telegraph_pulse_time * 0.5).set_trans(Tween.TRANS_SINE)  # tune-ok
	_tele_tween.tween_property(_tele_label, "modulate", Color.WHITE, _vfx.telegraph_pulse_time * 0.5).set_trans(Tween.TRANS_SINE)  # tune-ok


## The warning's line. No `hero_name` = the attack hits everyone.
static func telegraph_words(vfx: VfxConfig, boss: String, move_name: String, hero_name: String) -> String:
	var at := hero_name if not hero_name.is_empty() else vfx.telegraph_everyone
	return vfx.telegraph_text.replace("{boss}", boss).replace("{move}", move_name).replace("{hero}", at)


## 1240 -> "1,240".
static func _grouped(value: int) -> String:
	var out := str(value)
	for at in range(out.length() - 3, 0, -3):  # tune-ok
		out = out.insert(at, ",")
	return out


func set_meter(dealt: int) -> void:
	_meter.value = mini(dealt, int(_meter.max_value))
	_meter_label.text = _vfx.telegraph_meter_text % [_grouped(mini(dealt, int(_meter.max_value))), _grouped(int(_meter.max_value))]


func hide_telegraph() -> void:
	_tele_box.visible = false
	_clear_mark()
	if _tele_tween != null:
		_tele_tween.kill()


func is_telegraph_visible() -> bool:
	return _tele_box.visible


## A short message under the bar (missed attack, stunned boss, BROKEN!), gone after `seconds`.
func notice(text: String, seconds: float, font_size := 0, color := Color(0, 0, 0, 0)) -> void:
	_notice_id += 1
	var id := _notice_id
	_notice.text = text
	_notice.add_theme_font_size_override("font_size", font_size if font_size > 0 else _vfx.notice_font_size)
	_notice.add_theme_color_override("font_color", color if color.a > 0.0 else _vfx.notice_color)
	_notice.visible = true
	_notice.pivot_offset = _notice.size / 2.0  # tune-ok
	_notice.scale = Vector2.ONE * 1.6  # tune-ok
	create_tween().tween_property(_notice, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)  # tune-ok
	await get_tree().create_timer(seconds).timeout
	if id == _notice_id:
		_notice.visible = false


func _place_ticks() -> void:
	for i in _ticks.size():
		var tick := _ticks[i]
		tick.size = Vector2(_vfx.boss_tick_width, _bar.size.y)
		tick.position = Vector2(_bar.size.x * _tick_shares[i] - _vfx.boss_tick_width / 2.0, 0.0)  # tune-ok


func _label(text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color.BLACK)  # tune-ok
	label.add_theme_constant_override("outline_size", 6)  # tune-ok
	return label


func _style(bar: ProgressBar, fill_color: Color, back_color: Color) -> void:
	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_color
	var background := StyleBoxFlat.new()
	background.bg_color = back_color
	bar.add_theme_stylebox_override("fill", fill)
	bar.add_theme_stylebox_override("background", background)

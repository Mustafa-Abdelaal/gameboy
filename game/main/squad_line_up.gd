class_name SquadLineUp
extends Control
## Team select's line-up view: the finished squad stands together in the menu place, each with number, name and
## element under the feet. Each hero can be pressed to swap them. Sizes and times: content/ui/ui_style.tres.

## The hero in front place `at` was pressed.
signal chosen(at: int)
## The highlight moved to another hero.
signal moved

var _place: MenuPlace
var _config := MenuPlaceConfig.get_config()
var _spots: Array[Spot] = []
var _views: Array[HeroView] = []
var _tween: Tween


## One hero's part of the screen: the name block and the gold line, and the press.
class Spot extends Control:
	signal pressed

	var number := ""
	var hero: CharacterData
	var _line := 0.0  # 0 to 1: how much of the gold line shows

	func _init() -> void:
		focus_mode = Control.FOCUS_ALL
		mouse_filter = Control.MOUSE_FILTER_STOP
		focus_entered.connect(_light.bind(1.0))
		focus_exited.connect(_light.bind(0.0))
		UiFx.focus_on_hover(self)

	func show_hero(who: CharacterData) -> void:
		hero = who
		for child in get_children():
			remove_child(child)
			child.queue_free()
		if who == null:
			return
		var style := UiStyle.get_style()
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		row.grow_vertical = Control.GROW_DIRECTION_BEGIN
		for id in who.elements:
			var badge := AttributeBadge.make(id, style.lineup_name_size)
			badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(badge)
		var label := Label.new()
		label.text = "%s  %s" % [number, RosterGrid.short_name(who)]
		label.theme_type_variation = &"TitleLabel"
		label.add_theme_font_size_override("font_size", style.lineup_name_size)
		row.add_child(label)
		add_child(row)
		queue_redraw()

	func _gui_input(event: InputEvent) -> void:
		var click := event as InputEventMouseButton
		if (click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT) \
				or event.is_action_pressed(&"ui_accept"):
			accept_event()
			grab_focus()
			pressed.emit()

	func _light(to: float) -> void:
		var step := func(value: float) -> void:
			_line = value
			queue_redraw()
		if is_inside_tree():
			create_tween().tween_method(step, _line, to, UiStyle.get_style().lineup_line_time)
		else:
			step.call(to)

	## The line sits just over the name, under the feet.
	func _draw() -> void:
		if _line <= 0.0:
			return
		var style := UiStyle.get_style()
		var wide := style.lineup_line_size.x * _line
		var top := size.y - style.lineup_name_size * 2.0  # tune-ok: clear of the name
		draw_rect(Rect2((size.x - wide) / 2.0, top, wide, style.lineup_line_size.y), style.accent)


func _init() -> void:
	name = "SquadLineUp"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false


func setup(place: MenuPlace, count: int) -> void:
	_place = place
	for i in count:
		var spot := Spot.new()
		spot.number = str(i + 1)
		spot.size = UiStyle.get_style().lineup_spot
		spot.pressed.connect(func() -> void: chosen.emit(i))
		spot.focus_entered.connect(func() -> void: moved.emit())
		add_child(spot)
		_spots.append(spot)


func spots() -> Array[Spot]:
	return _spots


## Stands the squad on the places, in order, and shows their names.
func open(squad: Array[CharacterData]) -> void:
	_drop_views()
	for i in _spots.size():
		_spots[i].show_hero(squad[i])
		var view := HeroView.new()
		view.swaps = true  # made beside the game, and no name of its own
		view.place = _place
		view.place_index = i
		view.visible = false
		add_child(view)
		view.show_hero(squad[i])
		_views.append(view)
	visible = true
	modulate.a = 0.0
	_follow()
	_restart_tween()
	_tween.tween_property(self, "modulate:a", 1.0, UiStyle.get_style().lineup_fade) \
			.set_delay(UiStyle.get_style().lineup_wait)


func close() -> void:
	_drop_views()
	_restart_tween()
	visible = false


func _restart_tween() -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween() if is_inside_tree() else null


func _drop_views() -> void:
	for view in _views:
		remove_child(view)
		view.queue_free()
	_views.clear()


func _process(_delta: float) -> void:
	if visible:
		_follow()


## The names stay under the feet while the camera moves.
func _follow() -> void:
	var style := UiStyle.get_style()
	for i in _spots.size():
		var feet := _place.screen_point(_config.places[i])
		_spots[i].position = feet + Vector2(-_spots[i].size.x / 2.0,  # tune-ok
				style.lineup_name_gap + style.lineup_name_size - _spots[i].size.y)
		# Never off the screen: a small window, or a screen shown beside the camera's own window.
		_spots[i].position = _spots[i].position.clamp(Vector2.ZERO, (size - _spots[i].size).max(Vector2.ZERO))

class_name RunSquadPickScreen
extends RunScreen
## Before a run: pick the starting squad from the fixed starting roster (exactly the starting squad size). Random fills it by chance; the last pick is remembered. Then the run starts.

var _profile: MetaProfile
var _size := 0
var _buttons: Dictionary = {}  # character id (text) -> Button
var _count: Label
var _start: Button


func _needs_run() -> bool:
	return false


func _back_scene() -> String:
	return RunSession.DIFFICULTY_SCENE


func _build() -> void:
	_profile = RunSession.get_profile()
	var config := Content.registry.run_config()
	var roster := RosterGrid.offered(Content.registry.meta().starting_roster)
	_size = mini(config.starting_squad_size, roster.size())
	var diff := config.difficulty(RunSession.pending_difficulty)
	_root.add_child(_label("Choose your starting squad (%s run)" % diff.display_name, 48, HORIZONTAL_ALIGNMENT_CENTER))  # tune-ok
	_count = _label("", 32, HORIZONTAL_ALIGNMENT_CENTER)  # tune-ok
	_count.theme_type_variation = &"HeadingLabel"
	_root.add_child(_count)
	var grid := HFlowContainer.new()
	grid.alignment = FlowContainer.ALIGNMENT_CENTER
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 20)  # tune-ok
	grid.add_theme_constant_override("v_separation", 20)  # tune-ok
	_root.add_child(grid)
	for character in roster:
		var id := str(character.id)
		var b := _button(character.display_name, 28, Vector2(260, 130))  # tune-ok
		b.theme_type_variation = &"SlantButtonPick"
		b.toggle_mode = true
		b.name = "Pick_" + id
		b.toggled.connect(_on_toggled.bind(b))
		grid.add_child(b)
		_buttons[id] = b
	for id in _profile.last_squad:
		if _buttons.has(id) and _picked().size() < _size:
			_buttons[id].set_pressed_no_signal(true)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 24)  # tune-ok
	_root.add_child(row)
	var back := _button("Back", 28, Vector2(240, 72))  # tune-ok
	back.pressed.connect(func() -> void: _go(RunSession.DIFFICULTY_SCENE))
	row.add_child(back)
	var random := _button("Random", 28, Vector2(240, 72))  # tune-ok
	random.name = "Random"
	random.pressed.connect(_random)
	row.add_child(random)
	_start = _button("Start run", 32, Vector2(300, 72))  # tune-ok
	_start.name = "Start"
	_start.pressed.connect(_begin)
	row.add_child(_start)
	_update()
	_start.theme_type_variation = &"SlantButtonPick"  # focused while still disabled: a frame, not gold
	_start.grab_focus()
	UiFx.stagger(grid, 0.1)  # tune-ok: look only


func _picked() -> Array[String]:
	var ids: Array[String] = []
	for id in _buttons:
		if _buttons[id].button_pressed:
			ids.append(id)
	return ids


func _on_toggled(on: bool, button: Button) -> void:
	if on and _picked().size() > _size:
		button.set_pressed_no_signal(false)
	_update()


func _update() -> void:
	var n := _picked().size()
	_count.text = "Picked %d of %d" % [n, _size]
	_start.disabled = n != _size


func _random() -> void:
	var ids: Array = _buttons.keys()
	ids.shuffle()
	for id in _buttons:
		_buttons[id].set_pressed_no_signal(ids.find(id) < _size)
	_update()


func _begin() -> void:
	var ids := _picked()
	if ids.size() != _size:
		return
	_profile.last_squad = PackedStringArray(ids)
	RunSession.save_profile()
	RunSession.start(RunSession.pending_difficulty, ids)
	_go(RunSession.MAP_SCENE)

class_name LookPicker
extends Control
## A full-screen overlay to choose one hero's look: the 3D model in that look, its name, left and
## right to change (keys, gamepad or the arrow buttons), Done or Escape to close. Every change is
## saved at once (HeroLooks).

signal closed

const PREVIEW_SIDE := Vector2i(520, 700)

var hero: CharacterData
var _holder: PanelContainer
var _name: Label
var _done: Button


## Adds a picker for `who` on top of `screen` and returns it.
static func open(screen: Control, who: CharacterData) -> LookPicker:
	var picker := LookPicker.new()
	picker.hero = who
	screen.add_child(picker)
	return picker


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()  # also stops clicks reaching the screen behind
	dim.color = Color(0.02, 0.02, 0.05, 0.97)  # tune-ok: look only
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)  # tune-ok
	center.add_child(box)
	var title := Label.new()
	title.text = "%s: choose a look" % hero.display_name
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 36)  # tune-ok
	box.add_child(title)
	_holder = PanelContainer.new()
	_holder.custom_minimum_size = PREVIEW_SIDE
	box.add_child(_holder)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(row)
	var previous := _arrow("<", -1)
	row.add_child(previous)
	_name = Label.new()
	_name.custom_minimum_size.x = 360.0  # tune-ok
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.add_theme_font_size_override("font_size", 28)  # tune-ok
	row.add_child(_name)
	row.add_child(_arrow(">", 1))
	_done = Button.new()
	_done.text = "Done"
	_done.custom_minimum_size = Vector2(240, 64)  # tune-ok
	_done.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_done.pressed.connect(close)
	box.add_child(_done)
	_done.grab_focus()
	_show(HeroLooks.chosen(hero))


func change(step: int) -> void:
	_show(HeroLooks.step_look(hero, step))


func close() -> void:
	closed.emit()
	queue_free()


func look_name() -> String:
	return _name.text


func _arrow(text: String, step: int) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE  # left and right change the look directly
	button.custom_minimum_size = Vector2(80, 64)  # tune-ok
	button.pressed.connect(change.bind(step))
	return button


func _show(skin: SkinData) -> void:
	_name.text = skin.display_name if skin != null else ""
	for child in _holder.get_children():
		child.queue_free()
	var container := SubViewportContainer.new()
	container.stretch = true
	var viewport := SubViewport.new()
	viewport.size = PREVIEW_SIDE
	viewport.transparent_bg = true
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	container.add_child(viewport)
	_holder.add_child(container)  # in the tree first: the stage measures the model
	var stage := PreviewStage.new()
	viewport.add_child(stage)
	stage.setup(skin, false, true)


## Before the screen behind sees anything: the arrows change the look and focus stays on Done.
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_left"):
		change(-1)
	elif event.is_action_pressed("ui_right"):
		change(1)
	elif event.is_action_pressed("ui_cancel"):
		close()
	elif not (event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down")
			or event.is_action_pressed("ui_focus_next") or event.is_action_pressed("ui_focus_prev")):
		return
	get_viewport().set_input_as_handled()

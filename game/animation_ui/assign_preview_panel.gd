class_name AssignPreviewPanel
extends VBoxContainer
## Left column of the assign screen: the character's 3D model (drag to turn, scroll to zoom)
## and the play controls (play/pause, speed, loop). Only shows things; no rules in here.

const VIEW_SIZE := Vector2i(520, 700)
const DRAG_DEGREES_PER_PIXEL := 0.5  # tune-ok
const ZOOM_STEP := 1.1  # tune-ok
const SPEED_MIN := 0.1  # tune-ok
const SPEED_MAX := 2.0  # tune-ok

var stage: PreviewStage
var _holder := PanelContainer.new()
var _play_button := Button.new()
var _speed := HSlider.new()
var _speed_label := Label.new()
var _loop := CheckBox.new()
var _clip_label := Label.new()
var _dragging := false


func _init() -> void:
	_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_holder.custom_minimum_size = Vector2(VIEW_SIZE) * 0.6  # tune-ok
	add_child(_holder)
	_clip_label.text = "No clip playing"
	_clip_label.clip_text = true
	add_child(_clip_label)
	var row := HBoxContainer.new()
	_play_button.text = "Pause"
	_play_button.pressed.connect(_on_play_pressed)
	row.add_child(_play_button)
	_loop.text = "Loop"
	_loop.button_pressed = true
	_loop.toggled.connect(func(on: bool) -> void:
		if stage != null:
			stage.set_loop(on))
	row.add_child(_loop)
	add_child(row)
	var speed_row := HBoxContainer.new()
	var caption := Label.new()
	caption.text = "Speed"
	speed_row.add_child(caption)
	_speed.min_value = SPEED_MIN
	_speed.max_value = SPEED_MAX
	_speed.step = 0.05  # tune-ok
	_speed.value = 1.0
	_speed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_speed.value_changed.connect(_on_speed_changed)
	speed_row.add_child(_speed)
	_speed_label.text = "1.00x"
	speed_row.add_child(_speed_label)
	add_child(speed_row)


## Shows the skin's model. Returns false (and a note) when the skin has no model.
func show_skin(skin: SkinData) -> bool:
	for child in _holder.get_children():
		child.queue_free()
	stage = null
	var container := SubViewportContainer.new()
	container.stretch = true
	container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	container.gui_input.connect(_on_view_input)
	var viewport := SubViewport.new()
	viewport.size = VIEW_SIZE
	viewport.transparent_bg = true
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	container.add_child(viewport)
	_holder.add_child(container)  # in the tree first: the stage measures the model
	var new_stage := PreviewStage.new()
	viewport.add_child(new_stage)
	if new_stage.setup(skin, false, false):
		stage = new_stage
		return true
	container.queue_free()
	var note := Label.new()
	note.text = "No 3D model for this character yet."
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_holder.add_child(note)
	return false


func clip_names() -> Array[StringName]:
	return stage.clip_names() if stage != null else []


## Plays `clip_name` with the current loop and speed settings.
func play(clip_name: String) -> bool:
	if stage == null or not stage.play_clip(clip_name, _loop.button_pressed, _speed.value):
		return false
	_clip_label.text = clip_name
	_play_button.text = "Pause"
	return true


func _on_play_pressed() -> void:
	if stage == null:
		return
	if stage.is_playing():
		stage.pause()
		_play_button.text = "Play"
	else:
		stage.resume()
		_play_button.text = "Pause"


func _on_speed_changed(value: float) -> void:
	_speed_label.text = "%.2fx" % value
	if stage != null:
		stage.set_speed(value)


func _on_view_input(event: InputEvent) -> void:
	if stage == null:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_dragging = mb.pressed
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			stage.zoom_by(ZOOM_STEP)
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			stage.zoom_by(1.0 / ZOOM_STEP)
	elif event is InputEventMouseMotion and _dragging:
		stage.turn_by((event as InputEventMouseMotion).relative.x * DRAG_DEGREES_PER_PIXEL)

class_name HeroView
extends Control
## The highlighted hero shown large in the worn look: a picture at once, the live model once the
## highlight has rested, the name below. Drag with the mouse or push the right stick to turn it.

## The model of `hero` is built and fading in.
signal model_shown(hero: CharacterData)

var models_built := 0
## For tests: take the background-loading way even for a model already in memory.
var load_in_background := false

const FADE_SHADER := preload("res://game/ui/fade_down.gdshader")

## Above 1 the hero stands closer, seen from about the knees up, melting away at the bottom, and slides in.
## Set it before show_hero. The main menu uses it; 1 is the whole body.
var closeness := 1.0

var _config := TeamSelectConfig.get_config()
var _hero: CharacterData
var _skin: SkinData
var _skin_id: StringName
var _rest_left := 0.0
var _pending := {}  # model path -> true, asked for and not collected yet
var _wanted := ""  # the path the current hero waits for
var _model: SubViewportContainer
var _stage: PreviewStage
var _area := Control.new()
var _standin := TextureRect.new()
var _letter := CenterContainer.new()
var _name := Label.new()
var _elements := HBoxContainer.new()
var _note := Label.new()


func _init() -> void:
	custom_minimum_size = _config.view_size
	theme = Theme.new()
	theme.default_font = _config.font
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_area.clip_contents = true
	_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(_area)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_area.add_child(center)
	_standin.custom_minimum_size = Vector2.ONE * _config.standin_side
	_standin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_standin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_standin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(_standin)
	_letter.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_letter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_area.add_child(_letter)
	for label: Label in [_name, _note]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name.add_theme_font_size_override("font_size", _config.view_name_font_size)
	box.add_child(_name)
	_elements.alignment = BoxContainer.ALIGNMENT_CENTER
	_elements.visible = false
	box.add_child(_elements)
	_note.add_theme_font_size_override("font_size", _config.caption_font_size)
	_note.add_theme_color_override("font_color", UiStyle.get_style().text_dim)
	_note.visible = false
	box.add_child(_note)


func hero() -> CharacterData:
	return _hero


func has_model() -> bool:
	return _model != null


## The stage of the live model, or null.
func stage() -> PreviewStage:
	return _stage


## The look being shown: the worn one, or the one show_hero was given.
func shown_look() -> SkinData:
	return _skin


## Shows `who` (null clears) in the worn look, or in `look` to try one on without wearing it.
## The same hero in another look is rebuilt at once.
func show_hero(who: CharacterData, look: SkinData = null) -> void:
	var skin := look
	if skin == null and who != null:
		skin = HeroLooks.chosen(who)
	var skin_id: StringName = skin.id if skin != null else &""
	if who == _hero and skin_id == _skin_id:
		return
	var same_hero := who == _hero
	_hero = who
	_skin = skin
	_skin_id = skin_id
	_wanted = ""  # whatever is still loading is stale now
	_free_model()
	_name.text = who.display_name if who != null else ""
	_show_standin(who)
	_show_elements(who)
	_rest_left = 0.0
	if who == null:
		return
	if same_hero or _config.model_rest_time <= 0.0:
		_start_load()
	else:
		_rest_left = _config.model_rest_time


## A line under the name ("No support move"); empty takes no space.
func set_note(text: String) -> void:
	_note.text = text
	_note.visible = not text.is_empty()


## Element badges under the name; none takes no space.
func _show_elements(who: CharacterData) -> void:
	for child in _elements.get_children():
		_elements.remove_child(child)
		child.queue_free()
	var ids: Array[StringName] = []
	if who != null:
		ids = who.elements
	for id in ids:
		_elements.add_child(AttributeBadge.make(id, _config.view_element_side))
	_elements.visible = not ids.is_empty()


func _process(delta: float) -> void:
	if _rest_left > 0.0:
		_rest_left -= delta
		if _rest_left <= 0.0:
			_start_load()
	_collect_loads()
	if _stage == null:
		return
	for device in Input.get_connected_joypads():
		var push := Input.get_joy_axis(device, JOY_AXIS_RIGHT_X)
		if absf(push) > _config.stick_deadzone:
			_stage.turn_by(push * _config.stick_degrees_per_second * delta)


func _gui_input(event: InputEvent) -> void:
	var drag := event as InputEventMouseMotion
	if drag != null and _stage != null and drag.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_stage.turn_by(drag.relative.x * _config.drag_degrees_per_pixel)
		accept_event()


func _show_standin(who: CharacterData) -> void:
	for child in _letter.get_children():
		_letter.remove_child(child)
		child.queue_free()
	var picture: Texture2D = null
	if who != null:
		picture = CharacterIcon.texture_for(who)
		var splash := _config.splash_path % who.id
		if picture == null and ResourceLoader.exists(splash):
			picture = load(splash) as Texture2D
		if picture == null:
			_letter.add_child(CharacterIcon.make(who, _config.standin_side))
	_standin.texture = picture
	_standin.modulate.a = 1.0
	if closeness > 1.0 and _skin != null and _skin.worn().model_scene != null:
		_standin.modulate.a = 0.0  # the model slides in: a small picture first would only flash


## The highlight has rested: get the model, in the background when it is not in memory.
func _start_load() -> void:
	if _skin == null or _skin.worn().model_scene == null:
		return
	var path := _skin.worn().model_scene.resource_path
	if path.is_empty() or (not load_in_background and ResourceLoader.has_cached(path)):
		_build()
		return
	_wanted = path
	if not _pending.has(path):
		if ResourceLoader.load_threaded_request(path) != OK:
			_wanted = ""
			return
		_pending[path] = true


## Takes every finished load; only the one the current hero waits for is built.
func _collect_loads() -> void:
	for path: String in _pending.keys():
		var status := ResourceLoader.load_threaded_get_status(path)
		if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			ResourceLoader.load_threaded_get(path)
		_pending.erase(path)
		if path == _wanted:
			_wanted = ""
			if status == ResourceLoader.THREAD_LOAD_LOADED:
				_build()


func _build() -> void:
	_free_model()
	var container := SubViewportContainer.new()
	container.stretch = true
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var viewport := SubViewport.new()
	viewport.transparent_bg = true
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	container.add_child(viewport)
	_area.add_child(container)  # in the tree first: the stage measures the model
	var stage_node := PreviewStage.new()
	viewport.add_child(stage_node)
	if not stage_node.setup(_skin, false, false):
		_area.remove_child(container)
		container.queue_free()
		return
	_model = container
	_stage = stage_node
	models_built += 1
	if closeness > 1.0:
		_stand_closer(container, stage_node)
	if is_inside_tree() and _config.model_fade_time > 0.0:
		container.modulate.a = 0.0
		var tween := container.create_tween().set_parallel()
		tween.tween_property(container, "modulate:a", 1.0, _config.model_fade_time)
		tween.tween_property(_standin, "modulate:a", 0.0, _config.model_fade_time)
	else:
		_standin.modulate.a = 0.0
	for child in _letter.get_children():
		_letter.remove_child(child)
		child.queue_free()
	model_shown.emit(_hero)


func _stand_closer(container: SubViewportContainer, stage_node: PreviewStage) -> void:
	var style := UiStyle.get_style()
	stage_node.look_closer(closeness)
	var fade := ShaderMaterial.new()
	fade.shader = FADE_SHADER
	fade.set_shader_parameter("fade_from", style.hero_fade_from)
	container.material = fade
	container.offset_transform_enabled = true
	container.offset_transform_position = Vector2(style.hero_slide, 0.0)
	container.create_tween().set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT).tween_property(
			container, "offset_transform_position", Vector2.ZERO, style.hero_slide_time)


func _free_model() -> void:
	if _model != null:
		_model.get_parent().remove_child(_model)
		_model.queue_free()
		_model = null
		_stage = null

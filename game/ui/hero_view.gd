class_name HeroView
extends Control
## The highlighted hero shown large in the worn look: a picture at once, the live model once the
## highlight has rested, the name below. Drag with the mouse or push the right stick to turn it.

## The model of `hero` is built and fading in.
signal model_shown(hero: CharacterData)

var models_built := 0
## Set before show_hero: the model stands in the menu place behind the screen instead of in a picture of this
## view's own, and the view only loads it and turns it.
var place: MenuPlace
var place_index := 0
var _placed := false
## On: the name and elements stand against the right edge (the main menu, so that they stay off the hero).
var name_right := false:
	set(value):
		name_right = value
		_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if value else HORIZONTAL_ALIGNMENT_CENTER
		_elements.alignment = BoxContainer.ALIGNMENT_END if value else BoxContainer.ALIGNMENT_CENTER
## For tests: take the background-loading way even for a model already in memory.
var load_in_background := false

const FADE_SHADER := preload("res://game/ui/fade_down.gdshader")

## Above 1 the hero stands closer, seen from about the knees up, melting away at the bottom, and slides in.
## Set it before show_hero. The main menu uses it; 1 is the whole body.
var closeness := 1.0
## With closeness: the share of the height left free above the head, and of the width that melts away at both sides.
var headroom := 0.0
var side_fade := 0.0

## On: the hero on show stays until the next one is ready, then the two change places in one short slide.
## No flat picture comes between them, the next model is made beside the game so nothing stutters, and the
## name and elements are left to the screen. Set it before show_hero. Team select uses it.
var swaps := false:
	set(value):
		swaps = value
		_name.visible = not value
## Which way the next change slides: 1 in from the right, -1 in from the left.
var swap_side := 1.0
## On: the same hero in another look flashes white once while the two change places. Needs swaps and closeness
## above 1. The characters page uses it. The player's switch for flashes turns it off too.
var flashes := false

var _config := TeamSelectConfig.get_config()
var _hero: CharacterData
var _skin: SkinData
var _skin_id: StringName
var _rest_left := 0.0
var _pending := {}  # model path -> true, asked for and not collected yet
var _wanted := ""  # the path the current hero waits for
var _model: SubViewportContainer
var _stage: PreviewStage
var _held: SubViewportContainer  # swaps: the hero before this one, on show until this one is ready
var _held_stage: PreviewStage
var _held_key: Array = []
var _leaving: SubViewportContainer  # swaps: sliding out
var _to_make := false  # swaps: the current look still has to be made
var _making := -1  # swaps: the background task, or -1
var _made: Array[Node3D] = []  # what that task made
var _made_skin: SkinData  # as the hero has it: worn() of a look with a base is a new object every time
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
	return _model != null or _placed


## Turns the hero (mouse drag, right stick).
func turn(degrees: float) -> void:
	if place != null:
		place.turn(place_index, degrees)
	elif _stage != null:
		_stage.turn_by(degrees)


## The stage of the live model, or null (also null in the menu place).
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
	if swaps and _model != null:
		_hold()
	_hero = who
	_skin = skin
	_skin_id = skin_id
	_wanted = ""  # whatever is still loading is stale now
	_to_make = false
	_free_model()
	_name.text = who.display_name if who != null else ""
	_placed = false
	if place != null and _stands_already():
		return
	if swaps and _take_back([who, skin_id]):
		return
	_show_standin(who)
	_show_elements(who)
	_rest_left = 0.0
	if who == null:
		_drop_held()
		if place != null:
			place.clear(place_index)
		return
	var rest := _config.swap_rest_time if swaps else _config.model_rest_time
	if same_hero or rest <= 0.0:
		_start_load()
	else:
		_rest_left = rest


## What the place knows this hero in this look by.
func _place_key() -> String:
	return "%s/%s" % [_hero.id if _hero != null else &"", _skin_id]


## In the menu place: the hero asked for stands there already, so there is nothing to make.
func _stands_already() -> bool:
	if _hero == null or not place.holds(place_index, _place_key()):
		return false
	_placed = true
	_rest_left = 0.0
	_show_elements(_hero)
	_standin.texture = null
	_clear_letter()
	model_shown.emit(_hero)
	return true


func _clear_letter() -> void:
	for child in _letter.get_children():
		_letter.remove_child(child)
		child.queue_free()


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
	_elements.visible = not ids.is_empty() and not swaps


func _process(delta: float) -> void:
	if _rest_left > 0.0:
		_rest_left -= delta
		if _rest_left <= 0.0:
			_start_load()
	_collect_loads()
	_collect_made()
	if not has_model():
		return
	for device in Input.get_connected_joypads():
		var push := Input.get_joy_axis(device, JOY_AXIS_RIGHT_X)
		if absf(push) > _config.stick_deadzone:
			turn(push * _config.stick_degrees_per_second * delta)


func _gui_input(event: InputEvent) -> void:
	var drag := event as InputEventMouseMotion
	if drag != null and has_model() and drag.button_mask & MOUSE_BUTTON_MASK_LEFT:
		turn(drag.relative.x * _config.drag_degrees_per_pixel)
		accept_event()


func _show_standin(who: CharacterData) -> void:
	_clear_letter()
	var picture: Texture2D = null
	# In the menu place the hero before stays until the next is ready; only one without a model gets a picture.
	var modelled := place != null and _skin != null and _skin.worn().model_scene != null
	if who != null and not modelled:
		picture = CharacterIcon.texture_for(who)
		var splash := _config.splash_path % who.id
		if picture == null and ResourceLoader.exists(splash):
			picture = load(splash) as Texture2D
		if picture == null:
			_letter.add_child(CharacterIcon.make(who, _config.standin_side))
	_standin.texture = picture
	_standin.modulate.a = 1.0
	_letter.visible = _held == null
	if _held != null or (closeness > 1.0 or swaps) and _skin != null and _skin.worn().model_scene != null:
		_standin.modulate.a = 0.0  # the model slides in: a small picture first would only flash


## The highlight has rested: get the model, in the background when it is not in memory.
func _start_load() -> void:
	if _skin == null or _skin.worn().model_scene == null:
		if place != null:
			place.clear(place_index)
		_drop_held()  # a hero without a model: only now, so running past one never empties the stage
		_letter.visible = true
		_standin.modulate.a = 1.0
		return
	var path := _skin.worn().model_scene.resource_path
	if path.is_empty() or (not load_in_background and ResourceLoader.has_cached(path)):
		_loaded()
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
				_loaded()


## The model's file is in memory.
func _loaded() -> void:
	if swaps:
		_to_make = true
	else:
		_build()


## swaps: makes the model in the background, one at a time, and puts it on show when it is still wanted.
func _collect_made() -> void:
	if _making >= 0:
		if not WorkerThreadPool.is_task_completed(_making):
			return
		var model := _finish_making()
		if _to_make and _made_skin == _skin:
			_to_make = false
			_build(model)
		elif model != null:
			model.free()
	if _to_make:
		_made_skin = _skin
		_made = []
		_making = WorkerThreadPool.add_task(_make.bind(_skin.worn(), _made), true, "hero model")


static func _make(skin: SkinData, into: Array[Node3D]) -> void:
	into.append(PreviewStage.prepare(skin))


func _finish_making() -> Node3D:
	WorkerThreadPool.wait_for_task_completion(_making)
	_making = -1
	return _made.pop_back() as Node3D


## The task shares ToonLook's stores with the next screen, so it must be over before this one goes.
func _exit_tree() -> void:
	if _making < 0:
		return
	while not WorkerThreadPool.is_task_completed(_making):
		RenderingServer.force_sync()  # the task may be waiting for an answer from this thread
		OS.delay_msec(1)
	var model := _finish_making()
	if model != null:
		model.free()


func _build(prepared: Node3D = null) -> void:
	_free_model()
	if place != null:
		var model := prepared if prepared != null else PreviewStage.prepare(_skin.worn())
		if model == null:
			return
		place.put(place_index, model, _skin.worn(), _place_key())
		_placed = true
		models_built += 1
		model_shown.emit(_hero)
		return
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
	if not stage_node.setup(_skin, false, false, prepared):
		_area.remove_child(container)
		container.queue_free()
		_drop_held()
		return
	_model = container
	_stage = stage_node
	models_built += 1
	if closeness > 1.0:
		_stand_closer(container, stage_node)
	if _held != null:
		_swap_in(container)
	elif is_inside_tree() and _config.model_fade_time > 0.0:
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
	stage_node.look_closer(closeness, headroom)
	var fade := ShaderMaterial.new()
	fade.shader = FADE_SHADER
	fade.set_shader_parameter("fade_from", style.hero_fade_from)
	fade.set_shader_parameter("side_fade", side_fade)
	container.material = fade
	if _held != null:
		return  # _swap_in moves it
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


## swaps: keeps the model on show while the next one is made.
func _hold() -> void:
	_drop_held()
	_held = _model
	_held_stage = _stage
	_held_key = [_hero, _skin_id]
	_model = null
	_stage = null


## swaps: back on the hero that is still on show, so there is nothing to make.
func _take_back(key: Array) -> bool:
	if _held == null or _held_key != key:
		return false
	_model = _held
	_stage = _held_stage
	_held = null
	_held_stage = null
	_rest_left = 0.0
	return true


func _drop_held() -> void:
	if _held != null:
		_held.queue_free()
	_held = null
	_held_stage = null


## Lights the figure up: white at once, held a moment, then it falls back to its colours.
func _flash(container: SubViewportContainer) -> void:
	var fade := container.material as ShaderMaterial
	if fade == null:
		return
	var light := func(share: float) -> void: fade.set_shader_parameter("flash", share)
	container.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN).tween_method(
			light, _config.look_flash, 0.0, _config.look_flash_time)


func _swap_in(container: SubViewportContainer) -> void:
	if is_instance_valid(_leaving):
		_leaving.queue_free()
	_leaving = _held
	var lit: bool = flashes and SaveStore.flashes_on() and not _held_key.is_empty() and _held_key[0] == _hero
	if lit:
		_flash(_leaving)
		_flash(container)
	_held = null
	_held_stage = null
	var way := Vector2(_config.swap_slide * swap_side, 0.0)
	container.modulate.a = 1.0 if lit else 0.0  # two half-clear white figures would look grey, not lit
	container.offset_transform_enabled = true
	container.offset_transform_position = way
	_leaving.offset_transform_enabled = true
	var time := _config.swap_time
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(container, "modulate:a", 1.0, time)
	tween.tween_property(container, "offset_transform_position", Vector2.ZERO, time)
	tween.tween_property(_leaving, "modulate:a", 0.0, time)
	tween.tween_property(_leaving, "offset_transform_position", -way, time)
	tween.chain().tween_callback(_leaving.queue_free)

class_name UiDrift
extends CanvasLayer
## The change between the screens that stand in the menu place (UiNav.PLACE_SCREENS): the old screen fades and
## slides out, the scene is changed, and the new one brings its pieces in (arrive) while the camera moves.
## Nothing covers the picture. One lives on the root window and is reused. Times: UiStyle, group "Drift".

enum Phase { IDLE, OUT, CHANGING, IN }

const NODE_NAME := "UiDrift"
const TIMES_ARG := "--frame-times"  # for films: print the longest frame of each change

var longest_frame := 0.0  # seconds, of the last change
var _phase := Phase.IDLE
var _passed := 0.0
var _old: Control
var _old_id := 0
var _action := Callable()
var _back := false
var _path := ""
var _last_usec := 0
var _block := Control.new()


## Fades `old` out, calls `action` (which changes the scene) and watches the new screen arrive. Asked again
## before the old screen is out: the newest action wins. Asked while the scene changes: it goes next.
static func run(tree: SceneTree, old: Control, action: Callable, back := false) -> UiDrift:
	var drift := tree.root.get_node_or_null(NODE_NAME) as UiDrift
	if drift == null:
		drift = UiDrift.new()
		drift.name = NODE_NAME
		tree.root.add_child(drift)
	drift._start(old, action, back)
	return drift


## Lets a running change go, for the wipe to take over.
static func cancel(tree: SceneTree) -> void:
	var drift := tree.root.get_node_or_null(NODE_NAME) as UiDrift
	if drift != null:
		drift._stop()


## A screen's pieces come in: the title and the list, then the side columns, then the key hints.
static func arrive(first: Array, sides: Array, hints: Array, from: Vector2) -> void:
	var style := UiStyle.get_style()
	UiFx.enter(first, from, style.drift_list_delay, style.drift_step, style.drift_enter_time)
	UiFx.enter(sides, from, style.drift_side_delay, style.drift_step, style.drift_enter_time)
	UiFx.enter(hints, Vector2.ZERO, style.drift_hint_delay, style.drift_step, style.drift_enter_time)


## The mouse is blocked: from the start until the scene is changed.
func is_blocking() -> bool:
	return _phase == Phase.OUT or _phase == Phase.CHANGING


func _init() -> void:
	layer = 99  # tune-ok: above every screen, under the wipe
	process_mode = Node.PROCESS_MODE_ALWAYS
	_block.set_anchors_preset(Control.PRESET_FULL_RECT)
	_block.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_block)
	set_process(false)


func _start(old: Control, action: Callable, back: bool) -> void:
	_action = action
	if _phase == Phase.OUT or _phase == Phase.CHANGING:
		_back = back  # the newest request wins
		return
	_begin(old, back)


func _begin(old: Control, back: bool) -> void:
	_old = old
	_old_id = old.get_instance_id()
	_back = back
	_passed = 0.0
	longest_frame = 0.0
	_last_usec = Time.get_ticks_usec()
	_phase = Phase.OUT
	_block.mouse_filter = Control.MOUSE_FILTER_STOP
	old.offset_transform_enabled = true
	old.offset_transform_visual_only = true
	set_process(true)
	AudioHub.play(get_tree(), &"ui_back" if back else &"ui_screen")
	AudioHub.get_hub(get_tree()).dip_music(true)


func _stop() -> void:
	if _phase == Phase.OUT and is_instance_valid(_old):
		_old.modulate.a = 1.0
		_old.offset_transform_position = Vector2.ZERO
	_phase = Phase.IDLE
	_action = Callable()
	_block.mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)


func _process(delta: float) -> void:
	var style := UiStyle.get_style()
	var now := Time.get_ticks_usec()
	longest_frame = maxf(longest_frame, (now - _last_usec) / 1000000.0)  # tune-ok: microseconds
	_last_usec = now
	var step := minf(delta, style.wipe_max_step)  # a slow frame must not skip the movement
	match _phase:
		Phase.OUT:
			_passed += step
			var share := minf(_passed / style.drift_out_time, 1.0)
			if is_instance_valid(_old):
				var way := style.drift_slide if _back else -style.drift_slide
				_old.modulate.a = 1.0 - share
				_old.offset_transform_position = Vector2(way * share * share, 0.0)
			if share >= 1.0:
				_change()
		Phase.CHANGING:
			var current := get_tree().current_scene
			if current != null and current.get_instance_id() != _old_id:
				_passed = 0.0
				_phase = Phase.IN
				AudioHub.get_hub(get_tree()).dip_music(false)
				_block.mouse_filter = Control.MOUSE_FILTER_IGNORE
				if _action.is_valid():  # asked for while the scene changed
					_begin(current as Control, _back)
		Phase.IN:
			_passed += step
			if _passed >= style.drift_hint_delay + style.drift_enter_time:
				_phase = Phase.IDLE
				set_process(false)
				if TIMES_ARG in OS.get_cmdline_user_args():
					print("UiDrift: longest frame %.3f s" % longest_frame)


func _change() -> void:
	_phase = Phase.CHANGING
	var action := _action
	_action = Callable()
	var place := MenuPlace.get_place(get_tree())
	if _back:
		place.next_time = MenuPlaceConfig.get_config().back_time
	if action.is_valid():
		action.call()

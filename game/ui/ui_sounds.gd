class_name UiSounds
extends Node
## The one focus helper, one node under the tree root for every screen: the keyboard and the gamepad get
## the small tick the mouse always had when a direction key moves the highlight (highlights a screen sets
## by itself stay silent), and a highlight that got lost comes back on the next press. Starts with listen().

const MOVES: Array[StringName] = [&"ui_up", &"ui_down", &"ui_left", &"ui_right", &"ui_focus_next", &"ui_focus_prev"]
const NODE_NAME := "UiSounds"

static var _one: UiSounds

var _moved_on_frame := -1
var _last: Control  # the last control that had the focus


static func listen(screen: Node) -> void:
	if is_instance_valid(_one) or not screen.is_inside_tree():
		return
	_one = UiSounds.new()
	_one.name = NODE_NAME
	screen.get_tree().root.add_child.call_deferred(_one)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_viewport().gui_focus_changed.connect(_on_focus_changed)
	_last = get_viewport().gui_get_focus_owner()


func _input(event: InputEvent) -> void:
	var moved := MOVES.any(func(move: StringName) -> bool: return event.is_action_pressed(move, true))
	if moved:
		_moved_on_frame = Engine.get_process_frames()
	if (moved or event.is_action_pressed(&"ui_accept")) and _give_back():
		get_viewport().set_input_as_handled()


## Nothing has the focus and the last control that did is still on screen: it gets it again. In a battle
## the last one is gone or hidden, so the direction keys stay the target pick's.
func _give_back() -> bool:
	if get_viewport().gui_get_focus_owner() != null or not is_instance_valid(_last):
		return false
	if not _last.is_inside_tree() or not _last.is_visible_in_tree() or _last.focus_mode == Control.FOCUS_NONE:
		return false
	_last.grab_focus()
	AudioHub.play(get_tree(), &"ui_hover")
	return true


func _on_focus_changed(control: Control) -> void:
	_last = control
	if _moved_on_frame == Engine.get_process_frames():
		AudioHub.play(get_tree(), &"ui_hover")

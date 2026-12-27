class_name UiSounds
extends Node
## Gives the keyboard and the gamepad the small tick the mouse always had: when a direction key moves the
## highlight. Highlights a screen sets by itself stay silent. A screen joins in with listen().

const MOVES: Array[StringName] = [&"ui_up", &"ui_down", &"ui_left", &"ui_right", &"ui_focus_next", &"ui_focus_prev"]
const NODE_NAME := "UiSounds"

var _moved_on_frame := -1


static func listen(screen: Node) -> void:
	if screen.has_node(NODE_NAME):
		return
	var sounds := UiSounds.new()
	sounds.name = NODE_NAME
	screen.add_child(sounds)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_viewport().gui_focus_changed.connect(_on_focus_changed)


func _input(event: InputEvent) -> void:
	for move in MOVES:
		if event.is_action_pressed(move, true):
			_moved_on_frame = Engine.get_process_frames()
			return


func _on_focus_changed(control: Control) -> void:
	if _moved_on_frame == Engine.get_process_frames() and get_parent().is_ancestor_of(control):
		AudioHub.play(get_tree(), &"ui_hover")

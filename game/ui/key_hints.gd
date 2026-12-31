class_name KeyHints
extends HBoxContainer
## Key hints, each key in a small cap with its word, following the device last used: keyboard and mouse, or
## gamepad. In a text, three or more spaces part the groups; inside a group two spaces part the pieces: the
## last piece is the word, the ones before it are keys ("Q  E  heroes or weapons" = two keys, one word).

@export var keyboard_text: String
@export var gamepad_text: String
## The text on screen now: the one for the device in use.
var text: String:
	get:
		return gamepad_text if _on_pad else keyboard_text

const STICK_DEADZONE := 0.5  # not gameplay: a resting stick must not switch the text

var _on_pad := false


func _ready() -> void:
	add_theme_constant_override("separation", UiStyle.get_style().hint_gap)
	_on_pad = not Input.get_connected_joypads().is_empty()
	_build()


## A centred hint line with these texts, to add to a screen.
static func centred(keyboard: String, gamepad: String) -> KeyHints:
	var hints := KeyHints.new()
	hints.name = "KeyHints"
	hints.keyboard_text = keyboard
	hints.gamepad_text = gamepad
	hints.alignment = BoxContainer.ALIGNMENT_CENTER
	return hints


## Other hints from now on (another tab), for the device in use.
func show_texts(keyboard: String, gamepad: String) -> void:
	keyboard_text = keyboard
	gamepad_text = gamepad
	_build()


## The groups of a hint text: each is its keys followed by its word.
static func groups(text: String) -> Array[PackedStringArray]:
	var apart := RegEx.create_from_string(" {3,}")
	var out: Array[PackedStringArray] = []
	for group in apart.sub(text.strip_edges(), "\n", true).split("\n", false):
		out.append(group.split("  ", false))
	return out


func _input(event: InputEvent) -> void:
	var motion := event as InputEventJoypadMotion
	if event is InputEventJoypadButton or (motion != null and absf(motion.axis_value) > STICK_DEADZONE):
		_use(true)
	elif event is InputEventKey or event is InputEventMouseButton:
		_use(false)


func _use(pad: bool) -> void:
	if pad != _on_pad:
		_on_pad = pad
		_build()


func _build() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var style := UiStyle.get_style()
	var hud := Content.registry.presentation().hud
	for group in groups(gamepad_text if _on_pad else keyboard_text):
		var pair := HBoxContainer.new()
		pair.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for i in group.size():
			var piece: Label
			if i < group.size() - 1:
				piece = KeyCap.make(hud, group[i].strip_edges())
			else:
				piece = Label.new()
				piece.text = group[i].strip_edges()
				piece.add_theme_color_override("font_color", style.text_dim)
			piece.add_theme_font_size_override("font_size", style.hint_size)
			piece.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			pair.add_child(piece)
		add_child(pair)

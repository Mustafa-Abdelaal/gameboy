class_name CompactHud
extends Node
## The battle display's compact mode, for a window under hud.compact_window_height pixels high: every
## control in HIDE_GROUP goes clear (key strip, move target line, action values, subtitle speaker) and
## text under hud.compact_min_font_size is drawn at that size. It follows the window both ways, and also
## catches pieces built or restyled later. Nothing is scaled up: five hero cards would no longer fit.

const HIDE_GROUP := &"hud_compact_hides"
const WATCHED := &"compact_watched"
const FULL_SIZE := &"compact_full_size"  # the size the piece's own code asked for
const SET_SIZE := &"compact_set_size"  # the size written here last

var on := false
var _hud: HudConfig
var _root: Node


func setup(hud: HudConfig, root: Node) -> void:
	_hud = hud
	_root = root
	name = "CompactHud"


func _ready() -> void:
	get_tree().node_added.connect(_on_node_added)
	get_window().size_changed.connect(refresh)
	refresh()


func _exit_tree() -> void:
	HudKit.compact = false


func refresh() -> void:
	on = get_window().size.y < _hud.compact_window_height
	HudKit.compact = on
	for node in _root.find_children("*", "Control", true, false):
		_apply(node as Control)


func _on_node_added(node: Node) -> void:
	if node is Control and _root.is_ancestor_of(node):
		_apply(node as Control)


func _apply(control: Control) -> void:
	if control.is_in_group(HIDE_GROUP):
		control.modulate.a = 0.0 if on else 1.0
	if control is Label:
		if not control.has_meta(WATCHED):
			control.set_meta(WATCHED, true)
			control.theme_changed.connect(_resize.bind(control))
		_resize(control as Label)
	control.queue_redraw()


func _resize(label: Label) -> void:
	if label.clip_text:
		return  # already fitted to its width (HudKit.fit): bigger would cut it off
	var now := label.get_theme_font_size("font_size")
	if not label.has_meta(SET_SIZE) or int(label.get_meta(SET_SIZE)) != now:
		label.set_meta(FULL_SIZE, now)
	var full: int = label.get_meta(FULL_SIZE)
	var wanted := maxi(full, _hud.compact_min_font_size) if on else full
	if wanted != now:
		label.set_meta(SET_SIZE, wanted)
		label.add_theme_font_size_override("font_size", wanted)

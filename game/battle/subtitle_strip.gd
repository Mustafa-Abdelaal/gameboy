class_name SubtitleStrip
extends Control
## The subtitle at the bottom centre of the battle: speaker name above the line, shown while the voice
## line sounds. It sits beside the HUD, not in it, so it stays up when an ultimate hides the HUD.
## Look and timing come from HudConfig, words from SubtitleMap.

var _config: HudConfig
var _map: SubtitleMap
var _hud: Control
var _hub: AudioHub
var _box: VBoxContainer
var _speaker: Label
var _line: Label
var _path := ""  # the voice file playing at the last look


func setup(config: HudConfig, map: SubtitleMap, hud: Control, hub: AudioHub) -> void:
	_config = config
	_map = map
	_hud = hud
	_hub = hub
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS  # the voice keeps playing through a pause
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_box = VBoxContainer.new()
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_box.offset_left = -config.subtitle_width / 2.0  # tune-ok
	_box.offset_right = config.subtitle_width / 2.0  # tune-ok
	add_child(_box)
	_speaker = _make_label(config.subtitle_speaker_font_size)
	_speaker.add_to_group(CompactHud.HIDE_GROUP)
	_line = _make_label(config.subtitle_font_size)
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_box.modulate.a = 0.0


func _make_label(size: int) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", maxi(size, _config.min_font_size))
	label.add_theme_color_override("font_color", _config.text_color)
	label.add_theme_color_override("font_shadow_color", _config.subtitle_shadow_color)
	label.add_theme_constant_override("shadow_offset_x", _config.subtitle_shadow_offset.x)
	label.add_theme_constant_override("shadow_offset_y", _config.subtitle_shadow_offset.y)
	label.add_theme_constant_override("shadow_outline_size", _config.subtitle_shadow_size)
	_box.add_child(label)
	return label


## Shows the words of one voice file. Nothing for a wordless sound or with subtitles switched off.
func show_line(key: StringName, path: String) -> bool:
	var text := _map.line(key, path) if _map != null else ""
	if text.is_empty() or not SaveStore.subtitles_on():
		return false
	var entry := _map.entry(key)
	_speaker.text = entry.speaker
	_speaker.add_theme_color_override("font_color", entry.color)
	_line.text = text
	return true


## True once a line with a breath or silence after its words has been up long enough. Only an entry that says so, in its
## metadata `shown_seconds` (file name -> seconds of the sound), ends early; every other line stays as long as its sound.
func _is_over(path: String) -> bool:
	var entry := _map.entry(_hub.voice_key())
	var shown: Dictionary = entry.get_meta(&"shown_seconds", {}) if entry != null else {}
	return _hub.voice_seconds() >= float(shown.get(path.get_file().get_basename(), INF))


func _process(delta: float) -> void:
	var path := _hub.voice_path() if _hub != null else ""
	if path != _path:
		_path = path
		if not path.is_empty() and not show_line(_hub.voice_key(), path):
			_box.modulate.a = 0.0  # a wordless sound cut the line off
			_line.text = ""
	var wanted := 1.0 if not path.is_empty() and not _line.text.is_empty() and not _is_over(path) else 0.0
	var time := _config.subtitle_fade_in if wanted > 0.0 else _config.subtitle_fade_out
	_box.modulate.a = move_toward(_box.modulate.a, wanted, delta / maxf(time, 0.001))  # tune-ok
	var bar := _hud != null and _hud.is_visible_in_tree()
	var bottom := _config.subtitle_bottom if bar else _config.subtitle_bottom_hud_hidden  # low during a move: it must not lie over a face
	_box.offset_bottom = -bottom
	_box.offset_top = -bottom
	# while the buttons show, the line is narrower and ends left of the Swap button
	var right := _config.subtitle_width / 2.0  # tune-ok
	var left := -right
	if bar:
		right = minf(_config.subtitle_bar_width / 2.0, size.x / 2.0 - _config.subtitle_bar_right_margin)  # tune-ok
		left = right - _config.subtitle_bar_width
	_box.offset_left = left
	_box.offset_right = right

class_name PauseSquad
extends Control
## Right of the pause menu: which wave it is, and the four heroes with their health. A fallen hero is grey.
## Sizes and times: content/options/options.tres.

const GREY := "shader_type canvas_item;\nuniform float bright;\nvoid fragment() {\n\tvec4 c = texture(TEXTURE, UV) * COLOR;\n\tCOLOR = vec4(vec3(dot(c.rgb, vec3(0.3, 0.59, 0.11))) * bright, c.a);\n}"

var wave_label: Label
var columns: Array[VBoxContainer] = []


func _init() -> void:
	name = "Squad"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## `heroes` = the Combatants of the front row; `wave` = the words, or nothing.
func show_squad(heroes: Array, wave: String) -> void:
	var style := UiStyle.get_style()
	var config := Content.registry.options()
	for child in get_children():
		remove_child(child)
		child.queue_free()
	columns.clear()
	wave_label = null
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	offset_left = style.dialog_side_width
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var rows := VBoxContainer.new()
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_theme_constant_override("separation", config.hero_gap)
	center.add_child(rows)
	var coming: Array = []
	if not wave.is_empty():
		wave_label = _label(wave, config.wave_size, style.accent)
		wave_label.theme_type_variation = &"TitleLabel"
		rows.add_child(wave_label)
		coming.append(wave_label)
	var line := HBoxContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_constant_override("separation", config.hero_gap)
	rows.add_child(line)
	for unit: Combatant in heroes:
		var column := _column(unit, style, config)
		line.add_child(column)
		columns.append(column)
		coming.append(column)
	if is_inside_tree():
		UiFx.enter(coming, Vector2(config.squad_slide, 0.0), config.squad_delay, config.squad_step)


func _column(unit: Combatant, style: UiStyle, config: OptionsConfig) -> VBoxContainer:
	var down := unit.hp <= 0
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var icon := CharacterIcon.make(unit.data as CharacterData, config.portrait_size)
	icon.name = "Portrait"
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if down:
		var shader := Shader.new()
		shader.code = GREY
		var grey := ShaderMaterial.new()
		grey.shader = shader
		grey.set_shader_parameter(&"bright", config.fallen_brightness)
		icon.material = grey
		icon.use_parent_material = false
	column.add_child(icon)
	var words := style.text_dim if down else style.text_main
	column.add_child(_label(unit.display_name, config.hero_name_size, words))
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.custom_minimum_size = Vector2(config.portrait_size, config.hp_bar_height)
	bar.max_value = maxi(unit.max_hp, 1)
	bar.value = maxi(unit.hp, 0)
	var back := StyleBoxFlat.new()
	back.bg_color = config.line_color
	var fill := StyleBoxFlat.new()
	fill.bg_color = style.success
	bar.add_theme_stylebox_override("background", back)
	bar.add_theme_stylebox_override("fill", fill)
	column.add_child(bar)
	column.add_child(_label("Fallen" if down else "%d / %d" % [unit.hp, unit.max_hp], config.hero_name_size, words))
	return column


static func _label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label

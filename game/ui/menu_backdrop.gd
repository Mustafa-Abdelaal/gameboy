class_name MenuBackdrop
extends Control
## The background of every menu screen: a dark sky with drifting leaning bands, a soft light and slowly
## rising light motes. A screen may color it with set_tint() and push it with nudge() when the highlight
## moves. Colors, count and speed come from UiStyle.

const SKY_SHADER := preload("res://game/ui/menu_backdrop.gdshader")

var _motes: Array[Dictionary] = []
var _sky := ColorRect.new()
var _material := ShaderMaterial.new()
var _tint_tween: Tween
var _push := 0.0
var _push_goal := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var style := UiStyle.get_style()
	_material.shader = SKY_SHADER
	for pair: Array in [["top_color", style.bg_top], ["bottom_color", style.bg_bottom], ["tint_color", style.backdrop_tint],
			["slant", style.slant], ["glow_at", style.glow_at], ["glow_strength", style.glow_strength],
			["glow_tightness", style.glow_tightness], ["band_strength", style.band_strength], ["band_speed", style.band_speed]]:
		_material.set_shader_parameter(pair[0], pair[1])
	_sky.material = _material
	_sky.show_behind_parent = true  # the motes are drawn over it
	_sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_sky)
	_sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for i in style.mote_count:
		_motes.append({"p": Vector2(randf(), randf()), "r": randf_range(1.5, 4.0), "s": randf_range(0.4, 1.0), "ph": randf() * TAU})  # tune-ok: look only
	resized.connect(_fit)
	_fit()


## The light and the bands slowly take this color.
func set_tint(color: Color) -> void:
	if _tint_tween != null:
		_tint_tween.kill()
	_tint_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tint_tween.tween_property(_material, "shader_parameter/tint_color", color, UiStyle.get_style().tint_time)


## The bands and motes give a little in one direction (-1 or 1).
func nudge(direction: float) -> void:
	_push_goal += direction * UiStyle.get_style().nudge_size


func _fit() -> void:
	_material.set_shader_parameter("aspect", size.x / maxf(size.y, 1.0))
	queue_redraw()


func _process(delta: float) -> void:
	var style := UiStyle.get_style()
	var before := _push
	_push = lerpf(_push, _push_goal, 1.0 - exp(-delta / style.nudge_time))
	_material.set_shader_parameter("push", _push)
	var h := maxf(size.y, 1.0)
	for m in _motes:
		var p: Vector2 = m["p"]
		p.y -= style.mote_speed * m["s"] * delta / h + (_push - before) * m["s"]
		if p.y < -0.02:  # tune-ok: look only
			p = Vector2(randf(), 1.02)
		m["p"] = p
	queue_redraw()


func _draw() -> void:
	var style := UiStyle.get_style()
	var t := Time.get_ticks_msec() / 1000.0
	for m in _motes:
		var p: Vector2 = m["p"]
		var c := style.mote_color
		c.a *= 0.6 + 0.4 * sin(t * m["s"] + m["ph"])  # tune-ok: look only
		draw_circle(Vector2(p.x * size.x, p.y * size.y), m["r"], c)

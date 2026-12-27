class_name TotalCounter
extends RefCounted
## The move's total damage at the right edge: "TOTAL DAMAGE" over a big number with a gold streak under it. It
## dresses the battle's total label and slides it out to the right when the move is over. Values: HudConfig.

const TWEEN := &"total_tween"
const HOME := &"total_home"


static func dress(label: Label, hud: HudConfig) -> void:
	label.add_theme_font_override("font", hud.theme.default_font)
	label.add_theme_font_size_override("font_size", hud.total_font_size)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var caption := HudKit.label(hud, hud.total_caption, hud.total_caption_font_size)
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	caption.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	caption.offset_top = -hud.total_caption_lift
	caption.offset_bottom = 0.0
	label.add_child(caption)
	var fade := Gradient.new()
	fade.set_color(0, Color(hud.total_streak_color, 0.0))
	fade.set_color(1, hud.total_streak_color)
	var picture := GradientTexture2D.new()
	picture.gradient = fade
	var streak := TextureRect.new()
	streak.texture = picture
	streak.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	streak.mouse_filter = Control.MOUSE_FILTER_IGNORE
	streak.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	streak.offset_top = -hud.total_streak_height
	streak.offset_bottom = 0.0
	streak.show_behind_parent = true
	label.add_child(streak)


## Puts the label back in its place, fully shown.
static func present(label: Label, total: int) -> void:
	_settle(label)
	label.text = str(total)
	label.visible = true


static func leave(label: Label, hud: HudConfig) -> void:
	if not label.visible:
		return
	_settle(label)
	label.set_meta(HOME, label.position.x)
	var tween := label.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.tween_property(label, "position:x", label.position.x + hud.total_slide, hud.total_slide_time)
	tween.tween_property(label, "modulate:a", 0.0, hud.total_slide_time)
	tween.chain().tween_callback(label.hide)
	label.set_meta(TWEEN, tween)


static func _settle(label: Label) -> void:
	if label.has_meta(TWEEN):
		(label.get_meta(TWEEN) as Tween).kill()
		label.remove_meta(TWEEN)
	if label.has_meta(HOME):
		label.position.x = label.get_meta(HOME)
		label.remove_meta(HOME)
	label.modulate.a = 1.0  # tune-ok

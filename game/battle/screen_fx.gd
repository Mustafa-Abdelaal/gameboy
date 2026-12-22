class_name ScreenFx
extends Node
## Plays one ScreenFxLook over the whole battle picture: a red/green/blue colour split of everything
## drawn so far, and a full-screen white-out. Appears when it enters the tree and removes its layers
## when it leaves (FxSchedulePlayer removes the scene after its time). Runs on game time, so slow motion
## and pause apply. Presentation only.
##
## Safety rule (photosensitivity): the white-out is a big flash, so FlashLimiter must allow it. When the
## player has screen flashes off, or the limiter says no, the white-out shows at the soft strength.

const SPLIT_SHADER := preload("res://game/battle/screen_split.gdshader")
## Canvas layer numbers: the split sits over the world and the HUD (1) and under the ultimate's own overlays (4 to 7);
## the white-out is over everything.
const SPLIT_LAYER := 3  # tune-ok
const WHITE_LAYER := 9  # tune-ok

@export var look: ScreenFxLook

var _t := 0.0
var _split_rect: ColorRect
var _split_material: ShaderMaterial
var _white_rect: ColorRect
var _white_strength := 1.0
var _white_asked := false
var _white_open := false


func _ready() -> void:
	if look == null:
		queue_free()
		return
	if look.has_split():
		_split_material = ShaderMaterial.new()
		_split_material.shader = SPLIT_SHADER
		var a := deg_to_rad(look.split_angle_degrees)
		_split_material.set_shader_parameter("direction", Vector2(cos(a), -sin(a)))
		_split_material.set_shader_parameter("centre", look.split_centre)
		_split_material.set_shader_parameter("radial", look.split_radial)
		_split_material.set_shader_parameter("edge", look.split_edge)
		_split_rect = _make_rect(SPLIT_LAYER)
		_split_rect.material = _split_material
		_split_rect.visible = false
	if look.has_white():
		_white_rect = _make_rect(WHITE_LAYER)
		_white_rect.color = Color(look.white_color, 0.0)
	_apply()


func _make_rect(layer_index: int) -> ColorRect:
	var layer := CanvasLayer.new()
	layer.layer = layer_index
	add_child(layer)
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(rect)
	return rect


func _process(delta: float) -> void:
	_t += delta
	_apply()
	if _t >= look.total_time():
		queue_free()


func _apply() -> void:
	if _split_rect != null:
		var s := look.split_at(_t)
		_split_rect.visible = s > 0.0
		if _split_rect.visible:
			_split_material.set_shader_parameter("split", s)
			_split_material.set_shader_parameter("aspect", get_viewport().get_visible_rect().size.aspect())
	if _white_rect != null:
		var a := look.white_at(_t)
		if a > 0.0 and not _white_asked:
			_ask_for_the_flash()
		_white_rect.color.a = a * _white_strength
		if a <= 0.0 and _white_asked and _t > look.white_delay:
			_end_flash()


## Asks FlashLimiter once, when the white-out starts. No: it shows at the soft strength.
func _ask_for_the_flash() -> void:
	_white_asked = true
	if SaveStore.flashes_on() and FlashLimiter.begin(self, look.flash_min_gap):
		_white_open = true
		_white_strength = 1.0
	else:
		_white_strength = FlashLimiter.soft(look.flash_off_strength)


func _end_flash() -> void:
	if _white_open:
		_white_open = false
		FlashLimiter.end(self)


func _exit_tree() -> void:
	_end_flash()

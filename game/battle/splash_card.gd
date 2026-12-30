class_name SplashCard
extends Node
## Plays one SplashCardLook over the whole battle picture: the live view dimmed and blurred, swirling ribbons,
## jagged streaks and a splash image on top. Appears when it enters the tree; FxSchedulePlayer removes the scene
## after its time (the card is cut, not faded). Runs on game time, so slow motion and pause apply.
## Presentation only. Not a flash: it only fades in from the dark, so it does not ask FlashLimiter.

const BACKDROP_SHADER := preload("res://game/battle/splash_backdrop.gdshader")
const BURST_SHADER := preload("res://game/battle/splash_burst.gdshader")
const STREAK_SHADER := preload("res://game/battle/splash_streaks.gdshader")
## Canvas layer number: with the dim (4), under the takeover's wipe (5), the screen flash (6) and the name banner (7).
const LAYER := 4  # tune-ok
## Cards whose picture has its own title are in this group while they show.
const TITLED_GROUP := &"titled_splash"

@export var look: SplashCardLook
## Seconds the card has been up. A scene that starts it later (tools) may set it before the node enters the tree.
var t := 0.0

var _backdrop: ColorRect
var _burst: ColorRect
var _streaks: ColorRect
var _image: TextureRect


func _ready() -> void:
	if look == null or look.splash == null:
		queue_free()
		return
	if look.has_title:
		add_to_group(TITLED_GROUP)
	var layer := CanvasLayer.new()
	layer.layer = LAYER
	add_child(layer)
	_backdrop = _make_rect(layer, BACKDROP_SHADER)
	_burst = _make_rect(layer, BURST_SHADER)
	_streaks = _make_rect(layer, STREAK_SHADER)
	_image = TextureRect.new()
	_image.texture = look.splash
	_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_image)
	_set_static()
	_apply()


func _make_rect(layer: CanvasLayer, shader: Shader) -> ColorRect:
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = shader
	rect.material = mat
	layer.add_child(rect)
	return rect


func _set_static() -> void:
	var bm := _backdrop.material as ShaderMaterial
	bm.set_shader_parameter("blur", look.backdrop_blur)
	bm.set_shader_parameter("dim", look.backdrop_dim)
	bm.set_shader_parameter("tint", look.backdrop_tint)
	bm.set_shader_parameter("vignette", look.backdrop_vignette)
	var rm := _burst.material as ShaderMaterial
	rm.set_shader_parameter("centre", look.ribbon_centre)
	var n: int = look.ribbon_colors.size()
	for i in 3:  # tune-ok
		var k := mini(i, n - 1)
		rm.set_shader_parameter("col%d" % i, look.ribbon_colors[k])
	rm.set_shader_parameter("arms", _vec3(look.ribbon_arms))
	rm.set_shader_parameter("swirl", _vec3(look.ribbon_swirl))
	rm.set_shader_parameter("speed", _vec3(look.ribbon_speed))
	rm.set_shader_parameter("on", Vector3(1.0, 1.0 if n > 1 else 0.0, 1.0 if n > 2 else 0.0))  # tune-ok
	rm.set_shader_parameter("sharp", look.ribbon_sharpness)
	rm.set_shader_parameter("strength", look.ribbon_strength)
	rm.set_shader_parameter("inner", look.ribbon_inner)
	rm.set_shader_parameter("outer", look.ribbon_outer)
	rm.set_shader_parameter("core", look.core_strength)
	var sm := _streaks.material as ShaderMaterial
	sm.set_shader_parameter("origin", look.streak_origin)
	sm.set_shader_parameter("count", look.streak_count)
	sm.set_shader_parameter("length_max", look.streak_length)
	sm.set_shader_parameter("width", look.streak_width)
	sm.set_shader_parameter("jag", look.streak_jag)
	sm.set_shader_parameter("black", look.streak_black)
	sm.set_shader_parameter("red", look.streak_red)
	sm.set_shader_parameter("alpha", look.streak_alpha)


static func _vec3(values: Array[float]) -> Vector3:
	var v := Vector3.ZERO
	for i in 3:  # tune-ok
		v[i] = values[mini(i, values.size() - 1)]
	return v


func _process(delta: float) -> void:
	t += delta
	_apply()


func _apply() -> void:
	var size := get_viewport().get_visible_rect().size
	var aspect := size.x / maxf(size.y, 1.0)
	(_backdrop.material as ShaderMaterial).set_shader_parameter("amount", smoothstep(0.0, look.backdrop_in, t))
	var local: float = t - look.splash_start
	var rm := _burst.material as ShaderMaterial
	rm.set_shader_parameter("amount", smoothstep(0.0, look.ribbon_in, local))
	rm.set_shader_parameter("time", maxf(local, 0.0))
	rm.set_shader_parameter("aspect", aspect)
	var sm := _streaks.material as ShaderMaterial
	sm.set_shader_parameter("amount", 1.0 - pow(1.0 - clampf(local / look.streak_in, 0.0, 1.0), 3.0))  # tune-ok
	sm.set_shader_parameter("aspect", aspect)
	_image.visible = local >= 0.0
	if not _image.visible:
		return
	var side := size.y * look.splash_height
	_image.size = Vector2(side, side)
	_image.pivot_offset = _image.size / 2.0  # tune-ok
	_image.position = size * look.splash_centre - _image.size / 2.0  # tune-ok
	var settle := 1.0 - pow(1.0 - clampf(local / look.settle_seconds, 0.0, 1.0), 3.0)  # tune-ok
	var grown := lerpf(look.scale_from, 1.0, settle)
	var drift := lerpf(1.0, look.drift_scale, clampf((local - look.settle_seconds) / 1.0, 0.0, 1.0))  # tune-ok
	_image.scale = Vector2.ONE * grown * drift
	var reveal := smoothstep(look.silhouette_seconds, look.silhouette_seconds + look.reveal_seconds, local)
	_image.modulate = look.silhouette_color.lerp(Color.WHITE, reveal)  # tune-ok

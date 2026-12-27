class_name ToughnessBar
extends Control
## An enemy's toughness as a white bar: each hit that counts takes one shield layer off it, and when it is
## empty the enemy is broken (staggered). A short row of layers is cut into blocks, so the player can count
## the hits that are left; a long one (a boss) is one smooth bar. The part just lost flashes and shrinks away.

var _hud: HudConfig
var _most := 0
var _left := 0
var _broken := false
var _fill := 0.0:  # share of the bar that is white
	set(v):
		_fill = v
		queue_redraw()
var _lost := 0.0:  # share the just-lost part still reaches to
	set(v):
		_lost = v
		queue_redraw()
var _tween: Tween
## Layers the picked move would take: those blocks blink gently.
var _preview := 0
var _clock := 0.0


func setup(hud: HudConfig, bar_height: float) -> void:
	_hud = hud
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size.y = bar_height
	set_process(false)


func _ready() -> void:
	set_process(_preview > 0)  # Godot turns processing on again when the bar enters the tree


## Blinks the last `count` layers (0 = none): what the picked move would remove.
func set_preview(count: int) -> void:
	var value := clampi(count, 0, _left)
	if value == _preview:
		return
	_preview = value
	_clock = 0.0
	set_process(_preview > 0)
	queue_redraw()


func preview_count() -> int:
	return _preview


func _process(delta: float) -> void:
	_clock += delta
	queue_redraw()


func set_layers(left: int, most: int, broken := false, animate := true) -> void:
	if left == _left and most == _most and broken == _broken:
		return
	var same_unit := most == _most
	_left = left
	_most = most
	_broken = broken
	var share := clampf(float(left) / maxi(most, 1), 0.0, 1.0)
	if _tween != null:
		_tween.kill()
	if not animate or not same_unit or not is_inside_tree():
		_fill = share
		_lost = share
		return
	_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if share >= _fill:  # toughness comes back
		_tween.tween_property(self, "_fill", share, _hud.toughness_refill_time)
		_tween.parallel().tween_property(self, "_lost", share, _hud.toughness_refill_time)
	else:
		_fill = share
		_tween.tween_property(self, "_lost", share, _hud.toughness_loss_time)


## The share of the bar that is (or is about to be) white.
func share() -> float:
	return clampf(float(_left) / maxi(_most, 1), 0.0, 1.0)


func _draw() -> void:
	if _hud == null or _most <= 0:
		return
	draw_colored_polygon(_slab(0.0, 1.0), _hud.toughness_empty_color)
	if _lost > _fill:
		draw_colored_polygon(_slab(_fill, _lost), _hud.toughness_lost_color)
	if _fill * size.x >= 1.0:
		draw_colored_polygon(_slab(0.0, _fill), _hud.toughness_color)
	if _preview > 0 and _fill * size.x >= 1.0:
		var dim := 0.5 - 0.5 * cos(TAU * _clock / _hud.toughness_preview_time)  # tune-ok
		var from := clampf(float(_left - _preview) / _most, 0.0, _fill)
		draw_colored_polygon(_slab(from, _fill), Color(_hud.toughness_empty_color, dim * _hud.toughness_preview_dim))
	if _most <= _hud.toughness_max_blocks:
		for i in range(1, _most):
			var x := _edge(float(i) / _most)
			draw_line(Vector2(x + _slant(), 0), Vector2(x, size.y), _hud.outline_color, _hud.toughness_block_gap)
	var frame := _slab(0.0, 1.0)
	frame.append(frame[0])
	draw_polyline(frame, _hud.toughness_broken_color if _broken else _hud.outline_color, _hud.toughness_line_width, true)


## The same lean as the HP bar it sits next to.
func _slant() -> float:
	return minf(_hud.hp_bar_slant, size.y)


func _edge(at: float) -> float:
	return (size.x - _slant()) * at


func _slab(from: float, to: float) -> PackedVector2Array:
	var lean := _slant()
	return PackedVector2Array([Vector2(_edge(from) + lean, 0), Vector2(_edge(to) + lean, 0),
			Vector2(_edge(to), size.y), Vector2(_edge(from), size.y)])

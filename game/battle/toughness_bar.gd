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
## Seconds left of the break: the blocks fly apart and the plate that holds the bar shakes.
var _burst_left := 0.0
var _shake_left := 0.0


func setup(hud: HudConfig, bar_height: float) -> void:
	_hud = hud
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size.y = bar_height
	set_process(false)


func _ready() -> void:
	set_process(_busy())  # Godot turns processing on again when the bar enters the tree


## Blinks the last `count` layers (0 = none): what the picked move would remove.
func set_preview(count: int) -> void:
	var value := clampi(count, 0, _left)
	if value == _preview:
		return
	_preview = value
	_clock = 0.0
	set_process(_busy())
	queue_redraw()


func preview_count() -> int:
	return _preview


## How far sideways the plate that holds this bar sits right now (0 unless it has just broken).
func shake_offset() -> float:
	if _shake_left <= 0.0:
		return 0.0
	var left := _shake_left / _hud.toughness_shake_time
	return sin(left * TAU * _hud.toughness_shake_waves) * _hud.toughness_shake_pixels * left


## True while the broken blocks are still flying.
func bursting() -> bool:
	return _burst_left > 0.0


func _busy() -> bool:
	return _preview > 0 or _burst_left > 0.0 or _shake_left > 0.0


func _process(delta: float) -> void:
	_clock += delta
	_burst_left = maxf(_burst_left - delta, 0.0)
	_shake_left = maxf(_shake_left - delta, 0.0)
	set_process(_busy())
	queue_redraw()


func set_layers(left: int, most: int, broken := false, animate := true) -> void:
	if left == _left and most == _most and broken == _broken:
		return
	var same_unit := most == _most
	if broken and not _broken and same_unit and animate and is_inside_tree():
		_burst_left = _hud.toughness_break_time
		_shake_left = _hud.toughness_shake_time
		set_process(true)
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
	if _burst_left > 0.0:
		_draw_burst()


## The blocks flying apart: outwards from the middle, up and down in turn, fading.
func _draw_burst() -> void:
	var gone := 1.0 - _burst_left / _hud.toughness_break_time
	var count := clampi(_most, 2, _hud.toughness_max_blocks)  # tune-ok
	var reach := _hud.toughness_break_spread * ease(gone, _hud.toughness_break_ease)
	for i in count:
		var aside := (i + 0.5) / count * 2.0 - 1.0  # tune-ok
		var up := -1.0 if i % 2 == 0 else 1.0  # tune-ok
		draw_set_transform(Vector2(aside, up) * reach)
		draw_colored_polygon(_slab(float(i) / count, float(i + 1) / count), Color(_hud.toughness_broken_color, 1.0 - gone))  # tune-ok
	draw_set_transform(Vector2.ZERO)


## The same lean as the HP bar it sits next to.
func _slant() -> float:
	return minf(_hud.hp_bar_slant, size.y)


func _edge(at: float) -> float:
	return (size.x - _slant()) * at


func _slab(from: float, to: float) -> PackedVector2Array:
	var lean := _slant()
	return PackedVector2Array([Vector2(_edge(from) + lean, 0), Vector2(_edge(to) + lean, 0),
			Vector2(_edge(to), size.y), Vector2(_edge(from), size.y)])

class_name GridMark
extends Control
## The one gold frame of a grid: it travels to the chosen tile instead of each tile lighting up by itself.
## On each axis the edge in front leads and the one behind catches up. Lay it over the grid in the same box,
## so it scrolls along, and call go_to(). Look and times: UiStyle.

var _tile: Control
var _from := Rect2()
var _now := Rect2()
var _travel := 1.0
var _strength := 0.0  # 1 while the grid has the focus, lower while another part of the screen has it
var _flash := 0.0
var _shine := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Travels to `tile`, a child of the grid under this mark. The first tile gets it at once.
func go_to(tile: Control) -> void:
	if tile == _tile:
		return
	var first := not is_instance_valid(_tile)
	_tile = tile
	_from = _now
	_travel = 1.0 if first else 0.0


## The tile was picked: the frame lights up and a second one jumps outward.
func flash() -> void:
	_flash = 1.0


## True while the frame is on its way.
func is_travelling() -> bool:
	return _travel < 1.0


func _process(delta: float) -> void:
	if not is_instance_valid(_tile) or not _tile.is_inside_tree():
		return
	var style := UiStyle.get_style()
	_travel = minf(_travel + delta / style.highlight_time, 1.0)
	_flash = maxf(_flash - delta / style.highlight_flash_time, 0.0)
	_shine = fmod(_shine + delta / style.highlight_shine_every, 1.0)
	_strength = move_toward(_strength, 1.0 if _tile.has_focus() else style.highlight_rest, delta / style.highlight_time)
	var goal := Rect2(_tile.position, _tile.size)
	if _travel >= 1.0:
		_now = goal
	else:
		var x := _edges(_from.position.x, _from.end.x, goal.position.x, goal.end.x)
		var y := _edges(_from.position.y, _from.end.y, goal.position.y, goal.end.y)
		_now = Rect2(x.x, y.x, x.y - x.x, y.y - y.x)
	queue_redraw()


## The near and far edge on one axis, part of the way from the old box to the new one.
func _edges(old_near: float, old_far: float, near: float, far: float) -> Vector2:
	var style := UiStyle.get_style()
	var lead := ease(_travel, style.highlight_lead_curve)
	var lag := ease(_travel, style.highlight_lag_curve)
	var forward := near >= old_near
	return Vector2(lerpf(old_near, near, lag if forward else lead), lerpf(old_far, far, lead if forward else lag))


func _draw() -> void:
	if not is_instance_valid(_tile) or not _tile.visible:
		return
	var style := UiStyle.get_style()
	var config := TeamSelectConfig.get_config()
	var box := _now.grow(config.focus_gap)
	Slant.frame(self, box, Color(style.wipe_second_color, style.highlight_shadow_alpha * _strength),
			config.focus_border_width * 2.0)  # tune-ok: the dark line around the gold one
	Slant.frame(self, box, Color(style.accent.lerp(Color.WHITE, _flash), _strength), config.focus_border_width)
	var at := _shine * style.highlight_shine_rest
	if at < 1.0 and not is_travelling():
		var width := minf(style.highlight_shine_width, _now.size.x)
		var light := Color(1.0, 1.0, 1.0, style.highlight_shine_alpha * _strength * sin(at * PI))
		Slant.fill(self, Rect2(_now.position.x + (_now.size.x - width) * at, _now.position.y, width, _now.size.y), light)
	if _flash > 0.0:
		Slant.fill(self, _now, Color(style.accent, _flash * config.tile_flash))
		Slant.frame(self, box.grow(style.highlight_flash_grow * (1.0 - _flash)), Color(style.accent, _flash), 3.0)  # tune-ok: look only

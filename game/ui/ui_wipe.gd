class_name UiWipe
extends CanvasLayer
## The change of screen: a dark leaning sheet with gold edges sweeps over the old screen, the scene is
## swapped behind it, and the sheet sweeps off the new one. Used through UiNav.go. One sheet lives on the
## root window and is reused. Going back sweeps the other way. Times and colors: UiStyle.

enum Phase { IDLE, COVER, HOLD, REVEAL }

const NODE_NAME := "UiWipe"
const HOLD_FRAMES := 2  # the new screen's first, slow frames are drawn behind the sheet

var _phase := Phase.IDLE
var _progress := 0.0
var _held := 0.0
var _frames := 0
var _back := false
var _drift := 0.0
var _action := Callable()
var _sheet := Control.new()


## Covers the screen, calls `action` while nothing can be seen, and uncovers it. Asked again before the
## screen is covered: the newest action wins and only that one runs.
static func run(tree: SceneTree, action: Callable, back := false) -> UiWipe:
	var wipe := tree.root.get_node_or_null(NODE_NAME) as UiWipe
	if wipe == null:
		wipe = UiWipe.new()
		wipe.name = NODE_NAME
		tree.root.add_child(wipe)
	wipe._start(action, back)
	return wipe


## The mouse is blocked: from the start until the new screen begins to show.
func is_blocking() -> bool:
	return _phase == Phase.COVER or _phase == Phase.HOLD


func _init() -> void:
	layer = 100  # tune-ok: above every screen
	process_mode = Node.PROCESS_MODE_ALWAYS
	_sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.draw.connect(_draw_sheet)
	add_child(_sheet)
	set_process(false)


func _start(action: Callable, back: bool) -> void:
	_action = action
	if _phase == Phase.COVER:
		return
	_back = back
	_progress = 0.0
	_drift = 0.0
	_phase = Phase.COVER
	_sheet.mouse_filter = Control.MOUSE_FILTER_STOP  # no double clicks while covering
	set_process(true)
	AudioHub.play(get_tree(), &"ui_screen")
	AudioHub.get_hub(get_tree()).dip_music(true)


func _process(delta: float) -> void:
	var style := UiStyle.get_style()
	var step := minf(delta, style.wipe_max_step)  # a slow frame must not skip the sweep
	_drift += step * style.wipe_band_speed
	match _phase:
		Phase.COVER:
			_progress += step / style.wipe_cover_time
			if _progress >= 1.0:
				_phase = Phase.HOLD
				_held = 0.0
				_frames = 0
				var action := _action
				_action = Callable()
				if action.is_valid():
					action.call()
		Phase.HOLD:
			_held += step
			_frames += 1
			if _frames > HOLD_FRAMES and _held >= style.wipe_hold_time:
				_phase = Phase.REVEAL
				AudioHub.get_hub(get_tree()).dip_music(false)
				_progress = 0.0
				_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
		Phase.REVEAL:
			_progress += step / style.wipe_reveal_time
			if _progress >= 1.0:
				_phase = Phase.IDLE
				set_process(false)
	_sheet.queue_redraw()


func _draw_sheet() -> void:
	if _phase == Phase.IDLE:
		return
	var style := UiStyle.get_style()
	var area := _sheet.size
	var lean := style.slant * area.y / 2.0
	var stripes := style.wipe_stripe_width + style.wipe_second_width
	var far := area.x + lean + stripes  # an edge here is past the right side, stripes and all
	var near := -lean - stripes
	var left := near - stripes
	var right := far + stripes
	match _phase:
		Phase.COVER:  # starts fast enough to answer the key at once, ends at full speed
			right = lerpf(near, far, pow(clampf(_progress, 0.0, 1.0), style.wipe_cover_curve))
		Phase.REVEAL:  # leaves at full speed and settles
			left = lerpf(near, far, 1.0 - pow(1.0 - clampf(_progress, 0.0, 1.0), style.wipe_reveal_curve))
	if _back:  # the same picture mirrored left to right
		var turned := area.x - right
		right = area.x - left
		left = turned
	var gold := style.wipe_stripe_width
	var second := style.wipe_second_width
	Slant.fill(_sheet, Rect2(left - second, 0.0, second, area.y), style.wipe_second_color)
	Slant.fill(_sheet, Rect2(right, 0.0, second, area.y), style.wipe_second_color)
	Slant.fill(_sheet, Rect2(left, 0.0, right - left, area.y), style.wipe_color)
	var pair := style.wipe_band_width * 2.0  # tune-ok: a band and the gap after it
	var band := near - pair + fposmod(-_drift if _back else _drift, pair)
	while band < far:
		var from := clampf(band, left, right)
		var to := clampf(band + style.wipe_band_width, left, right)
		if to > from:
			Slant.fill(_sheet, Rect2(from, 0.0, to - from, area.y), style.wipe_band_color)
		band += pair
	Slant.fill(_sheet, Rect2(left - gold, 0.0, gold, area.y), style.accent)
	Slant.fill(_sheet, Rect2(right, 0.0, gold, area.y), style.accent)

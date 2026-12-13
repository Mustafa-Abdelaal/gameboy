class_name TimelineStrip
extends Control
## Rehearsal mode only (spec 07 job 3): a thin bar showing the beats of the move that is playing
## as coloured blocks with their names, a tick for every cue (with its kind) and a playhead that
## runs on game time, so it crawls in slow motion and stops in pause. Hidden when the move has no
## timeline. Drawn from the CuePlayer's data every frame; it owns no state.

## Height of the bar and the sizes inside it (UI only).
const BAR_HEIGHT := 56.0  # tune-ok
const TICK_ROW := 18.0  # tune-ok
const FONT_SIZE := 13  # tune-ok
const MIN_BLOCK := 4.0  # tune-ok
## Space left free at the left edge for the hero card that sits in the corner.
const LEFT_INSET := 310.0  # tune-ok
const BACK := Color(0.02, 0.03, 0.05, 0.7)  # tune-ok
const TICK := Color(1.0, 0.85, 0.25)  # tune-ok
const HEAD := Color(1, 1, 1)  # tune-ok

var cues: CuePlayer


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func _process(_delta: float) -> void:
	visible = cues != null and cues.active != null
	if visible:
		queue_redraw()


func _draw() -> void:
	if cues == null or cues.active == null:
		return
	var tl := cues.active
	var font := ThemeDB.fallback_font
	var total := float(maxi(tl.total_frames(), 1))
	for cue in tl.cues:
		if cue != null:
			total = maxf(total, float(tl.contact_frame + cue.frame))
	var w := size.x
	var x_of := func(frame: float) -> float: return clampf(frame / total, 0.0, 1.0) * w
	draw_rect(Rect2(0, 0, w, size.y), BACK)
	for b in tl.beats:
		if b == null:
			continue
		var x0: float = x_of.call(float(b.start_frame))
		var x1: float = maxf(x_of.call(float(b.end_frame)), x0 + MIN_BLOCK)
		var rect := Rect2(x0, TICK_ROW, x1 - x0, size.y - TICK_ROW)
		draw_rect(rect, Color(b.color, 0.75))  # tune-ok
		draw_rect(rect, Color(1, 1, 1, 0.35), false, 1.0)  # tune-ok
		draw_string(font, Vector2(x0 + 2.0, size.y - 6.0), String(b.name), HORIZONTAL_ALIGNMENT_LEFT, maxf(x1 - x0 - 2.0, 0.0), FONT_SIZE, Color.WHITE)  # tune-ok
	var kinds := {}  # frame -> the kinds that fire there
	for cue in tl.cues:
		if cue != null:
			var frame := tl.contact_frame + cue.frame
			kinds[frame] = ("%s+%s" % [kinds[frame], cue.kind]) if kinds.has(frame) else String(cue.kind)
	for frame in kinds:
		var x: float = x_of.call(float(frame))
		draw_line(Vector2(x, 0), Vector2(x, size.y), TICK, 1.0)
		draw_string(font, Vector2(x + 3.0, TICK_ROW - 5.0), kinds[frame], HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE - 2, TICK)  # tune-ok
	var head := cues.playhead_frame()
	if head >= 0.0:
		var hx: float = x_of.call(head)
		draw_line(Vector2(hx, 0), Vector2(hx, size.y), HEAD, 2.0)  # tune-ok

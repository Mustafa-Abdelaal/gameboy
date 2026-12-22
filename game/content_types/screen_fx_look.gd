class_name ScreenFxLook
extends Resource
## The look of one full-screen effect (ScreenFx): a red/green/blue colour split of the whole picture and a
## white-out. Presentation only. Every number is meant to be tuned; times are game seconds from the moment the
## effect appears. A block whose time is 0 is off.

@export var id: StringName
@export_group("Colour split")
## How long the split lasts after `split_delay`. 0 = no split.
@export var split_delay: float = 0.0
@export var split_life: float = 0.0
## How far the red and blue copies of the picture sit from the green one, as a share of the screen width,
## at the start and the end of the split (it ramps from one to the other, then is gone).
@export var split_start: float = 0.0
@export var split_end: float = 0.01  # tune-ok
## 1 = steady ramp, above 1 = slow first then fast.
@export var split_power: float = 1.0  # tune-ok
## 0 = the same split everywhere, 1 = none at the middle and full at the edges (a lens).
@export_range(0.0, 1.0) var split_edge: float = 0.0  # tune-ok
## 0 = the copies slide along `split_angle_degrees`, 1 = they slide away from `split_centre` (a lens).
@export_range(0.0, 1.0) var split_radial: float = 0.0  # tune-ok
@export var split_angle_degrees: float = 0.0
## Where the lens is centred, 0..1 across the screen.
@export var split_centre: Vector2 = Vector2(0.5, 0.5)  # tune-ok
## Share of the split's life, at the end, in which it fades away (0 = it ends at full strength).
@export_range(0.0, 1.0) var split_fade_out: float = 0.0  # tune-ok
@export_group("White-out")
## A full-screen colour that rises, holds and falls. The three times are seconds; all 0 = no white-out.
@export var white_delay: float = 0.0
@export var white_in: float = 0.0
@export var white_hold: float = 0.0
@export var white_out: float = 0.0
@export var white_color: Color = Color.WHITE
## The white-out is a big flash: FlashLimiter must allow it, and it keeps this gap (real seconds) after the
## last big flash. The limiter's own minimum wins over a smaller number.
@export var flash_min_gap: float = 0.34  # tune-ok
## How bright (0 to 1) the white-out stays when the player has screen flashes off or the limiter refuses it.
## The limiter holds it to its safe range.
@export_range(0.0, 1.0) var flash_off_strength: float = 0.3  # tune-ok


func has_split() -> bool:
	return split_life > 0.0


func has_white() -> bool:
	return white_in + white_hold + white_out > 0.0


## Seconds until the last block is over.
func total_time() -> float:
	var t := 0.0
	if has_split():
		t = split_delay + split_life
	if has_white():
		t = maxf(t, white_delay + white_in + white_hold + white_out)
	return t


## The split's strength at `t` seconds (0 outside its life).
func split_at(t: float) -> float:
	if not has_split():
		return 0.0
	var f := (t - split_delay) / split_life
	if f < 0.0 or f >= 1.0:
		return 0.0
	var ramp := lerpf(split_start, split_end, pow(f, split_power))
	if split_fade_out > 0.0:
		ramp *= clampf((1.0 - f) / split_fade_out, 0.0, 1.0)
	return ramp


## The white-out's opacity (0 to 1) at `t` seconds.
func white_at(t: float) -> float:
	if not has_white():
		return 0.0
	var local := t - white_delay
	if local < 0.0:
		return 0.0
	if local < white_in:
		return local / white_in
	local -= white_in
	if local < white_hold:
		return 1.0
	local -= white_hold
	if local < white_out:
		return 1.0 - local / white_out
	return 0.0


func validate() -> Array[String]:
	var out: Array[String] = []
	if split_delay < 0.0 or white_delay < 0.0:
		out.append("screen fx %s: a delay is negative" % id)
	if split_life < 0.0 or white_in < 0.0 or white_hold < 0.0 or white_out < 0.0:
		out.append("screen fx %s: a time is negative" % id)
	if has_split() and (split_start < 0.0 or split_end < 0.0 or split_power <= 0.0):
		out.append("screen fx %s: split strengths must not be negative and split_power must be above 0" % id)
	if split_start > 0.1 or split_end > 0.1:  # tune-ok
		out.append("screen fx %s: a split above a tenth of the screen is not a colour split any more" % id)
	if not has_split() and not has_white():
		out.append("screen fx %s: neither a split nor a white-out" % id)
	return out

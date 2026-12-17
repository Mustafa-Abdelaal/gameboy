class_name FlashLimiter
extends RefCounted
## The one gate every large flash passes (photosensitivity): the impact frame, the full-screen flash and
## the big burst of an ultimate or a boss break. One at a time, and the next may start only a gap after the
## last one ENDED, so no second ever holds more than three. On and off again counts as one flash.
##
## It counts real time, so slow motion can't squeeze flashes together or loosen it. Everything is static, so
## a replay, a restart, a reload or a new battle can't reset it. No other game class is used in here: the
## content tools load this file without the autoloads.

## The shortest gap in real seconds, just over a third of a second. A safety constant, not balance: a wrong
## number in the data must not be able to switch the protection off, so it is not in content/.
const SAFE_GAP := 0.34  # tune-ok
## The strongest a softened flash may be (a share of the full one), whatever the data says. Same reason.
const SAFE_SOFT := 0.5  # tune-ok
const MS := 1000.0  # tune-ok
const NEVER := -1

## Real time in milliseconds. Tests put their own clock here.
static var clock: Callable = Time.get_ticks_msec
static var _holder := 0  # instance id of whoever's flash is on screen, 0 = none
static var _begun_on := NEVER  # the process frame it began in
static var _ended_ms := NEVER
static var _room_kept := false  # an ultimate is hitting: only its last hit may flash
static var _body_ms := NEVER  # when the last full-strength body flash began
static var _body_frame := NEVER


## Asks for one large flash. True: show it, and call `end(owner)` when it is off the screen. False: don't.
## More layers of the same owner in the same frame belong to the same flash. `finisher` = the last hit of an
## ultimate, which may use the room kept for it.
static func begin(owner: Object, gap: float, finisher := false) -> bool:
	if _holder != 0:
		return _holder == owner.get_instance_id() and _begun_on == Engine.get_process_frames()
	if _room_kept and not finisher:
		return false
	if not _passed(_ended_ms, gap):
		return false
	_holder = owner.get_instance_id()
	_begun_on = Engine.get_process_frames()
	return true


## The flash of `owner` is off the screen. Does nothing when someone else's is showing.
static func end(owner: Object) -> void:
	if _holder == owner.get_instance_id():
		_holder = 0
		_ended_ms = clock.call()


## Keeps the next flash for the last hit of the ultimate that starts hitting now (false: no longer).
static func keep_room(on: bool) -> void:
	_room_kept = on


## True when a fighter may flash white at full strength, false when it repeats inside the gap and must be
## softened. Several fighters hit in the same frame flash together.
static func full_body_flash(gap: float) -> bool:
	var frame := Engine.get_process_frames()
	if _body_frame == frame:
		return true
	if not _passed(_body_ms, gap):
		return false
	_body_ms = clock.call()
	_body_frame = frame
	return true


## A softening strength from the data, held to the safe range.
static func soft(strength: float) -> float:
	return clampf(strength, 0.0, SAFE_SOFT)


static func _passed(since_ms: int, gap: float) -> bool:
	return since_ms == NEVER or clock.call() - since_ms >= maxf(gap, SAFE_GAP) * MS


## Forgets everything. Only for tests.
static func reset_for_test() -> void:
	clock = Time.get_ticks_msec
	_holder = 0
	_begun_on = NEVER
	_ended_ms = NEVER
	_room_kept = false
	_body_ms = NEVER
	_body_frame = NEVER

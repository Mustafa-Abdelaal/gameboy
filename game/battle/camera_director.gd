class_name CameraDirector
extends Node
## The only code that sets the battle camera's transform and field of view (spec 07 job 4).
##
## A base shot (a CameraShot from the CameraRig, blended eased from the previous one) with layers
## on top, combined again every frame so a shake never fights a blend:
##   1. breathing sway (slow, small drift and rock)
##   2. shake (smooth noise along a direction, fades fast; a punch is a shake)
##   3. field-of-view kick (a tightening or widening that settles back) and the ultimate's zoom
## It runs on game time (the delta of _process), so BattleClock slow motion and pause apply.
## The maths is in static functions so a headless test can check it.

## What a shot is aimed at: the unit the camera stands behind, what it faces, and a target in view.
class Context extends RefCounted:
	var anchor := Vector3.ZERO
	var toward := Vector3.RIGHT
	var focus := Vector3.ZERO
	var has_focus := false

	static func make(anchor_at: Vector3, toward_at: Vector3, focus_at := Vector3.ZERO, with_focus := false) -> Context:
		var c := Context.new()
		c.anchor = anchor_at
		c.toward = toward_at
		c.focus = focus_at
		c.has_focus = with_focus
		return c

const MAX_SHAKES := 8  # tune-ok

var camera: Camera3D
var rig: CameraRig
## The battle's simulation and its unit views (key -> CombatantView), for the show_* helpers.
var sim: BattleSim
var views: Dictionary = {}
## False = the old fixed camera (BattlePresentationConfig.only_actor_visible off): no shot is aimed.
var staged := true
## Autoplay's fast mode: every blend becomes a cut.
var fast := false
## Share (0..1) of the field of view the ultimate cinematic has zoomed in; EffectsPlayer tweens it.
var zoom := 0.0

var _from: CameraPose = CameraPose.new()
var _to: CameraPose = CameraPose.new()
var _base: CameraPose = CameraPose.new()
var _shot: CameraShot
var _blend_age := 0.0
var _blend_time := 0.0
var _sway_on := true
var _clock := 0.0
var _shakes: Array[Dictionary] = []
var _kick_from := 0.0
var _kick_to := 0.0
var _kick_age := 0.0
var _kick_time := 0.0


func setup(cam: Camera3D, camera_rig: CameraRig) -> void:
	camera = cam
	rig = camera_rig
	reset()


## Drops every layer and any blend in progress (a new battle, a hot reload). The base stays.
func reset() -> void:
	_shakes.clear()
	_kick_from = 0.0
	_kick_to = 0.0
	_kick_age = 0.0
	_kick_time = 0.0
	zoom = 0.0
	_blend_age = _blend_time
	_from = _to.copy()
	_base = _to.copy()


# --- Shots -------------------------------------------------------------------

## The pose a shot gives for a context.
static func pose_for(shot: CameraShot, ctx: Context) -> CameraPose:
	var framing := BattleCamera.frame(ctx.anchor, ctx.toward, ctx.focus, ctx.has_focus, shot)
	return CameraPose.make(framing[0], framing[1], shot.roll_degrees, shot.fov)


## Jumps to a shot with no blend.
func cut_to(shot: CameraShot, ctx: Context) -> void:
	_start(shot, pose_for(shot, ctx), true)


## Eases to a shot over its blend_time, from wherever the base is now.
func blend_to(shot: CameraShot, ctx: Context) -> void:
	_start(shot, pose_for(shot, ctx), false)


## A fixed placement (the old camera when only_actor_visible is off). Cuts.
func place_fixed(pos: Vector3, look: Vector3, field_of_view: float) -> void:
	_shot = null
	_start(null, CameraPose.make(pos, look, 0.0, field_of_view), true)


func _start(shot: CameraShot, target: CameraPose, cut: bool) -> void:
	_shot = shot
	_to = target
	if cut or fast or shot == null or shot.blend_time <= 0.0:
		_from = target.copy()
		_base = target.copy()
		_blend_time = 0.0
		_blend_age = 0.0
	else:
		_from = _base.copy()
		_blend_time = shot.blend_time
		_blend_age = 0.0
	_apply()


## The base pose after `age` of a blend of `time` seconds (no layers). t = 0 gives the start, 1 the end.
static func blended(from: CameraPose, to: CameraPose, shot: CameraShot, age: float, time: float) -> CameraPose:
	if time <= 0.0:
		return to.copy()
	var t := clampf(age / time, 0.0, 1.0)
	var k := shot.eased(t) if shot != null else t
	return CameraPose.mix(from, to, k)


## The shot the base is heading for (null for a fixed placement).
func current_shot() -> CameraShot:
	return _shot


func base_pose() -> CameraPose:
	return _base


func is_blending() -> bool:
	return _blend_age < _blend_time


# --- Layers ------------------------------------------------------------------

func set_sway(on: bool) -> void:
	_sway_on = on


## Breathing sway at game time `t` seconds: x and y drift (metres, camera axes) and roll (degrees).
static func sway(t: float, distance: float, roll_degrees: float, speed: float) -> Vector3:
	var a := TAU * speed * t
	return Vector3(sin(a) * distance, sin(a * 1.37 + 1.3) * distance * 0.6, sin(a * 0.83 + 2.1) * roll_degrees)  # tune-ok


## Starts a shake: `strength` metres, fading to nothing over `time` seconds, wobbling at
## `frequency` Hz (0 = the rig's default). `direction` is in camera axes (x right, y up);
## zero = every way. `vertical` (0..1) moves that share of the wobble up and down instead of
## along the direction: a light hit is a sideways micro-jolt, a heavy one a vertical rumble.
func shake(strength: float, time: float, direction := Vector2.ZERO, frequency := 0.0, vertical := 0.0) -> void:
	if strength <= 0.0 or time <= 0.0 or fast:
		return
	if _shakes.size() >= MAX_SHAKES:
		_shakes.pop_front()
	_shakes.append({
		"age": 0.0, "time": time, "strength": strength,
		"frequency": frequency if frequency > 0.0 else (rig.shake_default_frequency if rig != null else 18.0),  # tune-ok
		"direction": direction, "vertical": vertical,
	})


## A shake of a feedback tier (FeedbackLibrary) for a blow along `world_dir` (zero = every way).
func shake_tier(lib: FeedbackLibrary, tier: FeedbackLibrary.Tier, world_dir := Vector3.ZERO, multiplier := 1.0) -> void:
	shake(lib.shake_strength(tier) * multiplier, lib.shake_time(tier), to_camera_dir(world_dir), lib.shake_frequency(tier), lib.shake_vertical(tier))


## A world direction as camera axes (x right, y up), normalised; zero when it points at or away from the lens.
func to_camera_dir(world_dir: Vector3) -> Vector2:
	if camera == null or world_dir == Vector3.ZERO:
		return Vector2.ZERO
	var v := Vector2(world_dir.dot(camera.global_basis.x), world_dir.dot(camera.global_basis.y))
	return v.normalized() if v.length() >= 0.2 else Vector2.ZERO  # tune-ok


## The camera-axis offset (metres) of one shake `age` seconds in. Smooth noise, never random:
## two sine waves per axis at unrelated speeds, times a fade of (1 - age/time) ^ decay_power.
static func shake_offset(age: float, time: float, strength: float, frequency: float, direction: Vector2, vertical: float, decay_power: float) -> Vector2:
	if time <= 0.0 or age >= time:
		return Vector2.ZERO
	var fade := pow(1.0 - age / time, decay_power)
	var n1 := _noise(age * frequency)
	var n2 := _noise(age * frequency + 7.3)  # tune-ok
	if direction == Vector2.ZERO:
		return Vector2(n1, n2) * strength * fade
	var along := direction.normalized() * n1 * (1.0 - vertical)
	return (along + Vector2(0.0, n2 * vertical)) * strength * fade


static func _noise(x: float) -> float:
	return sin(TAU * x) * 0.6 + sin(TAU * x * 2.3 + 1.7) * 0.4  # tune-ok


## Field of view jolt: `amount` degrees (negative = tighter) right now, settling back to 0 over `time`.
func fov_kick(amount: float, time: float) -> void:
	if fast:
		return
	_kick_from = amount
	_kick_to = 0.0
	_kick_age = 0.0
	_kick_time = maxf(time, 0.0)


## Field of view eases from where it is now to `amount` degrees off the shot's, over `time`, and stays.
func fov_to(amount: float, time: float) -> void:
	_kick_from = kick_value()
	_kick_to = amount
	_kick_age = 0.0
	_kick_time = maxf(time, 0.0)


func kick_value() -> float:
	return fov_kick_value(_kick_from, _kick_to, _kick_age, _kick_time)


## The kick's field-of-view offset `age` seconds in: from `from_value` to `to_value`, fast then slow.
static func fov_kick_value(from_value: float, to_value: float, age: float, time: float) -> float:
	if time <= 0.0 or age >= time:
		return to_value
	var k := 1.0 - pow(1.0 - age / time, 2.0)  # tune-ok
	return lerpf(from_value, to_value, k)


## Adds the layers to a base pose; returns the final pose. Pure, for tests and for _apply.
static func compose(base: CameraPose, sway_value: Vector3, shake_value: Vector2, fov_offset: float, zoom_share: float) -> CameraPose:
	var t := BattleCamera.transform_for(base.position, base.look, base.roll)
	var off := t.basis.x * (sway_value.x + shake_value.x) + t.basis.y * (sway_value.y + shake_value.y)
	return CameraPose.make(base.position + off, base.look + off, base.roll + sway_value.z, base.fov * (1.0 - zoom_share) + fov_offset)


# --- Every frame -------------------------------------------------------------

func _process(delta: float) -> void:
	advance(delta)


## Moves the blend and the layers on by `delta` seconds of game time and sets the camera.
func advance(delta: float) -> void:
	_clock += delta
	if _blend_age < _blend_time:
		_blend_age = minf(_blend_age + delta, _blend_time)
	_base = blended(_from, _to, _shot, _blend_age, _blend_time)
	if _kick_age < _kick_time:
		_kick_age = minf(_kick_age + delta, _kick_time)
	var i := _shakes.size() - 1
	while i >= 0:
		_shakes[i]["age"] += delta
		if _shakes[i]["age"] >= _shakes[i]["time"]:
			_shakes.remove_at(i)
		i -= 1
	_apply()


## The pose now: base plus layers.
func final_pose() -> CameraPose:
	var sw := Vector3.ZERO
	if _sway_on and rig != null:
		sw = sway(_clock, rig.sway_distance, rig.sway_roll, rig.sway_speed)
	var sh := Vector2.ZERO
	var power := rig.shake_decay_power if rig != null else 2.0  # tune-ok
	for s in _shakes:
		sh += shake_offset(s["age"], s["time"], s["strength"], s["frequency"], s["direction"], s["vertical"], power)
	return compose(_base, sw, sh, kick_value(), zoom)


func _apply() -> void:
	if camera == null or not is_instance_valid(camera):
		return
	var p := final_pose()
	camera.global_transform = BattleCamera.transform_for(p.position, p.look, p.roll)
	camera.fov = p.fov


# --- Aiming from the battle --------------------------------------------------

func _homes(units: Array[Combatant]) -> Array[Vector3]:
	var points: Array[Vector3] = []
	for unit in units:
		if unit.is_alive() and views.has(unit.key):
			points.append(views[unit.key].home_position)
	return points


## Aims shot `shot_name` for `actor` (null = the whole party). A hero actor: behind it, looking
## at the enemy group. An enemy actor: behind the party (or behind the hero it hits, once the
## action is known), looking at that enemy. `focus_unit` is the target kept in view.
func show_actor(actor: Combatant, shot_name: StringName, animate: bool, action: BattleEvent = null, focus_unit: Combatant = null) -> void:
	if rig == null or sim == null or not staged:
		return
	var shot := rig.shot(shot_name)
	if shot == null:
		return
	var anchor := BattleCamera.centroid(_homes(sim.party))
	var toward := BattleCamera.centroid(_homes(sim.enemies))
	if actor != null and actor.is_party() and not actor.in_back_row and views.has(actor.key):
		anchor = views[actor.key].home_position
	elif actor != null and not actor.is_party() and views.has(actor.key):
		toward = views[actor.key].home_position
		if action != null:
			var hit: Array[Vector3] = []
			for target in action.targets:
				if target.is_party() and not target.in_back_row and views.has(target.key):
					hit.append(views[target.key].home_position)
			if not hit.is_empty():
				anchor = BattleCamera.centroid(hit)
	var has_focus := focus_unit != null and focus_unit != actor and views.has(focus_unit.key)
	var focus: Vector3 = views[focus_unit.key].home_position if has_focus else Vector3.ZERO
	var ctx := Context.make(anchor, toward, focus, has_focus)
	if animate:
		blend_to(shot, ctx)
	else:
		cut_to(shot, ctx)


## A turn starts (or a pick is cancelled): `actor_idle` behind a hero, `enemy_turn` for an enemy,
## `overview` of the whole party for null.
func show_turn(actor: Combatant, animate: bool) -> void:
	var shot_name := &"overview"
	if actor != null:
		shot_name = &"actor_idle" if actor.is_party() else &"enemy_turn"
	show_actor(actor, shot_name, animate)


## Target picking: the view stays behind the actor but leans toward the aimed `selected` unit.
func show_pick(selected: Combatant) -> void:
	if rig == null or sim == null or not staged or selected == null or not views.has(selected.key):
		return
	var actor := sim.current_actor()
	if actor == null or not actor.is_party() or actor.in_back_row or not views.has(actor.key):
		return
	var ctx := Context.make(views[actor.key].home_position, BattleCamera.centroid(_homes(sim.enemies)), views[selected.key].home_position, selected != actor)
	blend_to(rig.target_pick, ctx)

class_name PlaceholderMotion
extends Node
## Moves a model that has no skeleton and no clips (a placeholder built from
## boxes and spheres): idle bob and breathing, wind-up and strike, hit recoil,
## defeat. It moves the view's Body node (forward is local -Z). The numbers are
## in a MotionStyle resource (content/presentation/motion/*.tres).

var _body: Node3D
var _style: MotionStyle
var _time := 0.0
var _offset := Vector3.ZERO
var _squash := Vector3.ONE
var _tilt := 0.0
var _hop := 0.0
var _idle := true
var _action: Tween


func setup(body: Node3D, style: MotionStyle) -> void:
	_body = body
	_style = style
	_time = randf() * 10.0  # tune-ok: desynchronise neighbours  # tune-ok


func _process(delta: float) -> void:
	if _body == null or _style == null:
		return
	_time += delta
	var bob := 0.0
	var breathe := 1.0
	if _idle:
		bob = (sin(_time * _style.bob_speed) * 0.5 + 0.5) * _style.bob_height  # tune-ok
		breathe = 1.0 + sin(_time * _style.bob_speed * 0.8) * _style.breathe  # tune-ok
	_body.position = _offset + Vector3(0, bob + _hop, 0)
	_body.scale = _squash * Vector3(1.0, breathe, 1.0)
	_body.rotation.z = _tilt


func _restart() -> Tween:
	if _action != null and _action.is_valid():
		_action.kill()
	_action = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	return _action


## Back to standing and idling (a defeated body that is shown again).
func reset() -> void:
	if _action != null and _action.is_valid():
		_action.kill()
	_offset = Vector3.ZERO
	_squash = Vector3.ONE
	_tilt = 0.0
	_hop = 0.0
	_idle = true


## Wind-up (pull back and squash), then strike (push forward, stretch), then settle.
func attack() -> void:
	var t := _restart()
	var s := _style
	t.set_parallel()
	t.tween_property(self, "_offset", Vector3(0, 0, s.windup_back), s.windup_time)
	t.tween_property(self, "_squash", Vector3(1.0 + s.windup_squash * 0.5, 1.0 - s.windup_squash, 1.0 + s.windup_squash * 0.5), s.windup_time)  # tune-ok
	t.chain().set_parallel()
	t.tween_property(self, "_offset", Vector3(0, 0, -s.windup_back), s.strike_time)
	t.tween_property(self, "_squash", Vector3(1.0, 1.0, 1.0 + s.strike_stretch), s.strike_time)
	t.tween_property(self, "_hop", s.strike_hop, s.strike_time)
	t.chain().set_parallel()
	t.tween_property(self, "_offset", Vector3.ZERO, s.windup_time)
	t.tween_property(self, "_squash", Vector3.ONE, s.windup_time)
	t.tween_property(self, "_hop", 0.0, s.windup_time)


## Knocked back and tilted, then back upright.
func hit() -> void:
	var t := _restart()
	var s := _style
	t.set_parallel()
	t.tween_property(self, "_offset", Vector3(0, 0, s.recoil_distance), s.recoil_time * 0.3)  # tune-ok
	t.tween_property(self, "_tilt", deg_to_rad(s.recoil_tilt_degrees), s.recoil_time * 0.3)  # tune-ok
	t.chain().set_parallel()
	t.tween_property(self, "_offset", Vector3.ZERO, s.recoil_time)
	t.tween_property(self, "_tilt", 0.0, s.recoil_time)


## Topples over or shrinks away. Returns the tween so the caller can wait for it.
func defeat() -> Tween:
	_idle = false
	var t := _restart()
	var s := _style
	t.set_parallel()
	match s.defeat:
		MotionStyle.Defeat.TOPPLE:
			t.tween_property(self, "_tilt", deg_to_rad(95.0), s.defeat_time).set_ease(Tween.EASE_IN)  # tune-ok
			t.tween_property(self, "_offset", Vector3(0, -0.1, s.recoil_distance), s.defeat_time)  # tune-ok
		MotionStyle.Defeat.SHRINK:
			t.tween_property(self, "_squash", Vector3(1.2, 0.05, 1.2), s.defeat_time).set_ease(Tween.EASE_IN)  # tune-ok
	return t

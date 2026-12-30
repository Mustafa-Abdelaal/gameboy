extends SceneTree
## Builds Sonic's two waiting clips into sonic_anims.res (library "custom"). Animation, not gameplay. Shot table:
## pipeline/sonic/idle_shots.md. Run after an import:  tools/godot.sh headless --script res://pipeline/sonic/make_idles.gd
## Sonic_Idle_Bounce (loop): four light bounces on his feet while his weight goes once from foot to foot and back.
## Sonic_Idle_Impatient (once, starts and ends as the bounce starts): arms crossed, right foot tapping, a look back
## over his left shoulder.
## All poses are made from the rest pose, with directions of his body (x his left, y up, z forward) and distances as
## shares of his hip height, so the gold look (same skeleton) takes them unchanged.

const DIR := "res://assets/characters/sonic/"
const FPS := 30.0
const BOUNCE := 0.6  # seconds of one bounce
const LOOP := BOUNCE * 4.0
const IMPATIENT := 6.0
const TAP := 0.42  # seconds of one tap of his foot
const FINGERS := ["Thumb", "Index", "Middle", "Ring", "Little"]

var _skeleton: Skeleton3D
var _body: Basis  # body directions -> skeleton directions
var _height: float  # hip height in skeleton units
var _prefix: String


func _init() -> void:
	var model := (load(DIR + "sonic_model.tscn") as PackedScene).instantiate()
	_skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	var rel := Transform3D.IDENTITY
	var node: Node3D = _skeleton
	while node != model:
		rel = node.transform * rel
		node = node.get_parent() as Node3D
	_body = rel.basis.orthonormalized().inverse()
	_height = _skeleton.get_bone_global_rest(_skeleton.find_bone("Hips")).origin.dot(_body * Vector3.UP)
	var library := load(DIR + "sonic_anims.res") as AnimationLibrary
	_prefix = str(library.get_animation(&"Idle").track_get_path(0).get_concatenated_names())
	var bounce := _build(LOOP, _bounce_at)
	bounce.loop_mode = Animation.LOOP_LINEAR
	_save(library, &"Sonic_Idle_Bounce", bounce)
	_save(library, &"Sonic_Idle_Impatient", _build(IMPATIENT, _impatient_at))
	print("saved: ", ResourceSaver.save(library, DIR + "sonic_anims.res") == OK)
	model.free()
	quit()


func _save(library: AnimationLibrary, clip: StringName, anim: Animation) -> void:
	if library.has_animation(clip):
		library.remove_animation(clip)
	library.add_animation(clip, anim)
	print(clip, " ", anim.length, " s")


func _build(length: float, pose: Callable) -> Animation:
	var anim := Animation.new()
	anim.length = length
	var profile := SkeletonProfileHumanoid.new()
	var tracks := {}
	for i in profile.bone_size:
		var bone := _skeleton.find_bone(profile.get_bone_name(i))
		if bone < 0 or profile.get_bone_name(i) == &"Root":
			continue
		var track := anim.add_track(Animation.TYPE_ROTATION_3D)
		anim.track_set_path(track, NodePath(_prefix + ":" + profile.get_bone_name(i)))
		tracks[bone] = track
	var hips := _skeleton.find_bone("Hips")
	var moving := anim.add_track(Animation.TYPE_POSITION_3D)
	anim.track_set_path(moving, NodePath(_prefix + ":Hips"))
	for frame in roundi(length * FPS) + 1:
		var at := minf(frame / FPS, length)
		_skeleton.reset_bone_poses()
		pose.call(at)
		for bone: int in tracks:
			anim.rotation_track_insert_key(tracks[bone], at, _skeleton.get_bone_pose_rotation(bone))
		anim.position_track_insert_key(moving, at, _skeleton.get_bone_pose_position(hips) / _skeleton.motion_scale)
	return anim


## 0 before `from`, eases to 1 over `rise`, back to 0 over `fall` ending at `until`.
func _window(t: float, from: float, rise: float, until: float, fall: float) -> float:
	return smoothstep(from, from + rise, t) * (1.0 - smoothstep(until - fall, until, t))


func _bounce_at(at: float) -> void:
	_stance(at, 1.0)


func _impatient_at(at: float) -> void:
	var still := _window(at, 0.0, 0.6, IMPATIENT, 0.6)  # the bounce stops while he waits, and comes back at the end
	var folded := _window(at, 0.15, 0.7, 5.6, 0.7)
	var tapping := _window(at, 1.0, 0.2, 4.1, 0.2)
	var look_back := _window(at, 3.0, 0.45, 5.0, 0.5)
	# the clip's time runs round the bounce's loop at both ends, so it starts and ends on the bounce's first pose
	_stance(0.0, 1.0 - still)
	# weight onto his left leg, so the right foot is free; hips tipped, chin a little up
	_settle(Vector3(0.09, -0.025, 0.0) * still, _about(Vector3.BACK, -4.0 * still))
	var tap := 0.0
	if tapping > 0.0:
		var beat := fposmod(at - 1.0, TAP) / TAP
		tap = (smoothstep(0.0, 0.55, beat) * (1.0 - smoothstep(0.7, 0.82, beat))) * tapping
	_foot_tap(tap, still)
	_turn("Chest", Vector3.RIGHT, -4.0 * folded + 1.2 * sin(TAU * at / 2.0) * still)
	_turn("Spine", Vector3.UP, 16.0 * look_back)
	_turn("Chest", Vector3.UP, 16.0 * look_back)
	_turn("Neck", Vector3.UP, 30.0 * look_back)
	_turn("Head", Vector3.UP, 48.0 * look_back)
	_turn("Head", Vector3.RIGHT, -3.0 * folded + 2.5 * tap * (1.0 - look_back) + 7.0 * look_back)
	_turn("Head", Vector3.BACK, -7.0 * folded * (1.0 - look_back))
	_cross_arms(folded)


## His waiting stance at a second of the bounce; `bouncing` 0 is standing still.
func _stance(at: float, bouncing: float) -> void:
	var up := sin(PI * fposmod(at, BOUNCE) / BOUNCE) * bouncing  # off the floor and down again
	var sway := sin(TAU * at / LOOP) * bouncing
	for side: float in [1.0, -1.0]:
		var n := "Left" if side > 0.0 else "Right"
		# arms loose beside him, elbows a little out; they trail the bounce
		var late := sin(PI * fposmod(at - 0.09, BOUNCE) / BOUNCE) * bouncing
		_aim(n + "UpperArm", n + "LowerArm", Vector3((0.55 + 0.07 * late) * side, -0.83, -0.06), 1.0)
		_aim(n + "LowerArm", n + "Hand", Vector3((0.22 + 0.05 * late) * side, -0.92, 0.33), 1.0)
		_aim(n + "Hand", n + "MiddleProximal", Vector3(0.06 * side, -0.93, 0.36), 1.0)
		_curl(n, side, 24.0)
	# a wider stance than the rest pose, knees soft: the hips sink between the bounces
	_stand_apart(0.035)
	_settle(Vector3(0.028 * sway, -0.062 + 0.05 * up, 0.0), _about(Vector3.UP, 3.0 * sway) * _about(Vector3.BACK, 1.5 * sway))
	_turn("Spine", Vector3.RIGHT, 5.0 - 2.5 * up)
	_turn("Spine", Vector3.BACK, -1.8 * sway)
	_turn("Chest", Vector3.UP, -2.0 * sway)
	_turn("Head", Vector3.RIGHT, -5.0 + 3.0 * sin(PI * fposmod(at - 0.07, BOUNCE) / BOUNCE) * bouncing)
	_turn("Head", Vector3.BACK, 1.5 * sway)


## Moves each foot out to the side by this share of his hip height, with its leg.
func _stand_apart(share: float) -> void:
	for side: String in ["Left", "Right"]:
		var foot := _where(side + "Foot")
		var out := _body * Vector3(share * _height * (1.0 if side == "Left" else -1.0), 0, 0)
		_leg(side, foot.origin + out, foot.basis.get_rotation_quaternion())


## The right foot turned out a little and its toes lifted `tap` of the way, the heel staying on the floor.
func _foot_tap(tap: float, weight: float) -> void:
	var foot := _where("RightFoot")
	var turned := _about(Vector3.UP, -14.0 * weight) * _about(Vector3.RIGHT, -24.0 * tap)
	var lift := _body * (Vector3(-0.03 * weight, 0.045 * tap, 0.02 * weight) * _height)
	_leg("Right", foot.origin + lift, turned * foot.basis.get_rotation_quaternion())


## Forearms level across his chest, elbows out past his sides so both arms read, the right one over the left.
func _cross_arms(weight: float) -> void:
	if weight <= 0.0:
		return
	for side: float in [1.0, -1.0]:
		var n := "Left" if side > 0.0 else "Right"
		var up := 0.02 if side < 0.0 else -0.24
		_aim(n + "UpperArm", n + "LowerArm", Vector3(0.36 * side, -0.93, 0.1), weight)
		_aim(n + "LowerArm", n + "Hand", Vector3(-1.0 * side, up, 0.45), weight)
		# each glove ends past the other arm, curled back round it
		_aim(n + "Hand", n + "MiddleProximal", Vector3(-1.0 * side, up * 0.5, -0.35), weight)
		_curl(n, side, 45.0 * weight)


func _curl(n: String, side: float, degrees: float) -> void:
	for finger: String in FINGERS:
		for part: String in ["Proximal", "Intermediate", "Distal", "Metacarpal"]:
			var share := 0.4 if finger == "Thumb" else 1.0
			_turn(n + finger + part, Vector3.BACK, -side * degrees * share)


func _about(axis: Vector3, degrees: float) -> Quaternion:
	return Quaternion((_body * axis).normalized(), deg_to_rad(degrees))


## Turns a bone about an axis of the body, on top of its pose.
func _turn(bone_name: String, axis: Vector3, degrees: float) -> void:
	var bone := _skeleton.find_bone(bone_name)
	if bone < 0 or is_zero_approx(degrees):
		return
	_face(bone_name, _about(axis, degrees) * _where(bone_name).basis.get_rotation_quaternion())


## Turns a bone the shortest way until its child lies in this direction of the body; `weight` 0 leaves it where it was.
func _aim(bone_name: String, child_name: String, towards: Vector3, weight: float) -> void:
	if _skeleton.find_bone(child_name) < 0:
		return
	var from := _where(bone_name)
	var along := (_where(child_name).origin - from.origin).normalized()
	var turned := Quaternion.IDENTITY.slerp(Quaternion(along, (_body * towards).normalized()), weight)
	_face(bone_name, turned * from.basis.get_rotation_quaternion())


## Moves his hips (shares of his hip height), turns them, and bends the legs so that both feet stay where they stood.
func _settle(moved: Vector3, turned := Quaternion.IDENTITY) -> void:
	var feet := {}
	for side: String in ["Left", "Right"]:
		feet[side] = _where(side + "Foot")
	var hips := _skeleton.find_bone("Hips")
	_skeleton.set_bone_pose_position(hips, _skeleton.get_bone_pose_position(hips) + _body * (moved * _height))
	_face("Hips", turned * _where("Hips").basis.get_rotation_quaternion())
	for side: String in feet:
		var foot: Transform3D = feet[side]
		_leg(side, foot.origin, foot.basis.get_rotation_quaternion())


## Bends one leg so that its ankle is at `ankle`, the knee forward, and gives the foot this turn.
func _leg(side: String, ankle: Vector3, foot_turn: Quaternion) -> void:
	var top := _where(side + "UpperLeg").origin
	var knee := _where(side + "LowerLeg").origin
	var a := top.distance_to(knee)
	var b := knee.distance_to(_where(side + "Foot").origin)
	var way := (ankle - top).limit_length((a + b) * 0.998)
	var line := way.normalized()
	var along := (way.length_squared() + a * a - b * b) / (2.0 * way.length())
	var out := _body * Vector3(0.12 if side == "Left" else -0.12, 0, 1)
	out = (out - line * out.dot(line)).normalized()
	_point(side + "UpperLeg", side + "LowerLeg", top + line * along + out * sqrt(maxf(a * a - along * along, 0.0)))
	_point(side + "LowerLeg", side + "Foot", top + way)
	_face(side + "Foot", foot_turn)


## Where a bone is in its pose. Worked out here: a skeleton that no frame has drawn yet still answers with its rest.
func _where(bone_name: String) -> Transform3D:
	var bone := _skeleton.find_bone(bone_name)
	var at := Transform3D.IDENTITY
	while bone >= 0:
		at = _skeleton.get_bone_pose(bone) * at
		bone = _skeleton.get_bone_parent(bone)
	return at


func _point(bone_name: String, child_name: String, goal: Vector3) -> void:
	var from := _where(bone_name)
	var along := (_where(child_name).origin - from.origin).normalized()
	_face(bone_name, Quaternion(along, (goal - from.origin).normalized()) * from.basis.get_rotation_quaternion())


func _face(bone_name: String, turned: Quaternion) -> void:
	var bone := _skeleton.find_bone(bone_name)
	var parent := _skeleton.get_bone_parent(bone)
	var above := _where(_skeleton.get_bone_name(parent)).basis.get_rotation_quaternion() if parent >= 0 else Quaternion.IDENTITY
	_skeleton.set_bone_pose_rotation(bone, (above.inverse() * turned).normalized())

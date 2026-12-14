extends GdUnitTestSuite
## Clip blending really happens (B03): a real imported character (Welt) goes from idle to an
## attack clip through the real CombatantView, the AnimationPlayer is stepped by hand, and no
## body bone may jump more than a limit in one frame. Godot 4.8 `AnimationPlayer.stop()` marks
## the old clip off, so a play() right after it cannot blend: the pose snapped by 35 to 78 degrees.

const VIEW_SCENE := preload("res://game/battle/combatant_view.tscn")
const CONFIG_PATH := "res://content/presentation/battle_presentation.tres"
const STEP := 1.0 / 60.0
const FRAMES_AFTER_SWITCH := 12
const IDLE_SECONDS := 0.5
## Largest allowed single-frame bone rotation change. A test threshold, not a game number.
const MAX_JUMP_DEG := 30.0  # tune-ok
const BODY_BONES: Array[String] = [
	"Hips", "Spine", "Chest", "UpperChest", "Neck", "Head",
	"LeftShoulder", "LeftUpperArm", "LeftLowerArm", "LeftHand",
	"RightShoulder", "RightUpperArm", "RightLowerArm", "RightHand",
	"LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "RightUpperLeg", "RightLowerLeg", "RightFoot",
]

var _view: CombatantView
var _anim: AnimationPlayer
var _skel: Skeleton3D
var _bones: Array[int] = []


func before_test() -> void:
	var welt := load("res://content/characters/welt.tres") as CharacterData
	var unit := Combatant.from_character(welt, 0)
	_view = VIEW_SCENE.instantiate()
	add_child(_view)
	_view.setup(unit, load(CONFIG_PATH) as BattlePresentationConfig)
	auto_free(_view)
	_anim = _view._anim
	_anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_skel = _view._model.find_child("*", true, false) as Skeleton3D
	if _skel == null:
		_skel = _view._model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	_bones.clear()
	for bone_name in BODY_BONES:
		var i := _skel.find_bone(bone_name)
		assert_int(i).override_failure_message("Welt has no bone " + bone_name).is_greater_equal(0)
		_bones.append(i)


func _snapshot() -> Array[Quaternion]:
	var q: Array[Quaternion] = []
	for i in _bones:
		q.append(_skel.get_bone_pose_rotation(i))
	return q


## Largest rotation change in degrees over the body bones between two snapshots.
func _max_change(a: Array[Quaternion], b: Array[Quaternion]) -> float:
	var worst := 0.0
	for i in a.size():
		worst = maxf(worst, rad_to_deg(a[i].angle_to(b[i])))
	return worst


func _play_idle_for_a_moment() -> void:
	for i in int(IDLE_SECONDS / STEP):
		_anim.advance(STEP)


## The worst one-frame jump over the first frames after `start.call()` switches the clip.
func _worst_jump_after(start: Callable) -> float:
	_play_idle_for_a_moment()
	var before := _snapshot()
	start.call()
	var worst := 0.0
	for f in FRAMES_AFTER_SWITCH:
		_anim.advance(STEP)
		var now := _snapshot()
		worst = maxf(worst, _max_change(before, now))
		before = now
	return worst


func test_idle_to_attack_blends_without_a_jump() -> void:
	var worst := _worst_jump_after(func() -> void: _view.play_attack(false, &"welt_basic"))
	print("B03 worst one-frame jump idle -> attack: %.1f deg" % worst)
	assert_float(worst).override_failure_message(
		"idle -> attack jumped %.1f degrees in one frame (limit %.0f): the clip did not blend" % [worst, MAX_JUMP_DEG]
	).is_less(MAX_JUMP_DEG)


func test_idle_to_hit_blends_without_a_jump() -> void:
	var worst := _worst_jump_after(func() -> void: _view.play_hit())
	print("B03 worst one-frame jump idle -> hit: %.1f deg" % worst)
	assert_float(worst).override_failure_message(
		"idle -> hit jumped %.1f degrees in one frame (limit %.0f)" % [worst, MAX_JUMP_DEG]
	).is_less(MAX_JUMP_DEG)


func test_same_clip_twice_restarts_it_and_keeps_one_idle_queued() -> void:
	var clip := _view.play_attack(false, &"welt_basic")
	for i in 30:
		_anim.advance(STEP)
	assert_float(_view.clip_position(clip)).is_greater(0.3)
	_view.play_attack(false, &"welt_basic")
	assert_float(_view.clip_position(clip)).is_less(0.05)
	assert_int(_anim.get_queue().size()).is_equal(1)

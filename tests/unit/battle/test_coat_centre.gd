extends GdUnitTestSuite
## Welt's coat while his whole body dashes (B10). The springs used to swing in world space, so a
## dash whipped the coat; with the centre set to the character they swing relative to the model.
## "Swing" = the largest distance, over all frames, between the coat tip (ClothBack4_JNT) in the
## model's local space and the same frame with the springs switched off (the keyed pose alone).

const VIEW_SCENE := preload("res://game/battle/combatant_view.tscn")
const CONFIG_PATH := "res://content/presentation/battle_presentation.tres"
const STEP := 1.0 / 60.0
const IDLE_FRAMES := 20
const DASH_OUT_FRAMES := 13  # 0.22 s
const DASH_BACK_FRAMES := 12  # 0.2 s
const DASH_REST_FRAMES := 6
const DASH_COUNT := 2
const SETTLE_FRAMES := 20
const AFTER_TELEPORT_FRAMES := 6
## Test limits, not game numbers (metres).
const DASH_DISTANCE_M := 3.0
const TELEPORT_DISTANCE_M := 10.0
const TELEPORT_JUMP_LIMIT_M := 0.10  # reset snaps the coat to its keyed pose (about 6 cm from where it sagged); no reset is about 95 cm
const TIP_BONE := "ClothBack4_JNT"

enum Mode { SPRING_OFF, WORLD, CHARACTER }

var _tip_local := Vector3.ZERO


func _make_view(mode: Mode) -> CombatantView:
	var welt := load("res://content/characters/welt.tres") as CharacterData
	var view: CombatantView = VIEW_SCENE.instantiate()
	view.auto_tick = false
	add_child(view)
	view.setup(Combatant.from_character(welt, 0), load(CONFIG_PATH) as BattlePresentationConfig)
	auto_free(view)
	assert_object(view._cloth_sim).is_not_null()
	match mode:
		Mode.SPRING_OFF:
			view._cloth_sim.active = false
		Mode.WORLD:
			view._cloth_sim.set_center_from(0, SpringBoneSimulator3D.CENTER_FROM_WORLD_ORIGIN)
		Mode.CHARACTER:
			assert_int(view._cloth_sim.get_center_from(0)).is_equal(SpringBoneSimulator3D.CENTER_FROM_NODE)
	view._skeleton.skeleton_updated.connect(_capture.bind(view))
	return view


func _capture(view: CombatantView) -> void:
	var skel := view._skeleton
	var i := skel.find_bone(TIP_BONE)
	var world := skel.global_transform * skel.get_bone_global_pose(i).origin
	_tip_local = view._model.global_transform.affine_inverse() * world


func _frame(view: CombatantView) -> void:
	view.tick(STEP)
	await get_tree().process_frame


## Two dashes forward and back; returns the tip (model-local) on every frame.
func _dash_run(mode: Mode) -> Array[Vector3]:
	var view := _make_view(mode)
	var tips: Array[Vector3] = []
	for f in IDLE_FRAMES:
		await _frame(view)
		tips.append(_tip_local)
	for d in DASH_COUNT:
		for f in DASH_OUT_FRAMES:
			view.position.x = DASH_DISTANCE_M * smoothstep(0.0, 1.0, float(f + 1) / DASH_OUT_FRAMES)
			await _frame(view)
			tips.append(_tip_local)
		for f in DASH_BACK_FRAMES:
			view.position.x = DASH_DISTANCE_M * (1.0 - smoothstep(0.0, 1.0, float(f + 1) / DASH_BACK_FRAMES))
			await _frame(view)
			tips.append(_tip_local)
		for f in DASH_REST_FRAMES:
			await _frame(view)
			tips.append(_tip_local)
	view.queue_free()
	await get_tree().process_frame
	return tips


func _swing(tips: Array[Vector3], reference: Array[Vector3]) -> float:
	var worst := 0.0
	for i in tips.size():
		worst = maxf(worst, tips[i].distance_to(reference[i]))
	return worst


func test_character_centre_swings_less_than_world() -> void:
	var off := await _dash_run(Mode.SPRING_OFF)
	var world := await _dash_run(Mode.WORLD)
	var character := await _dash_run(Mode.CHARACTER)
	var world_swing := _swing(world, off)
	var character_swing := _swing(character, off)
	print("B10 coat swing in two dashes (spring off is the reference, 0 cm): world %.1f cm, character %.1f cm" % [world_swing * 100.0, character_swing * 100.0])
	assert_float(character_swing).override_failure_message("character %.3f m is not below world %.3f m" % [character_swing, world_swing]).is_less(world_swing)


## Teleports the view mid-idle and returns the biggest one-frame move of the tip (model-local).
## `use_place`: place() (which resets the springs) or a bare position change (which does not).
func _teleport_jump(mode: Mode, use_place: bool) -> float:
	var view := _make_view(mode)
	for f in SETTLE_FRAMES:
		await _frame(view)
	var before := _tip_local
	var target := Vector3(TELEPORT_DISTANCE_M, 0, 0)
	if use_place:
		view.place(target, target + Vector3(0, 0, -5))  # same facing as before
	else:
		view.position = target
	var worst := 0.0
	for f in AFTER_TELEPORT_FRAMES:
		await _frame(view)
		worst = maxf(worst, _tip_local.distance_to(before))
		before = _tip_local
	view.queue_free()
	await get_tree().process_frame
	return worst


func test_place_resets_the_springs() -> void:
	var world_bare := await _teleport_jump(Mode.WORLD, false)
	var world_placed := await _teleport_jump(Mode.WORLD, true)
	var character_placed := await _teleport_jump(Mode.CHARACTER, true)
	print("B10 coat tip jump after a 10 m teleport: world without reset %.1f cm, world with place() %.1f cm, character with place() %.1f cm" % [world_bare * 100.0, world_placed * 100.0, character_placed * 100.0])
	assert_float(world_placed).override_failure_message("coat jumped %.3f m after place()" % world_placed).is_less(TELEPORT_JUMP_LIMIT_M)
	assert_float(character_placed).is_less(TELEPORT_JUMP_LIMIT_M)

extends GdUnitTestSuite
## The breathing and posture layer (BreathLayer) on real fighters, their clock driven by hand at 1/60 s: which clips get
## it, that chest and shoulders share the breath, that it stops with the clock, and that it leaves the rest of the body alone.

const VIEW_SCENE := preload("res://game/battle/combatant_view.tscn")
const CONFIG_PATH := "res://content/presentation/battle_presentation.tres"
const BREATH_PATH := "res://content/presentation/breath.tres"
const STEP := 1.0 / 60.0
const SETTLE_FRAMES := 90
## Test limits, not game numbers.
const STILL_DEGREES := 0.001
const HAND_M := 0.03
const FOOT_M := 0.0001

## Where the bones were when the skeleton last finished its pose, bone helpers included.
var _pose: Array[Transform3D] = []


func _data() -> BreathData:
	return (load(BREATH_PATH) as BreathData).duplicate() as BreathData


func _make_view(hero: String) -> CombatantView:
	var view: CombatantView = VIEW_SCENE.instantiate()
	view.auto_tick = false  # this test drives the clock
	add_child(view)
	view.setup(Combatant.from_character(load("res://content/characters/%s.tres" % hero) as CharacterData, 0), load(CONFIG_PATH) as BattlePresentationConfig)
	view.place(Vector3.ZERO, Vector3.BACK)
	auto_free(view)
	view._skeleton.skeleton_updated.connect(func() -> void:
		_pose = _bones(view._skeleton))
	return view


## The layer of `view` with this strength for every loop and every move, whatever the shipped table says.
func _set_all(view: CombatantView, loops: float, moves: float) -> BreathData:
	var data := _data()
	data.skins = {}
	data.pauses = {}
	data.other_loops = loops
	data.other_moves = moves
	view._breath.data = data
	view._breath._clip = ""  # look the strength up again
	return data


func _frame(view: CombatantView, step := STEP) -> void:
	view.tick(step)
	view._skeleton.notification(Skeleton3D.NOTIFICATION_UPDATE_SKELETON)


func _frames(view: CombatantView, n: int) -> void:
	for f in n:
		_frame(view)


func _degrees(a: Transform3D, b: Transform3D) -> float:
	return rad_to_deg(a.basis.get_rotation_quaternion().angle_to(b.basis.get_rotation_quaternion()))


func test_shipped_data_is_valid() -> void:
	assert_array(Array(_data().validate())).is_empty()


func test_validate_finds_wrong_data() -> void:
	var data := _data()
	data.calm = null
	data.moving_speed = data.still_speed
	data.skins = {&"x": {&"clip": 9.0}}
	data.pauses = {&"x": {&"clip": PackedFloat32Array([2.0, 1.0])}}
	assert_int(data.validate().size()).is_equal(4)


func test_the_switch_per_clip() -> void:
	var data := _data()
	data.strength = 0.5
	data.other_loops = 0.4
	data.other_moves = 0.0
	data.skins = {&"base": {&"Idle": 1.0, &"Move": 0.8}, &"dress": {&"Idle": 0.0}}
	var dress: Array[StringName] = [&"dress", &"base"]
	assert_float(data.strength_for(dress, &"Idle", true)).is_equal(0.0)  # the dress says it for itself
	assert_float(data.strength_for(dress, &"Move", false)).is_equal_approx(0.4, 0.0001)  # taken over from its base
	assert_float(data.strength_for([&"base"], &"Idle", true)).is_equal_approx(0.5, 0.0001)
	assert_float(data.strength_for(dress, &"Other", true)).is_equal_approx(0.2, 0.0001)
	assert_float(data.strength_for(dress, &"Other", false)).is_equal(0.0)


func test_madaras_idles_and_the_original_star_rail_idles_do_not_breathe_twice() -> void:
	for hero: String in ["madara", "welt", "archer"]:
		var view := _make_view(hero)
		var idle := view._anim.current_animation
		var data := load(BREATH_PATH) as BreathData
		assert_float(data.strength_for(view._skin.lineage_ids(), idle, true)).override_failure_message("%s breathes twice" % hero).is_equal(0.0)
		for variation in view._skin.idle_variations:
			assert_float(data.strength_for(view._skin.lineage_ids(), variation.clip, true)).is_equal(0.0)
		_frames(view, SETTLE_FRAMES)
		assert_float(view._breath.amount()).is_equal(0.0)


func test_chest_and_shoulders_share_the_breath_and_the_rest_stays() -> void:
	for hero: String in ["madara", "welt", "alice"]:
		var view := _make_view(hero)
		var data := _set_all(view, 0.0, 1.0)
		var layer := view._breath
		var skeleton := view._skeleton
		_frames(view, 2)
		var before := _bones(skeleton)
		var held: Array[Quaternion] = []
		for bone in skeleton.get_bone_count():
			held.append(skeleton.get_bone_pose_rotation(bone))
		var chest_most := 0.0
		var rise_most := 0.0
		var when_chest := 0
		var when_rise := 0
		for f in int(data.held.length / STEP):  # a held pose of a move
			layer.plays("Move", 0.0, false)
			layer._process_modification_with_delta(STEP)
			var after := _bones(skeleton)
			for bone in skeleton.get_bone_count():  # the clip gives the pose anew at the next picture
				skeleton.set_bone_pose_rotation(bone, held[bone])
			var chest := _degrees(before[layer._chest], after[layer._chest])
			var rise := after[layer._arms[0]].origin.y - before[layer._arms[0]].origin.y
			assert_float(absf(rise - (after[layer._arms[1]].origin.y - before[layer._arms[1]].origin.y))).is_less(0.01)  # both alike
			if chest > chest_most:
				chest_most = chest
				when_chest = f
			if rise > rise_most:
				rise_most = rise
				when_rise = f
			for arm: int in layer._arms:
				assert_float(_degrees(before[arm], after[arm])).is_less(0.1)  # the arm keeps its direction
			var furthest := 0.0
			for bone in skeleton.get_bone_count():
				var moved := before[bone].origin.distance_to(after[bone].origin)
				if _hangs_from(skeleton, bone, layer._spine):
					furthest = maxf(furthest, moved)
				else:
					assert_float(moved).is_less(FOOT_M)
			assert_float(furthest).is_less(HAND_M)
		assert_float(chest_most).override_failure_message("%s: the chest leans %.2f degrees" % [hero, chest_most]).is_between(0.8, 3.5)
		assert_float(rise_most).override_failure_message("%s: the shoulders rise %.4f m" % [hero, rise_most]).is_between(0.002, 0.02)
		assert_int(absi(when_chest - when_rise)).is_less(30)  # one breath: the shoulders follow within half a second


func _bones(skeleton: Skeleton3D) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for bone in skeleton.get_bone_count():
		out.append(skeleton.global_transform * skeleton.get_bone_global_pose(bone))
	return out


func _hangs_from(skeleton: Skeleton3D, bone: int, from: int) -> bool:
	while bone >= 0:
		if bone == from:
			return true
		bone = skeleton.get_bone_parent(bone)
	return false


func test_a_hit_freeze_stops_the_breath_and_slow_motion_slows_it() -> void:
	var view := _make_view("madara")
	_set_all(view, 1.0, 0.0)
	_frames(view, SETTLE_FRAMES)
	var layer := view._breath
	assert_float(layer.amount()).is_greater(0.9)
	var time := layer._loop_time
	var pose := _pose.duplicate()
	view.freeze_body(1.0)
	_frames(view, 30)
	assert_float(layer._loop_time).is_equal(time)
	assert_float(_degrees(pose[layer._chest], _pose[layer._chest])).is_less(STILL_DEGREES)
	view = _make_view("madara")
	_set_all(view, 1.0, 0.0)
	_frames(view, SETTLE_FRAMES)
	time = view._breath._loop_time
	_frame(view)
	var one := view._breath._loop_time - time
	view.set_time_factor(0.25)
	time = view._breath._loop_time
	_frame(view)
	assert_float(view._breath._loop_time - time).is_equal_approx(one * 0.25, 0.0001)


func test_the_layer_fades_and_the_defeated_do_not_breathe() -> void:
	var view := _make_view("welt")
	_set_all(view, 1.0, 0.0)
	_frame(view)
	assert_float(view._breath.amount()).is_between(0.0, 0.05)  # no jump
	_frames(view, SETTLE_FRAMES)
	assert_float(view._breath.amount()).is_greater(0.9)
	view._breath.alive = false
	for f in SETTLE_FRAMES:
		view._breath._process_modification_with_delta(STEP)
	assert_float(view._breath.amount()).is_equal(0.0)


func test_a_move_breathes_only_in_a_held_pose_and_outside_its_pauses() -> void:
	var view := _make_view("welt")
	var data := _set_all(view, 0.0, 1.0)
	data.pauses = {view._skin.id: {&"Move": PackedFloat32Array([1.0, 2.0])}}
	var layer := view._breath
	var chest := layer._chest
	var held := view._skeleton.get_bone_pose_rotation(chest)
	var turn := Quaternion.from_euler(Vector3(deg_to_rad(data.moving_speed * 1.5) * STEP, 0.0, 0.0))
	for f in SETTLE_FRAMES:  # the clip turns the chest fast
		held = held * turn
		view._skeleton.set_bone_pose_rotation(chest, held)
		layer.plays("Move", 0.0, false)
		layer._process_modification_with_delta(STEP)
		assert_float(layer.amount()).is_equal(0.0)
	for f in SETTLE_FRAMES:  # and now it holds the pose
		view._skeleton.set_bone_pose_rotation(chest, held)
		_still(view, layer, "Move", 0.5)
	assert_float(layer.amount()).is_greater(0.9)
	for f in SETTLE_FRAMES:
		_still(view, layer, "Move", 1.5)
	assert_float(layer.amount()).is_equal(0.0)


## One picture of a clip that doesn't move: the pose is given anew before the layer runs.
func _still(view: CombatantView, layer: BreathLayer, clip: String, at: float) -> void:
	var skeleton := view._skeleton
	var before: Array[Quaternion] = []
	for bone in skeleton.get_bone_count():
		before.append(skeleton.get_bone_pose_rotation(bone))
	layer.plays(clip, at, false)
	layer._process_modification_with_delta(STEP)
	for bone in skeleton.get_bone_count():
		skeleton.set_bone_pose_rotation(bone, before[bone])


func test_a_skeleton_without_the_bones_is_left_alone() -> void:
	var skeleton: Skeleton3D = auto_free(Skeleton3D.new())
	assert_object(BreathLayer.create(skeleton, _data(), [], &"a")).is_null()
	for bone_name: String in ["Hips", "Spine", "Chest", "LeftShoulder", "RightShoulder", "LeftArm"]:
		skeleton.add_bone(bone_name)
	for child: Array in [[1, 0], [2, 1], [3, 2], [4, 2], [5, 3]]:
		skeleton.set_bone_parent(child[0], child[1])
	assert_object(BreathLayer.create(skeleton, _data(), [], &"a")).is_null()  # one arm is missing


func test_it_runs_after_the_clip_fade_and_before_head_and_cloth() -> void:
	var view := _make_view("madara")
	var helpers: Array[Node] = view._skeleton.get_children().filter(func(c: Node) -> bool: return c is SkeletonModifier3D)
	var at := helpers.find(view._breath)
	assert_int(at).is_equal(1)  # right after the fade between clips
	assert_bool(helpers[0] is PoseInertializer).is_true()
	assert_bool(at < helpers.find(view._head_look)).is_true()
	assert_bool(at < helpers.find(view._cloth_pace)).is_true()
	assert_bool(at < helpers.find(view._cloth_sim)).is_true()

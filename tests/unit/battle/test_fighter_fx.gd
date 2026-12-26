extends GdUnitTestSuite
## The effects of the fighters: the ribbon follows the real blade and stays round at 30 pictures a second, waits
## while the fighter is frozen, finds the weapon or the bare hand; marks stay where they were made, streaks follow
## the body; a cut bulges away from the attacker.

const FRAME := 1.0 / 60.0
const ARM := 0.4
const BLADE := 1.2

var _actor: Node3D
var _target: Node3D
var _camera: Camera3D
var _skeleton: Skeleton3D
var _player: FxSchedulePlayer


func before_test() -> void:
	_actor = _node(self, Vector3(-3, 0, 0))
	_target = _node(self, Vector3(3, 0, 0))
	_skeleton = Skeleton3D.new()
	_skeleton.add_bone("hand_r")
	_skeleton.set_bone_rest(0, Transform3D(Basis.IDENTITY, Vector3(0, 1, 0)))
	_skeleton.reset_bone_poses()
	_actor.add_child(_skeleton)
	_camera = Camera3D.new()
	_camera.position = Vector3(0, 2, 8)
	add_child(_camera)
	auto_free(_camera)
	_camera.make_current()
	_player = FxSchedulePlayer.new()
	add_child(_player)
	auto_free(_player)
	_player.set_process(false)  # stepped by hand


func _node(parent: Node, at: Vector3) -> Node3D:
	var node := Node3D.new()
	parent.add_child(node)
	auto_free(node)
	node.position = at
	return node


func _preset(id: StringName) -> FxPreset:
	return load(FxPreset.path_for(id)) as FxPreset


func _give_weapon(shown := true) -> MeshInstance3D:
	var holder := BoneAttachment3D.new()
	holder.bone_name = "hand_r"
	_skeleton.add_child(holder)
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.05, BLADE, 0.05)
	mesh.mesh = box
	mesh.position = Vector3(0, ARM + BLADE * 0.5, 0)
	mesh.visible = shown
	holder.add_child(mesh)
	return mesh


func _ribbon(id := &"body") -> BladeRibbon:
	var hold := BladeHold.find(_actor, [&"hand_r"] as Array[StringName])
	for layer: SceneFxRampLayer in _preset(&"blade_trail").look.layers:
		if layer.name == id:
			return BladeRibbon.new(layer, hold, 1.0)
	return null


func _swing_to(angle: float) -> void:
	_skeleton.set_bone_pose_rotation(0, Quaternion(Vector3.BACK, angle))


func _play(id: StringName) -> Node3D:
	var e := FxScheduleEntry.new()
	e.preset = id
	e.at = "contact"
	var schedule := FxSchedule.new()
	schedule.entries = [e]
	_player.play(schedule, _actor, _target, [_target] as Array[Node3D], _camera, [] as Array[Node], 0.0)
	_player._process(FRAME)
	return _player._live[0]["holder"] as Node3D


func test_the_ribbon_is_an_arc_between_two_far_frames() -> void:
	_give_weapon()
	var ribbon := _ribbon()
	for i in 4:
		_swing_to(i * 0.9)  # a fast swing at 30 pictures a second: 50 degrees a picture
		ribbon.advance(i / 30.0)
	var hand := _skeleton.global_transform * _skeleton.get_bone_global_pose(0).origin
	var reach := ribbon.between(1, 0.0)[1].distance_to(hand)
	assert_float(reach).is_equal_approx(ARM + BLADE, 0.01)
	for share: float in [0.25, 0.5, 0.75]:
		assert_float(ribbon.between(1, share)[1].distance_to(hand)).is_equal_approx(reach, 0.02)


func test_the_ribbon_follows_the_real_blade_and_only_its_light_reaches_past_the_tip() -> void:
	_give_weapon()
	var ribbon := _ribbon()
	assert_float(ribbon.layer.blade_reach).is_equal(1.0)  # the plain trail ends at the tip, as before
	assert_float(ribbon.layer.blade_soft).is_equal(0.0)
	for layer: SceneFxRampLayer in _preset(&"blade_afterimage").look.layers:
		assert_int(layer.kind).is_equal(SceneFxRampLayer.Kind.BLADE)
		assert_float(layer.blade_reach).is_greater(1.0)
		assert_float(layer.trail_seconds).is_greater(0.1)


func test_the_ribbon_waits_while_the_fighter_is_frozen_but_not_forever() -> void:
	_give_weapon()
	var ribbon := _ribbon()
	for i in 3:
		_swing_to(i * 0.4)
		ribbon.advance(i * FRAME)
	var slices := ribbon.slices()
	var clock := ribbon._clock
	ribbon.advance(3 * FRAME)
	assert_int(ribbon.slices()).is_equal(slices)
	assert_float(ribbon._clock).is_equal(clock)
	var t := 3 * FRAME + ribbon.layer.blade_hold + ribbon.layer.life + ribbon.layer.trail_seconds
	for i in 200:
		if not ribbon.advance(3 * FRAME + i * FRAME):
			assert_float(i * FRAME).is_less_equal(t + FRAME)
			return
	fail("the ribbon never went away")


func test_the_hold_is_the_weapon_that_shows_or_the_bare_hand() -> void:
	var weapon := _give_weapon(false)
	var bones: Array[StringName] = [&"nothing", &"hand_r"]
	assert_bool(BladeHold.find(_actor, bones).bare).is_true()
	weapon.visible = true
	var hold := BladeHold.find(_actor, bones)
	assert_bool(hold.bare).is_false()
	assert_float(hold.tip.length()).is_equal_approx(ARM + BLADE, 0.01)
	assert_float(hold.grip.length()).is_equal_approx(ARM, 0.01)
	assert_object(BladeHold.find(_actor, [&"nothing"] as Array[StringName])).is_null()


func test_the_ribbon_draws_and_is_drawn_once_at_the_start_of_a_battle() -> void:
	_give_weapon()
	var fx := SceneFx.new()
	fx.look = _preset(&"blade_trail").look
	fx.palette = (load(FxPicks.PATH) as FxPicks).palettes[&"steel"]
	fx.warming = true
	add_child(fx)
	auto_free(fx)
	for ramp in fx._ramps:
		assert_int(((ramp.node as MeshInstance3D).mesh as ImmediateMesh).get_surface_count()).is_equal(1)


func test_marks_stay_and_streaks_follow() -> void:
	var mark := _play(&"vanish_mark")
	var at := mark.global_position
	_actor.position += Vector3(2, 0, 0)
	_player._process(FRAME)
	assert_vector(mark.global_position).is_equal_approx(at, Vector3.ONE * 0.001)
	_player.stop()
	var dash := _play(&"dash_lines")
	at = dash.global_position
	_actor.position += Vector3(1, 0, 0)
	_player._process(FRAME)
	assert_float(dash.global_position.x - at.x).is_equal_approx(1.0, 0.001)
	_player.stop()
	var streak := _play(&"launch_streak")
	at = streak.global_position
	_target.position += Vector3(0, 1.5, 0)
	_player._process(FRAME)
	assert_float(streak.global_position.y - at.y).is_equal_approx(1.5, 0.001)


func test_a_cut_bulges_away_from_the_attacker_on_both_sides() -> void:
	var fx := SceneFx.new()
	fx.look = _preset(&"slash_arc").look
	add_child(fx)
	auto_free(fx)
	fx.basis = Basis.looking_at(Vector3.RIGHT, Vector3.UP, true)
	var up := deg_to_rad(90.0)
	var side := fx.bulge_side(up)
	fx.basis = Basis.looking_at(Vector3.LEFT, Vector3.UP, true)
	assert_float(fx.bulge_side(up)).is_equal(-side)

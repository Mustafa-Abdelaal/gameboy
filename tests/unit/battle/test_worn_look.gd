extends GdUnitTestSuite
## A `wear` cue on the real Alice: soot on her face, a crooked hat. Each comes, stays and goes, and nothing stays
## after the move, a skip or a restart.

const VIEW_SCENE := preload("res://game/battle/combatant_view.tscn")
const CONFIG_PATH := "res://content/presentation/battle_presentation.tres"
const BODY_CUES := "res://content/presentation/body_cues.tres"
const TIMES := Vector3(0.1, 0.4, 0.2)  # seconds to come, to stay, to go
const STEP := 1.0 / 60.0
const HAT := "Bone_Hat01_M"


func _alice() -> CombatantView:
	var view: CombatantView = VIEW_SCENE.instantiate()
	view.auto_tick = false  # this test drives the clock
	add_child(view)
	auto_free(view)
	view.setup(Combatant.from_character(load("res://content/characters/alice.tres"), 0), load(CONFIG_PATH))
	return view


func _run(view: CombatantView, seconds: float) -> void:
	for i in roundi(seconds / STEP):
		view.tick(STEP)
		await get_tree().process_frame  # the skeleton runs its helpers at the end of a frame


func _sooty(view: CombatantView) -> Array[String]:
	var out: Array[String] = []
	for mesh: MeshInstance3D in view.find_children("*", "MeshInstance3D", true, false):
		var over := mesh.material_overlay as ShaderMaterial
		if over != null and over.shader == WornLook.SHADER:
			out.append(String(mesh.name))
	return out


## Degrees between the hat and the head as drawn, against the same at rest.
func _askew(view: CombatantView) -> float:
	var out := [0.0]
	var read := func() -> void: out[0] = _angle(view)  # the helpers' turns are only there until the skeleton is done
	view._skeleton.skeleton_updated.connect(read)
	await _run(view, STEP * 2)
	view._skeleton.skeleton_updated.disconnect(read)
	return out[0]


func _angle(view: CombatantView) -> float:
	var sk := view._skeleton
	var head := view._head_look.bone
	var hat := sk.find_bone(HAT)
	var now := sk.get_bone_global_pose(head).basis.orthonormalized().inverse() * sk.get_bone_global_pose(hat).basis.orthonormalized()
	var rest := sk.get_bone_global_rest(head).basis.orthonormalized().inverse() * sk.get_bone_global_rest(hat).basis.orthonormalized()
	return rad_to_deg((rest.inverse() * now).get_rotation_quaternion().get_angle())


func test_what_is_worn_comes_stays_and_goes() -> void:
	var look: WornLook = auto_free(WornLook.new())
	look.wear(WornLook.CROOKED_HAT, TIMES)
	assert_float(look.amount_of(WornLook.CROOKED_HAT)).is_equal(0.0)
	look.advance(TIMES.x * 0.5)
	assert_float(look.amount_of(WornLook.CROOKED_HAT)).is_between(0.1, 0.9)
	look.advance(TIMES.x)
	assert_float(look.amount_of(WornLook.CROOKED_HAT)).is_equal(1.0)
	look.advance(TIMES.y)
	assert_float(look.amount_of(WornLook.CROOKED_HAT)).is_between(0.1, 0.99)
	look.advance(TIMES.z)
	assert_float(look.amount_of(WornLook.CROOKED_HAT)).is_equal(0.0)
	assert_dict(look._worn).is_empty()


func test_a_move_that_ends_early_lets_it_go_from_where_it_is() -> void:
	var look: WornLook = auto_free(WornLook.new())
	look.wear(WornLook.CROOKED_HAT, TIMES)
	look.advance(TIMES.x * 0.5)
	var there := look.amount_of(WornLook.CROOKED_HAT)
	look.leave(TIMES.z)
	assert_float(look.amount_of(WornLook.CROOKED_HAT)).is_equal_approx(there, 0.001)
	look.advance(TIMES.z)
	assert_dict(look._worn).is_empty()


func test_soot_and_hat_are_on_alice_and_off_again() -> void:
	var alice := _alice()
	await _run(alice, STEP * 2)
	var straight := await _askew(alice)
	alice.wear(&"soot", TIMES)
	alice.wear(&"crooked_hat", TIMES)
	await _run(alice, 0.3)
	assert_array(_sooty(alice)).contains(["Face", "Face_Eye"])
	assert_float(await _askew(alice)).is_greater(straight + (load(BODY_CUES) as BodyCueConfig).hat_tilt_degrees * 0.5)
	await _run(alice, 0.6)
	assert_array(_sooty(alice)).is_empty()
	assert_float(await _askew(alice)).is_equal_approx(straight, 1.0)


func test_a_hero_whose_skin_names_nothing_wears_nothing() -> void:
	var welt: CombatantView = VIEW_SCENE.instantiate()
	welt.auto_tick = false
	add_child(welt)
	auto_free(welt)
	welt.setup(Combatant.from_character(load("res://content/characters/welt.tres"), 0), load(CONFIG_PATH))
	for look: StringName in [&"soot", &"crooked_hat"]:
		assert_bool(welt.wear(look, TIMES)).is_false()
	await _run(welt, STEP * 2)
	assert_array(_sooty(welt)).is_empty()
	welt.end_body_cues()


func test_the_names_come_from_the_skin() -> void:
	var alice := _alice()
	var skin: SkinData = alice._skin
	assert_array(skin.soot_meshes).contains([&"Face"])
	assert_bool(alice.wear(&"soot", TIMES)).is_true()
	assert_bool(alice.wear(&"crooked_hat", TIMES)).is_true()
	alice._skin = skin.duplicate()
	alice._skin.soot_meshes = [] as Array[StringName]
	alice._skin.hat_bones = [] as Array[StringName]
	assert_bool(alice.wear(&"soot", TIMES)).is_false()
	assert_bool(alice.wear(&"crooked_hat", TIMES)).is_false()
	alice._skin = skin


func test_nothing_stays_after_the_move_or_a_new_place() -> void:
	var long := Vector3(TIMES.x, 60.0, TIMES.z)
	for ends: String in ["the move ends", "a new place"]:
		var alice := _alice()
		await _run(alice, STEP * 2)
		var straight := await _askew(alice)
		alice.wear(&"soot", long)
		alice.wear(&"crooked_hat", long)
		await _run(alice, 0.5)
		assert_array(_sooty(alice)).is_not_empty()
		if ends == "the move ends":
			alice.end_body_cues()
			await _run(alice, 0.4)
		else:
			alice.place(Vector3.ZERO, Vector3(0, 0, 5))
			await _run(alice, STEP * 2)
		assert_array(_sooty(alice)).override_failure_message(ends).is_empty()
		assert_float(await _askew(alice)).override_failure_message(ends).is_equal_approx(straight, 1.0)


func test_a_wrong_wear_cue_is_named() -> void:
	var cue := TimelineCue.new()
	cue.kind = &"wear"
	cue.name = &"soot"
	cue.path = PackedStringArray(["in 2", "hold 20", "out 6"])
	var limits: BodyCueConfig = load(BODY_CUES)
	assert_array(Array(limits.cue_problems(cue))).is_empty()
	cue.path = PackedStringArray(["in 2", "hold 9000", "out 6"])
	assert_array(Array(limits.cue_problems(cue))).is_not_empty()

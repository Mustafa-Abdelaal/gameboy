extends GdUnitTestSuite
## How a face moves (FacePlayer): part by part on S curves from what shows now, pain at once, the blink
## on the lids only, on shapes (Alice) and on bones (Welt).

const VIEW_SCENE := preload("res://game/battle/combatant_view.tscn")
const CONFIG_PATH := "res://content/presentation/battle_presentation.tres"
const STEP := 1.0 / 60.0


func _view(who := "alice", own_blinks := false) -> CombatantView:
	var view: CombatantView = VIEW_SCENE.instantiate()
	view.auto_tick = false  # this test drives the clock
	add_child(view)
	auto_free(view)
	view.setup(Combatant.from_character(load("res://content/characters/%s.tres" % who), 0), load(CONFIG_PATH))
	view._face.set_process(false)
	if own_blinks:
		return view  # blinks as the game starts them
	view._face.seed_blinks(1)
	view._face._blink_left = 1000.0  # no blink unless a test asks for one
	return view


func _tick(face: FacePlayer, frames: int) -> void:
	for i in frames:
		face.tick(STEP)


func _set_of(skin: StringName) -> FaceSet:
	return (load(FacePlayer.DATA_PATH) as FaceExpressions).set_for(skin)


func _channel(face: FacePlayer, key: String, type := -1) -> FacePlayer.Channel:
	for c in face._channels:
		if String(c.key).ends_with(key) and (type < 0 or c.type == type):
			return c
	return null


## What the model itself shows for a channel.
func _on_model(face: FacePlayer, key: String) -> float:
	var c := _channel(face, key)
	if c.type == Animation.TYPE_BLEND_SHAPE:
		return (c.node as MeshInstance3D).get_blend_shape_value(c.index)
	return float(c.node.get(c.key))


## What an expression's clip asks of a channel: read from the data, so a re-posed face needs no new test.
func _want(face: FacePlayer, key: String, expression: StringName) -> float:
	var c := _channel(face, key)
	if not c.tracks.has(expression):
		return 0.0
	return float(FacePlayer._sample(face.face_set().library.get_animation(expression), c, expression, 0.0))


func _s(x: float) -> float:
	return smoothstep(0.0, 1.0, clampf(x, 0.0, 1.0))


func test_the_parts_arrive_one_after_another_on_the_s_curve() -> void:
	var face := _view()._face
	var pace := _set_of(&"alice_default").pace
	var keys := ["Brow_Smily_L", "Eye_Lowereyelid", "Mouth_Doya02"]
	var from := {}
	var to := {}
	for key: String in keys:
		from[key] = _on_model(face, key)
		to[key] = _want(face, key, &"big_grin")
		assert_float(to[key]).override_failure_message(key).is_greater(from[key] + 0.1)
	face.set_expression(&"big_grin")
	assert_float(_on_model(face, "Brow_Smily_L")).is_equal_approx(from["Brow_Smily_L"], 0.001)
	_tick(face, 11)
	var shares := {
		"Brow_Smily_L": _s(float(11 - pace.brows_delay) / pace.brows_travel),
		"Eye_Lowereyelid": _s(11.0 / pace.lids_travel),
		"Mouth_Doya02": _s(float(11 - pace.mouth_delay) / pace.mouth_travel)}
	for key: String in keys:
		assert_float(_on_model(face, key)).override_failure_message(key).is_equal_approx(lerpf(from[key], to[key], shares[key]), 0.001)
	_tick(face, 9)  # frame 20: lids and brows are there, the mouth is not
	assert_float(_on_model(face, "Eye_Lowereyelid")).is_equal_approx(to["Eye_Lowereyelid"], 0.001)
	assert_float(_on_model(face, "Brow_Smily_L")).is_equal_approx(to["Brow_Smily_L"], 0.001)
	assert_float(_on_model(face, "Mouth_Doya02")).is_less(to["Mouth_Doya02"] - 0.01)
	_tick(face, 8)
	assert_float(_on_model(face, "Mouth_Doya02")).is_equal_approx(to["Mouth_Doya02"], 0.001)


func test_a_new_face_starts_from_what_shows_now() -> void:
	var face := _view()._face
	face.set_expression(&"big_grin")
	_tick(face, 12)
	var before := {}
	for c in face._channels:
		before[c] = c.shown
	face.set_expression(&"angry")
	for c: FacePlayer.Channel in before:
		assert_float(c.shown).is_equal(before[c])
	_tick(face, 1)
	for c: FacePlayer.Channel in before:
		assert_float(c.shown).is_equal_approx(before[c], 0.05)
	assert_float(_on_model(face, "Brow_Smily_L")).is_greater(0.3)  # no stop at neutral


func test_a_cut_is_there_on_the_first_frame() -> void:
	var face := _view()._face
	assert_bool(face.hold(&"big_grin", true)).is_true()
	assert_float(_on_model(face, "Mouth_Doya02")).is_equal_approx(_want(face, "Mouth_Doya02", &"big_grin"), 0.001)
	assert_float(_on_model(face, "Brow_Smily_L")).is_equal_approx(_want(face, "Brow_Smily_L", &"big_grin"), 0.001)


func test_half_strength_gives_half_the_weights() -> void:
	var face := _view()._face
	face.hold(&"big_grin", true, 0.5)
	for key: String in ["Mouth_Doya02", "Brow_Smily_L"]:  # halfway between her neutral face and the grin
		var half := lerpf(_want(face, key, &"neutral"), _want(face, key, &"big_grin"), 0.5)
		assert_float(_on_model(face, key)).override_failure_message(key).is_equal_approx(half, 0.001)
	assert_bool(face.is_held()).is_true()
	assert_float(face.since_change()).is_equal(0.0)


func test_pain_is_there_without_a_tick_and_lets_go_lids_first() -> void:
	var face := _view()._face
	var peak := _want(face, "Mouth_Angry03", &"hurt")
	face.on_moment(&"hit")
	for key: String in ["Eye_WinkC_R", "Brow_Angry_L", "Mouth_Angry03"]:
		assert_float(_on_model(face, key)).override_failure_message(key).is_equal_approx(_want(face, key, &"hurt"), 0.001)
		assert_float(_on_model(face, key)).override_failure_message(key).is_greater(0.5)
	assert_float(_on_model(face, "eye_shut_r")).is_equal(1.0)
	_tick(face, 32)
	var lids := _on_model(face, "Eye_WinkC_R")
	assert_float(lids).is_less(0.3)
	assert_float(_on_model(face, "Mouth_Angry03") / peak).is_greater(lids)
	assert_float(_on_model(face, "Brow_Angry_L") + _on_model(face, "Brow_Trouble_L")).is_greater(lids)
	assert_float(_on_model(face, "eye_shut_r")).is_equal(0.0)


func test_a_second_hit_starts_the_pain_again() -> void:
	var face := _view()._face
	face.on_moment(&"hit")
	_tick(face, 30)
	face.on_moment(&"hit")
	assert_float(face.since_change()).is_equal(0.0)
	assert_float(_on_model(face, "Eye_WinkC_R")).is_equal_approx(_want(face, "Eye_WinkC_R", &"hurt"), 0.001)


func test_a_blink_moves_the_lids_and_gives_the_smile_back() -> void:
	var face := _view()._face
	var data := _set_of(&"alice_default")
	face.hold(&"half_smile", true)
	_tick(face, 1)
	var lid := _want(face, "Eye_Lowereyelid", &"half_smile")
	var brow := _want(face, "Brow_Smily_R", &"half_smile")
	assert_float(lid).is_greater(0.0)
	assert_float(_on_model(face, "Eye_Lowereyelid")).is_equal_approx(lid, 0.001)
	face._blink_left = 0.0
	var lowest := 1.0
	var shut_frames := 0
	_tick(face, 1)
	for i in data.blink_close_frames + data.blink_shut_frames + data.blink_open_frames:
		face.tick(STEP)
		lowest = minf(lowest, _on_model(face, "Eye_Lowereyelid"))
		var wink := _on_model(face, "Eye_WinkB_L")
		if _on_model(face, "eye_shut_l") == 1.0:
			shut_frames += 1
			assert_float(wink).is_greater_equal(data.eye_shut_from)
		assert_float(_on_model(face, "Brow_Smily_R")).is_equal_approx(brow, 0.001)
	assert_float(lowest).is_equal_approx(0.0, 0.001)
	assert_int(shut_frames).is_between(1, data.blink_shut_frames + 3)
	assert_float(_on_model(face, "Eye_Lowereyelid")).is_equal_approx(lid, 0.001)
	assert_float(_on_model(face, "Eye_WinkB_L")).is_equal_approx(0.0, 0.001)


func test_no_blink_around_a_contact() -> void:
	var face := _view()._face
	var data := _set_of(&"alice_default")
	var contact := 60
	face.expect_contacts(PackedFloat32Array([contact * STEP]))
	face._blink_left = 30 * STEP  # due just before the quiet frames
	var after := 0
	for frame in range(1, 120):
		face.tick(STEP)
		if frame >= contact - data.blink_frames_before_contact and frame <= contact + data.blink_frames_after_contact:
			assert_float(_on_model(face, "Eye_WinkB_L")).override_failure_message("blink at frame %d" % frame).is_equal_approx(0.0, 0.001)
		elif face.is_blinking():
			after += 1
	assert_int(after).is_greater(0)  # held back, not lost


func test_no_blink_while_an_attack_swings() -> void:
	var face := _view()._face
	face.set_swinging(true)
	face._blink_left = 0.0
	_tick(face, 10)
	assert_bool(face.is_blinking()).is_false()
	face.set_swinging(false)
	_tick(face, 1)
	assert_bool(face.is_blinking()).is_true()


func test_two_fighters_do_not_blink_in_step() -> void:
	var a := _view("alice", true)._face
	var b := _view("alice", true)._face
	var starts: Array = [[], []]
	var faces: Array[FacePlayer] = [a, b]
	for frame in 900:
		for i in 2:
			var was := faces[i].is_blinking()
			faces[i].tick(STEP)
			if faces[i].is_blinking() and not was:
				starts[i].append(frame)
	assert_int(starts[0].size()).is_greater(0)
	assert_array(starts[0]).is_not_equal(starts[1])


func test_bones_travel_part_by_part_too() -> void:
	var view := _view("welt")
	var face := view._face
	var data := _set_of(&"welt_default")
	face.set_expression(&"neutral", true)
	var from := {}
	for c in face._channels:
		from[c] = c.shown
	face.set_expression(&"smile")
	_tick(face, 9)
	var moved := {&"lids": 0, &"brows": 0, &"mouth": 0}
	var skeleton := face._channels[0].node as Skeleton3D
	for c in face._channels:
		if c.type != Animation.TYPE_POSITION_3D or not moved.has(c.part) or not c.tracks.has(&"smile"):
			continue
		var anim := data.library.get_animation(&"smile")
		var to: Vector3 = FacePlayer._sample(anim, c, &"smile", 9 * STEP)
		var x := float(9 - data.pace.delay_of(c.part)) / data.pace.travel_of(c.part)
		var expected := (from[c] as Vector3).lerp(to, _s(x))
		assert_vector(skeleton.get_bone_pose_position(c.index)).is_equal_approx(expected, Vector3.ONE * 0.00001)
		if not expected.is_equal_approx(from[c]):
			moved[c.part] += 1
	assert_int(moved[&"mouth"]).is_greater(0)


func test_bones_snap_into_pain_and_take_a_strength() -> void:
	var face := _view("welt")._face
	var data := _set_of(&"welt_default")
	var skeleton := face._channels[0].node as Skeleton3D
	# The bone pain moves furthest. His lips stay at rest (the mouth is face shapes), so it is a brow or a lid.
	var c = null
	var reach := 0.0
	for each in face._channels:
		if each.type != Animation.TYPE_POSITION_3D or not each.tracks.has(&"hurt") or not each.tracks.has(data.rest_clip):
			continue
		var pain: Vector3 = FacePlayer._sample(data.library.get_animation(&"hurt"), each, &"hurt", 0.0)
		var calm: Vector3 = FacePlayer._sample(data.library.get_animation(data.rest_clip), each, data.rest_clip, 0.0)
		if pain.distance_to(calm) > reach:
			reach = pain.distance_to(calm)
			c = each
	assert_float(reach).is_greater(0.0001)
	face.set_expression(&"neutral", true)  # so the pose read next is his calm face, not another one
	var rest := skeleton.get_bone_pose_position(c.index)
	var full: Vector3 = FacePlayer._sample(data.library.get_animation(&"hurt"), c, &"hurt", 0.0)
	face.on_moment(&"hit")
	assert_vector(skeleton.get_bone_pose_position(c.index)).is_equal_approx(full, Vector3.ONE * 0.00001)
	face.hold(&"hurt", true, 0.5)
	assert_vector(skeleton.get_bone_pose_position(c.index)).is_equal_approx(rest.lerp(full, 0.5), Vector3.ONE * 0.00001)
	face.set_expression(&"neutral", true)  # back to the calm face
	assert_vector(skeleton.get_bone_pose_position(c.index)).is_equal_approx(rest, Vector3.ONE * 0.00001)


## A hero with many meshes names a shape <part>_<pose>; the table says which part, with exceptions.
func test_the_part_of_a_channel_comes_from_the_tables() -> void:
	var face := FaceSet.new()
	face.parts = {
		"face_": &"mouth", "cheek_": &"mouth", "oral_": &"mouth", "tooth_": &"mouth", "eyebrow_": &"brows",
		"eyelid_": &"lids", "eyelashes_": &"lids", "eyehole_": &"lids"}
	face.part_of_shape = {&"face_close": &"lids", &"cheek_close": &"lids"}
	for shape in ["eyelid_close", "eyelashes_close", "eyehole_close", "face_close", "cheek_close"]:
		assert_str(String(face.part_of(StringName(shape)))).override_failure_message(shape).is_equal("lids")
	for shape in ["face_a", "cheek_a", "oral_a", "tooth_a"]:
		assert_str(String(face.part_of(StringName(shape)))).override_failure_message(shape).is_equal("mouth")
	assert_str(String(face.part_of(&"eyebrow_up"))).is_equal("brows")
	assert_str(String(face.part_of(&"tail_wag"))).is_empty()


func test_the_validator_names_a_channel_with_no_part() -> void:
	var lib := AnimationLibrary.new()
	var clip := Animation.new()
	var t := clip.add_track(Animation.TYPE_BLEND_SHAPE)
	clip.track_set_path(t, "Face:tail_wag")
	lib.add_animation(&"neutral", clip)
	var face := FaceSet.new()
	face.skin_id = &"x"
	face.library = lib
	face.blink_clip = &""
	assert_str("\n".join(face.validate())).contains("tail_wag")


func test_a_heavy_blow_shows_the_heavy_pain_and_a_light_one_the_light() -> void:
	var view := _view()
	view.play_hit({}, FeedbackLibrary.Tier.LIGHT)
	assert_str(String(view._face.current_expression())).is_equal("hurt")
	view.play_hit({}, FeedbackLibrary.Tier.HEAVY)
	assert_str(String(view._face.current_expression())).is_equal("hurt_heavy")


func test_a_face_with_one_pain_uses_it_for_a_heavy_blow_too() -> void:
	var view := _view("welt")
	var one_pain: FaceSet = view._face._set.duplicate()  # a copy: the loaded data stays as it is
	one_pain.moments = one_pain.moments.duplicate()
	one_pain.moments.erase(&"hit_heavy")
	view._face._set = one_pain
	view.play_hit({}, FeedbackLibrary.Tier.HEAVY)
	assert_str(String(view._face.current_expression())).is_equal("hurt")


## Each Star Rail hero with a mouth: a FacePlayer, a shout that sets a mouth shape, and a shape that
## really moves points of the face mesh.
func test_a_star_rail_hero_opens_the_mouth(who: String, test_parameters := [["welt"], ["saber"], ["phainon"], ["mydei"], ["archer"], ["gilgamesh"]]) -> void:
	var face := _view(who)._face
	assert_object(face).is_not_null()
	var open := _channel(face, "Mouth_Fury01", Animation.TYPE_BLEND_SHAPE)
	assert_object(open).is_not_null()
	assert_float(_on_model(face, "Mouth_Fury01")).is_equal_approx(0.0, 0.001)
	face.set_expression(&"shout")
	_tick(face, 60)
	assert_float(_on_model(face, "Mouth_Fury01")).is_greater(0.3)
	var node := open.node as MeshInstance3D
	var mesh := node.mesh as ArrayMesh
	var rest: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var moved: PackedVector3Array = mesh.surface_get_blend_shape_arrays(0)[open.index][Mesh.ARRAY_VERTEX]
	var furthest := 0.0
	for i in rest.size():
		var offset := moved[i] if mesh.blend_shape_mode == Mesh.BLEND_SHAPE_MODE_RELATIVE else moved[i] - rest[i]
		furthest = maxf(furthest, offset.length())
	assert_float(furthest).is_greater(0.001)


## Mash: a shape face. Her shout opens her own mouth shapes, her blink shuts the lids, and her voice
## lines have a mouth to move.
func test_mash_shouts_blinks_and_can_speak() -> void:
	var face := _view("mash")._face
	assert_object(face).is_not_null()
	face.set_expression(&"shout")
	_tick(face, 60)
	var asked := _want(face, "oral_mshout", &"shout")
	assert_float(asked).is_greater(0.0)
	assert_float(_on_model(face, "oral_mshout")).is_equal_approx(asked, 0.001)
	face.set_expression(&"neutral", true)
	assert_bool(face.blink_now()).is_true()
	_tick(face, face.face_set().blink_close_frames + 1)
	assert_float(_on_model(face, "eyelid_close")).is_greater(0.9)
	assert_object(face.face_set().mouth).is_not_null()

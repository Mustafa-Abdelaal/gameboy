extends GdUnitTestSuite
## Archer's heavy: one big shot. Its data holds together, his own clip has the recoil Star Rail's lacks, and its three
## hits read as one blow.

const CLIP := &"Archer_Heavy_Shot"


func test_the_timeline_is_valid_and_uses_his_own_clip() -> void:
	var timeline := load("res://content/presentation/timelines/archer_heavy.tres") as MoveTimeline
	assert_array(timeline.validate()).is_empty()
	var skin := load("res://content/skins/archer_default.tres") as SkinData
	assert_array(skin.move_anims[&"archer_heavy"]).contains_exactly([StringName("custom/%s" % CLIP)])
	assert_bool((load("res://assets/characters/archer/archer_anims.res") as AnimationLibrary).has_animation(CLIP)).is_true()


func test_the_shot_throws_his_body_back() -> void:
	var clip := (load("res://assets/characters/archer/archer_anims.res") as AnimationLibrary).get_animation(CLIP)
	var hips := -1
	for i in clip.get_track_count():
		if clip.track_get_type(i) == Animation.TYPE_POSITION_3D and String(clip.track_get_path(i)).ends_with("Hips"):
			hips = i
	assert_int(hips).is_greater_equal(0)
	var before := clip.position_track_interpolate(hips, 1.94)
	var after := clip.position_track_interpolate(hips, 2.12)
	assert_float(before.distance_to(after)).is_greater(0.12)


func _hit(index: int, amount: int, left: int, crit: bool, move: MoveData) -> BattleEvent:
	var ev := BattleEvent.new(BattleEvent.Type.DAMAGE_DEALT)
	ev.move = move
	ev.hit_index = index
	ev.amount = amount
	ev.value = left
	ev.is_crit = crit
	return ev


func test_the_hits_of_one_blow_show_one_number() -> void:
	var move := load("res://content/moves/archer_heavy.tres") as MoveData
	assert_int(move.hit_count()).is_equal(3)
	var sum := BlowTotal.new()
	assert_array(sum.add(_hit(0, 32, 200, false, move))).is_empty()
	assert_array(sum.add(_hit(1, 32, 168, true, move))).is_empty()
	assert_array(sum.add(_hit(2, 103, 65, false, move))).is_equal([167, true])
	assert_array(sum.add(_hit(0, 40, 0, false, move))).is_equal([40, false])  # it ends the target: no later hit will show it

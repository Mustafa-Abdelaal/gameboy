extends GdUnitTestSuite
## Archer's heavy: one big shot. Its data holds together, he stays as calm as in Star Rail when he lets go (the weight
## is in the shot and the world, never in his body), and it is one single big hit.

const CLIP := &"Archer_Heavy_Shot"


func test_the_timeline_is_valid_and_uses_his_own_clip() -> void:
	var timeline := load("res://content/presentation/timelines/archer_heavy.tres") as MoveTimeline
	assert_array(timeline.validate()).is_empty()
	var skin := load("res://content/skins/archer_default.tres") as SkinData
	assert_array(skin.move_anims[&"archer_heavy"]).contains_exactly([StringName("custom/%s" % CLIP)])
	assert_bool((load("res://assets/characters/archer/archer_anims.res") as AnimationLibrary).has_animation(CLIP)).is_true()


## Star Rail's own hips move 1 cm in this stretch; the thrown-back body the owner turned down moved more than 12.
func test_he_stands_steady_when_he_lets_go() -> void:
	var clip := (load("res://assets/characters/archer/archer_anims.res") as AnimationLibrary).get_animation(CLIP)
	var hips := -1
	for i in clip.get_track_count():
		if clip.track_get_type(i) == Animation.TYPE_POSITION_3D and String(clip.track_get_path(i)).ends_with("Hips"):
			hips = i
	assert_int(hips).is_greater_equal(0)
	var aiming := clip.position_track_interpolate(hips, 1.0)
	for picture in range(60, 129):  # from the held aim to just after the release at 1.95
		var now := clip.position_track_interpolate(hips, picture / 60.0)
		assert_float(aiming.distance_to(now)).is_less(0.03)


func _hit(index: int, amount: int, left: int, crit: bool, move: MoveData) -> BattleEvent:
	var ev := BattleEvent.new(BattleEvent.Type.DAMAGE_DEALT)
	ev.move = move
	ev.hit_index = index
	ev.amount = amount
	ev.value = left
	ev.is_crit = crit
	return ev


func test_the_heavy_is_one_hit_with_the_same_total() -> void:
	var move := load("res://content/moves/archer_heavy.tres") as MoveData
	assert_int(move.hit_count()).is_equal(1)
	assert_float((move.effects[0] as DamageEffect).multiplier).is_equal_approx(1.56, 0.001)
	assert_int(move.energy_gain).is_equal(28)
	assert_int(move.skill_point_change).is_equal(-1)


## His own heavy is one hit now, so the adding up is tried on a copy split into three.
func test_the_hits_of_one_blow_show_one_number() -> void:
	var move := (load("res://content/moves/archer_heavy.tres") as MoveData).duplicate() as MoveData
	var split := move.effects[0].duplicate() as DamageEffect
	split.hits = 3
	var effects: Array[EffectData] = [split]
	move.effects = effects
	assert_int(move.hit_count()).is_equal(3)
	var sum := BlowTotal.new()
	assert_array(sum.add(_hit(0, 32, 200, false, move))).is_empty()
	assert_array(sum.add(_hit(1, 32, 168, true, move))).is_empty()
	assert_array(sum.add(_hit(2, 103, 65, false, move))).is_equal([167, true])
	assert_array(sum.add(_hit(0, 40, 0, false, move))).is_equal([40, false])  # it ends the target: no later hit will show it

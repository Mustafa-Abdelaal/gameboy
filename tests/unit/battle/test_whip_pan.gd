extends GdUnitTestSuite
## The basic attack's whip-pan (B19): the basic_melee timeline starts it, and it ends on the
## framing the attack_track shot gives, so the punch-in that follows does not jump.

const RIG_PATH := "res://content/presentation/camera/camera_rig.tres"
const TIMELINE_PATH := "res://content/presentation/timelines/basic_melee.tres"
const MOVE_NAME := &"whip_pan"
## Welt's slot and the one enemy of the rehearsal battle.
const HERO_AT := Vector3(-3.3, 0, -0.3)
const FOE_AT := Vector3(6.6, 0, -6.2)
const MAX_JUMP_METRES := 0.15
const MAX_LOOK_JUMP_METRES := 0.15
const MAX_ROLL_JUMP := 0.5
const MAX_FOV_JUMP := 0.5


func test_the_basic_melee_timeline_starts_the_whip_pan() -> void:
	var timeline := load(TIMELINE_PATH) as MoveTimeline
	var starts := 0
	for cue in timeline.cues:
		if cue.kind == &"camera_move" and cue.name == MOVE_NAME:
			starts += 1
			assert_int(cue.frame).is_less(0)  # it plays before the blow lands
	assert_int(starts).is_equal(1)


func test_the_rig_has_the_whip_pan_and_it_is_valid() -> void:
	var rig := load(RIG_PATH) as CameraRig
	var move := rig.move(MOVE_NAME)
	assert_object(move).is_not_null()
	assert_int(move.validate().size()).is_equal(0)
	# fast: 4 to 6 frames at 30 fps
	assert_int(move.keys[move.keys.size() - 1].frame).is_between(4, 6)


func test_the_whip_pan_ends_where_the_punch_in_starts() -> void:
	var rig := load(RIG_PATH) as CameraRig
	var move := rig.move(MOVE_NAME)
	var last := move.keys[move.keys.size() - 1]
	var landing := last.pose_for(HERO_AT, FOE_AT, Vector3.RIGHT)
	# the attack_track shot is what the camera held before this move existed, and what contact_punch blends from
	var ctx := CameraDirector.Context.make(HERO_AT, FOE_AT, FOE_AT, true)
	var held := CameraDirector.pose_for(rig.shot(&"attack_track"), ctx)
	assert_float(landing.position.distance_to(held.position)).is_less(MAX_JUMP_METRES)
	assert_float(landing.look.distance_to(held.look)).is_less(MAX_LOOK_JUMP_METRES)
	assert_float(absf(landing.roll - held.roll)).is_less(MAX_ROLL_JUMP)
	assert_float(absf(landing.fov - held.fov)).is_less(MAX_FOV_JUMP)

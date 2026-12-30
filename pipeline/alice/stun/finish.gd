extends SceneTree
## Two fixes on Alice's three imported stun clips. Run once, right after the import (build.sh does).
## 1. Drop every position and scale track except the hips': import_clip.gd writes the extra bones' positions in the
##    source file's bone axes, which differ from hers (thin limbs, hair flying off).
## 2. The recovery ends in Saber's sword stance (right arm held straight out). Ease it into the first pose of
##    Alice's own idle instead: the arms first, then the rest of the body.

const LIB := "res://assets/characters/alice/alice_imported.res"
const IDLE := "HSR_Idle_HandOnHip"
const ARM_PARTS := ["Shoulder", "Arm", "Hand"]
const ARMS_EASE := Vector2(0.35, 1.0)  # seconds into the recovery: from the clip to the idle pose
const BODY_EASE := Vector2(0.7, 1.6)
const CLIPS := ["Shared_saber_stagger_start", "Shared_saber_stagger_loop", "Shared_saber_stagger_recover"]


func _init() -> void:
	var lib := load(LIB) as AnimationLibrary
	for clip in CLIPS:
		var anim := lib.get_animation(clip)
		for t in range(anim.get_track_count() - 1, -1, -1):
			var moves := anim.track_get_type(t) != Animation.TYPE_ROTATION_3D
			if moves and not String(anim.track_get_path(t)).ends_with(":Hips"):
				anim.remove_track(t)
		if clip.ends_with("recover"):
			_into_idle(anim, lib.get_animation(IDLE))
		print("finish: %s, %d tracks, %.2f s" % [clip, anim.get_track_count(), anim.length])
	quit(0 if ResourceSaver.save(lib) == OK else 1)


## Turns the end of `anim` into the first pose of `idle`, track by track.
func _into_idle(anim: Animation, idle: Animation) -> void:
	for t in anim.get_track_count():
		var path := anim.track_get_path(t)
		var kind := anim.track_get_type(t)
		var other := idle.find_track(path, kind)
		if other < 0:
			continue
		var ease := BODY_EASE
		for part: String in ARM_PARTS:
			if String(path).get_slice(":", 1).contains(part):
				ease = ARMS_EASE
		for k in anim.track_get_key_count(t):
			var weight := smoothstep(ease.x, ease.y, anim.track_get_key_time(t, k))
			var value: Variant = anim.track_get_key_value(t, k)
			if kind == Animation.TYPE_ROTATION_3D:
				var to := idle.rotation_track_interpolate(other, 0.0)
				anim.track_set_key_value(t, k, (value as Quaternion).slerp(to, weight))
			else:
				var to := idle.position_track_interpolate(other, 0.0)
				anim.track_set_key_value(t, k, (value as Vector3).lerp(to, weight))

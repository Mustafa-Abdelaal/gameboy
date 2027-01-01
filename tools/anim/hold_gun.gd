extends SceneTree
## Puts a grafted gun (tools/pipeline/graft_gun.py) in one hand for every clip of a library made for another
## body: the gun stays fixed in the palm, barrel along the fingers, sights toward the thumb. The gun bone is
## parented to the hips, so its place is written out frame by frame. The donor's own gun movement (holster,
## spins) is replaced. It also takes the face tracks out: they put the donor's face bones (joint_face and
## everything under it) where his face is, which on another head pulls the face out of place.
## Run it again after the clips step.
##
##   godot --headless --script res://tools/anim/hold_gun.gd -- --model=res://x.tscn --lib=res://x.res
##         [--hand=LeftHand] [--holster-near=0.26]
##
## --holster-near (metres): while the hand is that close to its own hip joint (a hand on the hip, where a held gun
## would lie across the waist), the gun sits in a holster on the outside of that thigh instead: barrel down,
## grip to the back. It leaves the holster once the hand is HOLSTER_SLACK further away.

const PoseLib := preload("res://tools/anim/pose_lib.gd")
const GUN := "Gun_00_JNT"
const MESH := "Body_Weapon"
const FACE := "joint_face"
const FPS := 60.0
## How much of the gun's height, from the bottom, counts as the grip.
const GRIP_SHARE := 0.35
## Art fit of the holster, metres: the grip's middle, out from the hip joint and down the thigh.
const HOLSTER_OUT := 0.1
const HOLSTER_DOWN := 0.04
const HOLSTER_SLACK := 0.05


func _initialize() -> void:
	_run.call_deferred()


func _args() -> Dictionary:
	var r := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and "=" in a:
			var p := a.substr(2).split("=", true, 1)
			r[p[0]] = p[1]
	return r


## The middle of the grip, in the gun bone's own space (the mesh is bound there: barrel -Y, sights +Z).
func _grip(model: Node) -> Vector3:
	var mesh := (model.find_child(MESH, true, false) as MeshInstance3D).mesh
	var points: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var low := INF
	var high := -INF
	for p in points:
		low = minf(low, p.z)
		high = maxf(high, p.z)
	var sum := Vector3.ZERO
	var count := 0
	for p in points:
		if p.z < low + (high - low) * GRIP_SHARE:
			sum += p
			count += 1
	return sum / count


## Where the gun sits against the hand bone, from the hand's rest shape.
func _held(skel: Skeleton3D, hand: String, grip: Vector3) -> Transform3D:
	var side := hand.trim_suffix("Hand")
	var at := skel.get_bone_global_rest(skel.find_bone(hand))
	var middle := skel.get_bone_global_rest(skel.find_bone(side + "MiddleProximal")).origin
	var thumb := skel.get_bone_global_rest(skel.find_bone(side + "ThumbProximal")).origin
	var fingers := (middle - at.origin).normalized()
	var up := (thumb - at.origin)
	up = (up - fingers * up.dot(fingers)).normalized()
	var basis := Basis((-fingers).cross(up), -fingers, up)
	var palm := at.origin.lerp(middle, 0.7)
	return at.affine_inverse() * Transform3D(basis, palm - basis * grip)


## Where the gun sits against the thigh bone when holstered, from the thigh's rest shape.
func _holstered(skel: Skeleton3D, side: String, grip: Vector3) -> Transform3D:
	var at := skel.get_bone_global_rest(skel.find_bone(side + "UpperLeg"))
	var down := (skel.get_bone_global_rest(skel.find_bone(side + "LowerLeg")).origin - at.origin).normalized()
	var ahead := (Vector3.BACK - down * Vector3.BACK.dot(down)).normalized()  # a hero looks along +Z
	var basis := Basis((-down).cross(ahead), -down, ahead)
	var out := Vector3.RIGHT if side == "Left" else Vector3.LEFT  # a hero's left is +X
	var spot := at.origin + out * HOLSTER_OUT + down * HOLSTER_DOWN
	return at.affine_inverse() * Transform3D(basis, spot - basis * grip)


func _drop_face_tracks(anim: Animation, skel: Skeleton3D) -> int:
	var face := skel.find_bone(FACE)
	var dropped := 0
	for i in range(anim.get_track_count() - 1, -1, -1):
		var bone := skel.find_bone(String(anim.track_get_path(i).get_concatenated_subnames()))
		while bone >= 0 and bone != face:
			bone = skel.get_bone_parent(bone)
		if face >= 0 and bone == face:
			anim.remove_track(i)
			dropped += 1
	return dropped


func _run() -> void:
	var args := _args()
	var hand := String(args.get("hand", "LeftHand"))
	var lib := load(String(args["lib"])) as AnimationLibrary
	var model: Node3D = (load(String(args["model"])) as PackedScene).instantiate()
	root.add_child(model)
	var skel := PoseLib.find_skeleton(model)
	for n in model.find_children("*", "AnimationPlayer", true, false):
		n.get_parent().remove_child(n)
		n.free()
	var held := _held(skel, hand, _grip(model))
	var gun := skel.find_bone(GUN)
	var side := hand.trim_suffix("Hand")
	var near := float(args.get("holster-near", 0.0))
	var holster := _holstered(skel, side, _grip(model))
	var player := AnimationPlayer.new()
	PoseLib.player_root_for(model, skel, lib.get_animation(lib.get_animation_list()[0])).add_child(player)
	player.add_animation_library("lib", lib)
	var face_tracks := 0
	var changed := 0
	for clip in lib.get_animation_list():
		var anim := lib.get_animation(clip)
		face_tracks += _drop_face_tracks(anim, skel)
		var prefix := String(anim.track_get_path(0).get_concatenated_names())
		for i in range(anim.get_track_count() - 1, -1, -1):
			if String(anim.track_get_path(i).get_concatenated_subnames()) == GUN:
				anim.remove_track(i)
		var places: Array[Vector3] = []
		var turns: Array[Quaternion] = []
		var times: Array[float] = []
		var away := false  # the gun is in the holster
		var in_holster := 0
		var closest := INF
		for f in int(ceil(anim.length * FPS)) + 1:
			var t := minf(f / FPS, anim.length)
			skel.reset_bone_poses()
			player.play("lib/" + clip)
			player.seek(t, true)
			player.pause()
			var parent := skel.get_bone_global_pose(skel.get_bone_parent(gun))
			var at_hand := skel.get_bone_global_pose(skel.find_bone(hand))
			var thigh := skel.get_bone_global_pose(skel.find_bone(side + "UpperLeg"))
			var gap := at_hand.origin.distance_to(thigh.origin)
			closest = minf(closest, gap)
			away = gap < near + (HOLSTER_SLACK if away else 0.0)
			in_holster += int(away)
			var local := parent.affine_inverse() * (thigh * holster if away else at_hand * held)
			times.append(t)
			places.append(local.origin)
			turns.append(local.basis.get_rotation_quaternion())
		var path := NodePath("%s:%s" % [prefix, GUN])
		var position_track := anim.add_track(Animation.TYPE_POSITION_3D)
		var rotation_track := anim.add_track(Animation.TYPE_ROTATION_3D)
		anim.track_set_path(position_track, path)
		anim.track_set_path(rotation_track, path)
		for k in times.size():
			anim.position_track_insert_key(position_track, times[k], places[k])
			anim.rotation_track_insert_key(rotation_track, times[k], turns[k])
		changed += 1
		print("%s: holstered %d of %d frames, closest hand %.2f m" % [clip, in_holster, times.size(), closest])
	var err := ResourceSaver.save(lib, String(args["lib"]))
	print("hold_gun: %d clips, gun in %s, %d face tracks dropped, save %s" % [changed, hand, face_tracks, error_string(err)])
	quit(0 if err == OK else 1)

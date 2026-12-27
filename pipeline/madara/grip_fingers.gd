extends SceneTree
## Closes Madara's right hand round the war fan's handle in his borrowed clips (other heroes', which hold an open
## hand) and in his own built moves. It SETS the right-hand finger keys (no stacking: safe to run twice) in
## madara_imported.res (every Shared_ clip) and madara_anims.res (his Madara_ clips); the body model is not
## touched. Run it again after every re-import or new build of his clips:
##   tools/heavy.sh tools/godot.sh headless --script res://pipeline/madara/grip_fingers.gd
const PoseLib := preload("res://tools/anim/pose_lib.gd")

const MODEL := "res://assets/characters/madara/madara_model.tscn"
const LIBS := {  # library file -> the clips in it that are his to hold the fan in
	"res://assets/characters/madara/madara_imported.res": "Shared_",
	"res://assets/characters/madara/madara_anims.res": "Madara_",
}
const CURL := 0.85  # 0 straight, 1 fist: the handle keeps the fist a little open
const THUMB_CURL := 0.7


func _init() -> void:
	var model: Node = load(MODEL).instantiate()
	var skeleton: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
	var pose := PoseLib.new()
	var err: String = pose.setup(skeleton, "")
	if err != "":
		printerr("grip_fingers: ", err)
		quit(1)
		return
	var clips := 0
	var code := OK
	for path_of_lib: String in LIBS:
		var lib: AnimationLibrary = load(path_of_lib)
		for clip in lib.get_animation_list():
			if not String(clip).begins_with(LIBS[path_of_lib]):
				continue
			var anim := lib.get_animation(clip)
			var base := ""
			if _moves_fingers(anim):
				continue
			for t in anim.get_track_count():
				var p := anim.track_get_path(t)
				if p.get_subname_count() > 0:
					base = String(p.get_concatenated_names())
					break
			for finger in ["Thumb", "Index", "Middle", "Ring", "Little"]:
				var segments: Array = ["Metacarpal", "Proximal", "Distal"] if finger == "Thumb" else ["Proximal", "Intermediate", "Distal"]
				for segment in segments:
					var bone: String = "Right" + finger + segment
					var i := skeleton.find_bone(bone)
					if i < 0:
						continue
					var amount := THUMB_CURL if finger == "Thumb" else CURL
					var key: Quaternion = skeleton.get_bone_rest(i).basis.get_rotation_quaternion() * pose._finger_curl(i, bone, amount, false)
					var path := NodePath("%s:%s" % [base, bone])
					var track := anim.find_track(path, Animation.TYPE_ROTATION_3D)
					if track >= 0:
						anim.remove_track(track)
					track = anim.add_track(Animation.TYPE_ROTATION_3D)
					anim.track_set_path(track, path)
					anim.rotation_track_insert_key(track, 0.0, key)
			clips += 1
		var saved := ResourceSaver.save(lib, path_of_lib)
		if saved != OK:
			code = saved
	print("grip_fingers: %d clips, save %d" % [clips, code])
	model.free()
	quit(0 if code == OK and clips > 0 else 1)


## A clip that moves the right index finger by itself (make_light.gd: hand signs) keeps its own fingers.
static func _moves_fingers(anim: Animation) -> bool:
	for t in anim.get_track_count():
		if String(anim.track_get_path(t)).ends_with(":RightIndexProximal"):
			return anim.track_get_key_count(t) > 1 and not anim.track_get_key_value(t, 0).is_equal_approx(anim.track_get_key_value(t, anim.track_get_key_count(t) / 3))
	return false

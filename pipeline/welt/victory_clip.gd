extends SceneTree
## Makes a hero's victory clip safe to play: takes a show clip from a scratch library (imported with
## `port_pack.sh --library preview`), drops every position and scale track except the hips' and adds it to the
## hero's own library. Why: import_clip.gd used to write the extra bones' positions in the source file's bone axes,
## which differ from our model's, so twist bones, hair and coat flew off (thin bent limbs, a beam out of the head).
## The tool is fixed since 30 December 2026 and a plain import_clip.sh now does the job (it also keeps the small cloth
## moves and face-bone scales this drops). Kept because the clip in the game was made with it.
##   godot --headless --script res://pipeline/welt/victory_clip.gd -- --hero=welt --clip=Adv_Ani_Idle_Show_01


func _init() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		args[a.get_slice("=", 0)] = a.get_slice("=", 1)
	var hero: String = args.get("--hero", "")
	var clip: String = args.get("--clip", "")
	var dir := "res://assets/characters/%s/%s_" % [hero, hero]
	var from := load(dir + "preview.res") as AnimationLibrary
	var into := load(dir + "imported.res") as AnimationLibrary
	if from == null or into == null or not from.has_animation(clip):
		push_error("victory_clip: missing library or clip for '%s' '%s'" % [hero, clip])
		quit(1)
		return
	var anim := from.get_animation(clip).duplicate(true) as Animation
	for t in range(anim.get_track_count() - 1, -1, -1):
		var moves := anim.track_get_type(t) != Animation.TYPE_ROTATION_3D
		if moves and not String(anim.track_get_path(t)).ends_with(":Hips"):
			anim.remove_track(t)
	if into.has_animation(clip):
		into.remove_animation(clip)
	into.add_animation(clip, anim)
	var err := ResourceSaver.save(into)
	print("victory_clip: %s %s, %d tracks, %.2f s" % [hero, clip, anim.get_track_count(), anim.length])
	quit(0 if err == OK else 1)

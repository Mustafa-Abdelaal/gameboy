extends SceneTree
## Builds the standard animation recipes for any humanoid model and saves one AnimationLibrary.
## Usage (headless):
##   tools/godot.sh headless --script res://tools/anim/build_library.gd -- \
##     --model res://assets/characters/<scene>.tscn --out res://path/lib.res \
##     [--recipes all|Idle,Hit,...] [--library-name custom] [--mirror-variants] \
##     [--skeleton-path <path>] [--bonemap res://tools/anim/bonemaps/x.json] [--no-clearance]
## Body clearance (body_clearance.gd) pushes arms out of the body and dress in every clip;
## --no-clearance turns it off.
## Clips already in --out that this run does not build from a recipe (the finished moves `move.sh keep` stored there) are
## carried over unchanged. --drop-other-clips turns that off and deletes them.
## --mirror-variants also saves "<Name>_Mirror" (left/right swapped) for every recipe.
## Track paths: "%Name" if the skeleton has a unique name, else its path from the model root;
## --skeleton-path overrides. Attach the library to an AnimationPlayer (child of the model root,
## or next to the glb for "%" paths) under the name given by --library-name (default "custom").

const PoseLib := preload("res://tools/anim/pose_lib.gd")
const BodyClearance := preload("res://tools/anim/body_clearance.gd")
const WeaponTracks := preload("res://tools/anim/weapon_tracks.gd")


func _args() -> Dictionary:
	var r := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"):
			var p := a.substr(2).split("=", true, 1)
			r[p[0]] = p[1] if p.size() > 1 else "true"
	# also support "--key value" pairs
	var raw := OS.get_cmdline_user_args()
	for i in raw.size() - 1:
		if raw[i].begins_with("--") and not "=" in raw[i] and not raw[i + 1].begins_with("--"):
			r[raw[i].substr(2)] = raw[i + 1]
	return r


func _initialize() -> void:
	var args := _args()
	if not args.has("model") or not args.has("out"):
		printerr("usage: --model res://x.tscn --out res://lib.res [--recipes all|A,B] [--library-name custom] [--mirror-variants]")
		quit(2)
		return
	var packed := load(String(args["model"])) as PackedScene
	if packed == null:
		printerr("build_library: cannot load model ", args["model"])
		quit(1)
		return
	var model: Node = packed.instantiate()
	var skel := PoseLib.find_skeleton(model)
	if skel == null:
		printerr("build_library: no Skeleton3D in ", args["model"])
		model.free()
		quit(1)
		return
	var rig := PoseLib.new()
	var err := rig.setup(skel, String(args.get("bonemap", "")))
	if err != "":
		printerr("build_library: ", err)
		model.free()
		quit(1)
		return
	rig.use_weapons(WeaponTracks.config_for(String(args["model"])))
	var skel_path := String(args.get("skeleton-path", PoseLib.default_skel_path(model, skel)))
	var lib_name := String(args.get("library-name", "custom"))
	print("rig: %s, %d bones, map: %s, hips height %.3f (position scale %.2f), arm tilt applied: L %.1f R %.1f deg" % [
		skel.name, rig.n_bones, rig.map_name, rig.rest_g[rig.hips_idx].origin.y, rig.pos_scale,
		rig.arm_correction_deg["Left"], rig.arm_correction_deg["Right"]])
	if not rig.missing_optional.is_empty():
		print("note: optional bones missing (ignored): ", ", ".join(rig.missing_optional))

	var clearance: BodyClearance = null
	if not args.has("no-clearance"):
		clearance = BodyClearance.new()
		clearance.setup(model, rig)
		print(clearance.describe())

	var recipes := PoseLib.load_all_recipes(String(args["model"]))
	var wanted: Array = recipes.keys()
	wanted.sort()
	var sel := String(args.get("recipes", "all"))
	if sel != "all":
		wanted = Array(sel.split(",", false))
	var lib := AnimationLibrary.new()
	var failed := false
	for nm in wanted:
		if not recipes.has(nm):
			printerr("build_library: no recipe '%s' (have: %s)" % [nm, ", ".join(recipes.keys())])
			failed = true
			continue
		var variants: Array = [[nm, false]]
		if args.has("mirror-variants"):
			variants.append([nm + "_Mirror", true])
		for v in variants:
			var res: Dictionary = rig.build(recipes[nm], skel_path, v[1])
			if res.has("error"):
				printerr("build_library: ", res["error"])
				failed = true
				continue
			var anim: Animation = res["anim"]
			for w in res["warnings"]:
				print("WARNING %s: %s" % [v[0], w])
			if clearance != null:
				var placed := anim.duplicate(true) as Animation
				print(clearance.fix_note(v[0], anim))
				_keep_arms(anim, placed, rig, res["hand_sides"])
				_keep_touch(anim, placed, rig, recipes[nm].get("touch", {}), v[1] != bool(recipes[nm].get("mirror", false)))
				if not res["hand_sides"].is_empty():
					print("note %s: %s arm(s) placed by hand channels are not moved by clearance; look at the strip" % [
						v[0], " and ".join(res["hand_sides"])])
			var weapon_err := WeaponTracks.add(anim, String(args["model"]), recipes[nm].get("weapons", {}),
				v[1] != bool(recipes[nm].get("mirror", false)))
			if weapon_err != "":
				printerr("build_library: ", v[0], ": ", weapon_err)
				failed = true
				continue
			lib.add_animation(v[0], anim)
			print("built %-22s length %.2fs  tracks %d  %s" % [v[0], anim.length, anim.get_track_count(), "loop" if anim.loop_mode == Animation.LOOP_LINEAR else ""])
	if failed:
		model.free()
		quit(1)
		return
	if not args.has("drop-other-clips") and FileAccess.file_exists(String(args["out"])):
		var old := ResourceLoader.load(String(args["out"]), "AnimationLibrary", ResourceLoader.CACHE_MODE_IGNORE) as AnimationLibrary
		if old == null:
			printerr("build_library: cannot read the library already at ", args["out"], ", so nothing was saved")
			model.free()
			quit(1)
			return
		var carried: Array[String] = []
		for nm in old.get_animation_list():
			if not lib.has_animation(nm):
				lib.add_animation(nm, old.get_animation(nm))
				carried.append(String(nm))
		print("carried over %d clip(s) that no recipe of this run builds: %s" % [carried.size(), ", ".join(carried)])
	var save_err := ResourceSaver.save(lib, String(args["out"]))
	print("saved ", args["out"], " (", lib.get_animation_list().size(), " clips; attach as library '", lib_name, "', track paths '", skel_path, ":Bone') err=", save_err)
	model.free()
	quit(0 if save_err == OK else 1)


## Clearance must not move an arm the recipe placed by position: put those arm tracks back.
func _keep_arms(anim: Animation, placed: Animation, rig: PoseLib, sides: Array) -> void:
	for side in sides:
		for bone in ["UpperArm", "LowerArm", "Hand"]:
			var bone_name: String = rig.names[rig.hmap[side + bone]]
			for i in placed.get_track_count():
				var path := placed.track_get_path(i)
				if path.get_concatenated_subnames() == bone_name:
					anim.remove_track(anim.find_track(path, placed.track_get_type(i)))
					placed.copy_track(i, anim)


## Seconds before and after a touch in which clearance takes over again.
const TOUCH_FADE := 0.1

## While a hand touches the hero's own body ("touch" of a recipe, written by gesture_chain.py) clearance must not push
## that arm away: there the arm stays where the recipe put it, and fades back to the cleared one outside.
func _keep_touch(anim: Animation, placed: Animation, rig: PoseLib, touch: Dictionary, mirror: bool) -> void:
	for hand: String in touch:
		var side := "Right" if (hand == "R") != mirror else "Left"
		for bone in ["UpperArm", "LowerArm", "Hand"]:
			var bone_name: String = rig.names[rig.hmap[side + bone]]
			for i in placed.get_track_count():
				var path := placed.track_get_path(i)
				if path.get_concatenated_subnames() != bone_name or placed.track_get_type(i) != Animation.TYPE_ROTATION_3D:
					continue
				var j := anim.find_track(path, Animation.TYPE_ROTATION_3D)
				for k in anim.track_get_key_count(j):
					var t := anim.track_get_key_time(j, k)
					var share := 0.0
					for span: Array in touch[hand]:
						share = maxf(share, 1.0 - clampf(maxf(float(span[0]) - t, t - float(span[1])) / TOUCH_FADE, 0.0, 1.0))
					var was := (anim.track_get_key_value(j, k) as Quaternion).normalized()
					anim.track_set_key_value(j, k, was.slerp(placed.rotation_track_interpolate(i, t).normalized(), smoothstep(0.0, 1.0, share)))

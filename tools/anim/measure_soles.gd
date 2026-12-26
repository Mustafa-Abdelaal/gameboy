extends SceneTree
## Measures how high each skin's soles stand above the floor (y = 0 of the model scene) in the first
## frame of its idle clip, and prints a table. Run it with tools/anim/measure_soles.sh. See
## docs/pipeline/body-profiles.md ("Floor offset"). Args after "--":
##   [--skins=kiana_default,welt_default]  only these skins (default: every skin with a model scene)
##   [--no-offset=1]                       leave the models where the scene puts them (the "before" table);
##                                         without it each model is lowered by its profile's floor_offset,
##                                         as the battle view and the workshop do (the "after" table)
##   [--write=1]                           measure without any offset and write floor_offset into
##                                         content/body_profiles/<id>.tres (0 for a profile with floats = true)
## The sole is the lowest vertex carried by a foot or toe bone (same rule as tools/anim/body_measure.gd), so
## hair and capes hanging lower do not count. A model without a humanoid skeleton (the box-robot enemies)
## uses its lowest vertex. Lengths are in the model scene's own scale (what BodyProfile stores).

const SoleHeight := preload("res://tools/anim/sole_height.gd")
const SKIN_DIR := "res://content/skins"
const PROFILE_DIR := "res://content/body_profiles"
const CONFIG_PATH := "res://content/presentation/battle_presentation.tres"


func _initialize() -> void:
	_main.call_deferred()


func _main() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"):
			var kv := a.substr(2).split("=", true, 1)
			args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var only := PackedStringArray()
	if args.has("skins"):
		only = String(args["skins"]).split(",", false)
	var write := args.has("write")
	var apply_offset := not args.has("no-offset") and not write
	var config := load(CONFIG_PATH) as BattlePresentationConfig
	var profiles := {}   # model scene path -> BodyProfile
	for f in DirAccess.get_files_at(PROFILE_DIR):
		var p := load("%s/%s" % [PROFILE_DIR, f]) as BodyProfile if f.ends_with(".tres") else null
		if p != null and p.model_scene != "":
			profiles[p.model_scene] = p
	var skins: Array[SkinData] = []
	for f in DirAccess.get_files_at(SKIN_DIR):
		if f.ends_with(".tres"):
			var s := load("%s/%s" % [SKIN_DIR, f]) as SkinData
			s = s.worn() if s != null else null
			if s != null and s.model_scene != null and (only.is_empty() or only.has(String(s.id))):
				skins.append(s)
	print("| Skin | Scene | How | Idle clip | Rest sole (cm) | Idle sole (cm) | Over the whole idle (cm) | Offset used (cm) | Idle sole in battle (cm) |")
	print("|---|---|---|---|---|---|---|---|---|")
	var measured := {}   # scene path -> idle sole height (model units) of the first skin using it
	for skin in skins:
		var path := skin.model_scene.resource_path
		var n := skin.model_scene.instantiate() as Node3D
		root.add_child(n)
		await process_frame
		var offset := 0.0
		if apply_offset and profiles.has(path):
			offset = (profiles[path] as BodyProfile).floor_offset
		n.position.y = -offset
		var anim := n.find_child("AnimationPlayer", true, false) as AnimationPlayer
		var clip := SoleHeight.idle_clip(skin, config, anim)
		var r := SoleHeight.idle_sole(n, clip, [0.125, 0.25, 0.375, 0.5, 0.625, 0.75, 0.875])
		var scale := (skin.model_scale if skin.model_scale > 0.0 else config.model_scale) * (skin.body_scale if skin.body_scale > 0.0 else 1.0)
		var span := "%.1f to %.1f" % [float(r["low"]) * 100.0, float(r["high"]) * 100.0] if r["how"] == "soles" and clip != &"" else ""
		print("| %s | %s | %s | %s | %.1f | %.1f | %s | %.1f | %.1f |" % [skin.id, path.get_file(), r["how"],
				clip if clip != &"" else "-", float(r["rest"]) * 100.0 + offset * 100.0, float(r["idle"]) * 100.0, span,
				offset * 100.0, float(r["idle"]) * scale * 100.0])
		if not measured.has(path):
			measured[path] = float(r["idle"]) + offset
		n.queue_free()
		await process_frame
	if write:
		for path in measured:
			if not profiles.has(path):
				continue
			var p := profiles[path] as BodyProfile
			p.floor_offset = 0.0 if p.floats else snappedf(float(measured[path]), 0.001)
			var err := ResourceSaver.save(p, p.resource_path)
			print("floor_offset %s = %.3f (%s)" % [p.id, p.floor_offset, "saved" if err == OK else "error %d" % err])
	quit(0)

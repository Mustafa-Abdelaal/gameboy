extends RefCounted
## How high a posed model's soles stand above y = 0 (the floor) of its scene. Shared by
## tools/anim/measure_soles.gd (prints the table, writes BodyProfile.floor_offset) and by
## tools/validate_content.gd (checks the soles are on the floor once the offset is applied).
## See docs/pipeline/body-profiles.md ("Floor offset").

const PoseLib := preload("res://tools/anim/pose_lib.gd")
const BodyMeasure := preload("res://tools/anim/body_measure.gd")
const IDLE_ALIASES: Array[StringName] = [&"Idle", &"Idle_Loop", &"Pistol_Idle"]  # as CombatantView.CLIP_ALIASES


## The idle clip the battle view plays for this skin: the skin's own, the config's, then the aliases
## (the animation maps hold no idle rows). Empty when the model has no animation player or no idle.
static func idle_clip(skin: SkinData, config: BattlePresentationConfig, anim: AnimationPlayer) -> StringName:
	if anim == null:
		return &""
	var candidates: Array = [skin.anim_idle]
	if config != null:
		candidates.append(config.anim_idle)
	candidates.append_array(IDLE_ALIASES)
	for c in candidates:
		if StringName(c) != &"" and anim.has_animation(StringName(c)):
			return StringName(c)
	return &""


## Sole height (scene metres) in the first frame of `clip` (the rest pose when `clip` is empty or the model has no
## humanoid skeleton and so no animation to play). `model` must be in the scene tree. Returns INF when the model
## has nothing to measure. `fractions` are extra moments of the clip (0..1 of its length) to read as well;
## the lowest and highest height over them all come back as `low` and `high`.
static func idle_sole(model: Node3D, clip: StringName, fractions: Array = []) -> Dictionary:
	var sk := PoseLib.find_skeleton(model)
	var rig = PoseLib.new() if sk != null else null
	if rig == null or rig.setup(sk, "") != "":
		var y := _lowest_vertex(model)
		return {"how": "mesh", "rest": y, "idle": y, "low": y, "high": y}
	sk.reset_bone_poses()
	var rest := _soles(model, rig, sk)
	var idle := rest
	var low := rest
	var high := rest
	var anim := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if anim != null and clip != &"":
		anim.play(clip)
		anim.seek(0.0, true)
		anim.advance(0.0)
		idle = _soles(model, rig, sk)
		low = idle
		high = idle
		var length := anim.get_animation(clip).length
		for f in fractions:
			anim.seek(length * float(f), true)
			anim.advance(0.0)
			var y := _soles(model, rig, sk)
			low = minf(low, y)
			high = maxf(high, y)
		anim.seek(0.0, true)
		anim.advance(0.0)
	return {"how": "soles", "rest": rest, "idle": idle, "low": low, "high": high, "motion_scale": sk.motion_scale}


## Lowest sole vertex height with the skeleton as it is now (rig.rest_g replaced by the current pose).
static func _soles(model: Node3D, rig, sk: Skeleton3D) -> float:
	var saved: Array[Transform3D] = rig.rest_g.duplicate()
	for i in rig.n_bones:
		rig.rest_g[i] = sk.get_bone_global_pose(i)
	var ys: Vector2 = BodyMeasure._skinned_y_range(model, rig)
	rig.rest_g = saved
	return ys.x


## Lowest vertex of every visible unskinned mesh (the box-robot enemies).
static func _lowest_vertex(model: Node3D) -> float:
	var lo := INF
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		for s in mi.mesh.get_surface_count():
			for v in (mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
				lo = minf(lo, (mi.global_transform * v).y)
	return lo

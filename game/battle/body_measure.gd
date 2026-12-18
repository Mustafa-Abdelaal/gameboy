class_name BodyMeasure
extends RefCounted
## How tall a fighter stands (metres, feet to the top of the model), for camera framing
## (CameraShot.size_from). Read once, when the view is spawned.


## The measured height, or the capsule height x the skin's body_scale when nothing can be measured.
static func height_of(view: CombatantView, config: BattlePresentationConfig, registry: ContentRegistry) -> float:
	var skin: SkinData = view._skin
	var fallback := config.capsule_height * (skin.body_scale if skin != null else 1.0)
	var model: Node3D = view._model
	if skin == null or model == null or skin.model_scene == null:
		return fallback
	for profile: BodyProfile in registry.all_of(&"BodyProfile"):
		if profile.model_scene == skin.model_scene.resource_path and profile.height > 0.0:
			return profile.height * model.scale.y
	var top := 0.0
	var to_view := view.global_transform.affine_inverse()
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if mesh.mesh != null:
			top = maxf(top, ((to_view * mesh.global_transform) * mesh.get_aabb()).end.y)
	return top if top > 0.0 else fallback

class_name FrozenCopy
extends Node3D
## A second body of a fighter, standing still in one pose of one of its clips: the big hooded copies beside the Flame
## Reaver while he towers over the team. A piece of an effect scene, it goes away with it. Presentation only.

@export var skin: SkinData
@export var clip: StringName
## The second of the clip whose pose it holds.
@export var at_second := 0.0
## Meshes to leave out (a weapon).
@export var without: Array[StringName] = []
## The edge of light round it, as in ToonLook's own rim; the alpha is how strong.
@export var edge := Color(0, 0, 0, 0)
## A colour laid over the body, as in ToonLook's tint; the alpha is how much of it.
@export var tint := Color(0, 0, 0, 0)
## The bone that stands on this node's own spot; the clip carries the body away from it.
@export var centre_bone := &"Hips"


func _ready() -> void:
	if skin == null or skin.model_scene == null:
		push_warning("frozen copy: no skin with a model")
		return
	var body := skin.model_scene.instantiate() as Node3D
	add_child(body)
	var meshes := body.find_children("*", "MeshInstance3D", true, false)
	for mesh: MeshInstance3D in meshes:
		if StringName(mesh.name) in without:
			mesh.hide()
	if skin.toon_preset != null:
		ToonLook.apply(meshes, skin.toon_preset, skin.recolour)
	var lin := edge.srgb_to_linear()
	for mesh: MeshInstance3D in meshes:
		mesh.set_instance_shader_parameter("edge_glow", Vector4(lin.r, lin.g, lin.b, edge.a))
		mesh.set_instance_shader_parameter("tint", Vector4(tint.r, tint.g, tint.b, tint.a))
	var players := body.find_children("*", "AnimationPlayer", true, false)
	if players.is_empty() or not (players[0] as AnimationPlayer).has_animation(clip):
		push_warning("frozen copy: %s has no clip %s" % [skin.id, clip])
		return
	var player := players[0] as AnimationPlayer
	player.play(clip)
	player.speed_scale = 0.0
	player.seek(at_second, true)
	player.advance(0.0)
	for skeleton: Skeleton3D in body.find_children("*", "Skeleton3D", true, false):
		var bone := skeleton.find_bone(centre_bone)
		if bone >= 0:
			var spot := global_transform.affine_inverse() * skeleton.global_transform * skeleton.get_bone_global_pose(bone).origin
			body.position -= spot
			return

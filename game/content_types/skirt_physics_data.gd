class_name SkirtPhysicsData
extends Resource
## Spring-bone physics for a skirt (or cape): chains of helper bones that swing and are
## pushed away from the legs by capsule colliders. Pure looks; used by SkinData.skirt_physics.

## One entry per chain, a Dictionary with keys: root (bone name), end (bone name),
## stiffness, drag, gravity (floats), radius (joint size, meters). Optional: direction and length,
## this chain's own end_bone_direction and end_bone_length. A single loose bone is a chain too (root = end),
## and needs both: its direction is the way the cloth hangs from it. Also optional: collide (true unless said); false =
## the body shapes do not push this chain, for stiff plates that sit right on the body.
@export var chains: Array[Dictionary] = []
## Direction gravity pulls the skirt (in the bone's model space).
@export var gravity_direction: Vector3 = Vector3(0, -1, 0)
## How far past the end bone the chain reaches (meters), so the hem swings too. 0 = off.
@export var end_bone_length: float = 0.0
## Which way the extended tip bone points (needs end_bone_length above 0): from_parent (Godot's
## default, along the last bone), or +x, -x, +y, -y, +z, -z (that axis of the end bone).
@export var end_bone_direction: StringName = &"from_parent"
## What the springs swing relative to: "character" (the model, so a dash of the whole body does not
## whip the cloth) or "world" (the cloth lags behind everything that moves, the old behaviour).
@export var center: StringName = &"character"
## Wind: a push on the cloth (meters per second squared, world space). (0, 0, 0) = no wind.
@export var wind: Vector3 = Vector3.ZERO
## How fast the wind swings in and out, in swings per second (a sine). 0 = a steady wind.
@export var wind_sway_hz: float = 0.0
## The pictures a second the chains' stiffness, drag and gravity are meant for. Above 0 the cloth swings the same at any
## picture rate and in slow motion (ClothPace). 0 = the engine's own way: the same numbers swing more at 30 than at 144.
@export var reference_rate: float = 0.0
## The fastest a bone of a chain may turn, in degrees per second, so short hair cannot flip over. 0 = no limit.
@export var max_turn_speed: float = 0.0
## How much of the hero's own travel (a dash, being knocked back) the cloth feels: 0 = nothing, 1 = all of it.
## This and `top_speed` need `reference_rate` above 0 and the center "character".
@export_range(0.0, 1.0) var travel_share: float = 0.0
## The fastest movement the cloth feels, in metres per second, of the body inside a clip and of the travel together.
## Anything faster (a leap home inside a clip, a teleport) counts as this. 0 = no limit.
@export var top_speed: float = 0.0
## One entry per leg capsule, a Dictionary with keys: bone (bone name), radius, height (meters),
## offset (Vector3, from the bone origin; along the bone's own axis for the middle of the limb).
@export var colliders: Array[Dictionary] = []

## The names end_bone_direction accepts, and the engine value each one means.
const DIRECTIONS := {
	&"from_parent": SpringBoneSimulator3D.BONE_DIRECTION_FROM_PARENT,
	&"+x": SpringBoneSimulator3D.BONE_DIRECTION_PLUS_X,
	&"-x": SpringBoneSimulator3D.BONE_DIRECTION_MINUS_X,
	&"+y": SpringBoneSimulator3D.BONE_DIRECTION_PLUS_Y,
	&"-y": SpringBoneSimulator3D.BONE_DIRECTION_MINUS_Y,
	&"+z": SpringBoneSimulator3D.BONE_DIRECTION_PLUS_Z,
	&"-z": SpringBoneSimulator3D.BONE_DIRECTION_MINUS_Z,
}
## The names center accepts.
const CENTERS: Array[StringName] = [&"character", &"world"]


## Problems with this data, as plain sentences (empty = fine).
func validate() -> Array[String]:
	var out: Array[String] = []
	if chains.is_empty():
		out.append("skirt physics: no chains")
	for c in chains:
		for key in ["root", "end", "stiffness", "drag", "gravity", "radius"]:
			if not c.has(key):
				out.append("skirt physics: a chain has no '%s'" % key)
		if c.get("stiffness", 0.0) < 0.0 or c.get("drag", 0.0) < 0.0 or c.get("drag", 0.0) > 1.0 or c.get("radius", 0.0) < 0.0:
			out.append("skirt physics: chain %s has a stiffness, drag (0..1) or radius out of range" % c.get("root", "?"))
		if not DIRECTIONS.has(c.get("direction", &"from_parent")) or tip_length(c) < 0.0:
			out.append("skirt physics: chain %s has an unknown direction or a negative length" % c.get("root", "?"))
		if not c.get("collide", true) is bool:
			out.append("skirt physics: chain %s has a 'collide' that is not true or false" % c.get("root", "?"))
		if c.get("root", "") == c.get("end", "") and tip_length(c) <= 0.0:
			out.append("skirt physics: chain %s is one bone, so it needs a length above 0" % c.get("root", "?"))
	if not DIRECTIONS.has(end_bone_direction):
		out.append("skirt physics: end_bone_direction '%s' is not one of %s" % [end_bone_direction, DIRECTIONS.keys()])
	if not CENTERS.has(center):
		out.append("skirt physics: center '%s' is not one of %s" % [center, CENTERS])
	if wind_sway_hz < 0.0:
		out.append("skirt physics: wind_sway_hz must not be negative")
	if reference_rate < 0.0 or max_turn_speed < 0.0:
		out.append("skirt physics: reference_rate and max_turn_speed must not be negative")
	if travel_share < 0.0 or travel_share > 1.0 or top_speed < 0.0:
		out.append("skirt physics: travel_share must be between 0 and 1, and top_speed must not be negative")
	if travel_share > 0.0 and top_speed <= 0.0:
		out.append("skirt physics: travel_share needs a top_speed above 0, or a teleport flings the cloth")
	if moves_centre() and (reference_rate == 0.0 or center != &"character"):
		out.append("skirt physics: travel_share and top_speed need a reference_rate above 0 and the center 'character'")
	for c in colliders:
		for key in ["bone", "radius", "height", "offset"]:
			if not c.has(key):
				out.append("skirt physics: a collider has no '%s'" % key)
		if c.get("radius", 0.0) <= 0.0 or c.get("height", 0.0) <= 0.0:
			out.append("skirt physics: collider %s needs a radius and height above 0" % c.get("bone", "?"))
	return out


## True when the point the springs swing round is not simply the model (travel_share, top_speed).
func moves_centre() -> bool:
	return travel_share > 0.0 or top_speed > 0.0


func tip_direction(chain: Dictionary) -> StringName:
	return chain.get("direction", end_bone_direction)


func tip_length(chain: Dictionary) -> float:
	return chain.get("length", end_bone_length)


## Where the loose end of `chain` is, seen from its last bone `bone` (what the engine does with length and direction).
func tip_point(skeleton: Skeleton3D, bone: int, chain: Dictionary) -> Vector3:
	var way := String(tip_direction(chain))
	var rest := skeleton.get_bone_rest(bone)
	var to := rest.basis.inverse() * rest.origin
	if way != "from_parent":
		to = Vector3(float(way.ends_with("x")), float(way.ends_with("y")), float(way.ends_with("z")))
		if way.begins_with("-"):
			to = -to
	return to.normalized() * tip_length(chain)


## Bone names this data uses that `skeleton` does not have (empty = all there).
func missing_bones(skeleton: Skeleton3D) -> Array[String]:
	var out: Array[String] = []
	var names: Array = []
	for c in chains:
		names.append_array([c.get("root", ""), c.get("end", "")])
	for c in colliders:
		names.append(c.get("bone", ""))
	for n in names:
		if skeleton.find_bone(n) < 0 and not out.has(String(n)):
			out.append(String(n))
	return out


## Chains whose end bone is not the root bone or one of its descendants in `skeleton` (the engine
## rejects those with "End bone must be the same as or a child of the root bone"). Names that
## are missing from the skeleton are reported by missing_bones(), not here.
func chains_outside_root(skeleton: Skeleton3D) -> Array[String]:
	var out: Array[String] = []
	for c in chains:
		var root := skeleton.find_bone(c.get("root", ""))
		var bone := skeleton.find_bone(c.get("end", ""))
		if root < 0 or bone < 0:
			continue
		while bone >= 0 and bone != root:
			bone = skeleton.get_bone_parent(bone)
		if bone < 0:
			out.append("%s -> %s" % [c["root"], c["end"]])
	return out

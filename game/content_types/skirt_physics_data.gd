class_name SkirtPhysicsData
extends Resource
## Spring-bone physics for a skirt (or cape): chains of helper bones that swing and are
## pushed away from the legs by capsule colliders. Pure looks; used by SkinData.skirt_physics.

## One entry per chain, a Dictionary with keys: root (bone name), end (bone name),
## stiffness, drag, gravity (floats), radius (joint size, meters).
@export var chains: Array[Dictionary] = []
## Direction gravity pulls the skirt (in the bone's model space).
@export var gravity_direction: Vector3 = Vector3(0, -1, 0)
## How far past the end bone the chain reaches (meters), so the hem swings too. 0 = off.
@export var end_bone_length: float = 0.0
## One entry per leg capsule, a Dictionary with keys: bone (bone name), radius, height (meters),
## offset (Vector3, from the bone origin; along the bone's own axis for the middle of the limb).
@export var colliders: Array[Dictionary] = []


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
	for c in colliders:
		for key in ["bone", "radius", "height", "offset"]:
			if not c.has(key):
				out.append("skirt physics: a collider has no '%s'" % key)
		if c.get("radius", 0.0) <= 0.0 or c.get("height", 0.0) <= 0.0:
			out.append("skirt physics: collider %s needs a radius and height above 0" % c.get("bone", "?"))
	return out

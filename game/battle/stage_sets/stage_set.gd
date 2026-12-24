class_name StageSet
extends Node3D
## The root of a `set` cue's scene (content/presentation/stage_sets/): scenery that stands around the enemies for part
## of a move, like Alice's pop-up storybook. Its middle is on the floor between them and its +Z points to the hero.
## Its states are the clips of its AnimationPlayer, and the lines of the cue (SetPath) play them.

const SCENES := "res://content/presentation/stage_sets"

## The real arena is hidden from this share of the first line until the set is gone. Below 0 it stays in view.
@export var hides_arena_from := -1.0
## The real arena is back from the start of these states on, seen through what is left of the set. Empty: when it is gone.
@export var gives_arena_back_in: Array[StringName]
## Not from their start but from this share of that state on, so that a pit can glow where the floor was.
@export_range(0.0, 1.0) var gives_arena_back_from := 0.0
## The middle it keeps free for the fighters, in metres. When the enemies stand wider it grows, at most this much.
@export var free_radius := 0.0
@export var most_grown := 1.0


## The scene of set `set_name` for `owner` (a character's or enemy's id): its own, else the shared one, else empty.
static func scene_path(set_name: StringName, owner_id: StringName, dir := SCENES) -> String:
	return PropCueConfig.scene_path(set_name, owner_id, dir)


## What keeps `scene` from playing `path`, plain sentences.
static func problems_of(scene: PackedScene, path: SetPath) -> PackedStringArray:
	var out := PackedStringArray()
	var root := scene.instantiate()
	if not root is StageSet:
		out.append("its scene needs a root with the script stage_set.gd")
	else:
		var known := (root as StageSet).states()
		for state in path.states:
			if not state in known:
				out.append("it has no state '%s' (it has: %s)" % [state, ", ".join(known)])
		for back in (root as StageSet).gives_arena_back_in:
			if not back in known:
				out.append("it gives the arena back in '%s', which is no state of it" % back)
	root.free()
	return out


## The states it can play.
func states() -> PackedStringArray:
	var anim := player()
	return anim.get_animation_list() if anim != null else PackedStringArray()


func player() -> AnimationPlayer:
	return find_child("AnimationPlayer", true, false) as AnimationPlayer


## The view called `view_name` from where the set stands now: the place, look and field of view of its Marker3D of that
## name (the angle is the marker's `fov` metadata). A camera key asks for it by name, so that a camera close to a part
## of the set is kept with the set. Null without such a marker.
func view(view_name: StringName) -> CameraPose:
	var marker := get_node_or_null(NodePath(view_name)) as Marker3D
	if marker == null:
		return null
	var at := marker.global_position
	return CameraPose.make(at, at - marker.global_basis.z.normalized(), 0.0, marker.get_meta(&"fov", 50.0))  # tune-ok


## How much it grows for fighters that stand up to `wide` metres from its middle.
func grown_for(wide: float) -> float:
	return clampf(wide / free_radius, 1.0, maxf(most_grown, 1.0)) if free_radius > 0.0 else 1.0

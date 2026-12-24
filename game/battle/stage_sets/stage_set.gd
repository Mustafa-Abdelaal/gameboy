class_name StageSet
extends Node3D
## The root of a `set` cue's scene (content/presentation/stage_sets/): scenery that stands around the enemies for part
## of a move, like Alice's pop-up storybook. Its middle is on the floor between them and its +Z points to the hero.
## Its states are the clips of its AnimationPlayer, and the lines of the cue (SetPath) play them.

const SCENES := "res://content/presentation/stage_sets"

## The real arena is hidden from this share of the first line until the set is gone. Below 0 it stays in view.
@export var hides_arena_from := -1.0
## The real arena is back from the start of this state on, seen through what is left of the set. Empty: when it is gone.
@export var gives_arena_back_in: StringName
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
		var back := (root as StageSet).gives_arena_back_in
		if back != &"" and not back in known:
			out.append("it gives the arena back in '%s', which is no state of it" % back)
	root.free()
	return out


## The states it can play.
func states() -> PackedStringArray:
	var anim := player()
	return anim.get_animation_list() if anim != null else PackedStringArray()


func player() -> AnimationPlayer:
	return find_child("AnimationPlayer", true, false) as AnimationPlayer


## How much it grows for fighters that stand up to `wide` metres from its middle.
func grown_for(wide: float) -> float:
	return clampf(wide / free_radius, 1.0, maxf(most_grown, 1.0)) if free_radius > 0.0 else 1.0

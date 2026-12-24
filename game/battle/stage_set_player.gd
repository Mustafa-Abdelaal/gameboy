class_name StageSetPlayer
extends Node3D
## Stands the scenery of `set` cues around the enemies (StageSet), plays its states on the clock of the move (SetPath)
## and hides the real arena meanwhile. `stop` (a skip, a restart, the end of the move) removes everything at once, and
## the arena is back exactly as it was. Presentation only.

class Show:
	var id: int
	var node: StageSet
	var anim: AnimationPlayer
	var path: SetPath
	var clock: Callable  # the frame it is now, counted from the hit
	var arena: Array[Node] = []
	var line := -1
	var hidden: Array[GeometryInstance3D] = []  # what this set hid of the arena
	var given_back := false

## Returns true once the player pressed skip: everything goes.
var skipped := Callable()

var _live: Array[Show] = []
var _last_id := 0


## Stands `scene` at `middle` on the floor, its front to `hero`. `wide` = how far from the middle the fighters stand,
## `arena` = the nodes of the real arena. `path` has no problems (StageSet.problems_of). Returns its number.
func launch(scene: PackedScene, path: SetPath, clock: Callable, middle: Vector3, hero: Vector3, wide: float, arena: Array[Node]) -> int:
	var node: StageSet = scene.instantiate()
	var show := Show.new()
	_last_id += 1
	show.id = _last_id
	show.node = node
	show.path = path
	show.clock = clock
	show.anim = node.player()
	show.anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	add_child(node)
	var way := hero - middle
	node.global_transform = Transform3D(Basis(Vector3.UP, atan2(way.x, way.z)).scaled(Vector3.ONE * node.grown_for(wide)), middle)
	show.arena = arena
	_live.append(show)
	_advance(show, 0.0)
	return show.id


func is_running(id: int) -> bool:
	return _live.any(func(s: Show) -> bool: return s.id == id)


## The camera view `view_name` of a set that stands now, else null (StageSet.view).
func view(view_name: StringName) -> CameraPose:
	for show in _live:
		var found := show.node.view(view_name)
		if found != null:
			return found
	return null


## Where the part `part_name` of a set that stands now is, else null: for a head or a camera that follows it.
func spot_of(part_name: StringName) -> Variant:
	for show in _live:
		var part := show.node.get_node_or_null(NodePath(part_name)) as Node3D
		if part != null and part.is_visible_in_tree():
			return part.global_position
	return null


func stop() -> void:
	for show in _live.duplicate():
		_remove(show)


func _process(delta: float) -> void:
	if not _live.is_empty() and skipped.is_valid() and skipped.call():
		stop()
	for show: Show in _live.duplicate():
		_advance(show, delta)


func _advance(show: Show, delta: float) -> void:
	var path := show.path
	var frame: float = show.clock.call()
	var line := path.line_at(frame)
	show.node.visible = line >= 0
	if line < 0:
		return
	if frame >= path.ends[-1]:
		_remove(show)
		return
	var share := path.share_at(line, frame)
	var state := path.states[line]
	var clip := show.anim.get_animation(state)
	if line != show.line:
		show.anim.play(state)
		show.line = line
	if clip.loop_mode == Animation.LOOP_NONE:
		show.anim.seek(share * clip.length, true)
	else:
		show.anim.advance(delta)
	if show.given_back:
		return
	if state in show.node.gives_arena_back_in and share >= show.node.gives_arena_back_from:
		show.given_back = true
		_give_back(show)
	elif show.node.hides_arena_from >= 0.0 and show.hidden.is_empty() and (line > 0 or share >= show.node.hides_arena_from):
		_hide(show)


func _hide(show: Show) -> void:
	for root in show.arena:
		if not is_instance_valid(root):
			continue
		for node in [root] + root.find_children("*", "GeometryInstance3D", true, false):
			var mesh := node as GeometryInstance3D
			if mesh != null and mesh.visible:
				mesh.visible = false
				show.hidden.append(mesh)


func _remove(show: Show) -> void:
	_live.erase(show)
	_give_back(show)
	remove_child(show.node)
	show.node.queue_free()


func _give_back(show: Show) -> void:
	for mesh in show.hidden:
		if is_instance_valid(mesh):
			mesh.visible = true
	show.hidden.clear()

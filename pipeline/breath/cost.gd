extends SceneTree
## Prints what the breathing layer costs per picture on the processor: a hero's bone helpers with the layer off, waiting
## (its clip doesn't want it) and breathing. No class names of the game in here (see pipeline/madara/cloth/cost.gd).
## Start: tools/heavy.sh tools/godot.sh headless --script res://pipeline/breath/cost.gd -- --hero=madara

const STEP := 1.0 / 60.0
const PICTURES := 400
const ROUNDS := 9


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var name := "madara"
	for a in OS.get_cmdline_user_args():
		name = a.trim_prefix("--hero=")
	var view = load("res://game/battle/combatant_view.tscn").instantiate()
	view.auto_tick = false
	root.add_child(view)
	view.setup(load("res://game/combat/combatant.gd").from_character(load("res://content/characters/%s.tres" % name), 0), load("res://content/presentation/battle_presentation.tres"))
	view.place(Vector3.ZERO, Vector3.BACK)
	var clip: String = view._anim.current_animation
	var sk: Skeleton3D = view._skeleton
	var layer = view._breath
	layer.data = layer.data.duplicate()
	layer.data.skins = {}
	var best := {}
	for r in ROUNDS:  # the modes take turns, so that another program's load hits all of them
		for mode: String in ["off", "waiting", "breathing in an idle", "breathing in a move"]:
			layer.active = mode != "off"
			layer.data.other_loops = 1.0 if mode.contains("idle") else 0.0
			layer.data.other_moves = 1.0 if mode.contains("move") else 0.0
			layer._clip = ""
			layer.plays(clip, 0.0, not mode.contains("move"))
			var spent := 0
			for f in PICTURES:
				view._anim.seek(fmod(f * STEP, view._anim.current_animation_length), true)
				var from := Time.get_ticks_usec()
				sk.advance(STEP)
				sk.notification(Skeleton3D.NOTIFICATION_UPDATE_SKELETON)
				spent += Time.get_ticks_usec() - from
			best[mode] = minf(best.get(mode, INF), spent / float(PICTURES))
	for mode: String in best:
		print("COST %s, %s = %.0f microseconds a picture" % [name, mode, best[mode]])
	quit()

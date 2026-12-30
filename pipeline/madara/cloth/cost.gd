extends SceneTree
## Prints what a hero's hair and cloth cost per picture on the processor: every bone helper timed with the cloth
## switched off, with Godot's springs alone, and with our pace and centres too, while he plays his basic attack.
## (No class names of the game in here: a --script is read before the game's own singletons exist.)
## Start: tools/heavy.sh tools/godot.sh headless --script res://pipeline/madara/cloth/cost.gd -- --hero=madara

const STEP := 1.0 / 60.0
const PICTURES := 400
const ROUNDS := 9


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var name := "madara"
	for a in OS.get_cmdline_user_args():
		name = a.trim_prefix("--hero=")
	var hero := load("res://content/characters/%s.tres" % name)
	var view = load("res://game/battle/combatant_view.tscn").instantiate()
	view.auto_tick = false
	root.add_child(view)
	view.setup(load("res://game/combat/combatant.gd").from_character(hero, 0), load("res://content/presentation/battle_presentation.tres"))
	view.place(Vector3.ZERO, Vector3.BACK)
	var joints := 0
	for i in view._cloth_sim.setting_count:
		joints += view._cloth_sim.get_joint_count(i)
	var clip: String = view._anim.current_animation
	for c in view._anim.get_animation_list():
		if c.contains("Basic"):
			clip = c
	var modes := {"no cloth": [false, false, false], "springs alone": [true, false, false], "springs and turn limit": [true, false, true], "all of it": [true, true, true]}
	var best := {}
	for r in ROUNDS:  # the modes take turns, so that another program's load hits all of them
		for mode: String in modes:
			var on: Array = modes[mode]
			view._cloth_sim.active = on[0]
			if view._cloth_pace != null:
				view._cloth_pace.active = on[1]
			if view._cloth_limit != null:
				view._cloth_limit.active = on[2]
			var spent := 0
			var sk: Skeleton3D = view._skeleton
			view._anim.play(clip)
			for f in PICTURES:
				view._anim.seek(fmod(f * STEP, view._anim.current_animation_length), true)
				var from := Time.get_ticks_usec()
				sk.advance(STEP)
				sk.notification(Skeleton3D.NOTIFICATION_UPDATE_SKELETON)
				spent += Time.get_ticks_usec() - from
			best[mode] = minf(best.get(mode, INF), spent / float(PICTURES))
	for mode: String in best:
		print("COST %s, %d chains, %d joints: %s = %.0f microseconds a picture" % [name, view._cloth_sim.setting_count, joints, mode, best[mode]])
	quit()

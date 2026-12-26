extends Node
## Stills of the Susanoo behind Madara in the real battle, from cameras of its own. For checking the look, not used by the game:
##   tools/screenshot.sh <any.png> res://assets/props/madara_susanoo/susanoo_stills.tscn 100000 --skipdraw=0 --rehearse=madara --stills=<folder> [--only=a,b]

const BATTLE := "res://game/battle/battle.tscn"
const PROP := "res://content/presentation/props/madara_susanoo.tscn"
## name: clip, place in the clip, camera (right, up, forward of Madara), looks at (same), field of view.
## An empty camera is the battle's own.
const SHOTS := {
	"battle": ["hover", 0.2, null, null, 0.0],
	"behind": ["hover", 0.2, Vector3(9.5, 2.2, -13.5), Vector3(0.6, 5.6, -2.0), 58.0],
	"behind_sign": ["sign", 0.2, Vector3(1.5, 6.0, -20.0), Vector3(0.0, 6.8, -4.6), 48.0],
	"front_low": ["hover", 0.2, Vector3(2.6, 0.7, 11.0), Vector3(0.0, 5.7, -3.0), 68.0],
	"front_wide": ["hover", 0.2, Vector3(9.0, 1.8, 17.0), Vector3(0.0, 6.0, -4.0), 50.0],
	"front_sign": ["sign", 0.2, Vector3(1.0, 1.0, 14.0), Vector3(0.0, 6.0, -4.0), 60.0],
	"head": ["hover", 0.2, Vector3(5.0, 6.6, 7.0), Vector3(0.2, 7.9, -4.6), 40.0],
	"grow": ["appear", 0.55, Vector3(9.0, 1.8, 17.0), Vector3(0.0, 6.0, -4.0), 50.0],
	"burn": ["fade", 0.5, Vector3(9.0, 1.8, 17.0), Vector3(0.0, 6.0, -4.0), 50.0],
}

var _args := {}


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--") and "=" in arg:
			_args[arg.get_slice("=", 0).trim_prefix("--")] = arg.get_slice("=", 1)
	_run.call_deferred()


func _run() -> void:
	var tree := get_tree()
	_draw(false)
	# out of the scene that is about to be swapped for the battle
	reparent(tree.root)
	tree.change_scene_to_file(BATTLE)
	for i in 120:
		await tree.process_frame
	var battle := tree.current_scene
	if battle == null or not "views" in battle:
		printerr("susanoo_stills: no battle")
		tree.quit(1)
		return
	var hero: Node3D = battle.views[battle.sim.party[0].key]
	var foe: Node3D = battle.views[battle.sim.enemies[0].key]
	for layer: Node in battle.find_children("*", "CanvasLayer", true, false):
		(layer as CanvasLayer).visible = false
	var ahead := (foe.global_position - hero.global_position)
	ahead.y = 0.0
	ahead = ahead.normalized()
	var frame := Basis(ahead.cross(Vector3.UP), Vector3.UP, ahead)
	var prop := (load(PROP) as PackedScene).instantiate() as Node3D
	battle.add_child(prop)
	prop.global_transform = Transform3D(Basis(Vector3.UP.cross(ahead), Vector3.UP, ahead).scaled(Vector3.ONE * 5.0),
			hero.global_position - ahead * 0.7 + Vector3.UP * 1.2)
	var own := battle.get_node("%Camera") as Camera3D
	print("susanoo_stills: battle camera from Madara ", frame.inverse() * (own.global_position - hero.global_position), " fov ", own.fov)
	var camera := Camera3D.new()
	battle.add_child(camera)
	camera.far = 400.0
	var player := prop.get_node("AnimationPlayer") as AnimationPlayer
	var only: PackedStringArray = String(_args.get("only", "")).split(",", false)
	for shot: String in SHOTS:
		if not only.is_empty() and not shot in only:
			continue
		var look: Array = SHOTS[shot]
		player.play(look[0])
		player.seek(look[1], true)
		player.pause()
		if look[2] == null:
			own.make_current()
		else:
			camera.fov = look[4]
			camera.global_position = hero.global_position + frame * (look[2] as Vector3)
			camera.look_at(hero.global_position + frame * (look[3] as Vector3))
			camera.make_current()
		_draw(true)
		for i in 4:
			await tree.process_frame
		await RenderingServer.frame_post_draw
		var path := "%s/%s.png" % [_args.get("stills", "."), shot]
		tree.root.get_texture().get_image().save_png(path)
		print("susanoo_stills: saved ", path)
		_draw(false)
	tree.quit()


func _draw(on: bool) -> void:
	RenderingServer.viewport_set_update_mode(get_tree().root.get_viewport_rid(),
			RenderingServer.VIEWPORT_UPDATE_ALWAYS if on else RenderingServer.VIEWPORT_UPDATE_DISABLED)

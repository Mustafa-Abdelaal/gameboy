extends SceneTree
## Films Alice stunned in a real battle (rehearsal: her alone against the dummy) with the battle's own
## begin_stagger() / end_stagger(), since no enemy can stun a hero yet. Three passes: the battle camera, a
## three-quarter view and a side view, both level at chest height. Writes f0000.jpg ... (30 a second) and track.csv
## (pass, frame, stage, clip, hips, head and feet positions).
##   tools/heavy.sh tools/capture_clip_script.sh pipeline/alice/stun/film.gd --rehearse=alice --out=/abs/folder

const BONES: Array[String] = ["Hips", "Head", "LeftFoot", "RightFoot"]
const PASSES: Array[String] = ["battle", "three", "side"]
const ANGLES := {"three": 40.0, "side": 90.0}
var _n := 0
var _out := ""
var _log: FileAccess
var _view: Node3D
var _skel: Skeleton3D
var _camera: Camera3D


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(_out)
	_log = FileAccess.open(_out + "/track.csv", FileAccess.WRITE)
	var battle: Node = (load("res://game/battle/battle.tscn") as PackedScene).instantiate()
	root.add_child(battle)
	for i in 120:
		await process_frame
	var foe: Node3D
	for v: Node3D in battle.get("views").values():
		if String(v.call("moment_clip", &"victory")).contains("Alice"):
			_view = v
		else:
			foe = v
	_skel = _view.find_children("*", "Skeleton3D", true, false)[0]
	_camera = Camera3D.new()
	_camera.fov = 30.0
	root.add_child(_camera)
	var ahead := foe.global_position - _view.global_position
	ahead.y = 0.0
	ahead = ahead.normalized()
	var game_camera := root.get_camera_3d()
	for p in PASSES:
		if p == "battle":
			game_camera.make_current()
		else:
			(battle.get_node("HUD") as CanvasLayer).visible = false
			var at := _view.global_position
			_camera.global_position = at + ahead.rotated(Vector3.UP, deg_to_rad(ANGLES[p])) * 4.4 + Vector3(0, 1.15, 0)
			_camera.look_at(at + Vector3(0, 0.8, 0))
			_camera.make_current()
		await _hold(p, "idle", 30)
		_view.call("begin_stagger")
		await _hold(p, "stun", 135)
		_view.call("end_stagger")
		await _hold(p, "recover", 105)
	quit()


func _hold(pass_name: String, stage: String, frames: int) -> void:
	var anim: AnimationPlayer = _view.find_children("*", "AnimationPlayer", true, false)[0]
	for i in frames:
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("%s/f%04d.jpg" % [_out, _n], 0.9)
		var row := PackedStringArray([pass_name, str(_n), stage, anim.current_animation])
		for b in BONES:
			var at := _skel.global_transform * _skel.get_bone_global_pose(_skel.find_bone(b)).origin
			row.append("%.4f;%.4f;%.4f" % [at.x, at.y, at.z])
		_log.store_line(",".join(row))
		_n += 1

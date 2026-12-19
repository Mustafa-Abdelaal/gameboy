extends Node
## Performance bench: loads the battle, lets it play by itself at normal speed, and records
## one CSV row per frame (frame time, CPU and GPU render time, draw calls, triangles,
## memory, pipeline compilations). Prints a summary and quits.
## Proposed for tools/perf/ by research result 26; copy this folder there to use it.
## Run (real GPU, gives real times):  tools/godot.sh run res://tools/perf/perf_bench.tscn -- --bench-out=user://bench.csv
## Run (invisible, counts only):      xvfb-run godot --path . res://tools/perf/perf_bench.tscn -- --bench-out=/tmp/b.csv
## User args (after --):
##   --bench-out=<csv path>             where to write the per-frame CSV (user:// works)
##   --bench-actions=<n>                autoplayed actions before it stops (default 8)
##   --bench-seconds=<s>                stop after this many seconds of battle (default 60)
##   --bench-squad=welt,archer,...      which heroes fight (character ids)
##   --bench-all-visible                draw every unit, not only the one acting (worst case)
##   --bench-shadow-splits=1|2|4        override the sun's shadow splits for an A/B test
##   --bench-shadow-distance=<m>        override the sun's shadow distance
## Frame 1 holds the load hitch and is left out of the summary.

const BATTLE := "res://game/battle/battle.tscn"

var _rows: PackedStringArray = []
var _frame := 0
var _t0_usec := 0
var _first_frame_usec := 0
var _done := false
var _out := "user://perf_bench.csv"
var _max_seconds := 60.0
var _base := {}  # pipeline counters at the first battle frame
var _vp: RID
var _shadow_splits := 0  # 0: leave the stage's sun as it is
var _shadow_distance := 0.0
var _last_usec := 0
var _peak_draws := 0
var _peak_census := ""


func _ready() -> void:
	var actions := 8
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--bench-out="): _out = arg.trim_prefix("--bench-out=")
		elif arg.begins_with("--bench-actions="): actions = int(arg.trim_prefix("--bench-actions="))
		elif arg.begins_with("--bench-seconds="): _max_seconds = float(arg.trim_prefix("--bench-seconds="))
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--bench-squad="):  # e.g. welt,archer,mydei,kiana: which heroes fight
			var heroes: Array[CharacterData] = []
			for id in arg.trim_prefix("--bench-squad=").split(","):
				var hero := Content.registry.character(StringName(id))
				if hero != null:
					heroes.append(hero)
			RunSetup.squad = heroes
		elif arg == "--bench-all-visible":  # worst case: every unit drawn, not only the actor
			Content.registry.presentation().only_actor_visible = false
		elif arg.begins_with("--bench-shadow-splits="):
			_shadow_splits = int(arg.trim_prefix("--bench-shadow-splits="))
		elif arg.begins_with("--bench-shadow-distance="):
			_shadow_distance = float(arg.trim_prefix("--bench-shadow-distance="))
	_vp = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(_vp, true)
	var boot_ms := Time.get_ticks_msec()  # engine start to here (engine, autoloads, this scene)
	_t0_usec = Time.get_ticks_usec()
	var packed: PackedScene = ResourceLoader.load(BATTLE)
	var load_ms := (Time.get_ticks_usec() - _t0_usec) / 1000.0
	var t1 := Time.get_ticks_usec()
	var battle := packed.instantiate()
	battle.set("autoplay_actions", actions)
	battle.set("autoplay_time_scale", 1.0)  # play at normal speed, not fast-forward
	var inst_ms := (Time.get_ticks_usec() - t1) / 1000.0
	var t2 := Time.get_ticks_usec()
	add_child(battle)
	var ready_ms := (Time.get_ticks_usec() - t2) / 1000.0
	if battle.has_signal("autoplay_finished"):
		battle.autoplay_finished.connect(_finish)
	if _shadow_splits > 0 or _shadow_distance > 0.0:
		for sun in battle.find_children("*", "DirectionalLight3D", true, false):
			if _shadow_splits > 0:
				sun.directional_shadow_mode = {1: DirectionalLight3D.SHADOW_ORTHOGONAL, 2: DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, 4: DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS}[_shadow_splits]
			if _shadow_distance > 0.0:
				sun.directional_shadow_max_distance = _shadow_distance
	await RenderingServer.frame_post_draw
	_first_frame_usec = Time.get_ticks_usec()
	print("bench: boot %d ms, load battle.tscn %.1f ms, instantiate %.1f ms, _ready and first wave %.1f ms, first frame drawn %.1f ms after load start" % [
		boot_ms, load_ms, inst_ms, ready_ms, (_first_frame_usec - _t0_usec) / 1000.0])
	print("bench: adapter %s / %s, driver %s, method %s" % [RenderingServer.get_video_adapter_name(),
		RenderingServer.get_video_adapter_vendor(), RenderingServer.get_current_rendering_driver_name(),
		RenderingServer.get_current_rendering_method()])
	for m in _pipe_monitors():
		_base[m] = Performance.get_monitor(m)
	print("bench: census at first frame: " + census(get_tree().root))
	_last_usec = _first_frame_usec
	_rows.append("frame,t_s,frame_ms,delta_ms,vis_draws,shadow_draws,canvas_draws,vis_prims,shadow_prims,process_ms,physics_ms,cpu_render_ms,gpu_render_ms,draw_calls,primitives,objects,video_mem_mb,texture_mem_mb,buffer_mem_mb,static_mem_mb,nodes,pipe_canvas,pipe_mesh,pipe_surface,pipe_draw,pipe_spec")


func _pipe_monitors() -> Array:
	return [Performance.PIPELINE_COMPILATIONS_CANVAS, Performance.PIPELINE_COMPILATIONS_MESH,
		Performance.PIPELINE_COMPILATIONS_SURFACE, Performance.PIPELINE_COMPILATIONS_DRAW,
		Performance.PIPELINE_COMPILATIONS_SPECIALIZATION]


func _process(delta: float) -> void:
	if _first_frame_usec == 0 or _done:
		return
	_frame += 1
	var now := Time.get_ticks_usec()
	var t := (now - _first_frame_usec) / 1e6
	var wall_ms := (now - _last_usec) / 1000.0  # real time since the last frame (delta can be smoothed or capped)
	_last_usec = now
	var mb := 1.0 / (1024.0 * 1024.0)
	var v := get_viewport()
	var draws := [v.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
		v.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
		v.get_render_info(Viewport.RENDER_INFO_TYPE_CANVAS, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)]
	if draws[0] + draws[1] > _peak_draws:
		_peak_draws = draws[0] + draws[1]
		_peak_census = "frame %d: %s" % [_frame, census(get_tree().root)]
	var row := [_frame, "%.3f" % t, "%.2f" % wall_ms, "%.2f" % (delta * 1000.0), draws[0], draws[1], draws[2],
		v.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),
		v.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),
		"%.2f" % (Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0),
		"%.2f" % (Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0),
		"%.2f" % RenderingServer.viewport_get_measured_render_time_cpu(_vp),
		"%.2f" % RenderingServer.viewport_get_measured_render_time_gpu(_vp),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)),
		"%.1f" % (Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) * mb),
		"%.1f" % (Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) * mb),
		"%.1f" % (Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) * mb),
		"%.1f" % (Performance.get_monitor(Performance.MEMORY_STATIC) * mb),
		int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))]
	for m in _pipe_monitors():
		row.append(int(Performance.get_monitor(m) - _base[m]))
	_rows.append(",".join(row.map(func(v): return str(v))))
	if t > _max_seconds:
		_finish()


func _finish() -> void:
	if _done:
		return
	_done = true
	var f := FileAccess.open(_out, FileAccess.WRITE)
	if f == null:
		printerr("bench: cannot write %s" % _out)
	else:
		f.store_string("\n".join(_rows) + "\n")
		f.close()
	var times: Array[float] = []
	for i in range(1, _rows.size()):
		if i > 1:  # frame 1 holds the load hitch
			times.append(float(_rows[i].split(",")[2]))
	times.sort()
	if times.is_empty():
		get_tree().quit(1)
		return
	var pct := func(p: float) -> float: return times[clampi(int(p * (times.size() - 1)), 0, times.size() - 1)]
	var last := _rows[_rows.size() - 1].split(",")
	print("bench: %d frames, frame ms median %.2f, p95 %.2f, p99 %.2f, max %.2f" % [times.size(), pct.call(0.5), pct.call(0.95), pct.call(0.99), times[-1]])
	var n := last.size()
	print("bench: pipelines compiled after the first frame: canvas %s, mesh %s, surface %s, draw %s, specialization %s" % [last[n - 5], last[n - 4], last[n - 3], last[n - 2], last[n - 1]])
	print("bench: census at the busiest frame (most 3D and shadow draw calls) " + _peak_census)
	print("bench: wrote %s" % ProjectSettings.globalize_path(_out))
	get_tree().quit(0)


## One line describing what is in the scene: skinned characters, bones, meshes, surfaces,
## outline passes, triangles, shadow casters, particles and lights.
static func census(root: Node) -> String:
	var c := {"skeletons": 0, "bones": 0, "max_bones": 0, "meshes": 0, "skinned_meshes": 0, "surfaces": 0,
		"next_pass_surfaces": 0, "tris": 0, "shadow_casters": 0, "blend_shapes": 0, "particles": 0,
		"particle_amount": 0, "lights": 0, "shadow_lights": 0}
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		stack.append_array(n.get_children())
		if n is Node3D and not (n as Node3D).is_visible_in_tree():
			continue
		if n is Skeleton3D:
			c.skeletons += 1
			c.bones += n.get_bone_count()
			c.max_bones = maxi(c.max_bones, n.get_bone_count())
		elif n is MeshInstance3D and n.mesh != null:
			var mi: MeshInstance3D = n
			c.meshes += 1
			if mi.skin != null or not mi.skeleton.is_empty() and mi.get_node_or_null(mi.skeleton) is Skeleton3D:
				c.skinned_meshes += 1
			if mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				c.shadow_casters += 1
			if mi.mesh is ArrayMesh:
				c.blend_shapes += (mi.mesh as ArrayMesh).get_blend_shape_count()
			for s in mi.mesh.get_surface_count():
				c.surfaces += 1
				var mat := mi.get_active_material(s)
				if mat != null and mat.next_pass != null:
					c.next_pass_surfaces += 1
			c.tris += _tri_count(mi.mesh)
		elif n is GPUParticles3D or n is CPUParticles3D:
			c.particles += 1
			c.particle_amount += n.amount
		elif n is Light3D:
			c.lights += 1
			if (n as Light3D).shadow_enabled:
				c.shadow_lights += 1
	return JSON.stringify(c)


static var _tri_cache := {}

static func _tri_count(mesh: Mesh) -> int:
	if _tri_cache.has(mesh):
		return _tri_cache[mesh]
	var tris := 0
	for s in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(s)
		var idx = arrays[Mesh.ARRAY_INDEX]
		if idx != null and idx.size() > 0:
			tris += idx.size() / 3
		elif arrays[Mesh.ARRAY_VERTEX] != null:
			tris += arrays[Mesh.ARRAY_VERTEX].size() / 3
	_tri_cache[mesh] = tris
	return tris

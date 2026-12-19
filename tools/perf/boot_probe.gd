extends Node
## Prints how long the engine and autoloads took to reach this empty scene, and the memory in use.
func _ready() -> void:
	var boot_ms := Time.get_ticks_msec()
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var mb := 1.0 / (1024.0 * 1024.0)
	print("boot_probe: ready at %d ms; texture mem %.1f MB, video mem %.1f MB, buffer mem %.1f MB, static mem %.1f MB, resources %d" % [
		boot_ms, Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) * mb,
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) * mb,
		Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) * mb,
		Performance.get_monitor(Performance.MEMORY_STATIC) * mb,
		int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT))])
	get_tree().quit()

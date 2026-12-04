extends SceneTree

## Empirical profiler for RoyalPalace.tscn (VSync OFF) to isolate CPU/GPU costs before art overhaul.

func _initialize() -> void:
	_run.call_deferred()


func _measure(label: String, frames: int = 45) -> Dictionary:
	var times: Array[float] = []
	var prev_us := Time.get_ticks_usec()
	for _i in frames:
		await process_frame
		var now_us := Time.get_ticks_usec()
		times.append(float(now_us - prev_us) / 1000.0)
		prev_us = now_us
	times.sort()
	var sum_ms := 0.0
	for t in times:
		sum_ms += t
	var avg_ms := sum_ms / maxf(1.0, float(times.size()))
	var p99_ms := times[int(clampf(float(times.size()) * 0.99, 0.0, float(times.size() - 1)))]
	var res := {
		"label": label,
		"avg_fps": roundf((1000.0 / maxf(0.01, avg_ms)) * 10.0) / 10.0,
		"eng_fps": Performance.get_monitor(Performance.TIME_FPS),
		"proc_ms": roundf(Performance.get_monitor(Performance.TIME_PROCESS) * 100000.0) / 100.0,
		"phys_ms": roundf(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 100000.0) / 100.0,
		"avg_ms": roundf(avg_ms * 100.0) / 100.0,
		"draws": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		"prims": Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		"vram_mb": roundf(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / (1024.0 * 1024.0) * 10.0) / 10.0,
		"vsync": DisplayServer.window_get_vsync_mode(),
		"max_fps": Engine.max_fps,
	}
	print("PROFILE ", label, " -> ", res)
	return res


func _run() -> void:
	var sm := get_root().get_node_or_null("SettingsManager")
	if sm:
		sm.set("vsync_enabled", false)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	change_scene_to_file("res://scenes/world/RoyalPalace.tscn")
	await process_frame
	await process_frame
	if sm:
		sm.set("vsync_enabled", false)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var palace := current_scene
	if not palace:
		quit(1)
		return
	var env_node := palace.get("_world_env") as WorldEnvironment
	var env := env_node.environment if env_node else null

	# Warmup
	for _i in 30:
		await process_frame

	palace.set("_cinema_time", 1.5)
	await _measure("NoVSync_Exterior")
	palace.set("_cinema_time", 8.5)
	await _measure("NoVSync_Hall")
	palace.set("_cinema_time", 16.5)
	await _measure("NoVSync_ThroneCloseup")

	if env:
		env.volumetric_fog_enabled = false
		palace.set("_cinema_time", 16.5)
		await _measure("NoVolFog_ThroneCloseup")
		env.ssao_enabled = false
		palace.set("_cinema_time", 16.5)
		await _measure("NoVolFog_NoSSAO_ThroneCloseup")
		env.volumetric_fog_enabled = true
		env.ssao_enabled = true

	var vp := get_root()
	vp.scaling_3d_scale = 0.78
	palace.set("_cinema_time", 16.5)
	await _measure("Scale078_ThroneCloseup")

	quit(0)

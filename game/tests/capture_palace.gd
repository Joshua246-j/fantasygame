extends SceneTree

## Run with the native Godot renderer, not --headless.
## Captures fixed in-engine frames and logs directly observed renderer counters.

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	change_scene_to_file("res://scenes/world/RoyalPalace.tscn")
	await process_frame
	await process_frame
	var palace := current_scene
	if not palace:
		push_error("Palace scene did not load")
		quit(1)
		return
	for frame in 90:
		await process_frame
	var exterior := get_root().get_viewport().get_texture().get_image()
	var e := exterior.save_png("res://../screenshots/royal_palace_exterior.png")
	print("PALACE_CAPTURE exterior=", e, " size=", exterior.get_size())
	palace.set("_cinema_time", 8.5)
	for frame in 90:
		await process_frame
	var hall := get_root().get_viewport().get_texture().get_image()
	var h := hall.save_png("res://../screenshots/royal_throne_hall.png")
	print("PALACE_CAPTURE hall=", h, " size=", hall.get_size())
	palace.set("_cinema_time", 12.5)
	for frame in 45:
		await process_frame
	var throne := get_root().get_viewport().get_texture().get_image()
	var t := throne.save_png("res://../screenshots/royal_audience.png")
	print("PALACE_CAPTURE audience=", t, " size=", throne.get_size())
	palace.set("_cinema_time", 16.5)
	for frame in 75:
		await process_frame
	var closeup := get_root().get_viewport().get_texture().get_image()
	var c := closeup.save_png("res://../screenshots/royal_throne_closeup.png")
	print("PALACE_CAPTURE throne_closeup=", c, " size=", closeup.get_size())
	print("PALACE_MONITORS fps=", Performance.get_monitor(Performance.TIME_FPS),
		" draws=", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		" primitives=", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		" texture_memory=", Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED))
	quit(0)

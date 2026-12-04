extends SceneTree

## Fixed gate traversal check plus a native gameplay camera capture.

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	change_scene_to_file("res://scenes/world/RoyalPalace.tscn")
	await process_frame
	await process_frame
	var palace := current_scene
	palace.call("_finish_cinematic")
	var hero := palace.get_node("PlayerHero") as CharacterBody3D
	hero.global_position = Vector3(0, 0.35, -21.0)
	Input.action_press("move_forward")
	for frame in 180:
		await physics_frame
	Input.action_release("move_forward")
	print("PALACE_GATE_TRAVERSAL pos=", hero.global_position, " floor=", hero.is_on_floor(), " water_state=", hero.get_meta("_water_state", -1))
	var passed := hero.global_position.z < -34.0 and hero.is_on_floor() and int(hero.get_meta("_water_state", -1)) == 0
	hero.global_position = Vector3(0, 0.35, -76.0)
	for frame in 80:
		await process_frame
	var image := get_root().get_viewport().get_texture().get_image()
	print("PALACE_GAMEPLAY_CAPTURE=", image.save_png("res://../screenshots/royal_palace_gameplay.png"))
	print("PALACE_GATE_RESULT=", "PASS" if passed else "FAIL")
	quit(0 if passed else 1)

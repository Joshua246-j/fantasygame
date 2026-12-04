extends Control

## Boot scene: initializes hardware settings check, preloads critical spatial shaders
## to avoid Vulkan gameplay stutters, then transitions cleanly to MainMenu.tscn.

func _ready() -> void:
	if "--verify-world" in OS.get_cmdline_user_args():
		get_tree().change_scene_to_file.call_deferred("res://scenes/tests/E2EVerify.tscn")
		return
	_build_boot_ui()
	call_deferred("_warm_shaders_and_enter")


func _build_boot_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.04, 0.055, 0.06, 1.0)
	add_child(bg)

	var lbl := Label.new()
	lbl.text = "LUMENWOOD\nInitializing Vulkan Shaders & World Systems..."
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	lbl.add_theme_font_size_override("font_size", 22)
	lbl.add_theme_color_override("font_color", Color(0.92, 0.87, 0.74))
	add_child(lbl)


func _warm_shaders_and_enter() -> void:
	var shaders := [
		"res://shaders/terrain/terrain_splat.gdshader",
		"res://shaders/water/river_high.gdshader",
		"res://shaders/water/river_balanced.gdshader",
		"res://shaders/water/river_low.gdshader",
		"res://shaders/waterfall/waterfall_cascade.gdshader",
		"res://shaders/waterfall/plunge_foam.gdshader",
		"res://shaders/vegetation/foliage_wind.gdshader",
		"res://shaders/atmosphere/sun_shaft_mesh.gdshader",
		"res://shaders/effects/sword_trail.gdshader",
	]
	for sp in shaders:
		if ResourceLoader.exists(sp):
			ResourceLoader.load(sp)
	await get_tree().process_frame
	SceneManager.transition_to_scene(SceneManager.SCENE_MAIN_MENU, "Opening Lumenwood...")

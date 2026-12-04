extends Control

## Lumenwood Title Screen & Atmospheric Real-Time 3D Backdrop
## Displays full textured valley basin, cascading waterfall, broken stone arch bridge,
## ancient pines & volumetric golden mist behind a clean fantasy game menu.

var _settings_panel: SettingsPanel
var _info_panel: PanelContainer
var _info_title: Label
var _info_body: Label
var _menu_card: PanelContainer
var _btn_continue: Button
var _orbit_cam: Camera3D
var _orbit_t: float = 0.0


func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_build_3d_backdrop()
	_build_menu_ui()
	AudioManager.start_world_ambience()


func _build_3d_backdrop() -> void:
	var svc := SubViewportContainer.new()
	svc.set_anchors_preset(Control.PRESET_FULL_RECT)
	svc.stretch = true
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(svc)

	var vp := SubViewport.new()
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.scaling_3d_scale = SettingsManager.render_scale
	svc.add_child(vp)

	var root3d := Node3D.new()
	vp.add_child(root3d)

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var hdr := load("res://assets/env/alps_field_2k.hdr") as Texture2D
	if hdr:
		var pm := PanoramaSkyMaterial.new()
		pm.panorama = hdr
		sky.sky_material = pm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.65
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.04
	env.tonemap_white = 6.0
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 1.08
	env.glow_enabled = true
	env.glow_intensity = 0.24
	env.glow_bloom = 0.10
	env.glow_hdr_threshold = 1.1
	env.fog_enabled = true
	env.fog_light_color = Color(0.76, 0.84, 0.78)
	env.fog_density = 0.0042
	if RenderingServer.get_current_rendering_method() == "forward_plus":
		env.volumetric_fog_enabled = true
		env.volumetric_fog_density = 0.011
		env.volumetric_fog_albedo = Color(0.96, 0.88, 0.72)

	var we := WorldEnvironment.new()
	we.environment = env
	root3d.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.85, 0.58)
	sun.light_energy = 2.8
	sun.shadow_enabled = true
	sun.rotation_degrees = Vector3(-19.5, -142.0, 0.0)
	root3d.add_child(sun)

	# Full sculpted riverbank terrain + serpentine river + waterfall gorge
	var terrain := WorldTerrain.new()
	terrain.name = "MenuTerrain"
	root3d.add_child(terrain)
	terrain.build_terrain_and_water()

	var wf := WaterfallFeature.new()
	wf.with_audio = false
	wf.position = Vector3(0.0, -0.35, -34.0)
	wf.water_level_y = WorldTerrain.WATER_LEVEL
	wf.drop_height = 12.6
	wf.drop_width = 7.2
	wf.pool_radius = 11.0
	root3d.add_child(wf)

	var props := [
		["res://assets/architecture/bridge_broken_west.glb", Vector3(-6.2, -0.25, 2.0), 0.0, 1.0],
		["res://assets/architecture/bridge_broken_east.glb", Vector3(6.6, -0.25, 2.0), 0.0, 1.0],
		["res://assets/architecture/bridge_rubble.glb", Vector3(0.2, -0.65, 2.0), 8.0, 1.0],
		["res://assets/architecture/distant_keep_castle.glb", Vector3(31.0, 4.5, -44.0), -28.0, 0.95],
		["res://assets/architecture/fort_piece_01.glb", Vector3(16.5, 1.1, -4.5), 15.0, 0.78],
		["res://assets/architecture/fort_piece_03.glb", Vector3(24.0, 1.3, 6.5), -65.0, 0.80],
		["res://assets/nature/cliff_long_01.glb", Vector3(-24.0, 1.8, -34.0), 14.0, 1.1],
		["res://assets/nature/cliff_ridge_02.glb", Vector3(22.0, 2.0, -34.0), -18.0, 1.15],
		["res://assets/nature/tree_oak_ancient.glb", Vector3(-13.5, 1.4, -7.0), 15.0, 1.15],
		["res://assets/nature/tree_pine_tall.glb", Vector3(12.5, 1.5, -10.0), -30.0, 1.2],
		["res://assets/nature/tree_pine_tall.glb", Vector3(-16.0, 1.6, -18.0), 22.0, 1.25],
		["res://assets/nature/tree_pine_tall.glb", Vector3(-9.0, 2.5, -44.0), 5.0, 1.35],
		["res://assets/nature/tree_pine_tall.glb", Vector3(5.0, 2.8, -44.5), -18.0, 1.35],
		["res://assets/nature/tree_pine_medium.glb", Vector3(19.0, 3.0, -43.5), 32.0, 1.30],
		["res://assets/nature/tree_pine_tall.glb", Vector3(-22.0, 2.6, -43.0), -42.0, 1.30],
		["res://assets/nature/tree_oak_golden.glb", Vector3(13.5, 1.4, -19.0), 40.0, 1.05],
		["res://assets/nature/tree_willow_01.glb", Vector3(-9.5, 1.2, 8.5), -18.0, 1.05],
		["res://assets/nature/mossy_rock_01.glb", Vector3(-7.2, 0.4, -12.0), 25.0, 1.5],
		["res://assets/nature/mossy_rock_02.glb", Vector3(7.4, 0.4, -14.0), -35.0, 1.5],
		["res://assets/nature/scan_fern.glb", Vector3(-6.2, 1.1, 10.5), 15.0, 1.4],
		["res://assets/nature/wildflower_patch_01.glb", Vector3(-7.4, 0.8, -4.0), 25.0, 1.2],
	]
	for p in props:
		if not ResourceLoader.exists(p[0]):
			continue
		var ps := load(p[0]) as PackedScene
		if ps:
			var n := ps.instantiate()
			n.position = p[1]
			n.rotation_degrees.y = p[2]
			n.scale *= float(p[3])
			root3d.add_child(n)

	# Silhouette Knight Hero standing on overlook gazing toward Broken Bridge & Waterfall
	if ResourceLoader.exists("res://assets/characters/TrailKnight.glb"):
		var hps := load("res://assets/characters/TrailKnight.glb") as PackedScene
		if hps:
			var hero := hps.instantiate()
			hero.position = Vector3(-7.6, WorldTerrain.height_at(-7.6, 8.8), 8.8)
			hero.rotation_degrees.y = -22.0
			root3d.add_child(hero)
			var hap := hero.find_child("*AnimationPlayer*", true, false) as AnimationPlayer
			if not hap:
				for ch in hero.get_children():
					if ch is AnimationPlayer:
						hap = ch
						break
			if hap and hap.has_animation("Idle"):
				var anim := hap.get_animation("Idle")
				if anim:
					anim.loop_mode = Animation.LOOP_LINEAR
				hap.play("Idle")

	_orbit_cam = Camera3D.new()
	_orbit_cam.fov = 52.0
	_orbit_cam.position = Vector3(-3.8, 4.6, 15.5)
	root3d.add_child(_orbit_cam)
	_orbit_cam.look_at(Vector3(1.8, 2.4, -18.0), Vector3.UP)


func _build_menu_ui() -> void:
	var scrim := ColorRect.new()
	scrim.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	scrim.custom_minimum_size = Vector2(440, 0)
	scrim.color = Color(0.03, 0.048, 0.052, 0.68)
	add_child(scrim)

	_menu_card = PanelContainer.new()
	_menu_card.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	_menu_card.offset_left = 56
	_menu_card.offset_right = 412
	_menu_card.offset_top = -275
	_menu_card.offset_bottom = 275
	var card_style := StyleBoxFlat.new()
	card_style.bg_color = Color(0.05, 0.075, 0.085, 0.88)
	card_style.border_color = Color(0.76, 0.64, 0.36, 0.68)
	card_style.set_border_width_all(2)
	card_style.set_corner_radius_all(10)
	card_style.set_content_margin_all(26)
	_menu_card.add_theme_stylebox_override("panel", card_style)
	add_child(_menu_card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 11)
	_menu_card.add_child(vbox)

	var title := Label.new()
	title.text = "LUMENWOOD"
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", Color(0.96, 0.88, 0.68))
	vbox.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "CHRONICLES OF THE SUNLIT VALLEY"
	subtitle.add_theme_font_size_override("font_size", 12)
	subtitle.add_theme_color_override("font_color", Color(0.68, 0.78, 0.73))
	vbox.add_child(subtitle)

	vbox.add_child(HSeparator.new())

	_btn_continue = _make_btn("Continue Adventure", func() -> void:
		if SaveManager.prepare_continue_game():
			SceneManager.transition_to_scene(SceneManager.SCENE_WORLD, "Restoring Lumenwood Save...")
	)
	_btn_continue.disabled = not SaveManager.has_save()
	vbox.add_child(_btn_continue)

	vbox.add_child(_make_btn("New Adventure", func() -> void:
		SaveManager.clear_pending_load()
		QuestManager.reset_quests()
		SceneManager.transition_to_scene(SceneManager.SCENE_PALACE, "Entering the Royal Kingdom...")
	))

	vbox.add_child(_make_btn("Settings & Graphics", func() -> void:
		_menu_card.visible = false
		_settings_panel.visible = true
	))

	vbox.add_child(_make_btn("Controls", func() -> void:
		_show_info("CONTROLS",
			"WASD / Arrow Keys — Move Character\n"
			+ "Mouse — Free 360° RPG Camera Orbit\n"
			+ "Mouse Wheel — Zoom Camera Distance\n"
			+ "Left Shift — Sprint (uses Stamina)\n"
			+ "Space — Jump\n"
			+ "R — Draw / Stow Sword\nLeft Click / J — Sword Slash\n"
			+ "Right Click / K — Shield Block\n"
			+ "Alt / C — Dodge Roll (i-frames)\n"
			+ "E / F — Interact / Gather / Repair\n"
			+ "F5 — Quicksave  |  F3 — Debug Telemetry  |  Esc — Pause"
		)
	))

	vbox.add_child(_make_btn("Credits & Licenses", func() -> void:
		_show_info("CREDITS & OPEN ASSET LICENSES",
			"Lumenwood — Native Godot 4.7.2 Desktop RPG\n\n"
			+ "3D Nature, Masonry & PBR Textures:\n"
			+ "  Poly Haven (CC0 1.0 Public Domain)\n"
			+ "Medieval Architecture & Weapons:\n"
			+ "  mint.gg & ToxSam / Polygonal Mind (CC0 1.0)\n"
			+ "Humanoid Skeleton & Animations:\n"
			+ "  Quaternius / J-Ponzo Godot Standard UAL (CC0 1.0)\n"
			+ "Audio Ambience & Foley:\n"
			+ "  OpenGameArt Contributors (CC0 1.0)\n"
			+ "See docs/ASSET_LICENSES.md for full provenance."
		)
	))

	vbox.add_child(_make_btn("Quit to Desktop", func() -> void:
		SceneManager.quit_game()
	))

	var hw := Label.new()
	hw.text = "%s\nPreset: %s" % [
		SettingsManager.get_hardware_summary(),
		["Performance", "Balanced", "Cinematic"][SettingsManager.preset],
	]
	hw.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hw.add_theme_font_size_override("font_size", 11)
	hw.add_theme_color_override("font_color", Color(0.58, 0.68, 0.64))
	vbox.add_child(hw)

	_settings_panel = SettingsPanel.new()
	_settings_panel.visible = false
	_settings_panel.set_anchors_preset(Control.PRESET_CENTER)
	_settings_panel.offset_left = -340
	_settings_panel.offset_right = 340
	_settings_panel.offset_top = -270
	_settings_panel.offset_bottom = 270
	_settings_panel.closed.connect(func() -> void:
		_settings_panel.visible = false
		_menu_card.visible = true
	)
	add_child(_settings_panel)

	_build_info_panel(card_style)


func _build_info_panel(style: StyleBoxFlat) -> void:
	_info_panel = PanelContainer.new()
	_info_panel.visible = false
	_info_panel.set_anchors_preset(Control.PRESET_CENTER)
	_info_panel.offset_left = -280
	_info_panel.offset_right = 280
	_info_panel.offset_top = -220
	_info_panel.offset_bottom = 220
	_info_panel.add_theme_stylebox_override("panel", style)
	add_child(_info_panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	_info_panel.add_child(v)

	_info_title = Label.new()
	_info_title.add_theme_font_size_override("font_size", 22)
	_info_title.add_theme_color_override("font_color", Color(0.95, 0.87, 0.68))
	v.add_child(_info_title)

	_info_body = Label.new()
	_info_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_info_body.add_theme_font_size_override("font_size", 13)
	_info_body.add_theme_color_override("font_color", Color(0.84, 0.89, 0.86))
	v.add_child(_info_body)

	var b_close := _make_btn("Back", func() -> void:
		_info_panel.visible = false
		_menu_card.visible = true
	)
	v.add_child(b_close)


func _show_info(t: String, b: String) -> void:
	_info_title.text = t
	_info_body.text = b
	_menu_card.visible = false
	_info_panel.visible = true


func _make_btn(txt: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(0, 42)
	b.add_theme_font_size_override("font_size", 15)
	b.pressed.connect(cb)
	return b


func _process(delta: float) -> void:
	_orbit_t += delta
	if is_instance_valid(_orbit_cam):
		_orbit_cam.position.x = -3.8 + sin(_orbit_t * 0.14) * 3.8
		_orbit_cam.position.y = 4.6 + sin(_orbit_t * 0.22) * 0.40
		_orbit_cam.look_at(Vector3(1.8, 2.4, -18.0), Vector3.UP)

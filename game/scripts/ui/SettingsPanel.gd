extends PanelContainer
class_name SettingsPanel

## Reusable Fantasy Settings Panel used by both MainMenu and In-Game Pause Menu.
## Exposes Performance / Balanced / Cinematic presets, hardware diagnosis, graphics toggles,
## renderer selection (with restart warning), audio sliders, and camera sensitivity controls.

signal closed

var _opt_preset: OptionButton
var _lbl_hw: Label
var _sld_scale: HSlider
var _lbl_scale_val: Label
var _opt_shadow: OptionButton
var _opt_water: OptionButton
var _chk_ssao: CheckBox
var _chk_volfog: CheckBox
var _sld_foliage: HSlider
var _chk_vsync: CheckBox
var _chk_fullscreen: CheckBox
var _sld_sens: HSlider
var _chk_invert_y: CheckBox
var _sld_master: HSlider
var _sld_ambient: HSlider
var _sld_sfx: HSlider


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	_sync_from_manager()


func _build_ui() -> void:
	custom_minimum_size = Vector2(740, 540)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.085, 0.095, 0.94)
	style.border_color = Color(0.76, 0.63, 0.36, 0.75)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(22)
	add_theme_stylebox_override("panel", style)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 12)
	add_child(root)

	var title := Label.new()
	title.text = "GRAPHICS, AUDIO & CONTROLS"
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color(0.95, 0.87, 0.68))
	root.add_child(title)

	_lbl_hw = Label.new()
	_lbl_hw.add_theme_font_size_override("font_size", 12)
	_lbl_hw.add_theme_color_override("font_color", Color(0.66, 0.78, 0.74))
	root.add_child(_lbl_hw)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(680, 370)
	root.add_child(scroll)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(grid)

	# 1. Quality Preset
	_add_label(grid, "PC Graphics Preset")
	_opt_preset = OptionButton.new()
	_opt_preset.add_item("Performance (8 GB PC Fast)", 0)
	_opt_preset.add_item("Balanced (Recommended PC Quality)", 1)
	_opt_preset.add_item("High (Sharper PC Quality)", 2)
	_opt_preset.add_item("Ultra Cinematic (High-end GPU, SDFGI)", 3)
	_opt_preset.item_selected.connect(func(idx: int) -> void:
		SettingsManager.apply_preset(idx, false)
		_sync_from_manager()
	)
	grid.add_child(_opt_preset)

	# 2. Renderer status and compatibility launcher guidance
	_add_label(grid, "PC Rendering Pipeline")
	var ren_lbl := Label.new()
	var active_renderer := RenderingServer.get_current_rendering_method()
	var renderer_names := {
		"forward_plus": "Forward+ Vulkan (full desktop effects)",
		"mobile": "Mobile Vulkan (compatibility renderer)",
		"gl_compatibility": "OpenGL Compatibility",
	}
	ren_lbl.text = "%s · fallback launchers are beside Lumenwood.exe" % renderer_names.get(active_renderer, active_renderer)
	ren_lbl.add_theme_font_size_override("font_size", 12)
	ren_lbl.add_theme_color_override("font_color", Color(0.76, 0.88, 0.80))
	grid.add_child(ren_lbl)

	# 3. 3D Resolution Scale
	_add_label(grid, "3D Render Scale")
	var sc_hbox := HBoxContainer.new()
	_sld_scale = HSlider.new()
	_sld_scale.min_value = 0.55
	_sld_scale.max_value = 1.00
	_sld_scale.step = 0.05
	_sld_scale.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_scale_val = Label.new()
	_lbl_scale_val.custom_minimum_size = Vector2(54, 0)
	_sld_scale.value_changed.connect(func(val: float) -> void:
		SettingsManager.render_scale = val
		_lbl_scale_val.text = "%d%%" % int(round(val * 100.0))
	)
	sc_hbox.add_child(_sld_scale)
	sc_hbox.add_child(_lbl_scale_val)
	grid.add_child(sc_hbox)

	# 4. Shadows & Water Quality
	_add_label(grid, "Shadow Quality")
	_opt_shadow = OptionButton.new()
	_opt_shadow.add_item("Low (2048px, 2 Splits)", 0)
	_opt_shadow.add_item("Medium (3072px, 2 Splits)", 1)
	_opt_shadow.add_item("High (4096px, 4 Splits)", 2)
	_opt_shadow.item_selected.connect(func(idx: int) -> void: SettingsManager.shadow_quality = idx)
	grid.add_child(_opt_shadow)

	_add_label(grid, "Water Shader Quality")
	_opt_water = OptionButton.new()
	_opt_water.add_item("Performance (Fast Fresnel + Caustics)", 0)
	_opt_water.add_item("Balanced (Depth Absorption + Foam)", 1)
	_opt_water.add_item("Cinematic (Refraction + Beer-Lambert)", 2)
	_opt_water.item_selected.connect(func(idx: int) -> void: SettingsManager.water_quality = idx)
	grid.add_child(_opt_water)

	# 5. Feature Toggles
	_add_label(grid, "AO & Volumetric Fog")
	var tog_box := HBoxContainer.new()
	tog_box.add_theme_constant_override("separation", 14)
	_chk_ssao = CheckBox.new()
	_chk_ssao.text = "SSAO Shadows"
	_chk_ssao.toggled.connect(func(on: bool) -> void: SettingsManager.ssao_enabled = on)
	_chk_volfog = CheckBox.new()
	_chk_volfog.text = "Volumetric Fog"
	_chk_volfog.toggled.connect(func(on: bool) -> void: SettingsManager.volumetric_fog_enabled = on)
	tog_box.add_child(_chk_ssao)
	tog_box.add_child(_chk_volfog)
	grid.add_child(tog_box)

	_add_label(grid, "Display Options")
	var disp_box := HBoxContainer.new()
	disp_box.add_theme_constant_override("separation", 18)
	_chk_vsync = CheckBox.new()
	_chk_vsync.text = "VSync"
	_chk_vsync.toggled.connect(func(on: bool) -> void: SettingsManager.vsync_enabled = on)
	_chk_fullscreen = CheckBox.new()
	_chk_fullscreen.text = "Fullscreen"
	_chk_fullscreen.toggled.connect(func(on: bool) -> void: SettingsManager.fullscreen = on)
	disp_box.add_child(_chk_vsync)
	disp_box.add_child(_chk_fullscreen)
	grid.add_child(disp_box)

	_add_label(grid, "Foliage & Grass Density")
	_sld_foliage = HSlider.new()
	_sld_foliage.min_value = 0.3
	_sld_foliage.max_value = 1.0
	_sld_foliage.step = 0.1
	_sld_foliage.value_changed.connect(func(val: float) -> void: SettingsManager.foliage_density = val)
	grid.add_child(_sld_foliage)

	# 6. Camera Controls
	_add_label(grid, "Camera Sensitivity & Axis")
	var cam_box := HBoxContainer.new()
	cam_box.add_theme_constant_override("separation", 14)
	_sld_sens = HSlider.new()
	_sld_sens.min_value = 0.001
	_sld_sens.max_value = 0.006
	_sld_sens.step = 0.0002
	_sld_sens.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sld_sens.value_changed.connect(func(val: float) -> void: SettingsManager.mouse_sensitivity = val)
	_chk_invert_y = CheckBox.new()
	_chk_invert_y.text = "Invert Y"
	_chk_invert_y.toggled.connect(func(on: bool) -> void: SettingsManager.invert_y = on)
	cam_box.add_child(_sld_sens)
	cam_box.add_child(_chk_invert_y)
	grid.add_child(cam_box)

	# 7. Audio Volumes
	_add_label(grid, "Master Volume")
	_sld_master = _make_vol_slider(func(v: float) -> void: SettingsManager.master_volume = v; AudioManager.apply_volumes())
	grid.add_child(_sld_master)

	_add_label(grid, "Ambient Nature Volume")
	_sld_ambient = _make_vol_slider(func(v: float) -> void: SettingsManager.ambient_volume = v; AudioManager.apply_volumes())
	grid.add_child(_sld_ambient)

	_add_label(grid, "Combat & SFX Volume")
	_sld_sfx = _make_vol_slider(func(v: float) -> void: SettingsManager.sfx_volume = v; AudioManager.apply_volumes())
	grid.add_child(_sld_sfx)

	# Footer Actions
	var btns := HBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_END
	btns.add_theme_constant_override("separation", 12)
	root.add_child(btns)

	var btn_apply := Button.new()
	btn_apply.text = "Apply & Save"
	btn_apply.custom_minimum_size = Vector2(140, 38)
	btn_apply.pressed.connect(func() -> void:
		SettingsManager.apply_runtime_settings()
		SettingsManager.save_settings()
	)
	btns.add_child(btn_apply)

	var btn_close := Button.new()
	btn_close.text = "Close"
	btn_close.custom_minimum_size = Vector2(110, 38)
	btn_close.pressed.connect(func() -> void:
		SettingsManager.apply_runtime_settings()
		SettingsManager.save_settings()
		emit_signal("closed")
	)
	btns.add_child(btn_close)


func _add_label(grid: GridContainer, txt: String) -> void:
	var l := Label.new()
	l.text = txt
	l.add_theme_color_override("font_color", Color(0.86, 0.88, 0.84))
	grid.add_child(l)


func _make_vol_slider(cb: Callable) -> HSlider:
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.value_changed.connect(cb)
	return s


func _sync_from_manager() -> void:
	_lbl_hw.text = "Detected Hardware: " + SettingsManager.get_hardware_summary()
	_opt_preset.selected = SettingsManager.preset
	_sld_scale.value = SettingsManager.render_scale
	_lbl_scale_val.text = "%d%%" % int(round(SettingsManager.render_scale * 100.0))
	_opt_shadow.selected = SettingsManager.shadow_quality
	_opt_water.selected = SettingsManager.water_quality
	_chk_ssao.button_pressed = SettingsManager.ssao_enabled
	_chk_volfog.button_pressed = SettingsManager.volumetric_fog_enabled
	_sld_foliage.value = SettingsManager.foliage_density
	_chk_vsync.button_pressed = SettingsManager.vsync_enabled
	_chk_fullscreen.button_pressed = SettingsManager.fullscreen
	_sld_sens.value = SettingsManager.mouse_sensitivity
	_chk_invert_y.button_pressed = SettingsManager.invert_y
	_sld_master.value = SettingsManager.master_volume
	_sld_ambient.value = SettingsManager.ambient_volume
	_sld_sfx.value = SettingsManager.sfx_volume

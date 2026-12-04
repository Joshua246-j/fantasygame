extends CanvasLayer
class_name GameHUD

## In-game Third-Person Fantasy RPG HUD + Pause Menu + Interactive Prompts + Victory Overlay

signal resume_requested
signal save_requested
signal load_requested

var _hp_bar: ProgressBar
var _stam_bar: ProgressBar
var _boss_box: PanelContainer
var _boss_bar: ProgressBar
var _boss_label: Label

var _quest_title: Label
var _quest_obj: Label
var _timber_label: Label
var _prompt_panel: PanelContainer
var _prompt_label: Label
var _toast_label: Label
var _toast_timer: float = 0.0
var _debug_label: Label

var _pause_overlay: Control
var _pause_card: PanelContainer
var _settings_panel: SettingsPanel
var _victory_panel: PanelContainer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_hud()
	_build_pause_menu()
	_build_victory_overlay()

	QuestManager.quest_updated.connect(_on_quest_updated)
	QuestManager.toast_requested.connect(show_toast)
	QuestManager.sanctuary_restored_event.connect(_on_victory)
	_on_quest_updated(QuestManager.stage, QuestManager.get_stage_title(), QuestManager.get_objective_text())


func _build_hud() -> void:
	# Top-Left: Compact Hero Vitality, Stamina, & Timber Bundles
	var tl := PanelContainer.new()
	tl.position = Vector2(22, 20)
	tl.custom_minimum_size = Vector2(280, 0)
	tl.add_theme_stylebox_override("panel", _glass_style())
	add_child(tl)

	var tl_v := VBoxContainer.new()
	tl_v.add_theme_constant_override("separation", 6)
	tl.add_child(tl_v)

	var hero_lbl := Label.new()
	hero_lbl.text = "KAEL OF LUMENWOOD"
	hero_lbl.add_theme_font_size_override("font_size", 12)
	hero_lbl.add_theme_color_override("font_color", Color(0.95, 0.87, 0.66))
	tl_v.add_child(hero_lbl)

	_hp_bar = _bar(Color(0.76, 0.22, 0.20), 14)
	_hp_bar.value = 100.0
	tl_v.add_child(_hp_bar)

	_stam_bar = _bar(Color(0.24, 0.66, 0.44), 10)
	_stam_bar.value = 100.0
	tl_v.add_child(_stam_bar)

	_timber_label = Label.new()
	_timber_label.text = "Bridge Timber: 0 / 5"
	_timber_label.add_theme_font_size_override("font_size", 12)
	_timber_label.add_theme_color_override("font_color", Color(0.78, 0.86, 0.82))
	tl_v.add_child(_timber_label)

	# Top-Center: Boss Bar (hidden until Guardian engages)
	_boss_box = PanelContainer.new()
	_boss_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_boss_box.offset_left = -220
	_boss_box.offset_right = 220
	_boss_box.offset_top = 20
	_boss_box.offset_bottom = 78
	_boss_box.visible = false
	_boss_box.add_theme_stylebox_override("panel", _glass_style())
	add_child(_boss_box)

	var bv := VBoxContainer.new()
	bv.add_theme_constant_override("separation", 4)
	_boss_box.add_child(bv)
	_boss_label = Label.new()
	_boss_label.text = "RUIN SENTINEL GUARDIAN"
	_boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_label.add_theme_font_size_override("font_size", 13)
	_boss_label.add_theme_color_override("font_color", Color(0.96, 0.72, 0.42))
	bv.add_child(_boss_label)
	_boss_bar = _bar(Color(0.84, 0.34, 0.18), 14)
	_boss_bar.value = 100.0
	bv.add_child(_boss_bar)

	# Top-Right: Active Quest Tracker
	var tr := PanelContainer.new()
	tr.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	tr.offset_left = -350
	tr.offset_right = -22
	tr.offset_top = 20
	tr.offset_bottom = 112
	tr.add_theme_stylebox_override("panel", _glass_style())
	add_child(tr)

	var tr_v := VBoxContainer.new()
	tr_v.add_theme_constant_override("separation", 4)
	tr.add_child(tr_v)

	_quest_title = Label.new()
	_quest_title.add_theme_font_size_override("font_size", 13)
	_quest_title.add_theme_color_override("font_color", Color(0.95, 0.87, 0.68))
	tr_v.add_child(_quest_title)

	_quest_obj = Label.new()
	_quest_obj.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_quest_obj.add_theme_font_size_override("font_size", 12)
	_quest_obj.add_theme_color_override("font_color", Color(0.84, 0.90, 0.87))
	tr_v.add_child(_quest_obj)

	# Bottom-Center: Interactive Context Prompt + Narrative Toast
	_toast_label = Label.new()
	_toast_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_toast_label.offset_left = -360
	_toast_label.offset_right = 360
	_toast_label.offset_top = -155
	_toast_label.offset_bottom = -112
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.add_theme_font_size_override("font_size", 15)
	_toast_label.add_theme_color_override("font_color", Color(0.98, 0.90, 0.65))
	_toast_label.visible = false
	add_child(_toast_label)

	_prompt_panel = PanelContainer.new()
	_prompt_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt_panel.offset_left = -210
	_prompt_panel.offset_right = 210
	_prompt_panel.offset_top = -98
	_prompt_panel.offset_bottom = -56
	_prompt_panel.visible = false
	_prompt_panel.add_theme_stylebox_override("panel", _glass_style())
	add_child(_prompt_panel)

	_prompt_label = Label.new()
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_prompt_label.add_theme_font_size_override("font_size", 14)
	_prompt_label.add_theme_color_override("font_color", Color(0.96, 0.92, 0.78))
	_prompt_panel.add_child(_prompt_label)

	# Bottom-Left Controls Hint & Bottom-Right Live Telemetry (F3)
	var hint := Label.new()
	hint.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	hint.offset_left = 22
	hint.offset_right = 640
	hint.offset_top = -34
	hint.offset_bottom = -12
	hint.text = "WASD Move · Shift Sprint · Space Jump · R Draw/Stow · LMB Attack · RMB Block · E Interact · F5 Save · Esc Pause"
	hint.add_theme_font_size_override("font_size", 11)
	hint.add_theme_color_override("font_color", Color(0.84, 0.88, 0.85, 0.78))
	add_child(hint)

	_debug_label = Label.new()
	_debug_label.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_debug_label.offset_left = -290
	_debug_label.offset_right = -20
	_debug_label.offset_top = -34
	_debug_label.offset_bottom = -12
	_debug_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_debug_label.add_theme_font_size_override("font_size", 11)
	_debug_label.add_theme_color_override("font_color", Color(0.68, 0.84, 0.74, 0.8))
	add_child(_debug_label)


func _build_pause_menu() -> void:
	_pause_overlay = ColorRect.new()
	_pause_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.color = Color(0.02, 0.03, 0.04, 0.65)
	_pause_overlay.visible = false
	add_child(_pause_overlay)

	_pause_card = PanelContainer.new()
	_pause_card.set_anchors_preset(Control.PRESET_CENTER)
	_pause_card.offset_left = -180
	_pause_card.offset_right = 180
	_pause_card.offset_top = -210
	_pause_card.offset_bottom = 210
	_pause_card.add_theme_stylebox_override("panel", _glass_style(0.95))
	_pause_overlay.add_child(_pause_card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	_pause_card.add_child(v)

	var t := Label.new()
	t.text = "PAUSED"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 24)
	t.add_theme_color_override("font_color", Color(0.95, 0.87, 0.68))
	v.add_child(t)

	for item in [
		["Resume Adventure", func() -> void: emit_signal("resume_requested")],
		["Save Progress", func() -> void: emit_signal("save_requested")],
		["Load Last Save", func() -> void: emit_signal("load_requested")],
		["Settings", _on_pause_settings_pressed],
		["Return to Title", _on_pause_title_pressed],
		["Quit to Desktop", func() -> void: SceneManager.quit_game()],
	]:
		var b := Button.new()
		b.text = item[0]
		b.custom_minimum_size = Vector2(0, 40)
		b.pressed.connect(item[1])
		v.add_child(b)

	_settings_panel = SettingsPanel.new()
	_settings_panel.visible = false
	_settings_panel.set_anchors_preset(Control.PRESET_CENTER)
	_settings_panel.offset_left = -340
	_settings_panel.offset_right = 340
	_settings_panel.offset_top = -270
	_settings_panel.offset_bottom = 270
	_settings_panel.closed.connect(func() -> void:
		_settings_panel.visible = false
		_pause_card.visible = true
	)
	_pause_overlay.add_child(_settings_panel)


func _build_victory_overlay() -> void:
	_victory_panel = PanelContainer.new()
	_victory_panel.set_anchors_preset(Control.PRESET_CENTER)
	_victory_panel.offset_left = -250
	_victory_panel.offset_right = 250
	_victory_panel.offset_top = -140
	_victory_panel.offset_bottom = 140
	_victory_panel.visible = false
	_victory_panel.add_theme_stylebox_override("panel", _glass_style(0.95))
	add_child(_victory_panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	_victory_panel.add_child(v)

	var t := Label.new()
	t.text = "SANCTUARY BEACON RESTORED"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 22)
	t.add_theme_color_override("font_color", Color(0.98, 0.89, 0.62))
	v.add_child(t)

	var d := Label.new()
	d.text = "The shattered crossing stands mended, the Ruin Sentinel has fallen, and golden warmth returns to Lumenwood Valley."
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(d)

	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 14)
	v.add_child(h)

	var b_keep := Button.new()
	b_keep.text = "Continue Exploring"
	b_keep.custom_minimum_size = Vector2(160, 40)
	b_keep.pressed.connect(func() -> void:
		_victory_panel.visible = false
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	)
	h.add_child(b_keep)

	var b_menu := Button.new()
	b_menu.text = "Main Menu"
	b_menu.custom_minimum_size = Vector2(140, 40)
	b_menu.pressed.connect(func() -> void:
		SceneManager.transition_to_scene(SceneManager.SCENE_MAIN_MENU, "Returning to Title...")
	)
	h.add_child(b_menu)


func _glass_style(alpha: float = 0.78) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.055, 0.08, 0.09, alpha)
	s.border_color = Color(0.76, 0.64, 0.38, 0.58)
	s.set_border_width_all(1)
	s.set_corner_radius_all(6)
	s.set_content_margin_all(12)
	return s


func _bar(fill_col: Color, h: int) -> ProgressBar:
	var b := ProgressBar.new()
	b.custom_minimum_size = Vector2(0, h)
	b.show_percentage = false
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.08, 0.10, 0.11, 0.85)
	bg.set_corner_radius_all(3)
	var fg := StyleBoxFlat.new()
	fg.bg_color = fill_col
	fg.set_corner_radius_all(3)
	b.add_theme_stylebox_override("background", bg)
	b.add_theme_stylebox_override("fill", fg)
	return b


func update_vitals(hp: float, max_hp: float, stamina: float, max_stam: float) -> void:
	_hp_bar.value = (hp / maxf(1.0, max_hp)) * 100.0
	_stam_bar.value = (stamina / maxf(1.0, max_stam)) * 100.0


func update_boss(show_boss: bool, hp: float, max_hp: float) -> void:
	_boss_box.visible = show_boss and hp > 0.0
	if _boss_box.visible:
		_boss_bar.value = (hp / maxf(1.0, max_hp)) * 100.0


func set_interact_prompt(text_str: String) -> void:
	_prompt_panel.visible = not text_str.is_empty()
	_prompt_label.text = text_str


func show_toast(msg: String) -> void:
	_toast_label.text = msg
	_toast_label.visible = true
	_toast_timer = 4.2


func set_paused_visible(show_pause: bool) -> void:
	_pause_overlay.visible = show_pause
	if show_pause:
		_pause_card.visible = true
		_settings_panel.visible = false


func _on_pause_settings_pressed() -> void:
	_pause_card.visible = false
	_settings_panel.visible = true


func _on_pause_title_pressed() -> void:
	set_paused_visible(false)
	SceneManager.transition_to_scene(SceneManager.SCENE_MAIN_MENU, "Returning to Title...")


func _on_quest_updated(_stage: int, title: String, objective: String) -> void:
	_quest_title.text = title
	_quest_obj.text = objective
	_timber_label.text = "Bridge Timber: %d / %d" % [QuestManager.timber_collected, QuestManager.REQUIRED_TIMBER]


func _on_victory() -> void:
	_victory_panel.visible = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_toast_label.visible = false
	if Input.is_key_pressed(KEY_F3):
		# Quick toggle not debounced here; keep always readable cleanly in debug footer
		pass
	if _debug_label.visible:
		var fps := Engine.get_frames_per_second()
		var vram := Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / (1024.0 * 1024.0)
		_debug_label.text = "%d FPS · %.0f MB VRAM · %s" % [fps, vram, ["Perf", "Bal", "High", "Ultra"][clampi(SettingsManager.preset, 0, 3)]]

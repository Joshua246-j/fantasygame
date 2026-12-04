extends Node

## Manages async scene transitions with clean loading progress feedback and safe exit.

const SCENE_MAIN_MENU := "res://scenes/ui/MainMenu.tscn"
const SCENE_WORLD := "res://scenes/world/LumenwoodWorld.tscn"
const SCENE_PALACE := "res://scenes/world/RoyalPalace.tscn"

var _overlay: CanvasLayer
var _fade_rect: ColorRect
var _progress_bar: ProgressBar
var _status_label: Label
var _loading_path: String = ""
var _is_loading: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_input_map()
	_build_transition_overlay()


func _ensure_input_map() -> void:
	var bindings := {
		"move_forward": [KEY_W, KEY_UP],
		"move_back": [KEY_S, KEY_DOWN],
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"jump": [KEY_SPACE],
		"sprint": [KEY_SHIFT],
		"dodge": [KEY_ALT, KEY_C],
		"interact": [KEY_E, KEY_F],
		"pause": [KEY_ESCAPE],
		"quicksave": [KEY_F5],
		"toggle_sword": [KEY_R],
		"attack": [KEY_J],
		"block": [KEY_K],
	}
	for action in bindings:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for kc in bindings[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = kc
			if not InputMap.action_has_event(action, ev):
				InputMap.action_add_event(action, ev)

	var mouse_binds := {
		"attack": MOUSE_BUTTON_LEFT,
		"block": MOUSE_BUTTON_RIGHT,
	}
	for action in mouse_binds:
		var mb := InputEventMouseButton.new()
		mb.button_index = mouse_binds[action]
		if not InputMap.action_has_event(action, mb):
			InputMap.action_add_event(action, mb)


func _build_transition_overlay() -> void:
	_overlay = CanvasLayer.new()
	_overlay.layer = 100
	_overlay.visible = false
	add_child(_overlay)

	_fade_rect = ColorRect.new()
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.color = Color(0.03, 0.05, 0.055, 1.0)
	_overlay.add_child(_fade_rect)

	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	vbox.offset_left = -240
	vbox.offset_right = 240
	vbox.offset_top = -120
	vbox.offset_bottom = -48
	vbox.add_theme_constant_override("separation", 10)
	_overlay.add_child(vbox)

	_status_label = Label.new()
	_status_label.text = "Entering Lumenwood..."
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.add_theme_color_override("font_color", Color(0.92, 0.89, 0.78))
	vbox.add_child(_status_label)

	_progress_bar = ProgressBar.new()
	_progress_bar.min_value = 0.0
	_progress_bar.max_value = 100.0
	_progress_bar.value = 0.0
	_progress_bar.custom_minimum_size = Vector2(460, 14)
	vbox.add_child(_progress_bar)


func transition_to_scene(scene_path: String, label_text: String = "Loading Lumenwood...") -> void:
	if _is_loading:
		return
	_is_loading = true
	get_tree().paused = false
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_loading_path = scene_path
	_status_label.text = label_text
	_progress_bar.value = 10.0
	_overlay.visible = true
	var err := ResourceLoader.load_threaded_request(scene_path)
	if err != OK:
		_is_loading = false
		_overlay.visible = false
		get_tree().change_scene_to_file(scene_path)


func _process(_delta: float) -> void:
	if not _is_loading or _loading_path.is_empty():
		return
	var prog := []
	var st := ResourceLoader.load_threaded_get_status(_loading_path, prog)
	if prog.size() > 0:
		_progress_bar.value = maxf(10.0, float(prog[0]) * 100.0)
	if st == ResourceLoader.THREAD_LOAD_LOADED:
		var packed := ResourceLoader.load_threaded_get(_loading_path) as PackedScene
		_is_loading = false
		_loading_path = ""
		if packed:
			get_tree().change_scene_to_packed(packed)
		call_deferred("_finish_fade_out")
	elif st == ResourceLoader.THREAD_LOAD_FAILED or st == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		_is_loading = false
		_loading_path = ""
		_overlay.visible = false
		push_error("Failed to load scene: " + _loading_path)


func _finish_fade_out() -> void:
	_progress_bar.value = 100.0
	await get_tree().create_timer(0.15).timeout
	_overlay.visible = false


func quit_game() -> void:
	if SettingsManager:
		SettingsManager.save_settings()
	get_tree().quit(0)

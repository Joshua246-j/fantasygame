extends Node

## Detects hardware capabilities on first launch, persists graphics/audio/control settings,
## and applies Performance / Balanced / Cinematic presets live to viewport, environment, water, and shadows.

signal settings_applied

enum Preset { PERFORMANCE = 0, BALANCED = 1, HIGH = 2, CINEMATIC = 3 }

const CFG_PATH := "user://settings.cfg"

var detected_gpu: String = "Unknown GPU"
var detected_ram_mb: int = 8192
var detected_cores: int = 4
var is_integrated_gpu: bool = true

var preset: int = Preset.BALANCED
var renderer_mode: String = "forward_plus" # Desktop PC Forward+ Vulkan only
var vsync_enabled: bool = true
var fullscreen: bool = false
var render_scale: float = 0.85
var shadow_quality: int = 1 # 0=Low, 1=Med, 2=High
var water_quality: int = 2 # 0=Fast, 1=Balanced, 2=High
var ssao_enabled: bool = true
var volumetric_fog_enabled: bool = true
var foliage_density: float = 0.85
var mouse_sensitivity: float = 0.0028
var invert_y: bool = false

var master_volume: float = 0.85
var ambient_volume: float = 0.75
var sfx_volume: float = 0.85
var music_volume: float = 0.65


func _ready() -> void:
	_detect_hardware()
	if FileAccess.file_exists(CFG_PATH):
		load_settings()
	else:
		apply_preset(_recommend_default_preset(), false)
		save_settings()
	apply_runtime_settings()


func _detect_hardware() -> void:
	detected_gpu = RenderingServer.get_video_adapter_name()
	detected_cores = OS.get_processor_count()
	var mem: Dictionary = OS.get_memory_info()
	if mem.has("physical"):
		detected_ram_mb = int(float(mem["physical"]) / (1024.0 * 1024.0))
	var gl := detected_gpu.to_lower()
	is_integrated_gpu = (
		"intel" in gl
		or "uhd" in gl
		or "iris" in gl
		or "vega" in gl
		or "radeon(tm) graphics" in gl
		or "llvmpipe" in gl
		or "microsoft" in gl
	)


func _recommend_default_preset() -> int:
	if is_integrated_gpu:
		if detected_ram_mb < 6500:
			return Preset.PERFORMANCE
		return Preset.BALANCED
	if detected_ram_mb >= 14000:
		return Preset.CINEMATIC
	return Preset.BALANCED


func apply_preset(p: int, save_after: bool = true) -> void:
	preset = clampi(p, Preset.PERFORMANCE, Preset.CINEMATIC)
	renderer_mode = "forward_plus"
	match preset:
		Preset.PERFORMANCE:
			render_scale = 0.72
			shadow_quality = 0
			water_quality = 0
			ssao_enabled = false
			volumetric_fog_enabled = false
			foliage_density = 0.55
		Preset.BALANCED:
			render_scale = 0.85
			shadow_quality = 1
			water_quality = 2
			ssao_enabled = true
			volumetric_fog_enabled = true
			foliage_density = 0.85
		Preset.HIGH:
			render_scale = 0.95
			shadow_quality = 2
			water_quality = 2
			ssao_enabled = true
			volumetric_fog_enabled = true
			foliage_density = 0.95
		Preset.CINEMATIC:
			render_scale = 1.00
			shadow_quality = 2
			water_quality = 2
			ssao_enabled = true
			volumetric_fog_enabled = true
			foliage_density = 1.00
	apply_runtime_settings()
	if save_after:
		save_settings()


func apply_runtime_settings() -> void:
	var vp := get_viewport()
	if vp:
		vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
		vp.scaling_3d_scale = clampf(render_scale, 0.5, 1.0)
		if preset >= Preset.HIGH:
			vp.msaa_3d = Viewport.MSAA_4X if preset == Preset.CINEMATIC else Viewport.MSAA_2X
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
		else:
			vp.msaa_3d = Viewport.MSAA_DISABLED
			vp.screen_space_aa = (
				Viewport.SCREEN_SPACE_AA_FXAA
				if RenderingServer.get_current_rendering_method() != "gl_compatibility"
				else Viewport.SCREEN_SPACE_AA_DISABLED
			)

	DisplayServer.window_set_vsync_mode(
		DisplayServer.VSYNC_ENABLED if vsync_enabled else DisplayServer.VSYNC_DISABLED
	)
	if not OS.has_feature("dedicated_server") and DisplayServer.get_name() != "headless":
		var mode := DisplayServer.window_get_mode()
		var want_full := fullscreen
		if want_full and mode != DisplayServer.WINDOW_MODE_FULLSCREEN:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		elif not want_full and mode == DisplayServer.WINDOW_MODE_FULLSCREEN:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)

	var active_method := RenderingServer.get_current_rendering_method()
	var shadow_sizes := [2048, 3072, 4096]
	RenderingServer.directional_shadow_atlas_set_size(shadow_sizes[clampi(shadow_quality, 0, 2)], true)

	# Apply live overrides to any WorldEnvironment, DirectionalLight3D, or Water meshes in scene
	var tree := get_tree()
	if tree and tree.current_scene:
		for node in tree.get_nodes_in_group("lumenwood_env"):
			if node is WorldEnvironment and node.environment:
				var e: Environment = node.environment
				e.ssao_enabled = ssao_enabled and active_method == "forward_plus"
				e.volumetric_fog_enabled = volumetric_fog_enabled and active_method == "forward_plus"
				e.sdfgi_enabled = preset == Preset.CINEMATIC and active_method == "forward_plus"
				e.ssr_enabled = preset >= Preset.HIGH and active_method == "forward_plus"
		for light in tree.get_nodes_in_group("lumenwood_sun"):
			if light is DirectionalLight3D:
				light.directional_shadow_mode = (
					DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
					if shadow_quality >= 2
					else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
				)
				light.directional_shadow_max_distance = [55.0, 85.0, 115.0][clampi(shadow_quality, 0, 2)]
		for water in tree.get_nodes_in_group("lumenwood_water"):
			if water is MeshInstance3D and water.material_override is ShaderMaterial:
				var sm := water.material_override as ShaderMaterial
				var target_path := "res://shaders/water/river_balanced.gdshader"
				if water_quality == 0:
					target_path = "res://shaders/water/river_low.gdshader"
				elif water_quality >= 2 and active_method == "forward_plus":
					target_path = "res://shaders/water/river_high.gdshader"
				var new_sh := load(target_path) as Shader
				if new_sh and sm.shader != new_sh:
					sm.shader = new_sh

	if AudioManager:
		AudioManager.apply_volumes()
	emit_signal("settings_applied")


func requires_restart_for_renderer() -> bool:
	return false


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("graphics", "preset", preset)
	cfg.set_value("graphics", "renderer_mode", renderer_mode)
	cfg.set_value("graphics", "vsync_enabled", vsync_enabled)
	cfg.set_value("graphics", "fullscreen", fullscreen)
	cfg.set_value("graphics", "render_scale", render_scale)
	cfg.set_value("graphics", "shadow_quality", shadow_quality)
	cfg.set_value("graphics", "water_quality", water_quality)
	cfg.set_value("graphics", "ssao_enabled", ssao_enabled)
	cfg.set_value("graphics", "volumetric_fog_enabled", volumetric_fog_enabled)
	cfg.set_value("graphics", "foliage_density", foliage_density)
	cfg.set_value("controls", "mouse_sensitivity", mouse_sensitivity)
	cfg.set_value("controls", "invert_y", invert_y)
	cfg.set_value("audio", "master_volume", master_volume)
	cfg.set_value("audio", "ambient_volume", ambient_volume)
	cfg.set_value("audio", "sfx_volume", sfx_volume)
	cfg.set_value("audio", "music_volume", music_volume)
	cfg.save(CFG_PATH)


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(CFG_PATH) != OK:
		return
	preset = int(cfg.get_value("graphics", "preset", preset))
	renderer_mode = "forward_plus"
	vsync_enabled = bool(cfg.get_value("graphics", "vsync_enabled", vsync_enabled))
	fullscreen = bool(cfg.get_value("graphics", "fullscreen", fullscreen))
	render_scale = float(cfg.get_value("graphics", "render_scale", render_scale))
	shadow_quality = int(cfg.get_value("graphics", "shadow_quality", shadow_quality))
	water_quality = int(cfg.get_value("graphics", "water_quality", water_quality))
	ssao_enabled = bool(cfg.get_value("graphics", "ssao_enabled", ssao_enabled))
	volumetric_fog_enabled = bool(cfg.get_value("graphics", "volumetric_fog_enabled", volumetric_fog_enabled))
	foliage_density = float(cfg.get_value("graphics", "foliage_density", foliage_density))
	mouse_sensitivity = float(cfg.get_value("controls", "mouse_sensitivity", mouse_sensitivity))
	invert_y = bool(cfg.get_value("controls", "invert_y", invert_y))
	master_volume = float(cfg.get_value("audio", "master_volume", master_volume))
	ambient_volume = float(cfg.get_value("audio", "ambient_volume", ambient_volume))
	sfx_volume = float(cfg.get_value("audio", "sfx_volume", sfx_volume))
	music_volume = float(cfg.get_value("audio", "music_volume", music_volume))


func get_hardware_summary() -> String:
	var arch_tag := "Integrated GPU" if is_integrated_gpu else "Dedicated GPU"
	return "%s (%s) · %d Threads · %.1f GB RAM · %s" % [
		detected_gpu,
		arch_tag,
		detected_cores,
		float(detected_ram_mb) / 1024.0,
		RenderingServer.get_current_rendering_method().to_upper(),
	]

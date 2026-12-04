extends Node

## Automated End-to-End Verification & 19-Shot Visual Suite for Lumenwood
## Exercises Boot -> MainMenu -> Settings -> World Spawn -> Hero Combat -> Broken Bridge Chasm Physics
## -> 5 Timber Repair -> Courtyard Guardian -> Sanctuary Beacon -> Pause -> Save/Load -> Presets.

func _report_path(relative_path: String) -> String:
	var root_dir := ProjectSettings.globalize_path("res://") if OS.has_feature("editor") else OS.get_executable_path().get_base_dir()
	return root_dir.path_join("..").path_join(relative_path).simplify_path()


var _stage: int = 0
var _wait_frames: int = 0
var _results: Dictionary = {"passed": [], "failed": [], "zone_perf": []}
var _shot_dir: String = ""

var _world: Node3D
var _menu: Control
var _fps_samples: Array[float] = []


func _ready() -> void:
	# Must stay active while Pause Menu tests get_tree().paused = true!
	process_mode = Node.PROCESS_MODE_ALWAYS
	_shot_dir = _report_path("screenshots")
	DirAccess.make_dir_recursive_absolute(_shot_dir)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	set_process(true)
	call_deferred("_step_0_load_menu")


func _assert(cond: bool, label: String) -> void:
	if cond:
		_results["passed"].append(label)
		print("[PASS] ", label)
	else:
		_results["failed"].append(label)
		push_error("[FAIL] " + label)


func _snap(filename: String) -> void:
	var p := "%s/%s" % [_shot_dir, filename]
	get_viewport().get_texture().get_image().save_png(p)
	print("[SHOT] ", p)


func _step_0_load_menu() -> void:
	var ps := load("res://scenes/ui/MainMenu.tscn") as PackedScene
	_menu = ps.instantiate() as Control
	get_tree().root.add_child(_menu)
	_stage = 1
	_wait_frames = 22


func _process(delta: float) -> void:
	if _stage >= 10 and _stage < 18 and _fps_samples.size() < 40 and delta > 0.0001:
		_fps_samples.append(delta)

	if _wait_frames > 0:
		_wait_frames -= 1
		return

	match _stage:
		1:
			_assert(is_instance_valid(_menu) and _menu.is_inside_tree(), "MainMenu loaded cleanly")
			_snap("01_main_menu.png")
			var sp := _menu.get("_settings_panel") as Control
			var mc := _menu.get("_menu_card") as Control
			if sp and mc:
				mc.visible = false
				sp.visible = true
			_stage = 2
			_wait_frames = 10
		2:
			_snap("02_settings_menu.png")
			if is_instance_valid(_menu):
				_menu.queue_free()
			QuestManager.reset_quests()
			SaveManager.clear_pending_load()
			SettingsManager.apply_preset(SettingsManager.Preset.BALANCED, false)
			var wps := load("res://scenes/world/LumenwoodWorld.tscn") as PackedScene
			_world = wps.instantiate() as Node3D
			get_tree().root.add_child(_world)
			_stage = 3
			_wait_frames = 28
		3:
			var pl := _world.get("_player") as PlayerController
			var rig := _world.get("_cam_rig") as CameraRig
			_assert(is_instance_valid(pl) and is_instance_valid(rig), "Player and CameraRig spawned in LumenwoodWorld")
			var ap := pl.get("_anim") as AnimationPlayer
			_assert(ap != null and ap.is_playing() and ap.current_animation != "A_TPose", "Player plays live animation on spawn (%s)" % [ap.current_animation if ap else "none"])
			_snap("03_camp_spawn.png")
			if rig:
				rig.set("_yaw", deg_to_rad(145.0))
				rig.set("_pitch", deg_to_rad(-10.0))
				rig.set("_desired_dist", 2.9)
			Input.action_press("toggle_sword")
			_stage = 30
			_wait_frames = 2
		30:
			Input.action_release("toggle_sword")
			var pl := _world.get("_player") as PlayerController
			if pl._draw_timer > 0.0:
				return
			_assert(not pl._sword_drawn and pl._sword.get_parent() == pl._hip_socket, "Sword stows on the hip")
			Input.action_press("toggle_sword")
			_stage = 31
			_wait_frames = 2
		31:
			Input.action_release("toggle_sword")
			var pl := _world.get("_player") as PlayerController
			if pl._draw_timer > 0.0:
				return
			_assert(pl._sword_drawn and pl._sword.get_parent() == pl._grip_socket, "Sword returns to the right hand")
			Input.action_press("block")
			_stage = 32
			_wait_frames = 8
		32:
			var pl := _world.get("_player") as PlayerController
			_assert(pl._shield_drawn and pl._shield.get_parent() == pl._arm_socket, "Blocking equips the shield")
			_snap("shield_guard.png")
			Input.action_release("block")
			_stage = 4
			_wait_frames = 12
		4:
			_snap("04_hero_front.png")
			var rig := _world.get("_cam_rig") as CameraRig
			if rig:
				rig.set("_yaw", deg_to_rad(-32.0))
				rig.set("_pitch", deg_to_rad(-4.5))
				rig.set("_desired_dist", 5.2)
			_stage = 5
			_wait_frames = 14
		5:
			_snap("05_hero_back_shoulder.png")
			var pl := _world.get("_player") as PlayerController
			var rig := _world.get("_cam_rig") as CameraRig
			if pl:
				pl.set("_attack_timer", 1.2)
				pl.call("_play_anim", "Sword_Attack", 0.04)
			if rig:
				rig.set("_yaw", deg_to_rad(135.0))
				rig.set("_desired_dist", 3.0)
			_stage = 6
			_wait_frames = 4
		6:
			_snap("06_hero_combat_swing.png")
			var pl := _world.get("_player") as PlayerController
			var rig := _world.get("_cam_rig") as CameraRig
			if pl and rig:
				pl.global_position = Vector3(-6.2, 2.2, 2.0)
				pl.velocity = Vector3.ZERO
				rig.set("_yaw", deg_to_rad(-88.0))
				rig.set("_pitch", deg_to_rad(-16.0))
				rig.set("_desired_dist", 4.8)
			_stage = 7
			_wait_frames = 24
		7:
			var pl := _world.get("_player") as PlayerController
			_assert(pl.is_on_floor() and pl.global_position.y > 1.0, "West Broken Bridge approach has solid floor collision (y=%.2f)" % pl.global_position.y)
			_snap("07_broken_bridge_approach.png")
			pl.global_position = Vector3(0.0, 1.8, 2.0)
			pl.velocity = Vector3.ZERO
			_stage = 8
			_wait_frames = 30
		8:
			var pl := _world.get("_player") as PlayerController
			_assert(pl.global_position.y < 0.75, "Broken Bridge center gap has NO invisible collider (hero dropped to y=%.2f)" % pl.global_position.y)
			_snap("08_broken_bridge_gap.png")
			for tid in ["timber_camp", "timber_south", "timber_oak", "timber_waterfall", "timber_shrine"]:
				QuestManager.collect_timber(tid)
			_assert(QuestManager.attempt_repair_bridge(), "Bridge repair quest succeeds with 5 timber")
			pl.global_position = Vector3(0.2, 2.1, 2.0)
			pl.velocity = Vector3.ZERO
			_stage = 9
			_wait_frames = 24
		9:
			var pl := _world.get("_player") as PlayerController
			_assert(pl.is_on_floor() and pl.global_position.y > 1.05, "Repaired Center Bridge supports player cleanly (y=%.2f)" % pl.global_position.y)
			_snap("09_repaired_bridge_walkable.png")
			_measure_zone("ForestGlade", Vector3(-16.5, 2.0, 16.5), -36.0)
			var rig10 := _world.get("_cam_rig") as CameraRig
			if rig10:
				rig10.set("_pitch", deg_to_rad(-4.0))
				rig10.set("_desired_dist", 5.4)
			_stage = 10
			_wait_frames = 36
		10:
			_record_fps("ForestGlade")
			_snap("10_forest_sunbeams.png")
			_measure_zone("RiverBank", Vector3(-6.2, 2.0, -9.0), -125.0)
			var rig11 := _world.get("_cam_rig") as CameraRig
			if rig11:
				rig11.set("_desired_dist", 3.4)
			_stage = 11
			_wait_frames = 36
		11:
			_record_fps("RiverBank")
			_snap("11_river_refraction.png")
			_measure_zone("WaterfallGorge", Vector3(-7.6, 2.2, -19.8), -20.0)
			var rig12 := _world.get("_cam_rig") as CameraRig
			if rig12:
				rig12.set("_pitch", deg_to_rad(-6.0))
				rig12.set("_desired_dist", 5.2)
			_stage = 12
			_wait_frames = 36
		12:
			_record_fps("WaterfallGorge")
			_snap("12_waterfall_valley.png")
			_measure_zone("CourtyardGate", Vector3(11.5, 2.8, 2.0), -90.0)
			_stage = 13
			_wait_frames = 36
		13:
			_record_fps("CourtyardGate")
			_snap("13_courtyard_gate.png")
			# Solid wall penetration guard test: check Jolt ray/shape cast or push straight into Fort Wall at (-5.0)
			var pl := _world.get("_player") as PlayerController
			var wy := WorldTerrain.height_at(16.5, -2.0)
			if pl:
				pl.global_position = Vector3(16.5, wy + 0.4, -1.6)
				pl.velocity = Vector3.ZERO
				var motion_col := pl.move_and_collide(Vector3(0.0, 0.0, -6.0))
				_assert(motion_col != null and pl.global_position.z > -4.5, "Courtyard Fort Wall collider blocks movement (z=%.2f)" % pl.global_position.z)
			var guard := _world.get("_guardian") as RuinGuardian
			if pl and guard:
				pl.global_position = Vector3(21.0, WorldTerrain.height_at(21.0, 5.0) + 0.35, 5.0)
				pl.velocity = Vector3.ZERO
				guard.global_position = Vector3(24.5, WorldTerrain.height_at(24.5, 2.0) + 0.25, 2.0)
				guard.apply_player_hit(35.0, pl.global_position)
			var rig := _world.get("_cam_rig") as CameraRig
			if rig:
				rig.set("_yaw", deg_to_rad(-135.0))
				rig.set("_pitch", deg_to_rad(-12.0))
				rig.set("_desired_dist", 4.6)
			_stage = 14
			_wait_frames = 22
		14:
			_snap("14_guardian_combat.png")
			var guard := _world.get("_guardian") as RuinGuardian
			if is_instance_valid(guard):
				guard.apply_player_hit(200.0, _world.get("_player").global_position)
			_assert(QuestManager.guardian_defeated, "Ruin Guardian defeat advances quest to Sanctuary")
			# Sanctuary Overlook right on the elevated Sanctuary platform (drops safely from +1.8m onto trimesh floor!)
			_measure_zone("Sanctuary", Vector3(31.5, 5.2, -18.5), -8.0)
			var pl_sanct := _world.get("_player") as PlayerController
			if pl_sanct:
				pl_sanct.global_position.y = WorldTerrain.height_at(31.5, -18.5) + 1.8
			_stage = 15
			_wait_frames = 36
		15:
			_record_fps("Sanctuary")
			var pl := _world.get("_player") as PlayerController
			var sy := WorldTerrain.height_at(31.5, -16.5)
			_assert(pl.is_on_floor() and pl.global_position.y >= sy - 0.1, "Sanctuary stone floor supports player cleanly (y=%.2f)" % pl.global_position.y)
			_snap("15_sanctuary_overlook.png")
			_assert(QuestManager.restore_sanctuary(), "Sanctuary Beacon restores cleanly after Guardian defeat")
			_stage = 16
			_wait_frames = 14
		16:
			_snap("16_sanctuary_restored.png")
			var hud := _world.get("_hud") as GameHUD
			if hud:
				var vp := hud.get("_victory_panel") as Control
				if vp:
					vp.visible = false
			_assert(SaveManager.save_world_state(_world.get("_player")), "SaveManager writes savegame.json cleanly")
			_assert(SaveManager.prepare_continue_game(), "SaveManager reloads persisted state cleanly")
			_world.call("_toggle_pause", true)
			_stage = 17
			_wait_frames = 10
		17:
			_snap("17_pause_menu.png")
			_world.call("_toggle_pause", false)
			SettingsManager.apply_preset(SettingsManager.Preset.PERFORMANCE, false)
			_stage = 18
			_wait_frames = 18
		18:
			_snap("18_preset_performance.png")
			SettingsManager.apply_preset(SettingsManager.Preset.CINEMATIC, false)
			_stage = 19
			_wait_frames = 18
		19:
			_snap("19_preset_cinematic.png")
			SettingsManager.apply_preset(SettingsManager.Preset.BALANCED, true)
			_finish_and_report()


func _measure_zone(label: String, pos: Vector3, yaw_deg: float) -> void:
	_fps_samples.clear()
	var pl := _world.get("_player") as PlayerController
	var rig := _world.get("_cam_rig") as CameraRig
	if pl:
		pl.global_position = Vector3(pos.x, WorldTerrain.height_at(pos.x, pos.z) + 0.5, pos.z)
		pl.velocity = Vector3.ZERO
	if rig:
		rig.set("_yaw", deg_to_rad(yaw_deg))
		rig.set("_pitch", deg_to_rad(-12.0))
		rig.set("_desired_dist", 4.4)


func _record_fps(label: String) -> void:
	var sum_f := 0.0
	for s in _fps_samples:
		sum_f += s
	var avg_fps := float(_fps_samples.size()) / maxf(0.00001, sum_f)
	var sorted := _fps_samples.duplicate()
	sorted.sort()
	var minimum_fps := 1.0 / float(sorted.back()) if not sorted.is_empty() else 0.0
	var ram_mb := float(OS.get_static_memory_usage()) / (1024.0 * 1024.0)
	var vram_mb := Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / (1024.0 * 1024.0)
	var draws := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var prims := int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	_results["zone_perf"].append({
		"zone": label,
		"avg_fps": snappedf(avg_fps, 0.1),
		"minimum_frame_fps": snappedf(minimum_fps, 0.1),
		"static_ram_mb": snappedf(ram_mb, 0.1),
		"vram_mb": snappedf(vram_mb, 0.1),
		"draws": draws,
		"prims": prims,
	})
	print("ZONE_PERF ", label, " FPS=", snappedf(avg_fps, 0.1), " MIN=", snappedf(minimum_fps, 0.1), " VRAM_MB=", snappedf(vram_mb, 0.1), " DRAWS=", draws, " PRIMS=", prims)


func _finish_and_report() -> void:
	var out_p := _report_path("docs/E2E_TEST_RESULTS.json")
	var f := FileAccess.open(out_p, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(_results, "  "))
		f.close()
	print("E2E_PASSED=", _results["passed"].size(), " E2E_FAILED=", _results["failed"].size())
	get_tree().quit(0 if _results["failed"].is_empty() else 1)

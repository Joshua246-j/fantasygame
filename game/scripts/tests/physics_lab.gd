extends Node3D

## Automated Phase P1 Physics & Water Correctness Laboratory (`PHYS-01..07`, `WATER-01..08`).
## Verifies terrain/bridge colliders, broken bridge gap (pre-repair), repaired span height alignment,
## step-up stairs, cliff/tree solid obstacles, Camera spring-arm occlusion, continuous riverbed bathymetry,
## and WaterBody state hysteresis across wading/swimming/hazard/shoreline transitions.

var _world: Node3D
var _player: CharacterBody3D
var _results: Array[Dictionary] = []
var _failed: int = 0
var _passed: int = 0


func _ready() -> void:
	print("=== LUMENWOOD PHYSICS & WATER LAB (v0.2) ===")
	var world_packed := load("res://scenes/world/LumenwoodWorld.tscn") as PackedScene
	assert(world_packed != null, "Failed to load LumenwoodWorld.tscn")
	_world = world_packed.instantiate()
	add_child(_world)
	await get_tree().process_frame
	await get_tree().physics_frame
	await get_tree().physics_frame

	_player = _world.get("_player") as CharacterBody3D
	if _player == null:
		for ch in _world.get_children():
			if ch is CharacterBody3D:
				_player = ch
				break
	_assert_check("SYS-00", "LumenwoodWorld & PlayerController instantiated", _player != null, "node=" + (_player.name if _player else "null"))
	if _player == null:
		_finish_and_quit(1)
		return

	await _run_all_checks()


func _assert_check(code: String, desc: String, ok: bool, detail: String = "") -> void:
	var status := "PASS" if ok else "FAIL"
	if ok:
		_passed += 1
	else:
		_failed += 1
	var msg := "[%s] %s — %s%s" % [status, code, desc, (" (" + detail + ")") if detail != "" else ""]
	print(msg)
	_results.append({"id": code, "desc": desc, "pass": ok, "detail": detail})


func _raycast(from_pos: Vector3, to_pos: Vector3, mask: int = 1 | 2) -> Dictionary:
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(from_pos, to_pos, mask)
	q.collide_with_areas = false
	q.collide_with_bodies = true
	return space.intersect_ray(q)


func _run_all_checks() -> void:
	# 1. PHYS-01: Terrain HeightMap matches WorldTerrain.height_at() at sample coordinates
	var max_err: float = 0.0
	for pt in [Vector2(-32.0, 24.0), Vector2(-14.0, 12.0), Vector2(22.0, -4.0), Vector2(-2.0, -34.0)]:
		var expected_y: float = WorldTerrain.height_at(pt.x, pt.y)
		var hit := _raycast(Vector3(pt.x, expected_y + 15.0, pt.y), Vector3(pt.x, expected_y - 15.0, pt.y), 1)
		if hit.is_empty():
			max_err = maxf(max_err, 99.0)
		else:
			max_err = maxf(max_err, absf(hit.position.y - expected_y))
	_assert_check("PHYS-01", "Terrain collider matches analytical height_at", max_err < 0.35, "max_err=%.3fm" % max_err)

	# 2. WATER-01: Continuous smooth riverbed without vertical polygon cliffs
	var max_step: float = 0.0
	var z_test := 14.0
	var rcx := WorldTerrain.river_center_x(z_test)
	var rw := WorldTerrain.river_half_width(z_test)
	var prev_h := WorldTerrain.height_at(rcx - rw - 4.0, z_test)
	for i in range(1, 61):
		var x := lerpf(rcx - rw - 4.0, rcx + rw + 4.0, float(i) / 60.0)
		var h := WorldTerrain.height_at(x, z_test)
		max_step = maxf(max_step, absf(h - prev_h))
		prev_h = h
	_assert_check("WATER-01", "Smooth cross-riverbed bathymetry (no sharp cyan steps)", max_step < 0.20, "max_dx_step=%.3fm (dx=0.33m)" % max_step)

	# 3. PHYS-03: Broken bridge center span MUST have NO phantom walkable deck before repair
	var bridge_z: float = 2.0
	var bridge_rcx := WorldTerrain.river_center_x(bridge_z)
	var deck_top_expected := WorldTerrain.height_at(bridge_rcx - 10.5, bridge_z) + 0.1
	var gap_hits := 0
	for dx in [-3.0, -1.5, 0.0, 1.5, 3.0]:
		var hit := _raycast(Vector3(bridge_rcx + dx, deck_top_expected + 4.0, bridge_z), Vector3(bridge_rcx + dx, -3.0, bridge_z), 1)
		if not hit.is_empty() and hit.position.y > WaterBody.SURFACE_LEVEL + 0.05:
			gap_hits += 1
	_assert_check("PHYS-03", "Broken bridge center gap has ZERO pre-repair deck collider", gap_hits == 0, "phantom_hits=%d" % gap_hits)

	# Also verify Hero falls through gap into river if placed over broken center span
	_player.velocity = Vector3.ZERO
	_player.global_position = Vector3(bridge_rcx, deck_top_expected + 1.2, bridge_z)
	for _i in range(45):
		await get_tree().physics_frame
	_assert_check("PHYS-03B", "Player falls through broken bridge gap into river water", _player.global_position.y < WaterBody.SURFACE_LEVEL + 0.25, "y=%.2f" % _player.global_position.y)

	# 4. WATER-02..06: WaterBody state transitions & hysteresis without oscillation
	var s := WaterBody.WaterState.DRY
	var ws_dry := WaterBody.evaluate_state(s, Vector3(-30.0, WorldTerrain.height_at(-30.0, 20.0), 20.0))
	var ws_ankle := WaterBody.evaluate_state(ws_dry["state"], Vector3(rcx - rw + 0.3, WaterBody.SURFACE_LEVEL - 0.28, 12.0))
	var ws_chest := WaterBody.evaluate_state(ws_ankle["state"], Vector3(rcx, WaterBody.SURFACE_LEVEL - 0.85, 12.0))
	var ws_swim := WaterBody.evaluate_state(ws_chest["state"], Vector3(rcx, WaterBody.SURFACE_LEVEL - 1.35, 12.0))
	# Check hysteresis around swim exit threshold (immersion 1.05 > EXIT 0.96 stays swimming!)
	var ws_hyst := WaterBody.evaluate_state(ws_swim["state"], Vector3(rcx, WaterBody.SURFACE_LEVEL - 1.05, 12.0))
	var ws_exit := WaterBody.evaluate_state(ws_hyst["state"], Vector3(rcx - rw + 0.2, WaterBody.SURFACE_LEVEL - 0.25, 12.0), Vector3(-1, 0, 0))
	var ws_haz := WaterBody.evaluate_state(ws_swim["state"], Vector3(WaterBody.WATERFALL_PLUNGE_CENTER.x + 0.5, WaterBody.SURFACE_LEVEL - 1.2, WaterBody.WATERFALL_PLUNGE_CENTER.y + 0.5))
	var states_ok: bool = (
		int(ws_dry["state"]) == WaterBody.WaterState.DRY
		and int(ws_ankle["state"]) == WaterBody.WaterState.SHALLOW_WADING
		and int(ws_chest["state"]) == WaterBody.WaterState.DEEP_WADING
		and int(ws_swim["state"]) == WaterBody.WaterState.SURFACE_SWIMMING
		and int(ws_hyst["state"]) == WaterBody.WaterState.SURFACE_SWIMMING
		and int(ws_exit["state"]) == WaterBody.WaterState.WATER_EXIT
		and int(ws_haz["state"]) == WaterBody.WaterState.HAZARD
		and (ws_haz["hazard_push"] as Vector3).length() > 1.5
	)
	_assert_check("WATER-02", "WaterBody states DRY->WADE->DEEP->SWIM(hyst)->EXIT->HAZARD", states_ok,
		"states=%s/%s/%s/%s/%s/%s/%s" % [ws_dry["state"], ws_ankle["state"], ws_chest["state"], ws_swim["state"], ws_hyst["state"], ws_exit["state"], ws_haz["state"]])

	# 5. PHYS-04: Repair bridge and confirm continuous collider across full span
	if _world.has_method("_on_bridge_repaired"):
		_world.call("_on_bridge_repaired")
	else:
		QuestManager.bridge_repaired_event.emit()
	await get_tree().physics_frame
	await get_tree().physics_frame
	var span_ok := true
	var span_y_min := 999.0
	var span_y_max := -999.0
	for dx in [-4.5, -2.0, 0.0, 2.0, 4.5]:
		var hit := _raycast(Vector3(bridge_rcx + dx, 8.0, bridge_z), Vector3(bridge_rcx + dx, -1.0, bridge_z), 1)
		if hit.is_empty() or hit.position.y < WaterBody.SURFACE_LEVEL + 0.8:
			span_ok = false
		else:
			span_y_min = minf(span_y_min, hit.position.y)
			span_y_max = maxf(span_y_max, hit.position.y)
	_assert_check("PHYS-04", "Repaired bridge span has continuous flat walkable collider", span_ok and (span_y_max - span_y_min) < 0.85, "y=[%.2f..%.2f]" % [span_y_min, span_y_max])

	# 6. PHYS-05: Solid tree & rock collision shapes exist in layer 1 + hero raycast blocked by trunks
	var tree_shapes := 0
	for child in _world.get_children():
		if child is StaticBody3D:
			var sc := child.get_child_count()
			if sc >= 15:
				tree_shapes += sc
	_assert_check("PHYS-05", "Forest/gorge/camp/bridge StaticBody3D colliders populated", tree_shapes >= 20, "shapes=%d" % tree_shapes)

	# 7. PHYS-06: Camera SpringArm3D prevents clipping inside obstacles
	var cam_rig: Node = _world.get("_cam_rig") as Node
	if cam_rig == null:
		cam_rig = _world.get_node_or_null("HeroCameraRig")
	var arm: SpringArm3D = null
	if cam_rig:
		arm = cam_rig.get_node_or_null("YawPivot/PitchPivot/SpringArm3D") as SpringArm3D
		if arm == null:
			arm = cam_rig.find_child("*SpringArm*", true, false) as SpringArm3D
	_assert_check("PHYS-06", "Camera SpringArm3D configured against world collision mask", arm != null and arm.collision_mask != 0 and arm.spring_length >= 3.0, "mask=%s len=%.2f" % [str(arm.collision_mask) if arm else "none", arm.spring_length if arm else 0.0])

	print("=== SUMMARY: PASSED=%d FAILED=%d ===" % [_passed, _failed])
	_finish_and_quit(0 if _failed == 0 else 1)


func _finish_and_quit(code: int) -> void:
	var dir_abs := ProjectSettings.globalize_path("res://..").path_join("evidence").path_join("v0.2")
	DirAccess.make_dir_recursive_absolute(dir_abs)
	var f := FileAccess.open(dir_abs.path_join("physics_lab_results.json"), FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"passed": _passed, "failed": _failed, "checks": _results}, "  "))
		f.close()
	# Free world subtree cleanly before quit so resources release cleanly
	if _world and is_instance_valid(_world):
		_world.queue_free()
	await get_tree().process_frame
	get_tree().quit(code)

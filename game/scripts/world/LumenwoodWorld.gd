extends Node3D

## Complete 6-Zone Native Fantasy Action-Adventure World
## Zones: 1) Watchfire Camp Trailhead -> 2) Waterfall Gorge -> 3) Broken/Repaired Stone Bridge ->
##        4) Sunlit Forest Grove -> 5) Courtyard & Ruin Guardian Arena -> 6) Sanctuary Rotunda & Beacon

var _world_env: WorldEnvironment
var _sun_light: DirectionalLight3D
var _terrain_sys: WorldTerrain
var _player: PlayerController
var _cam_rig: CameraRig
var _hud: GameHUD
var _guardian: RuinGuardian

var _bridge_repaired_visual: Node3D
var _bridge_repaired_col: CollisionShape3D
var _beacon_light: OmniLight3D
var _grass_mm: MultiMeshInstance3D
var _grass_mm_alt: MultiMeshInstance3D
var _is_paused: bool = false
var _col_debug_root: Node3D
var _static_bodies_for_debug: Array[StaticBody3D] = []


func _ready() -> void:
	_setup_atmosphere_and_lighting()
	_build_terrain_river_and_waterfall()
	_build_bridge_system()
	_build_camp_and_elder()
	_build_eastern_ruins_and_sanctuary()
	_populate_forest_and_undergrowth()
	_spawn_quests_and_guardian()
	_spawn_player_and_camera()
	_setup_hud_and_audio()

	QuestManager.bridge_repaired_event.connect(_on_bridge_repaired)
	QuestManager.sanctuary_restored_event.connect(_on_sanctuary_restored)
	SettingsManager.settings_applied.connect(_on_settings_applied)
	SettingsManager.apply_runtime_settings()

	_apply_pending_save_or_initial_state()
	if DisplayServer.get_name() != "headless":
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func _setup_atmosphere_and_lighting() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var hdr := load("res://assets/env/alps_field_2k.hdr") as Texture2D
	if hdr:
		var pm := PanoramaSkyMaterial.new()
		pm.panorama = hdr
		pm.energy_multiplier = 0.92
		sky.sky_material = pm
	else:
		var psky := ProceduralSkyMaterial.new()
		psky.sky_top_color = Color(0.20, 0.45, 0.70)
		psky.sky_horizon_color = Color(0.79, 0.85, 0.76)
		psky.ground_bottom_color = Color(0.09, 0.14, 0.12)
		psky.ground_horizon_color = Color(0.42, 0.54, 0.48)
		sky.sky_material = psky
	env.sky = sky

	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_color = Color(0.46, 0.56, 0.64)
	env.ambient_light_sky_contribution = 0.56
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.0
	env.tonemap_white = 6.0
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.10
	env.adjustment_saturation = 1.08

	env.glow_enabled = true
	env.glow_intensity = 0.24
	env.glow_bloom = 0.08
	env.glow_hdr_threshold = 1.15

	env.fog_enabled = true
	env.fog_light_color = Color(0.84, 0.82, 0.68)
	env.fog_sun_scatter = 0.48
	env.fog_density = 0.0028
	env.fog_aerial_perspective = 0.48

	env.ssao_enabled = SettingsManager.ssao_enabled
	env.ssao_intensity = 1.15
	env.volumetric_fog_enabled = SettingsManager.volumetric_fog_enabled
	env.volumetric_fog_density = 0.0125
	env.volumetric_fog_albedo = Color(1.0, 0.88, 0.66)
	env.volumetric_fog_anisotropy = 0.72
	env.volumetric_fog_length = 88.0

	_world_env = WorldEnvironment.new()
	_world_env.name = "WorldEnvironment"
	_world_env.environment = env
	_world_env.add_to_group("lumenwood_env")
	add_child(_world_env)

	_sun_light = DirectionalLight3D.new()
	_sun_light.name = "GoldenSunLight"
	_sun_light.light_color = Color(1.0, 0.84, 0.58)
	_sun_light.light_energy = 2.85
	_sun_light.shadow_enabled = true
	_sun_light.shadow_bias = 0.025
	_sun_light.shadow_normal_bias = 1.4
	_sun_light.shadow_blur = 1.35
	_sun_light.directional_shadow_max_distance = 105.0
	# Warm cinematic backlighting shining from NE across canopy, mist, and dark knight cape (Reference 05)
	_sun_light.rotation_degrees = Vector3(-19.5, -142.0, 0.0)
	_sun_light.add_to_group("lumenwood_sun")
	add_child(_sun_light)

	# Baked-once Reflection Probes for realistic river Fresnel sky/forest reflections & steel armor sheen
	for spec in [
		{"name": "ValleyBridgeProbe", "pos": Vector3(0.0, 5.0, 2.0), "size": Vector3(78, 28, 78)},
		{"name": "WaterfallSanctuaryProbe", "pos": Vector3(14.0, 8.0, -24.0), "size": Vector3(80, 32, 74)},
	]:
		var rp := ReflectionProbe.new()
		rp.name = spec["name"]
		rp.position = spec["pos"]
		rp.size = spec["size"]
		rp.update_mode = ReflectionProbe.UPDATE_ONCE
		rp.max_distance = 52.0
		rp.intensity = 0.78
		add_child(rp)

	# Crossed 3D Forest Canopy God Rays aligned along warm NE golden sunlight vector
	var beam_sh := load("res://shaders/atmosphere/sun_shaft_mesh.gdshader") as Shader
	var beam_mat := ShaderMaterial.new()
	beam_mat.shader = beam_sh
	beam_mat.set_shader_parameter("intensity", 0.22)
	var beam_spots := [
		Vector3(-12.5, 7.8, 13.5),
		Vector3(-18.0, 8.2, 6.5),
		Vector3(-8.5, 8.5, -14.5),
		Vector3(1.5, 9.2, -25.5),
		Vector3(17.5, 9.0, 3.0),
		Vector3(31.0, 11.2, -21.0),
		Vector3(-14.5, 8.2, -3.5),
		Vector3(9.5, 8.8, -10.0),
	]
	for b_pos in beam_spots:
		for yaw_off in [-142.0, -52.0]:
			var bm := MeshInstance3D.new()
			var pm := PlaneMesh.new()
			pm.size = Vector2(5.8, 24.0)
			bm.mesh = pm
			bm.position = b_pos
			bm.rotation_degrees = Vector3(64.0, yaw_off, 0.0)
			bm.material_override = beam_mat
			bm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(bm)

	# Atmospheric Floating Golden Dust Motes & Enchanted Forest Fireflies
	_spawn_ambient_fireflies()


func _build_terrain_river_and_waterfall() -> void:
	_terrain_sys = WorldTerrain.new()
	_terrain_sys.name = "TerrainSystem"
	add_child(_terrain_sys)
	_terrain_sys.build_terrain_and_water()

	# Northern Waterfall Gorge Feature at (0, -0.35, -34)
	var wf := WaterfallFeature.new()
	wf.name = "NorthernWaterfall"
	wf.position = Vector3(0.0, -0.35, -34.0)
	wf.water_level_y = WorldTerrain.WATER_LEVEL
	wf.drop_height = 12.6
	wf.drop_width = 7.2
	wf.pool_radius = 11.0
	add_child(wf)

	# Framing Cliffs along Northern Gorge + Solid Gorge Perimeter Colliders
	_spawn_model("res://assets/nature/cliff_long_01.glb", Vector3(-26.0, 2.0, -34.5), Vector3(0, 14, 0), Vector3(1.1, 1.4, 1.1))
	_spawn_model("res://assets/nature/cliff_ridge_02.glb", Vector3(22.0, 2.5, -34.0), Vector3(0, -18, 0), Vector3(1.15, 1.5, 1.15))

	var gorge_body := StaticBody3D.new()
	gorge_body.name = "CliffPerimeterColliders"
	gorge_body.collision_layer = 1
	gorge_body.collision_mask = 0
	add_child(gorge_body)
	_static_bodies_for_debug.append(gorge_body)
	_add_box_col(gorge_body, Vector3(-26.0, 5.5, -34.5), Vector3(28.0, 10.0, 7.0), Vector3(0, 14, 0))
	_add_box_col(gorge_body, Vector3(22.0, 6.0, -34.0), Vector3(24.0, 10.5, 7.0), Vector3(0, -18, 0))
	_add_box_col(gorge_body, Vector3(0.0, 6.0, -39.5), Vector3(24.0, 14.0, 7.0), Vector3.ZERO)

	# Photogrammetry River Rocks & Wet Mossy Boulders partially submerged in Clear Turquoise Shallows
	var wet_rock_mat := _create_wet_rock_material()
	var r_rng := RandomNumberGenerator.new()
	r_rng.seed = 409
	var r_stone_paths := [
		"res://assets/nature/river_stone_01.glb",
		"res://assets/nature/river_stone_02.glb",
		"res://assets/nature/river_stone_03.glb",
		"res://assets/nature/river_stone_04.glb",
	]
	for idx in 24:
		var rz := -27.0 + float(idx) * 3.0
		if absf(rz - 2.0) < 3.6:
			continue
		var side := -1.0 if (idx % 2 == 0) else 1.0
		var rx := WorldTerrain.river_center_x(rz) + side * r_rng.randf_range(0.8, 3.6)
		var ry := WorldTerrain.height_at(rx, rz)
		var rs := r_rng.randf_range(0.65, 1.25)
		var st_n := _spawn_model(r_stone_paths[idx % r_stone_paths.size()], Vector3(rx, ry - 0.16, rz), Vector3(0, r_rng.randf_range(0, 360), 0), Vector3.ONE * rs)
		if st_n:
			_apply_material_recursive(st_n, wet_rock_mat)
			_disable_shadows_and_set_range(st_n, 48.0)
		if st_n and rs > 0.9:
			_add_cyl_col(gorge_body, Vector3(rx, ry + 0.3, rz), 0.75 * rs, 1.2)

	# Spatial River Audio under Bridge Chasm
	var r_stream := AudioManager.get_stream("river")
	if r_stream:
		if r_stream is AudioStreamOggVorbis:
			(r_stream as AudioStreamOggVorbis).loop = true
		var rap := AudioStreamPlayer3D.new()
		rap.name = "RiverAudio3D"
		rap.stream = r_stream
		rap.bus = "Ambient"
		rap.unit_size = 10.0
		rap.max_distance = 45.0
		rap.volume_db = -5.0
		rap.position = Vector3(0.4, 0.2, 2.0)
		add_child(rap)
		if DisplayServer.get_name() != "headless":
			rap.play()


func _build_bridge_system() -> void:
	# West Severed Stone Arch Bridge + West Approach Collider (terminates strictly at x = -3.85, NO center gap collider!)
	_spawn_model("res://assets/architecture/bridge_broken_west.glb", Vector3(-6.2, -0.25, 2.0), Vector3.ZERO, Vector3.ONE)
	_spawn_model("res://assets/architecture/bridge_broken_east.glb", Vector3(6.6, -0.25, 2.0), Vector3.ZERO, Vector3.ONE)
	_spawn_model("res://assets/architecture/bridge_rubble.glb", Vector3(0.2, -0.75, 2.0), Vector3(0, 8, 0), Vector3(1.05, 1.05, 1.05))
	_spawn_model("res://assets/architecture/mossy_brick_rubble.glb", Vector3(-3.4, -0.30, 0.8), Vector3(8, 25, -14), Vector3.ONE * 1.1)
	_spawn_model("res://assets/architecture/mossy_brick_rubble.glb", Vector3(3.8, -0.28, 3.1), Vector3(-6, -32, 12), Vector3.ONE * 1.1)

	# Repaired Center Timber/Stone Span (hidden & collision disabled until quest repair!)
	_bridge_repaired_visual = _spawn_model("res://assets/architecture/bridge_repaired_center.glb", Vector3(0.2, -0.25, 2.0), Vector3.ZERO, Vector3.ONE)
	if _bridge_repaired_visual:
		_bridge_repaired_visual.visible = false

	# Exact Physics Colliders for West Approach, East Approach, and Conditional Center Span
	var b_body := StaticBody3D.new()
	b_body.name = "BridgePhysics"
	b_body.collision_layer = 1
	b_body.collision_mask = 0
	add_child(b_body)
	_static_bodies_for_debug.append(b_body)

	# West ramp + flat nose ending cleanly at x = -3.9
	_add_box_col(b_body, Vector3(-11.2, 0.72, 2.0), Vector3(3.2, 0.5, 3.8), Vector3(0, 0, 9.0))
	_add_box_col(b_body, Vector3(-6.9, 1.15, 2.0), Vector3(5.8, 0.5, 3.8), Vector3.ZERO)
	# Parapets on West side
	_add_box_col(b_body, Vector3(-7.0, 1.95, 0.1), Vector3(5.8, 1.1, 0.45), Vector3.ZERO)
	_add_box_col(b_body, Vector3(-7.0, 1.95, 3.9), Vector3(5.8, 1.1, 0.45), Vector3.ZERO)

	# East ramp + flat nose starting strictly at x = +4.2 (7.9m unjumpable chasm!)
	_add_box_col(b_body, Vector3(11.6, 0.72, 2.0), Vector3(3.2, 0.5, 3.8), Vector3(0, 0, -9.0))
	_add_box_col(b_body, Vector3(7.3, 1.15, 2.0), Vector3(5.8, 0.5, 3.8), Vector3.ZERO)
	_add_box_col(b_body, Vector3(7.4, 1.95, 0.1), Vector3(5.8, 1.1, 0.45), Vector3.ZERO)
	_add_box_col(b_body, Vector3(7.4, 1.95, 3.9), Vector3(5.8, 1.1, 0.45), Vector3.ZERO)

	# Conditional Center Span Deck + Rails (DISABLED until bridge repaired!)
	_bridge_repaired_col = _add_box_col(b_body, Vector3(0.2, 1.25, 2.0), Vector3(9.6, 0.46, 3.7), Vector3.ZERO)
	_bridge_repaired_col.disabled = true

	# Warm Glowing Lantern Posts on West & East bridge gateposts
	for lx in [-10.0, 10.4]:
		for lz in [0.1, 3.9]:
			_spawn_model("res://assets/props/wooden_lantern.glb", Vector3(lx, 2.35, lz), Vector3.ZERO, Vector3.ONE)
			var l := OmniLight3D.new()
			l.light_color = Color(1.0, 0.72, 0.34)
			l.light_energy = 1.65
			l.omni_range = 8.5
			l.position = Vector3(lx, 2.6, lz)
			add_child(l)


func _build_camp_and_elder() -> void:
	var camp_y := WorldTerrain.height_at(-17.5, 21.5)
	var camp_body := StaticBody3D.new()
	camp_body.name = "CampColliders"
	camp_body.collision_layer = 1
	camp_body.collision_mask = 0
	add_child(camp_body)
	_static_bodies_for_debug.append(camp_body)

	# Camp Watchfire Brazier + Warm Light + Real Ember/Flame Particles
	_spawn_model("res://assets/props/stone_brazier.glb", Vector3(-16.2, camp_y - 0.08, 21.2), Vector3.ZERO, Vector3.ONE)
	_add_cyl_col(camp_body, Vector3(-16.2, camp_y + 0.45, 21.2), 0.72, 1.0)
	_spawn_campfire_effects(Vector3(-16.2, camp_y + 0.35, 21.2))
	var fire_light := OmniLight3D.new()
	fire_light.light_color = Color(1.0, 0.56, 0.20)
	fire_light.light_energy = 2.85
	fire_light.omni_range = 13.0
	fire_light.position = Vector3(-16.2, camp_y + 0.95, 21.2)
	add_child(fire_light)

	_spawn_model("res://assets/props/wooden_crate.glb", Vector3(-18.8, WorldTerrain.height_at(-18.8, 22.8), 22.8), Vector3(0, 28, 0), Vector3.ONE)
	_add_box_col(camp_body, Vector3(-18.8, WorldTerrain.height_at(-18.8, 22.8) + 0.45, 22.8), Vector3(0.95, 0.95, 0.95), Vector3(0, 28, 0))
	_spawn_model("res://assets/props/wooden_barrel_01.glb", Vector3(-19.5, WorldTerrain.height_at(-19.5, 21.6), 21.6), Vector3.ZERO, Vector3.ONE)
	_add_cyl_col(camp_body, Vector3(-19.5, WorldTerrain.height_at(-19.5, 21.6) + 0.45, 21.6), 0.45, 1.0)
	_spawn_model("res://assets/props/treasure_chest.glb", Vector3(-18.2, WorldTerrain.height_at(-18.2, 20.1), 20.1), Vector3(0, -40, 0), Vector3.ONE)
	_spawn_model("res://assets/props/smith_anvil.glb", Vector3(-19.2, WorldTerrain.height_at(-19.2, 18.8), 18.8), Vector3(0, 25, 0), Vector3.ONE)
	_spawn_model("res://assets/props/wooden_barrel_02.glb", Vector3(-17.4, WorldTerrain.height_at(-17.4, 22.9), 22.9), Vector3(0, 18, 0), Vector3.ONE)
	_spawn_model("res://assets/nature/scan_stump.glb", Vector3(-20.4, WorldTerrain.height_at(-20.4, 19.6) - 0.06, 19.6), Vector3(0, 42, 0), Vector3.ONE * 0.85)
	_spawn_model("res://assets/props/woodcutter_axe.glb", Vector3(-20.3, WorldTerrain.height_at(-20.4, 19.6) + 0.82, 19.6), Vector3(24, 15, -35), Vector3.ONE)
	_spawn_model("res://assets/props/banner_01.glb", Vector3(-14.2, WorldTerrain.height_at(-14.2, 18.5), 18.5), Vector3(0, -38, 0), Vector3.ONE)

	# Elder Rowan Mentor (uses rigged HeroAdventurer skeletal idle beside campfire!)
	var elder_node := WorldInteractable.new()
	elder_node.name = "ElderRowanNPC"
	elder_node.kind = WorldInteractable.Kind.ELDER
	var ey := WorldTerrain.height_at(-17.6, 20.2)
	elder_node.position = Vector3(-17.6, ey, 20.2)
	var mentor_ps := load("res://assets/characters/HeroAdventurer.glb") as PackedScene
	if mentor_ps:
		var m := mentor_ps.instantiate()
		m.rotation_degrees.y = -42.0
		elder_node.add_child(m)
		var ap := _find_anim_player(m)
		if ap:
			var aname := "Idle" if ap.has_animation("Idle") else "Idle_Loop"
			if ap.has_animation(aname):
				var anim := ap.get_animation(aname)
				if anim:
					anim.loop_mode = Animation.LOOP_LINEAR
				ap.play(aname)
	add_child(elder_node)


func _build_eastern_ruins_and_sanctuary() -> void:
	# Courtyard Archways, Battlement Walls, Root-Draped Temples & Gatehouse (x=14..38, z=-6..12)
	var static_ruins := StaticBody3D.new()
	static_ruins.name = "RuinsColliders"
	static_ruins.collision_layer = 1
	static_ruins.collision_mask = 0
	add_child(static_ruins)
	_static_bodies_for_debug.append(static_ruins)

	var ruin_placements := [
		["res://assets/architecture/fort_piece_01.glb", Vector3(16.5, WorldTerrain.height_at(16.5, -5.0), -5.0), Vector3(0, 15, 0), Vector3.ONE * 0.85],
		["res://assets/architecture/fort_piece_02.glb", Vector3(16.5, WorldTerrain.height_at(16.5, 9.0), 9.0), Vector3(0, -15, 0), Vector3.ONE * 0.85],
		# Swung-open iron gatehouse flanking the stone entrance so hero traverses freely into Courtyard!
		["res://assets/architecture/castle_iron_gate.glb", Vector3(15.2, WorldTerrain.height_at(15.2, -1.3) - 0.08, -1.3), Vector3(0, 24, 0), Vector3.ONE * 1.1],
		["res://assets/architecture/fort_piece_03.glb", Vector3(31.5, WorldTerrain.height_at(31.5, 8.5), 8.5), Vector3(0, -70, 0), Vector3.ONE * 0.88],
		["res://assets/architecture/fort_piece_04.glb", Vector3(33.5, WorldTerrain.height_at(33.5, -3.5), -3.5), Vector3(0, 40, 0), Vector3.ONE * 0.88],
		["res://assets/architecture/fort_piece_05.glb", Vector3(22.5, WorldTerrain.height_at(22.5, 11.5), 11.5), Vector3(0, -10, 0), Vector3.ONE * 0.85],
		["res://assets/architecture/ruined_chapel.glb", Vector3(44.5, WorldTerrain.height_at(44.5, 4.5) - 0.4, 4.5), Vector3(0, -112, 0), Vector3.ONE * 0.80],
		["res://assets/architecture/distant_keep_castle.glb", Vector3(39.0, WorldTerrain.height_at(39.0, -40.0) - 0.6, -40.0), Vector3(0, -28, 0), Vector3.ONE * 1.15],
	]
	for item in ruin_placements:
		var rnode := _spawn_model(item[0], item[1], item[2], item[3])
		if rnode:
			_attach_trimesh_colliders(rnode)

	# Gnarled Roots & Mossy Brick Rubble framing ancient stone walls & temple arches (Reference Image #5!)
	_spawn_model("res://assets/nature/forest_roots_01.glb", Vector3(18.5, WorldTerrain.height_at(18.5, -2.5) + 0.1, -2.5), Vector3(20, 45, 75), Vector3.ONE * 1.4)
	_spawn_model("res://assets/nature/forest_roots_02.glb", Vector3(27.0, WorldTerrain.height_at(27.0, -11.0) + 0.1, -11.0), Vector3(-15, -30, 80), Vector3.ONE * 1.4)
	_spawn_model("res://assets/architecture/mossy_brick_rubble.glb", Vector3(21.0, WorldTerrain.height_at(21.0, -3.8), -3.8), Vector3(0, 40, 0), Vector3.ONE * 1.2)
	_spawn_model("res://assets/architecture/mossy_brick_rubble.glb", Vector3(29.5, WorldTerrain.height_at(29.5, 5.2), 5.2), Vector3(0, -55, 0), Vector3.ONE * 1.2)

	# Medieval Crimson Banners flanking the Fortress Entrance
	_spawn_model("res://assets/props/banner_01.glb", Vector3(15.2, WorldTerrain.height_at(15.2, -3.8) + 2.4, -3.8), Vector3(0, 180, 0), Vector3.ONE)
	_spawn_model("res://assets/props/banner_02.glb", Vector3(15.2, WorldTerrain.height_at(15.2, 7.6) + 2.4, 7.6), Vector3(0, 180, 0), Vector3.ONE)

	# Courtyard Iron Lanterns
	for pos in [Vector3(14.5, WorldTerrain.height_at(14.5, -1.2), -1.2), Vector3(14.5, WorldTerrain.height_at(14.5, 5.2), 5.2)]:
		_spawn_model("res://assets/props/iron_lantern.glb", pos, Vector3.ZERO, Vector3(1.4, 1.4, 1.4))
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.72, 0.36)
		l.light_energy = 1.8
		l.omni_range = 10.0
		l.position = pos + Vector3(0, 1.6, 0)
		add_child(l)

	# Zone 6: Sanctuary Overlook Rotunda (Trimesh floor collider so hero never sinks!) & Eternal Beacon at (32, y, -22)
	var sy := WorldTerrain.height_at(32.0, -22.0)
	var rotunda := _spawn_model("res://assets/architecture/sanctuary_rotunda.glb", Vector3(32.0, sy - 0.15, -22.0), Vector3(0, 22, 0), Vector3.ONE * 1.18)
	if rotunda:
		_attach_trimesh_colliders(rotunda)
	_spawn_model("res://assets/architecture/sanctuary_statue.glb", Vector3(32.0, sy + 0.15, -24.5), Vector3(0, 18, 0), Vector3.ONE * 1.15)
	_add_cyl_col(static_ruins, Vector3(32.0, sy + 2.0, -24.5), 1.05, 4.0)
	_spawn_model("res://assets/props/stone_brazier.glb", Vector3(32.0, sy + 0.25, -22.0), Vector3.ZERO, Vector3.ONE * 1.15)
	_add_cyl_col(static_ruins, Vector3(32.0, sy + 0.65, -22.0), 0.75, 1.1)

	_beacon_light = OmniLight3D.new()
	_beacon_light.light_color = Color(1.0, 0.85, 0.44)
	_beacon_light.light_energy = 1.4
	_beacon_light.omni_range = 15.0
	_beacon_light.position = Vector3(32.0, sy + 1.9, -22.0)
	add_child(_beacon_light)


func _populate_forest_and_undergrowth() -> void:
	var tree_paths := [
		"res://assets/nature/tree_oak_ancient.glb",
		"res://assets/nature/tree_oak_golden.glb",
		"res://assets/nature/tree_pine_tall.glb",
		"res://assets/nature/tree_pine_medium.glb",
		"res://assets/nature/tree_willow_moss.glb",
		"res://assets/nature/tree_willow_01.glb",
		"res://assets/nature/tree_willow_02.glb",
	]
	var tree_body := StaticBody3D.new()
	tree_body.name = "TreeTrunkColliders"
	tree_body.collision_layer = 1
	tree_body.collision_mask = 0
	add_child(tree_body)
	_static_bodies_for_debug.append(tree_body)

	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	var near_tree_batches: Dictionary = {}
	var horizon_tree_batches: Dictionary = {}
	var placed := 0
	var attempts := 0
	while placed < 64 and attempts < 450:
		attempts += 1
		var tx := rng.randf_range(-58.0, 58.0)
		var tz := rng.randf_range(-42.0, 52.0)
		if absf(tx - WorldTerrain.river_center_x(tz)) < WorldTerrain.river_half_width(tz) + 2.8:
			continue
		if WorldTerrain.trail_factor(tx, tz) > 0.25:
			continue
		if Vector2(tx + 16.5, tz - 21.5).length() < 7.5:
			continue
		if Vector2(tx - 24.0, tz - 2.0).length() < 12.5:
			continue
		if Vector2(tx - 32.0, tz + 22.0).length() < 10.5:
			continue
		if Vector2(tx, tz - 2.0).length() < 13.5:
			continue
		var ty := WorldTerrain.height_at(tx, tz)
		var species: String = tree_paths[placed % tree_paths.size()]
		var sc := rng.randf_range(0.88, 1.30)
		var rot := rng.randf_range(0.0, 360.0)
		_queue_tree(near_tree_batches, species, Vector3(tx, ty - 0.18, tz), rot, sc)
		_add_cyl_col(tree_body, Vector3(tx, ty + 2.2, tz), 0.45 * sc, 4.6)
		placed += 1

	# Overhanging golden & ancient oak canopy framing spawn trail & forest clearing (Reference 05)
	for f_tree in [
		["res://assets/nature/tree_oak_golden.glb", -19.2, 26.4, 1.15, 25.0],
		["res://assets/nature/tree_oak_golden.glb", -11.4, 14.5, 1.20, -45.0],
		["res://assets/nature/tree_oak_ancient.glb", -20.0, 13.8, 1.18, 65.0],
		["res://assets/nature/tree_pine_tall.glb", -13.0, 8.2, 1.25, -18.0],
	]:
		var fty := WorldTerrain.height_at(f_tree[1], f_tree[2])
		_queue_tree(near_tree_batches, f_tree[0], Vector3(f_tree[1], fty - 0.18, f_tree[2]), f_tree[4], f_tree[3])
		_add_cyl_col(tree_body, Vector3(f_tree[1], fty + 2.2, f_tree[2]), 0.45 * f_tree[3], 4.6)

	# 360-degree Horizon Ridge Pine & Oak Treeline so bare terrain edge never slices across sky horizon!
	for h_i in 24:
		var hx := -56.0 + float(h_i) * 4.85
		var hz := -46.5 + (h_i % 3) * 1.6
		var hy := WorldTerrain.height_at(hx, hz)
		var hp_str := "res://assets/nature/tree_pine_tall.glb" if (h_i % 2 == 0) else "res://assets/nature/tree_pine_medium.glb"
		_queue_tree(horizon_tree_batches, hp_str, Vector3(hx, hy - 0.25, hz), float(h_i) * 41.0, rng.randf_range(1.2, 1.5))
	for h_i in 18:
		var side_z := -36.0 + float(h_i) * 4.7
		for side_x in [-57.0, 56.0]:
			var sy_r := WorldTerrain.height_at(side_x, side_z)
			var sp_s := "res://assets/nature/tree_pine_tall.glb" if (h_i % 3 != 0) else "res://assets/nature/tree_oak_ancient.glb"
			_queue_tree(horizon_tree_batches, sp_s, Vector3(side_x, sy_r - 0.25, side_z), float(h_i) * 57.0, rng.randf_range(1.15, 1.45))
	for h_i in 20:
		var sx := -50.0 + float(h_i) * 5.2
		var sz := 49.0 + (h_i % 3) * 1.4
		var sy_s := WorldTerrain.height_at(sx, sz)
		_queue_tree(horizon_tree_batches, "res://assets/nature/tree_pine_tall.glb", Vector3(sx, sy_s - 0.25, sz), float(h_i) * 33.0, rng.randf_range(1.2, 1.45))
	_flush_tree_batches(near_tree_batches, 88.0, true)
	_flush_tree_batches(horizon_tree_batches, 130.0, false)

	# Shoreline Mossy Boulders, Scanned Ferns, Mushrooms, Bark Debris, Roots, Logs & Autumn Leaves (shadow-free clutter!)
	var detail_wet_mat := _create_wet_rock_material()
	var detail_pools := [
		"res://assets/nature/mossy_rock_01.glb",
		"res://assets/nature/mossy_rock_02.glb",
		"res://assets/nature/scan_boulder.glb",
		"res://assets/nature/river_stone_01.glb",
		"res://assets/nature/scan_fern.glb",
		"res://assets/nature/fern_clump_01.glb",
		"res://assets/nature/fern_clump_02.glb",
		"res://assets/nature/fern_clump_03.glb",
		"res://assets/nature/shrub_bush_01.glb",
		"res://assets/nature/wildflower_patch_01.glb",
		"res://assets/nature/moss_ground_patch.glb",
		"res://assets/nature/forest_mushroom.glb",
		"res://assets/nature/bark_debris_01.glb",
		"res://assets/nature/forest_roots_01.glb",
		"res://assets/nature/scan_fallen_log.glb",
		"res://assets/nature/autumn_leaf_scan.glb",
	]
	for i in 88:
		var rx := rng.randf_range(-52.0, 52.0)
		var rz := rng.randf_range(-34.0, 48.0)
		var rcx := WorldTerrain.river_center_x(rz)
		if absf(rx - rcx) < 2.2 or WorldTerrain.trail_factor(rx, rz) > 0.55:
			continue
		if absf(rz - 2.0) < 5.0 and absf(rx) < 14.5:
			continue
		var ry := WorldTerrain.height_at(rx, rz)
		if ry < -1.0:
			continue
		var p_idx := i % detail_pools.size()
		if p_idx < 4 and absf(rx - rcx) > 15.0:
			rx = rcx + (1.0 if rx >= rcx else -1.0) * rng.randf_range(5.2, 9.5)
			if absf(rz - 2.0) < 5.0 and absf(rx) < 14.5:
				continue
			ry = WorldTerrain.height_at(rx, rz)
		var dsc := rng.randf_range(0.85, 1.38)
		var y_sink := -0.26 if p_idx < 4 else -0.06
		var dn := _spawn_model(detail_pools[p_idx], Vector3(rx, ry + y_sink, rz), Vector3(0, rng.randf_range(0, 360), 0), Vector3.ONE * dsc)
		if dn:
			if p_idx < 4:
				_apply_material_recursive(dn, detail_wet_mat)
			_disable_shadows_and_set_range(dn, 46.0 if p_idx >= 4 else 62.0)
		if p_idx < 3 and dsc > 1.0:
			_add_cyl_col(tree_body, Vector3(rx, ry + 0.4, rz), 0.72 * dsc, 1.4)

	# Living CC0 Woodland Stags grazing in the sunlit golden forest clearing & waterfall glade
	for dpos in [
		[Vector3(-19.5, WorldTerrain.height_at(-19.5, -13.5), -13.5), 42.0, "Idle"],
		[Vector3(-25.5, WorldTerrain.height_at(-25.5, 9.0), 9.0), -110.0, "Eat_001"],
	]:
		var deer := _spawn_model("res://assets/nature/woodland_deer.glb", dpos[0], Vector3(0, dpos[1], 0), Vector3.ONE)
		if deer:
			var dap := _find_anim_player(deer)
			if dap:
				var clip: String = dpos[2] if dap.has_animation(dpos[2]) else "Idle"
				if dap.has_animation(clip):
					var anim := dap.get_animation(clip)
					if anim:
						anim.loop_mode = Animation.LOOP_LINEAR
					dap.play(clip)

	# Detailed Forest Floor Instancing: 4 batched MultiMeshes (Grass + Ground Stones + Woodland Ferns + Fallen Leaf Litter)
	_grass_mm = _build_grass_field_mm("ForestLushGrassMM", "res://assets/nature/grass_tuft_lush.glb", 4800, 54.0, 2029, true)
	_grass_mm_alt = _build_grass_field_mm("ScannedGrassClumpsMM", "res://assets/nature/grass_clump_scanned.glb", 1400, 46.0, 2033, false)
	_build_ground_detail_mm("ForestTrailPebblesMM", "res://assets/nature/river_stone_03.glb", 1200, 34.0, 3011, 0.08, 0.22, true, detail_wet_mat)
	_build_ground_detail_mm("ForestFernsFloorMM", "res://assets/nature/scan_fern.glb", 750, 42.0, 3023, 0.55, 1.15, false, null)
	_build_ground_detail_mm("ForestLeafLitterMM", "res://assets/nature/autumn_leaf_scan.glb", 1400, 30.0, 3037, 0.16, 0.36, true, null)


func _spawn_quests_and_guardian() -> void:
	# 5 Timber Pickups across West Trail, Oak Glade, and Waterfall Overlook
	var timber_spots := [
		["timber_camp", Vector3(-11.5, 0.0, 16.5)],
		["timber_south", Vector3(-13.8, 0.0, 10.5)],
		["timber_oak", Vector3(-22.0, 0.0, 7.0)],
		["timber_waterfall", Vector3(-10.5, 0.0, -18.5)],
		["timber_shrine", Vector3(-21.5, 0.0, -7.5)],
	]
	for item in timber_spots:
		var tid: String = item[0]
		var pos: Vector3 = item[1]
		pos.y = WorldTerrain.height_at(pos.x, pos.z)
		var tp := WorldInteractable.new()
		tp.name = "Timber_" + tid
		tp.kind = WorldInteractable.Kind.TIMBER
		tp.item_id = tid
		tp.position = pos
		_spawn_model("res://assets/nature/fallen_log_01.glb", Vector3.ZERO, Vector3(0, randf_range(0, 180), 0), Vector3(0.45, 0.45, 0.45), tp)
		if QuestManager.collected_pickup_ids.has(tid):
			tp.visible = false
		add_child(tp)

	# Bridge Repair Anchor at West Broken Nose
	var anchor := WorldInteractable.new()
	anchor.name = "BridgeRepairAnchor"
	anchor.kind = WorldInteractable.Kind.BRIDGE_ANCHOR
	anchor.position = Vector3(-5.0, 1.55, 2.0)
	add_child(anchor)

	# 3 Discoverable Valley Lore Tablets
	var lores := [
		["lore_bridge", Vector3(-12.2, 0.0, 5.2), "Carved on the western stone: 'When flood broke the arch, the wardens bound its stones with heartwood from the living grove. Take only what the storm has felled.'"],
		["lore_waterfall", Vector3(-9.2, 0.0, -25.0), "At the waterfall shrine: 'The first Beacon was kindled for the lost on the river road. Its light marked the safe bank when the snows swallowed every path.'"],
		["lore_sanctuary", Vector3(28.5, 0.0, -20.0), "On the sanctuary pillar: 'The sentinel keeps no malice; it keeps the last command. Let the Beacon shine, and its long watch may end.'"],
	]
	for lr in lores:
		var p: Vector3 = lr[1]
		p.y = WorldTerrain.height_at(p.x, p.z)
		var lt := WorldInteractable.new()
		lt.kind = WorldInteractable.Kind.LORE_TABLET
		lt.item_id = lr[0]
		lt.lore_summary = lr[2]
		lt.position = p
		_spawn_model("res://assets/nature/tree_stump_01.glb", Vector3.ZERO, Vector3.ZERO, Vector3(0.75, 0.85, 0.75), lt)
		add_child(lt)

	# Sanctuary Eternal Beacon Interactable
	var beacon := WorldInteractable.new()
	beacon.name = "SanctuaryBeaconInteract"
	beacon.kind = WorldInteractable.Kind.SANCTUARY_BEACON
	var sy := WorldTerrain.height_at(32.0, -22.0)
	beacon.position = Vector3(32.0, sy + 0.25, -22.0)
	add_child(beacon)

	# Ruin Sentinel Guardian Boss in East Courtyard Arena
	_guardian = RuinGuardian.new()
	_guardian.name = "RuinGuardianBoss"
	var gy := WorldTerrain.height_at(24.0, 2.0)
	_guardian.position = Vector3(24.0, gy + 0.1, 2.0)
	add_child(_guardian)


func _spawn_player_and_camera() -> void:
	_player = PlayerController.new()
	_player.name = "PlayerHero"
	_player.add_to_group("player")
	var sy := WorldTerrain.height_at(-15.5, 23.8)
	_player.position = Vector3(-15.5, sy + 0.2, 23.8)
	_player.world_ref = self
	add_child(_player)

	_cam_rig = CameraRig.new()
	_cam_rig.name = "HeroCameraRig"
	add_child(_cam_rig)
	_player.camera_rig = _cam_rig
	_cam_rig.set_target(_player, deg_to_rad(-36.0))


func _setup_hud_and_audio() -> void:
	_hud = GameHUD.new()
	_hud.name = "GameHUD"
	add_child(_hud)

	_player.vitals_changed.connect(_hud.update_vitals)
	_player.interact_prompt_changed.connect(_hud.set_interact_prompt)
	if is_instance_valid(_guardian):
		_guardian.health_changed.connect(_hud.update_boss)

	_hud.resume_requested.connect(func() -> void: _toggle_pause(false))
	_hud.save_requested.connect(func() -> void: SaveManager.save_world_state(_player))
	_hud.load_requested.connect(_on_load_requested)
	AudioManager.start_world_ambience()


func _apply_pending_save_or_initial_state() -> void:
	if not SaveManager.pending_load_data.is_empty():
		var p_dict: Dictionary = SaveManager.pending_load_data.get("player", {})
		var arr: Array = p_dict.get("pos", [])
		if arr.size() == 3:
			_player.global_position = Vector3(float(arr[0]), float(arr[1]) + 0.25, float(arr[2]))
		_player.hp = float(p_dict.get("hp", 100.0))
		_player.stamina = float(p_dict.get("stamina", 100.0))
		SaveManager.clear_pending_load()

	if QuestManager.bridge_repaired:
		_on_bridge_repaired()
	if QuestManager.guardian_defeated and is_instance_valid(_guardian):
		_guardian.queue_free()
	if QuestManager.sanctuary_restored:
		_on_sanctuary_restored()


func _on_bridge_repaired() -> void:
	if is_instance_valid(_bridge_repaired_visual):
		_bridge_repaired_visual.visible = true
	if is_instance_valid(_bridge_repaired_col):
		_bridge_repaired_col.set_deferred("disabled", false)


func _on_sanctuary_restored() -> void:
	if is_instance_valid(_beacon_light):
		_beacon_light.light_energy = 5.5
		_beacon_light.omni_range = 30.0
	var sy := WorldTerrain.height_at(32.0, -22.0)
	_spawn_campfire_effects(Vector3(32.0, sy + 0.55, -22.0))


func _on_settings_applied() -> void:
	if is_instance_valid(_grass_mm) and _grass_mm.multimesh:
		_grass_mm.multimesh.visible_instance_count = int(float(_grass_mm.multimesh.instance_count) * SettingsManager.foliage_density)
	if is_instance_valid(_grass_mm_alt) and _grass_mm_alt.multimesh:
		_grass_mm_alt.multimesh.visible_instance_count = int(float(_grass_mm_alt.multimesh.instance_count) * SettingsManager.foliage_density)


func _on_load_requested() -> void:
	if SaveManager.prepare_continue_game():
		_toggle_pause(false)
		SceneManager.transition_to_scene(SceneManager.SCENE_WORLD, "Loading Saved Progress...")


func _toggle_pause(pause_on: bool) -> void:
	_is_paused = pause_on
	get_tree().paused = pause_on
	_hud.set_paused_visible(pause_on)
	if DisplayServer.get_name() != "headless":
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE if pause_on else Input.MOUSE_MODE_CAPTURED)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		_toggle_pause(not _is_paused)
	elif event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_F3:
		_toggle_collision_debug()


func _toggle_collision_debug() -> void:
	if is_instance_valid(_col_debug_root):
		_col_debug_root.visible = not _col_debug_root.visible
		return
	_col_debug_root = Node3D.new()
	_col_debug_root.name = "DevCollisionDebug"
	add_child(_col_debug_root)
	var dbg_mat := StandardMaterial3D.new()
	dbg_mat.albedo_color = Color(0.1, 0.92, 0.45, 0.32)
	dbg_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dbg_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for sb in _static_bodies_for_debug:
		if not is_instance_valid(sb):
			continue
		for ch in sb.get_children():
			if ch is CollisionShape3D and not (ch as CollisionShape3D).disabled and (ch as CollisionShape3D).shape:
				var cs := ch as CollisionShape3D
				var mi := MeshInstance3D.new()
				mi.mesh = cs.shape.get_debug_mesh()
				mi.material_override = dbg_mat
				mi.transform = sb.global_transform * cs.transform
				_col_debug_root.add_child(mi)


func _build_grass_field_mm(mm_name: String, glb_path: String, max_grass: int, vis_range: float, seed_val: int, apply_wind: bool) -> MultiMeshInstance3D:
	var mmi := MultiMeshInstance3D.new()
	mmi.name = mm_name
	var ps := load(glb_path) as PackedScene
	var src_mesh: Mesh = null
	var src_mat: Material = null
	if ps:
		var tmp := ps.instantiate()
		var mi := _find_mesh_inst(tmp)
		if mi:
			src_mesh = mi.mesh
			if src_mesh and src_mesh.get_surface_count() > 0:
				src_mat = src_mesh.surface_get_material(0)
		tmp.queue_free()
	if not src_mesh:
		return mmi

	var gmm := MultiMesh.new()
	gmm.transform_format = MultiMesh.TRANSFORM_3D
	gmm.mesh = src_mesh
	gmm.instance_count = max_grass

	if apply_wind:
		var wmat := ShaderMaterial.new()
		wmat.shader = load("res://shaders/vegetation/foliage_wind.gdshader") as Shader
		var gtex: Texture2D = load("res://assets/textures/grass_tuft_rgba.png") as Texture2D
		if src_mat is StandardMaterial3D and (src_mat as StandardMaterial3D).albedo_texture:
			gtex = (src_mat as StandardMaterial3D).albedo_texture
		wmat.set_shader_parameter("albedo_tex", gtex)
		wmat.set_shader_parameter("use_uv_height", true)
		wmat.set_shader_parameter("alpha_scissor", 0.36)
		wmat.set_shader_parameter("wind_strength", 0.14)
		mmi.material_override = wmat
	elif src_mat:
		mmi.material_override = src_mat

	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visibility_range_end = vis_range

	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var g_placed := 0
	for k in max_grass * 2:
		if g_placed >= max_grass:
			break
		var gx := rng.randf_range(-52.0, 52.0)
		var gz := rng.randf_range(-34.0, 48.0)
		var gy := WorldTerrain.height_at(gx, gz)
		if gy < 0.25 or WorldTerrain.trail_factor(gx, gz) > 0.42:
			continue
		var s_fac := rng.randf_range(0.75, 1.35)
		var xf := Transform3D(
			Basis().rotated(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s_fac, s_fac * rng.randf_range(0.85, 1.2), s_fac)),
			Vector3(gx, gy - 0.04, gz)
		)
		gmm.set_instance_transform(g_placed, xf)
		g_placed += 1
	gmm.visible_instance_count = int(float(g_placed) * SettingsManager.foliage_density)
	mmi.multimesh = gmm
	add_child(mmi)
	return mmi


func _spawn_ambient_fireflies() -> void:
	var fire := GPUParticles3D.new()
	fire.name = "GoldenForestFireflies"
	fire.amount = 110
	fire.lifetime = 6.5
	fire.preprocess = 2.0
	fire.visibility_aabb = AABB(Vector3(-55, -2, -40), Vector3(110, 18, 95))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(36.0, 4.5, 36.0)
	pm.gravity = Vector3(0.0, 0.12, 0.0)
	pm.initial_velocity_min = 0.15
	pm.initial_velocity_max = 0.55
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.45
	pm.scale_min = 0.6
	pm.scale_max = 1.25
	pm.color = Color(1.0, 0.85, 0.45, 0.85)
	fire.process_material = pm

	var qm := QuadMesh.new()
	qm.size = Vector2(0.11, 0.11)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.albedo_texture = _make_radial_glow_tex(48, Color(1.0, 0.88, 0.50, 1.0))
	qm.material = mat
	fire.draw_pass_1 = qm
	fire.position = Vector3(0.0, 3.8, 0.0)
	add_child(fire)


func _spawn_campfire_effects(pos: Vector3) -> void:
	var flames := GPUParticles3D.new()
	flames.name = "BrazierFlames"
	flames.position = pos
	flames.amount = 36
	flames.lifetime = 0.85
	flames.preprocess = 0.5
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.18
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 16.0
	pm.gravity = Vector3(0, 2.4, 0)
	pm.initial_velocity_min = 0.65
	pm.initial_velocity_max = 1.35
	pm.scale_min = 0.45
	pm.scale_max = 1.15
	pm.color = Color(1.0, 0.58, 0.16, 0.90)
	flames.process_material = pm
	var qm := QuadMesh.new()
	qm.size = Vector2(0.42, 0.52)
	var fm := StandardMaterial3D.new()
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	fm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	fm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	fm.albedo_texture = _make_radial_glow_tex(64, Color(1.0, 0.62, 0.22, 1.0))
	qm.material = fm
	flames.draw_pass_1 = qm
	add_child(flames)


func _make_radial_glow_tex(sz: int, tint: Color) -> ImageTexture:
	var im := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var ctr := (sz - 1) * 0.5
	for y in sz:
		for x in sz:
			var dx := (x - ctr) / ctr
			var dy := (y - ctr) / ctr
			var r := sqrt(dx * dx + dy * dy)
			var a := pow(maxf(0.0, 1.0 - r), 2.3)
			im.set_pixel(x, y, Color(tint.r, tint.g, tint.b, a * tint.a))
	return ImageTexture.create_from_image(im)


func _create_wet_rock_material() -> ShaderMaterial:
	var wet_mat := ShaderMaterial.new()
	wet_mat.shader = load("res://shaders/terrain/wet_rock.gdshader") as Shader
	wet_mat.set_shader_parameter("rock_albedo", load("res://assets/textures/castle_wall_slates_diff.jpg"))
	wet_mat.set_shader_parameter("rock_normal", load("res://assets/textures/castle_wall_slates_nor.jpg"))
	wet_mat.set_shader_parameter("moss_albedo", load("res://assets/textures/moss002_diff.jpg"))
	wet_mat.set_shader_parameter("moss_normal", load("res://assets/textures/moss002_nor.jpg"))
	wet_mat.set_shader_parameter("water_level", WorldTerrain.WATER_LEVEL)
	wet_mat.set_shader_parameter("wet_band_height", 0.72)
	wet_mat.set_shader_parameter("moss_amount", 0.64)
	return wet_mat


func _apply_material_recursive(node: Node, mat: Material) -> void:
	if node is MeshInstance3D:
		(node as MeshInstance3D).material_override = mat
	for ch in node.get_children():
		_apply_material_recursive(ch, mat)


func _build_ground_detail_mm(mm_name: String, glb_path: String, max_count: int, vis_range: float, seed_val: int, sc_min: float, sc_max: float, allow_trail: bool, mat_override: Material) -> void:
	var ps := load(glb_path) as PackedScene
	if not ps:
		return
	var tmp := ps.instantiate()
	var mi := _find_mesh_inst(tmp)
	var src_mesh: Mesh = mi.mesh if mi else null
	tmp.queue_free()
	if not src_mesh:
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = src_mesh
	mm.instance_count = max_count
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var placed := 0
	for _k in max_count * 2:
		if placed >= max_count:
			break
		var gx := rng.randf_range(-50.0, 50.0)
		var gz := rng.randf_range(-34.0, 44.0)
		var gy := WorldTerrain.height_at(gx, gz)
		if gy < 0.05:
			continue
		if not allow_trail and WorldTerrain.trail_factor(gx, gz) > 0.45:
			continue
		var s := rng.randf_range(sc_min, sc_max)
		var sy_s := s * (0.55 if allow_trail and sc_max < 0.30 else rng.randf_range(0.85, 1.15))
		var xf := Transform3D(
			Basis().rotated(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, sy_s, s)),
			Vector3(gx, gy - 0.03, gz)
		)
		mm.set_instance_transform(placed, xf)
		placed += 1
	mm.visible_instance_count = int(float(placed) * SettingsManager.foliage_density)
	var mmi := MultiMeshInstance3D.new()
	mmi.name = mm_name
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visibility_range_end = vis_range
	if mat_override:
		mmi.material_override = mat_override
	add_child(mmi)


func _queue_tree(batch: Dictionary, path: String, pos: Vector3, yaw_deg: float, scale_value: float) -> void:
	var transforms: Array = batch.get(path, [])
	transforms.append(Transform3D(Basis(Vector3.UP, deg_to_rad(yaw_deg)).scaled(Vector3.ONE * scale_value), pos))
	batch[path] = transforms


func _flush_tree_batches(batch: Dictionary, vis_range: float, shadows: bool) -> void:
	for path in batch:
		var ps := load(str(path)) as PackedScene
		if not ps:
			continue
		var root := ps.instantiate() as Node3D
		var meshes: Array[MeshInstance3D] = []
		_collect_tree_meshes(root, meshes)
		var placements: Array = batch[path]
		for mi in meshes:
			if not mi.mesh:
				continue
			var local_xf := _mesh_relative_to_root(mi, root)
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = mi.mesh
			mm.instance_count = placements.size()
			for i in placements.size():
				var root_xf: Transform3D = placements[i]
				mm.set_instance_transform(i, root_xf * local_xf)
			var mmi := MultiMeshInstance3D.new()
			mmi.name = "TreeBatch_" + mi.name
			mmi.multimesh = mm
			mmi.material_override = mi.material_override
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mmi.visibility_range_end = vis_range
			add_child(mmi)
		root.free()


func _collect_tree_meshes(node: Node, result: Array[MeshInstance3D]) -> void:
	if node is MeshInstance3D:
		result.append(node as MeshInstance3D)
	for child in node.get_children():
		_collect_tree_meshes(child, result)


func _mesh_relative_to_root(mesh_node: MeshInstance3D, root: Node3D) -> Transform3D:
	var xf := mesh_node.transform
	var parent := mesh_node.get_parent()
	while parent != root and parent is Node3D:
		xf = (parent as Node3D).transform * xf
		parent = parent.get_parent()
	return xf


func _disable_shadows_and_set_range(node: Node, max_dist: float) -> void:
	if node is GeometryInstance3D:
		var gi := node as GeometryInstance3D
		gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gi.visibility_range_end = max_dist
		gi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	for ch in node.get_children():
		_disable_shadows_and_set_range(ch, max_dist)


func _set_range_on_meshes(node: Node, max_dist: float) -> void:
	if node is GeometryInstance3D:
		var gi := node as GeometryInstance3D
		gi.visibility_range_end = max_dist
		gi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	for ch in node.get_children():
		_set_range_on_meshes(ch, max_dist)


func _attach_trimesh_colliders(node: Node) -> void:
	if node is MeshInstance3D and (node as MeshInstance3D).mesh:
		var mi := node as MeshInstance3D
		mi.create_trimesh_collision()
	for ch in node.get_children():
		_attach_trimesh_colliders(ch)


func _find_mesh_inst(root: Node) -> MeshInstance3D:
	if root is MeshInstance3D:
		return root as MeshInstance3D
	for ch in root.get_children():
		var f := _find_mesh_inst(ch)
		if f:
			return f
	return null


func _spawn_model(res_p: String, pos: Vector3, rot_deg: Vector3, scale_v: Vector3, parent_to: Node3D = null) -> Node3D:
	if not ResourceLoader.exists(res_p):
		return null
	var ps := load(res_p) as PackedScene
	if not ps:
		return null
	var n := ps.instantiate() as Node3D
	n.position = pos
	n.rotation_degrees = rot_deg
	n.scale = Vector3(n.scale.x * scale_v.x, n.scale.y * scale_v.y, n.scale.z * scale_v.z)
	if parent_to:
		parent_to.add_child(n)
	else:
		add_child(n)
	return n


func _add_box_col(body: StaticBody3D, pos: Vector3, size_v: Vector3, rot_deg: Vector3) -> CollisionShape3D:
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = size_v
	cs.shape = bx
	cs.position = pos
	cs.rotation_degrees = rot_deg
	body.add_child(cs)
	return cs


func _add_cyl_col(body: StaticBody3D, pos: Vector3, rad: float, h: float) -> CollisionShape3D:
	var cs := CollisionShape3D.new()
	var cy := CylinderShape3D.new()
	cy.radius = rad
	cy.height = h
	cs.shape = cy
	cs.position = pos
	body.add_child(cs)
	return cs


func _find_anim_player(root: Node) -> AnimationPlayer:
	if root is AnimationPlayer:
		return root as AnimationPlayer
	for ch in root.get_children():
		var found := _find_anim_player(ch)
		if found:
			return found
	return null

extends Node3D

## Empirical Renderer Benchmark for Lumenwood (Forward+ vs Mobile)
## Measures FPS, average/p95/p99 frame times, 1% low FPS, RAM, VRAM, and draw calls
## across a representative forest + river + waterfall + broken bridge + PBR ruins scene.

const WARMUP_FRAMES := 30
const SAMPLE_FRAMES := 120

var _frame_idx := 0
var _frame_times_ms: Array[float] = []
var _cam_pivot: Node3D
var _done := false


func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_build_representative_scene()
	set_process(true)


func _build_representative_scene() -> void:
	# 1. Environment & Golden Fantasy Lighting
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var mat := ProceduralSkyMaterial.new()
	mat.sky_top_color = Color(0.24, 0.52, 0.78)
	mat.sky_horizon_color = Color(0.84, 0.87, 0.79)
	mat.ground_bottom_color = Color(0.08, 0.14, 0.12)
	mat.ground_horizon_color = Color(0.45, 0.58, 0.52)
	sky.sky_material = mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.68
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.05
	env.glow_enabled = true
	env.glow_intensity = 0.28
	env.glow_bloom = 0.12
	env.glow_hdr_threshold = 0.95
	env.fog_enabled = true
	env.fog_light_color = Color(0.76, 0.84, 0.78)
	env.fog_density = 0.0085
	var method := RenderingServer.get_current_rendering_method()
	if method == "forward_plus":
		env.ssao_enabled = true
		env.ssao_intensity = 1.1
		env.volumetric_fog_enabled = true
		env.volumetric_fog_density = 0.014
		env.volumetric_fog_albedo = Color(0.95, 0.86, 0.68)

	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.90, 0.72)
	sun.light_energy = 2.4
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 75.0
	sun.rotation_degrees = Vector3(-34.0, 38.0, 0.0)
	add_child(sun)

	var probe := ReflectionProbe.new()
	probe.size = Vector3(80, 30, 80)
	probe.position = Vector3(0, 6, 0)
	add_child(probe)

	# 2. Subdivided River Valley Terrain
	var terr_mesh := PlaneMesh.new()
	terr_mesh.size = Vector2(90.0, 90.0)
	terr_mesh.subdivide_width = 72
	terr_mesh.subdivide_depth = 72
	var st := SurfaceTool.new()
	st.create_from(terr_mesh, 0)
	var arr := st.commit_to_arrays()
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for i in verts.size():
		var v := verts[i]
		var river_dist: float = absf(v.x - sin(v.z * 0.08) * 3.0)
		var y := 0.5 * sin(v.x * 0.08) * cos(v.z * 0.08)
		if river_dist < 4.5:
			y = -2.4
		elif river_dist < 8.5:
			var t := (river_dist - 4.5) / 4.0
			y = lerpf(-2.4, 0.8 + y, smoothstep(0.0, 1.0, t))
		else:
			y += 0.8 + maxf(0.0, (-v.z - 15.0) * 0.35)
		v.y = y
		verts[i] = v
	arr[Mesh.ARRAY_VERTEX] = verts
	var final_terr := ArrayMesh.new()
	final_terr.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	st.create_from(final_terr, 0)
	st.generate_normals()
	var terr_inst := MeshInstance3D.new()
	terr_inst.mesh = st.commit()
	var terr_mat := StandardMaterial3D.new()
	terr_mat.albedo_color = Color(0.24, 0.38, 0.22)
	terr_mat.roughness = 0.88
	terr_inst.material_override = terr_mat
	add_child(terr_inst)

	# 3. Depth-Aware River Surface
	var river := MeshInstance3D.new()
	var r_plane := PlaneMesh.new()
	r_plane.size = Vector2(16.0, 88.0)
	r_plane.subdivide_width = 16
	r_plane.subdivide_depth = 64
	river.mesh = r_plane
	river.position = Vector3(0.0, -0.35, 0.0)
	var r_shader := ShaderMaterial.new()
	var shader_path := "res://shaders/water/river_high.gdshader" if method == "forward_plus" else "res://shaders/water/river_balanced.gdshader"
	r_shader.shader = load(shader_path)
	r_shader.set_shader_parameter("normal_map_a", _load_tex("res://assets/water/water_normal_a.png"))
	r_shader.set_shader_parameter("normal_map_b", _load_tex("res://assets/water/water_normal_b.png"))
	r_shader.set_shader_parameter("caustic_map", _load_tex("res://assets/water/water_caustics.png"))
	r_shader.set_shader_parameter("foam_map", _load_tex("res://assets/water/water_foam.png"))
	river.material_override = r_shader
	add_child(river)

	# 4. Broken Bridge + Rubble GLBs
	_spawn_glb("res://assets/architecture/bridge_broken_west.glb", Vector3(-6.2, -0.2, 0.0))
	_spawn_glb("res://assets/architecture/bridge_broken_east.glb", Vector3(6.2, -0.2, 0.0))
	_spawn_glb("res://assets/architecture/bridge_rubble.glb", Vector3(0.0, -0.45, 0.0))

	# 5. Curved Waterfall Ribbon + Mist
	var wf := MeshInstance3D.new()
	var wf_plane := PlaneMesh.new()
	wf_plane.size = Vector2(6.5, 9.0)
	wf_plane.subdivide_width = 12
	wf_plane.subdivide_depth = 16
	wf.mesh = wf_plane
	wf.position = Vector3(0.0, 3.6, -24.0)
	wf.rotation_degrees = Vector3(72.0, 0.0, 0.0)
	var wf_mat := ShaderMaterial.new()
	wf_mat.shader = load("res://shaders/waterfall/waterfall_cascade.gdshader")
	wf_mat.set_shader_parameter("streak_tex", _load_tex("res://assets/water/waterfall_streaks.png"))
	wf_mat.set_shader_parameter("foam_tex", _load_tex("res://assets/water/water_foam.png"))
	wf.material_override = wf_mat
	add_child(wf)

	# 6. MultiMesh Vegetation Stress (2,500 grass clumps + 120 stylized tree stand-ins)
	var grass_mm := MultiMeshInstance3D.new()
	var gmm := MultiMesh.new()
	gmm.transform_format = MultiMesh.TRANSFORM_3D
	var blade := PrismMesh.new()
	blade.size = Vector3(0.18, 0.65, 0.06)
	gmm.mesh = blade
	gmm.instance_count = 2500
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color(0.28, 0.52, 0.22)
	gmat.roughness = 0.8
	grass_mm.material_override = gmat
	grass_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for i in gmm.instance_count:
		var gx := rng.randf_range(-38.0, 38.0)
		if absf(gx) < 6.5:
			gx += 10.0 * (1.0 if gx >= 0.0 else -1.0)
		var gz := rng.randf_range(-20.0, 35.0)
		var xf := Transform3D(Basis().rotated(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.7, 1.4)), Vector3(gx, 1.0, gz))
		gmm.set_instance_transform(i, xf)
	grass_mm.multimesh = gmm
	add_child(grass_mm)

	var tree_mm := MultiMeshInstance3D.new()
	var tmm := MultiMesh.new()
	tmm.transform_format = MultiMesh.TRANSFORM_3D
	var canopy := SphereMesh.new()
	canopy.radius = 2.4
	canopy.height = 4.6
	tmm.mesh = canopy
	tmm.instance_count = 90
	var tmat := StandardMaterial3D.new()
	tmat.albedo_color = Color(0.16, 0.36, 0.16)
	tmat.roughness = 0.85
	tree_mm.material_override = tmat
	for i in tmm.instance_count:
		var tx := rng.randf_range(-42.0, 42.0)
		if absf(tx) < 10.0:
			tx += 14.0 * (1.0 if tx >= 0.0 else -1.0)
		var tz := rng.randf_range(-38.0, 38.0)
		var sc := rng.randf_range(0.85, 1.55)
		tmm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * sc), Vector3(tx, 4.2, tz)))
	tree_mm.multimesh = tmm
	add_child(tree_mm)

	# 7. Camera Rig
	_cam_pivot = Node3D.new()
	_cam_pivot.position = Vector3(0.0, 1.4, 2.0)
	add_child(_cam_pivot)
	var cam := Camera3D.new()
	cam.fov = 58.0
	cam.position = Vector3(-8.5, 4.2, 13.5)
	_cam_pivot.add_child(cam)
	cam.look_at(Vector3(0.0, 1.0, -6.0), Vector3.UP)


func _load_tex(res_path: String) -> ImageTexture:
	var img := Image.load_from_file(ProjectSettings.globalize_path(res_path))
	return ImageTexture.create_from_image(img)


func _spawn_glb(res_path: String, pos: Vector3) -> void:
	var abs_p := ProjectSettings.globalize_path(res_path)
	if not FileAccess.file_exists(abs_p):
		return
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_file(abs_p, state) == OK:
		var node := doc.generate_scene(state)
		node.position = pos
		add_child(node)


func _process(delta: float) -> void:
	if _done:
		return
	if not is_instance_valid(_cam_pivot):
		push_error("Benchmark camera pivot failed to initialize")
		_done = true
		get_tree().quit(1)
		return
	_frame_idx += 1
	_cam_pivot.rotate_y(delta * 0.28)
	if _frame_idx > WARMUP_FRAMES:
		_frame_times_ms.append(delta * 1000.0)
	if _frame_idx >= WARMUP_FRAMES + SAMPLE_FRAMES:
		_done = true
		_report_and_quit()


func _report_and_quit() -> void:
	var sorted: Array[float] = _frame_times_ms.duplicate()
	sorted.sort()
	var n: int = sorted.size()
	var total_ms: float = 0.0
	for ft in sorted:
		total_ms += ft
	var avg_ms: float = total_ms / maxf(1.0, float(n))
	var avg_fps: float = 1000.0 / maxf(0.001, avg_ms)
	var p95_ms: float = sorted[int(clampf(float(n) * 0.95, 0.0, float(n - 1)))]
	var p99_ms: float = sorted[int(clampf(float(n) * 0.99, 0.0, float(n - 1)))]
	var low1_fps: float = 1000.0 / maxf(0.001, p99_ms)
	var method: String = RenderingServer.get_current_rendering_method()
	var ram_mb: float = float(OS.get_static_memory_usage()) / (1024.0 * 1024.0)
	var vram_mb: float = Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / (1024.0 * 1024.0)
	var draws: float = Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	var tris: float = Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)

	var shot_dir := ProjectSettings.globalize_path("res://../screenshots")
	DirAccess.make_dir_recursive_absolute(shot_dir)
	var shot_path := "%s/bench_%s.png" % [shot_dir, method]
	get_viewport().get_texture().get_image().save_png(shot_path)

	print("=== BENCHMARK_RESULT ===")
	print("METHOD=", method)
	print("ADAPTER=", RenderingServer.get_video_adapter_name())
	print("RES=", get_viewport().get_visible_rect().size)
	print("AVG_FPS=%.2f" % avg_fps)
	print("AVG_MS=%.2f" % avg_ms)
	print("P95_MS=%.2f" % p95_ms)
	print("P99_MS=%.2f" % p99_ms)
	print("LOW1_FPS=%.2f" % low1_fps)
	print("STATIC_RAM_MB=%.1f" % ram_mb)
	print("VRAM_USED_MB=%.1f" % vram_mb)
	print("DRAW_CALLS=%d" % int(draws))
	print("PRIMITIVES=%d" % int(tris))
	print("SCREENSHOT=", shot_path)
	get_tree().quit(0)

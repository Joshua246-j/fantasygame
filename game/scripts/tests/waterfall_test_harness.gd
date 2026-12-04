extends Node3D

## Waterfall Isolation Test Harness
## Captures 5 diagnostic angles (front, side, elevated, close, far) into screenshots/waterfall_*.png
## to verify multi-stream cascades, transparent turquoise shallows, wet dark basalt rocks, sunlit reflections, and fine spray/mist.

const SCREEN_FRAMES := [22, 34, 46, 58, 70]

var _cam: Camera3D
var _shots := [
	{"name": "waterfall_01_front", "pos": Vector3(0.2, 3.8, 15.2), "look": Vector3(0.0, 4.4, -2.5)},
	{"name": "waterfall_02_side", "pos": Vector3(-12.5, 4.8, 5.8), "look": Vector3(0.0, 4.2, -1.5)},
	{"name": "waterfall_03_elevated", "pos": Vector3(9.2, 11.8, 14.2), "look": Vector3(0.0, 2.2, -1.0)},
	{"name": "waterfall_04_close", "pos": Vector3(3.0, 2.1, 7.2), "look": Vector3(-1.2, 1.2, -1.8)},
	{"name": "waterfall_05_far", "pos": Vector3(-8.5, 5.8, 22.0), "look": Vector3(0.0, 4.2, -2.0)},
]
var _frame := 0
var _shot_idx := 0


func _ready() -> void:
	_setup_env()
	_setup_pool_and_gorge()
	var wf := WaterfallFeature.new()
	wf.position = Vector3(0.0, 0.0, -6.0)
	wf.water_level_y = 0.0
	add_child(wf)
	_spawn_flora_and_trees()

	_cam = Camera3D.new()
	_cam.fov = 56.0
	add_child(_cam)
	_apply_cam(0)


func _setup_env() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var hdr := load("res://assets/env/alps_field_2k.hdr") as Texture2D
	if hdr:
		var pm := PanoramaSkyMaterial.new()
		pm.panorama = hdr
		pm.energy_multiplier = 0.95
		sky.sky_material = pm
	else:
		var psky := ProceduralSkyMaterial.new()
		psky.sky_top_color = Color(0.22, 0.48, 0.74)
		psky.sky_horizon_color = Color(0.80, 0.87, 0.80)
		psky.ground_bottom_color = Color(0.10, 0.16, 0.14)
		psky.ground_horizon_color = Color(0.42, 0.56, 0.50)
		sky.sky_material = psky
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.62
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.06
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_intensity = 0.24
	env.glow_bloom = 0.10
	env.glow_hdr_threshold = 1.12
	env.fog_enabled = true
	env.fog_light_color = Color(0.76, 0.85, 0.80)
	env.fog_sun_scatter = 0.24
	env.fog_density = 0.0020
	env.ssao_enabled = true
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.0065
	env.volumetric_fog_albedo = Color(0.96, 0.90, 0.76)
	env.volumetric_fog_anisotropy = 0.56
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.90, 0.72)
	sun.light_energy = 2.65
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 85.0
	# Diagonal sunlit rim filtering from upper-right-back without blinding far camera
	sun.rotation_degrees = Vector3(-34.0, 118.0, 0.0)
	add_child(sun)

	var rp := ReflectionProbe.new()
	rp.position = Vector3(0.0, 4.5, 0.0)
	rp.size = Vector3(48.0, 22.0, 48.0)
	rp.update_mode = ReflectionProbe.UPDATE_ONCE
	rp.intensity = 0.85
	add_child(rp)


func _setup_pool_and_gorge() -> void:
	# Textured shallow pebble/stone basin carved cleanly under the plunge pool (0.5m..1.45m transparent shallows!)
	var bed_mesh := PlaneMesh.new()
	bed_mesh.size = Vector2(56.0, 56.0)
	bed_mesh.subdivide_width = 56
	bed_mesh.subdivide_depth = 56
	var st := SurfaceTool.new()
	st.create_from(bed_mesh, 0)
	var arr := st.commit_to_arrays()
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var colors := PackedColorArray()
	colors.resize(verts.size())
	for i in verts.size():
		var v := verts[i]
		var dist_pool := Vector2(v.x * 0.92, v.z + 1.0).length()
		var ripple := 0.16 * sin(v.x * 0.35) * cos(v.z * 0.35)
		var y := 0.0
		if dist_pool < 6.5:
			y = -1.35 + ripple * 0.5
		elif dist_pool < 12.5:
			var t := smoothstep(0.0, 1.0, (dist_pool - 6.5) / 6.0)
			y = lerpf(-1.35, 1.05 + ripple, t)
		else:
			y = 1.05 + (dist_pool - 12.5) * 0.16 + ripple
		if v.z < -6.5:
			y = lerpf(y, 12.5, smoothstep(-6.5, -13.5, v.z))
		v.y = y
		verts[i] = v
		var wet_v := clampf(1.0 - smoothstep(-0.1, 0.45, y), 0.0, 1.0)
		colors[i] = Color(0.0, 0.12, 0.38, wet_v)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_COLOR] = colors
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	st.create_from(m, 0)
	st.generate_normals()
	var terr := MeshInstance3D.new()
	terr.mesh = st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/terrain/terrain_splat.gdshader")
	mat.set_shader_parameter("water_level", 0.0)
	mat.set_shader_parameter("grass_albedo", load("res://assets/textures/aerial_grass_rock_diff.jpg"))
	mat.set_shader_parameter("grass_normal", load("res://assets/textures/aerial_grass_rock_nor.jpg"))
	mat.set_shader_parameter("trail_albedo", load("res://assets/textures/brown_mud_leaves_01_diff.jpg"))
	mat.set_shader_parameter("trail_normal", load("res://assets/textures/brown_mud_leaves_01_nor.jpg"))
	mat.set_shader_parameter("trail_rough", load("res://assets/textures/brown_mud_leaves_01_rough.jpg"))
	mat.set_shader_parameter("cliff_albedo", load("res://assets/textures/cliff_side_diff.jpg"))
	mat.set_shader_parameter("cliff_normal", load("res://assets/textures/cliff_side_nor.jpg"))
	mat.set_shader_parameter("autumn_albedo", load("res://assets/textures/leaves_forest_ground_diff.jpg"))
	mat.set_shader_parameter("autumn_normal", load("res://assets/textures/leaves_forest_ground_nor.jpg"))
	mat.set_shader_parameter("moss_albedo", load("res://assets/textures/moss002_diff.jpg"))
	mat.set_shader_parameter("moss_normal", load("res://assets/textures/moss002_nor.jpg"))
	terr.material_override = mat
	add_child(terr)

	# Plunge basin water mesh with exact meter-scale UV2 coordinates
	var wst := SurfaceTool.new()
	wst.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := 40
	var cols := 36
	for r in rows + 1:
		var vf := float(r) / float(rows)
		var z := lerpf(-12.0, 24.0, vf)
		for c in cols + 1:
			var uf := float(c) / float(cols)
			var x := lerpf(-18.0, 18.0, uf)
			wst.set_uv(Vector2(uf, vf))
			wst.set_uv2(Vector2(x, z))
			wst.add_vertex(Vector3(x, 0.0, z))
	for r in rows:
		for c in cols:
			var i0 := r * (cols + 1) + c
			var i1 := i0 + 1
			var i2 := i0 + (cols + 1)
			var i3 := i2 + 1
			wst.add_index(i0)
			wst.add_index(i1)
			wst.add_index(i2)
			wst.add_index(i1)
			wst.add_index(i3)
			wst.add_index(i2)
	wst.generate_normals()
	wst.generate_tangents()

	var water := MeshInstance3D.new()
	water.mesh = wst.commit()
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rmat := ShaderMaterial.new()
	rmat.shader = load("res://shaders/water/river_high.gdshader")
	rmat.set_shader_parameter("normal_map_a", load("res://assets/water/water_normal_a.png"))
	rmat.set_shader_parameter("normal_map_b", load("res://assets/water/water_normal_b.png"))
	rmat.set_shader_parameter("caustic_map", load("res://assets/water/water_caustics.png"))
	rmat.set_shader_parameter("foam_map", load("res://assets/water/water_foam.png"))
	rmat.set_shader_parameter("turbulence_boost", 0.45)
	rmat.set_shader_parameter("plunge_a", Vector4(0.15, 0.0, -4.0, 6.8))
	rmat.set_shader_parameter("plunge_b", Vector4(-3.85, 0.0, -2.8, 5.2))
	rmat.set_shader_parameter("plunge_c", Vector4(4.35, 0.0, -4.8, 4.8))
	rmat.set_shader_parameter("rapids_zone", Vector4(0.0, 0.0, -999.0, 0.0))
	water.material_override = rmat
	add_child(water)

	# Submerged & half-submerged river boulders interacting visually with clear turquoise shallows
	var wet_sh := load("res://shaders/terrain/wet_rock.gdshader") as Shader
	var stone_mat := ShaderMaterial.new()
	stone_mat.shader = wet_sh
	stone_mat.set_shader_parameter("rock_albedo", load("res://assets/textures/castle_wall_slates_diff.jpg"))
	stone_mat.set_shader_parameter("rock_normal", load("res://assets/textures/castle_wall_slates_nor.jpg"))
	stone_mat.set_shader_parameter("moss_albedo", load("res://assets/textures/moss002_diff.jpg"))
	stone_mat.set_shader_parameter("moss_normal", load("res://assets/textures/moss002_nor.jpg"))
	stone_mat.set_shader_parameter("water_level", 0.0)
	stone_mat.set_shader_parameter("wet_band_height", 0.85)
	stone_mat.set_shader_parameter("spray_zone", Vector4(0.0, 0.0, -4.0, 9.0))
	stone_mat.set_shader_parameter("moss_amount", 0.60)

	var stones := [
		["res://assets/nature/river_stone_01.glb", Vector3(-3.4, -0.55, 1.8), 18.0, 0.95],
		["res://assets/nature/river_stone_02.glb", Vector3(2.8, -0.42, 0.6), -42.0, 1.05],
		["res://assets/nature/river_stone_03.glb", Vector3(-1.2, -0.78, 3.6), 74.0, 0.82],
		["res://assets/nature/river_stone_04.glb", Vector3(4.9, -0.32, 2.5), -15.0, 1.15],
		["res://assets/nature/river_stone_01.glb", Vector3(-6.2, -0.25, 2.2), 110.0, 1.25],
		["res://assets/nature/river_stone_02.glb", Vector3(1.1, -0.82, 5.4), -85.0, 0.75],
	]
	for s in stones:
		var sps := load(s[0]) as PackedScene
		if sps:
			var sn := sps.instantiate()
			sn.position = s[1]
			sn.rotation_degrees.y = s[2]
			sn.scale = Vector3.ONE * float(s[3])
			_override_shader(sn, stone_mat)
			add_child(sn)


func _override_shader(node: Node, mat: Material) -> void:
	if node is MeshInstance3D:
		(node as MeshInstance3D).material_override = mat
	for ch in node.get_children():
		_override_shader(ch, mat)


func _spawn_flora_and_trees() -> void:
	var flora := [
		["res://assets/nature/tree_pine_tall.glb", Vector3(-11.5, 1.1, -3.5), 1.1, false],
		["res://assets/nature/tree_oak_ancient.glb", Vector3(11.8, 1.1, -2.5), 1.05, false],
		["res://assets/nature/tree_pine_medium.glb", Vector3(-8.2, 9.2, -11.5), 1.15, false],
		["res://assets/nature/tree_oak_golden.glb", Vector3(9.0, 9.0, -11.0), 1.05, false],
		["res://assets/nature/tree_pine_tall.glb", Vector3(-1.5, 11.2, -12.5), 1.2, false],
		["res://assets/nature/tree_oak_ancient.glb", Vector3(2.8, 11.4, -12.0), 1.1, false],
		["res://assets/nature/cliff_long_01.glb", Vector3(-13.5, -0.6, -8.5), 1.0, true],
		["res://assets/nature/cliff_ridge_02.glb", Vector3(13.5, -0.6, -8.0), 1.0, true],
		["res://assets/nature/fern_clump_01.glb", Vector3(-6.2, 0.55, 5.2), 1.6, false],
		["res://assets/nature/fern_clump_02.glb", Vector3(6.8, 0.62, 4.5), 1.7, false],
		["res://assets/nature/mossy_rock_01.glb", Vector3(-7.4, 0.15, 3.2), 1.4, true],
		["res://assets/nature/mossy_rock_02.glb", Vector3(7.6, 0.15, 2.8), 1.5, true],
	]
	var wet_sh := load("res://shaders/terrain/wet_rock.gdshader") as Shader
	var f_rock_mat := ShaderMaterial.new()
	f_rock_mat.shader = wet_sh
	f_rock_mat.set_shader_parameter("rock_albedo", load("res://assets/textures/castle_wall_slates_diff.jpg"))
	f_rock_mat.set_shader_parameter("rock_normal", load("res://assets/textures/castle_wall_slates_nor.jpg"))
	f_rock_mat.set_shader_parameter("moss_albedo", load("res://assets/textures/moss002_diff.jpg"))
	f_rock_mat.set_shader_parameter("moss_normal", load("res://assets/textures/moss002_nor.jpg"))
	f_rock_mat.set_shader_parameter("water_level", 0.0)
	f_rock_mat.set_shader_parameter("wet_band_height", 0.90)
	f_rock_mat.set_shader_parameter("spray_zone", Vector4(0.0, 0.0, -4.0, 9.5))
	f_rock_mat.set_shader_parameter("moss_amount", 0.68)
	for item in flora:
		var ps := load(item[0]) as PackedScene
		if ps:
			var n := ps.instantiate()
			n.position = item[1]
			n.scale = Vector3.ONE * float(item[2])
			if item[3]:
				_override_shader(n, f_rock_mat)
			add_child(n)


func _apply_cam(idx: int) -> void:
	var s: Dictionary = _shots[idx]
	_cam.position = s["pos"]
	_cam.look_at(s["look"], Vector3.UP)


func _process(_delta: float) -> void:
	_frame += 1
	if _shot_idx < _shots.size() and _frame == SCREEN_FRAMES[_shot_idx]:
		var shot_dir := ProjectSettings.globalize_path("res://../screenshots")
		DirAccess.make_dir_recursive_absolute(shot_dir)
		var out_p := "%s/%s.png" % [shot_dir, _shots[_shot_idx]["name"]]
		get_viewport().get_texture().get_image().save_png(out_p)
		print("WATERFALL_SHOT:", out_p)
		_shot_idx += 1
		if _shot_idx < _shots.size():
			_apply_cam(_shot_idx)
		else:
			print("WATERFALL_TEST_COMPLETE")
			get_tree().quit(0)

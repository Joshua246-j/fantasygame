extends Node3D
class_name WorldTerrain

## Procedural Deterministic Valley Terrain, Matching Jolt HeightMapShape3D,
## 5-Layer PBR Splat Blending (Grass / Autumn / Moss / Trail / Wet Riverbed), and Serpentine River Surface.

const WORLD_SIZE := 176.0
const GRID_N := 120 # 121 x 121 vertices (~1.46m cell spacing -> crisp slope & smooth shoreline!)
const WATER_LEVEL := -0.35


static func river_center_x(z: float) -> float:
	return sin(z * 0.052) * 4.4


static func river_half_width(z: float) -> float:
	# Widens cleanly into the plunge lagoon near z = -34..-20
	var pool_flare := _smoothstep(-16.0, -34.0, z) * 6.8
	return 5.5 + pool_flare + sin(z * 0.13) * 0.65


static func _smoothstep(edge0: float, edge1: float, x: float) -> float:
	var t := clampf((x - edge0) / (edge1 - edge0), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


static func trail_factor(x: float, z: float) -> float:
	var d_camp_to_bridge := _seg_dist(Vector2(x, z), Vector2(-16.0, 24.0), Vector2(-6.5, 2.0))
	var d_west_north := _seg_dist(Vector2(x, z), Vector2(-9.5, 6.0), Vector2(-13.5, -18.0))
	var d_east_court := _seg_dist(Vector2(x, z), Vector2(6.5, 2.0), Vector2(26.0, 2.0))
	var d_court_sanc := _seg_dist(Vector2(x, z), Vector2(26.0, 2.0), Vector2(32.0, -22.0))
	var d := minf(minf(d_camp_to_bridge, d_west_north), minf(d_east_court, d_court_sanc))
	return clampf(1.0 - _smoothstep(1.6, 4.2, d), 0.0, 1.0)


static func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var l2 := ab.length_squared()
	if l2 < 0.0001:
		return p.distance_to(a)
	var t := clampf((p - a).dot(ab) / l2, 0.0, 1.0)
	return p.distance_to(a + ab * t)


static func height_at(x: float, z: float) -> float:
	var roll := sin(x * 0.055) * cos(z * 0.052) * 0.65 + cos(x * 0.12 - z * 0.09) * 0.28
	var h := 1.45 + roll

	var camp_w := exp(-Vector2(x + 16.0, z - 24.0).length_squared() / 160.0)
	h = lerpf(h, 1.85, camp_w * 0.75)

	var court_w := exp(-Vector2(x - 24.0, z - 2.0).length_squared() / 190.0)
	h = lerpf(h, 2.20, court_w * 0.85)

	var sanc_w := exp(-Vector2(x - 32.0, z + 22.0).length_squared() / 170.0)
	h = lerpf(h, 4.45, sanc_w * 0.90)

	var wb_w := exp(-Vector2(x + 8.5, z - 2.0).length_squared() / 32.0)
	var eb_w := exp(-Vector2(x - 8.5, z - 2.0).length_squared() / 32.0)
	h = lerpf(h, 1.35, maxf(wb_w, eb_w) * 0.85)

	if z < -31.0:
		var ridge_t := _smoothstep(-31.0, -46.0, z)
		h = maxf(h, lerpf(1.2, 12.6, ridge_t))

	var radial := Vector2(x, z).length()
	if radial > 56.0:
		var rim := _smoothstep(56.0, 84.0, radial)
		var mtn_noise := sin(x * 0.048) * cos(z * 0.044) * 3.8 + cos(x * 0.11 - z * 0.09) * 1.4
		h += rim * rim * (15.0 + maxf(-3.5, mtn_noise))

	var rcx := river_center_x(z)
	var rw := river_half_width(z)
	var dist_r := absf(x - rcx)
	if z > -39.5 and dist_r < rw + 7.5:
		var bank_t := _smoothstep(rw - 1.2, rw + 7.5, dist_r)
		# Continuous gently shelving shoreline pebbles (-0.42m) curving smoothly to -1.85m mid-channel
		var center_profile := _smoothstep(rw * 1.15, 0.0, dist_r)
		var bed_depth := lerpf(-0.42, -1.85, center_profile)
		# Deep plunge basin beneath the waterfall ledge (z in -38..-27)
		var plunge_dist := Vector2(x - river_center_x(-34.0), z + 34.0).length()
		var plunge_scoop := (1.0 - _smoothstep(1.5, 9.0, plunge_dist)) * -0.45
		var wf_mask := _smoothstep(-39.5, -33.5, z)
		h = lerpf(h, lerpf(bed_depth + plunge_scoop, h, bank_t), wf_mask)

	return h


func build_terrain_and_water() -> Dictionary:
	var half := WORLD_SIZE * 0.5
	var step := WORLD_SIZE / float(GRID_N)
	var count_1d := GRID_N + 1

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var height_samples := PackedFloat32Array()
	height_samples.resize(count_1d * count_1d)

	for iz in count_1d:
		var z := -half + float(iz) * step
		for ix in count_1d:
			var x := -half + float(ix) * step
			var y := height_at(x, z)
			height_samples[iz * count_1d + ix] = y / step

			var tf := trail_factor(x, z)
			var autumn := clampf(sin(x * 0.06 + 1.1) * cos(z * 0.07) * 0.65 + 0.35, 0.0, 1.0)
			if x > 10.0 and z < -5.0:
				autumn = maxf(autumn, 0.52)
			var moss := clampf(cos(x * 0.09 - 0.5) * sin(z * 0.08 + 0.4) * 0.55 + 0.40, 0.0, 1.0)
			var wet := clampf(1.0 - _smoothstep(WATER_LEVEL - 0.1, WATER_LEVEL + 0.60, y), 0.0, 1.0)

			st.set_color(Color(tf, autumn * (1.0 - tf), moss * (1.0 - tf), wet))
			st.set_uv(Vector2(x * 0.15, z * 0.15))
			st.add_vertex(Vector3(x, y, z))

	for iz in GRID_N:
		for ix in GRID_N:
			var i0 := iz * count_1d + ix
			var i1 := i0 + 1
			var i2 := i0 + count_1d
			var i3 := i2 + 1
			st.add_index(i0)
			st.add_index(i1)
			st.add_index(i2)
			st.add_index(i1)
			st.add_index(i3)
			st.add_index(i2)

	st.generate_normals()
	st.generate_tangents()
	var terrain_mesh := MeshInstance3D.new()
	terrain_mesh.name = "ValleyTerrain"
	terrain_mesh.mesh = st.commit()
	var tmat := ShaderMaterial.new()
	tmat.shader = load("res://shaders/terrain/terrain_splat.gdshader")
	tmat.set_shader_parameter("grass_albedo", _tex("res://assets/textures/aerial_grass_rock_diff.jpg"))
	tmat.set_shader_parameter("grass_normal", _tex("res://assets/textures/aerial_grass_rock_nor.jpg"))
	tmat.set_shader_parameter("trail_rough", _tex("res://assets/textures/brown_mud_leaves_01_rough.jpg"))
	tmat.set_shader_parameter("trail_albedo", _tex("res://assets/textures/brown_mud_leaves_01_diff.jpg"))
	tmat.set_shader_parameter("trail_normal", _tex("res://assets/textures/brown_mud_leaves_01_nor.jpg"))
	tmat.set_shader_parameter("cliff_albedo", _tex("res://assets/textures/cliff_side_diff.jpg"))
	tmat.set_shader_parameter("cliff_normal", _tex("res://assets/textures/cliff_side_nor.jpg"))
	tmat.set_shader_parameter("autumn_albedo", _tex("res://assets/textures/leaves_forest_ground_diff.jpg"))
	tmat.set_shader_parameter("autumn_normal", _tex("res://assets/textures/leaves_forest_ground_nor.jpg"))
	tmat.set_shader_parameter("moss_albedo", _tex("res://assets/textures/moss002_diff.jpg"))
	tmat.set_shader_parameter("moss_normal", _tex("res://assets/textures/moss002_nor.jpg"))
	tmat.set_shader_parameter("water_level", WATER_LEVEL)
	terrain_mesh.material_override = tmat
	add_child(terrain_mesh)

	var sb := StaticBody3D.new()
	sb.name = "TerrainPhysicsBody"
	sb.collision_layer = 1
	sb.collision_mask = 0
	var cs := CollisionShape3D.new()
	var hm := HeightMapShape3D.new()
	hm.map_width = count_1d
	hm.map_depth = count_1d
	hm.map_data = height_samples
	cs.shape = hm
	cs.scale = Vector3.ONE * step
	sb.add_child(cs)
	add_child(sb)

	var river := _build_river_ribbon()
	add_child(river)

	return {"terrain": terrain_mesh, "water": river}


func _build_river_ribbon() -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := 96
	var cols := 20
	var z_start := -38.5
	var z_end := 78.0
	for r in rows + 1:
		var vf := float(r) / float(rows)
		var z := lerpf(z_start, z_end, vf)
		var cx := river_center_x(z)
		var hw := river_half_width(z) + 5.2 # Extends cleanly under terrain shoreline so zero polygon seams ever show!
		for c in cols + 1:
			var uf := float(c) / float(cols)
			var x := cx + (uf - 0.5) * (hw * 2.0)
			st.set_uv(Vector2(uf, vf * 12.0))
			st.set_uv2(Vector2(x - cx, z))
			st.add_vertex(Vector3(x, WATER_LEVEL, z))
	for r in rows:
		for c in cols:
			var i0 := r * (cols + 1) + c
			var i1 := i0 + 1
			var i2 := i0 + (cols + 1)
			var i3 := i2 + 1
			st.add_index(i0)
			st.add_index(i1)
			st.add_index(i2)
			st.add_index(i1)
			st.add_index(i3)
			st.add_index(i2)
	st.generate_normals()
	st.generate_tangents()

	var water := MeshInstance3D.new()
	water.name = "LumenwoodRiverWater"
	water.add_to_group("lumenwood_water")
	water.mesh = st.commit()
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var rmat := ShaderMaterial.new()
	var wq := SettingsManager.water_quality if SettingsManager else 2
	var sh_p := "res://shaders/water/river_high.gdshader"
	if wq == 0:
		sh_p = "res://shaders/water/river_low.gdshader"
	elif wq == 1:
		sh_p = "res://shaders/water/river_balanced.gdshader"
	rmat.shader = load(sh_p)
	rmat.set_shader_parameter("normal_map_a", _tex("res://assets/water/water_normal_a.png"))
	rmat.set_shader_parameter("normal_map_b", _tex("res://assets/water/water_normal_b.png"))
	rmat.set_shader_parameter("caustic_map", _tex("res://assets/water/water_caustics.png"))
	rmat.set_shader_parameter("foam_map", _tex("res://assets/water/water_foam.png"))
	rmat.set_shader_parameter("turbulence_boost", 0.36)
	rmat.set_shader_parameter("plunge_a", Vector4(0.15, WATER_LEVEL, -31.8, 7.6))
	rmat.set_shader_parameter("plunge_b", Vector4(-3.85, WATER_LEVEL, -30.5, 5.2))
	rmat.set_shader_parameter("plunge_c", Vector4(4.35, WATER_LEVEL, -32.2, 4.8))
	rmat.set_shader_parameter("rapids_zone", Vector4(0.2, WATER_LEVEL, 2.0, 5.8))
	water.material_override = rmat
	return water


func _tex(res_p: String) -> Texture2D:
	if ResourceLoader.exists(res_p):
		return load(res_p) as Texture2D
	return null

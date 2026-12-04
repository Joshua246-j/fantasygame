extends Node3D
class_name WaterfallFeature

## Multi-Stream Stepped Realistic Waterfall & Wet Gorge Assembly
## - Multiple distinct cascading streams (3 high back fissures + right cliff chute + 2-tier left foreground cascade + center lower curtain)
## - World-space triplanar Wet Basalt + Mossy Cliff shading (no plastic brown specular!)
## - Wispy FBM mist clouds + fine sparkling plunge spray droplets + Forward+ FogVolume (no polygonal foam decals or polka-dots!)
## - Lush hanging ferns & blue cliff wildflowers + spatial AudioStreamPlayer3D

@export var drop_height: float = 12.2
@export var drop_width: float = 7.0
@export var pool_radius: float = 11.0
@export var water_level_y: float = -0.35
@export var with_audio: bool = true

var _streak_tex: Texture2D
var _foam_tex: Texture2D
var _rock_tex: Texture2D
var _rock_nor: Texture2D
var _moss_tex: Texture2D
var _moss_nor: Texture2D
var _wet_rock_shader: Shader


func _ready() -> void:
	_load_resources()
	_build_gorge_cliffs()
	_build_waterfall_ribbons()
	_build_mist_and_spray()
	if with_audio:
		_build_audio()


func _load_resources() -> void:
	_streak_tex = _tex("res://assets/water/waterfall_streaks.png")
	_foam_tex = _tex("res://assets/water/water_foam.png")
	_rock_tex = _tex("res://assets/textures/castle_wall_slates_diff.jpg")
	if _rock_tex == null:
		_rock_tex = _tex("res://assets/textures/cliff_side_diff.jpg")
	_rock_nor = _tex("res://assets/textures/castle_wall_slates_nor.jpg")
	if _rock_nor == null:
		_rock_nor = _tex("res://assets/textures/cliff_side_nor.jpg")
	_moss_tex = _tex("res://assets/textures/moss002_diff.jpg")
	_moss_nor = _tex("res://assets/textures/moss002_nor.jpg")
	_wet_rock_shader = load("res://shaders/terrain/wet_rock.gdshader") as Shader


func _tex(res_p: String) -> Texture2D:
	if ResourceLoader.exists(res_p):
		var res := load(res_p)
		if res is Texture2D:
			return res
	var abs_p := ProjectSettings.globalize_path(res_p)
	if FileAccess.file_exists(abs_p):
		var img := Image.load_from_file(abs_p)
		if img:
			return ImageTexture.create_from_image(img)
	return null


func _make_curved_cascade_mesh(width: float, height: float, forward_throw: float, cols: int = 20, rows: int = 28) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in rows + 1:
		var v := float(r) / float(rows)
		# Steep natural gravity-hugging waterfall profile: spills cleanly over stone lip without floating air arc
		var y := height * (1.0 - pow(v, 1.38))
		var z := pow(sin(minf(v * 1.45, 1.0) * PI * 0.5), 1.3) * forward_throw + v * 0.28
		var bulge_w := width * (0.90 + sin(v * PI) * 0.08 + v * 0.14)
		for c in cols + 1:
			var u := float(c) / float(cols)
			var x := (u - 0.5) * bulge_w
			var rock_wave := sin(u * PI * 3.0 + v * 5.0) * 0.10 * sin(v * PI)
			st.set_uv(Vector2(u, v))
			st.add_vertex(Vector3(x, y, z + rock_wave))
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
	return st.commit()


func _build_waterfall_ribbons() -> void:
	var wf_shader := load("res://shaders/waterfall/waterfall_cascade.gdshader") as Shader
	# Multiple distinct staggered waterfall streams matching reference 03-realistic-flowing-water.jpg:
	# 0-2: Three tall upper cliff fissure streams dropping into mid-gorge ledge
	# 3: Right tall cliff chute plunging straight into right pool
	# 4-5: Left foreground two-tiered stepped waterfall pouring past ferns & blue wildflowers
	# 6-7: Center turbulent lower cascade + bright white foam core
	# Multi-tiered waterfall ribbons: upper cliff fissures + right chute + 2-tier left cascade (grounded shelf!) + center plunge
	var h_scale := drop_height / 12.2
	var specs := [
		{"pos": Vector3(-2.15, 4.1 * h_scale, -3.20), "w": 1.45, "h": 10.6 * h_scale, "throw": 0.62, "speed": 2.15, "alpha": 0.94, "bias": 0.85, "rot": 6.0},
		{"pos": Vector3(0.05, 4.3 * h_scale, -3.38), "w": 1.75, "h": 11.4 * h_scale, "throw": 0.68, "speed": 2.25, "alpha": 0.96, "bias": 0.88, "rot": 0.0},
		{"pos": Vector3(1.95, 4.0 * h_scale, -3.12), "w": 1.35, "h": 10.2 * h_scale, "throw": 0.62, "speed": 2.05, "alpha": 0.92, "bias": 0.85, "rot": -5.0},
		{"pos": Vector3(4.35, -0.28, -0.75), "w": 2.35, "h": 10.4 * h_scale, "throw": 0.88, "speed": 2.10, "alpha": 0.95, "bias": 0.82, "rot": -16.0},
		{"pos": Vector3(-3.85, 2.35 * h_scale, -0.35), "w": 2.30, "h": 4.4 * h_scale, "throw": 0.78, "speed": 1.75, "alpha": 0.94, "bias": 0.84, "rot": 18.0},
		{"pos": Vector3(-3.45, -0.28, 0.75), "w": 3.25, "h": 2.9 * h_scale, "throw": 0.90, "speed": 1.95, "alpha": 0.96, "bias": 0.88, "rot": 18.0},
		{"pos": Vector3(0.15, -0.28, -0.45), "w": 4.35, "h": 5.5 * h_scale, "throw": 0.96, "speed": 1.92, "alpha": 0.94, "bias": 0.80, "rot": 0.0},
		{"pos": Vector3(0.15, -0.28, -0.75), "w": 3.15, "h": 5.2 * h_scale, "throw": 0.78, "speed": 2.28, "alpha": 0.80, "bias": 0.86, "rot": 0.0},
	]
	for i in specs.size():
		var sp: Dictionary = specs[i]
		var mi := MeshInstance3D.new()
		mi.name = "CascadeRibbon_%d" % i
		mi.mesh = _make_curved_cascade_mesh(sp["w"], sp["h"], sp["throw"])
		mi.position = sp["pos"]
		mi.rotation_degrees.y = sp["rot"]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := ShaderMaterial.new()
		mat.shader = wf_shader
		mat.set_shader_parameter("streak_tex", _streak_tex)
		mat.set_shader_parameter("foam_tex", _foam_tex)
		mat.set_shader_parameter("fall_speed", sp["speed"])
		mat.set_shader_parameter("opacity_scale", sp["alpha"])
		mat.set_shader_parameter("whitewater_bias", sp["bias"])
		mi.material_override = mat
		add_child(mi)


func _build_gorge_cliffs() -> void:
	var placements := [
		# Back high rocky cliff wall + dark basalt fissure columns framing the 3 upper streams behind the streams
		{"path": "res://assets/nature/cliff_waterfall_wall.glb", "pos": Vector3(-0.2, -1.6, -5.95), "rot": Vector3(0.0, 8.0, 0.0), "scale": Vector3(1.75, 1.38, 1.35), "wet": true, "moss": 0.45},
		{"path": "res://assets/nature/rock_face_01.glb", "pos": Vector3(-1.1, 4.2, -4.45), "rot": Vector3(0.0, 12.0, 0.0), "scale": Vector3(0.45, 2.55, 0.55), "wet": true, "moss": 0.25},
		{"path": "res://assets/nature/rock_face_02.glb", "pos": Vector3(1.05, 4.0, -4.35), "rot": Vector3(0.0, -14.0, 0.0), "scale": Vector3(0.44, 2.45, 0.55), "wet": true, "moss": 0.25},
		# Flanking wet basalt cliffs & stepped waterfall ledges (enclosing gorge horizon without clipping water!)
		{"path": "res://assets/nature/rock_face_01.glb", "pos": Vector3(-drop_width * 0.88, -0.6, 0.6), "rot": Vector3(0.0, 36.0, 0.0), "scale": Vector3(1.45, 2.15, 1.45), "wet": true, "moss": 0.65},
		{"path": "res://assets/nature/rock_face_02.glb", "pos": Vector3(drop_width * 0.88, -0.6, 0.0), "rot": Vector3(0.0, -42.0, 0.0), "scale": Vector3(1.75, 2.65, 1.60), "wet": true, "moss": 0.60},
		{"path": "res://assets/nature/river_rocks_cluster.glb", "pos": Vector3(-4.2, -0.65, 4.4), "rot": Vector3(0.0, 24.0, 0.0), "scale": Vector3(1.20, 1.05, 1.15), "wet": true, "moss": 0.72},
		{"path": "res://assets/nature/river_rocks_cluster.glb", "pos": Vector3(4.5, -0.70, 4.2), "rot": Vector3(0.0, -64.0, 0.0), "scale": Vector3(1.15, 1.10, 1.15), "wet": true, "moss": 0.72},
		# Grounded mid-left basalt shelf, center backing rock, and mossy crest caps behind spill lips
		{"path": "res://assets/nature/rock_face_01.glb", "pos": Vector3(-3.95, -0.85, -1.05), "rot": Vector3(0.0, 26.0, 0.0), "scale": Vector3(1.28, 1.24, 1.05), "wet": true, "moss": 0.86},
		{"path": "res://assets/nature/rock_face_02.glb", "pos": Vector3(0.15, -0.95, -2.25), "rot": Vector3(0.0, 4.0, 0.0), "scale": Vector3(1.48, 1.32, 0.95), "wet": true, "moss": 0.75},
		{"path": "res://assets/nature/mossy_boulder.glb", "pos": Vector3(-3.85, 6.2, -0.85), "rot": Vector3(0.0, 18.0, 0.0), "scale": Vector3(1.15, 0.75, 1.05), "wet": true, "moss": 0.90},
		{"path": "res://assets/nature/mossy_boulder.glb", "pos": Vector3(0.15, 4.95, -0.95), "rot": Vector3(0.0, 8.0, 0.0), "scale": Vector3(1.85, 0.72, 1.05), "wet": true, "moss": 0.88},
		{"path": "res://assets/nature/mossy_boulder.glb", "pos": Vector3(4.35, 9.65, -1.05), "rot": Vector3(0.0, -16.0, 0.0), "scale": Vector3(1.25, 0.75, 1.05), "wet": true, "moss": 0.88},
		{"path": "res://assets/nature/cliff_waterfall_wall.glb", "pos": Vector3(8.5, -1.2, -4.6), "rot": Vector3(0.0, -34.0, 0.0), "scale": Vector3(1.65, 1.38, 1.35), "wet": true, "moss": 0.55},
		{"path": "res://assets/nature/cliff_waterfall_wall.glb", "pos": Vector3(-8.8, -1.2, -4.2), "rot": Vector3(0.0, 38.0, 0.0), "scale": Vector3(1.65, 1.38, 1.35), "wet": true, "moss": 0.55},
		# Lush waterfall cliff ferns & vibrant blue wildflowers tucked cleanly onto grounded rock ledges
		{"path": "res://assets/nature/fern_clump_01.glb", "pos": Vector3(-4.5, 2.35, 1.15), "rot": Vector3(12.0, 22.0, 0.0), "scale": Vector3(1.45, 1.45, 1.45), "wet": false, "moss": 0.0},
		{"path": "res://assets/nature/fern_clump_02.glb", "pos": Vector3(-2.7, 2.45, 1.05), "rot": Vector3(10.0, -18.0, 0.0), "scale": Vector3(1.35, 1.35, 1.35), "wet": false, "moss": 0.0},
		{"path": "res://assets/nature/fern_clump_03.glb", "pos": Vector3(3.3, 3.1, 0.5), "rot": Vector3(10.0, -32.0, 0.0), "scale": Vector3(1.35, 1.35, 1.35), "wet": false, "moss": 0.0},
		{"path": "res://assets/nature/wildflower_patch_01.glb", "pos": Vector3(-3.4, 2.55, 1.15), "rot": Vector3(16.0, 15.0, 0.0), "scale": Vector3(1.65, 1.65, 1.65), "wet": false, "moss": 0.0},
		{"path": "res://assets/nature/wildflower_patch_01.glb", "pos": Vector3(-4.8, 2.25, 1.45), "rot": Vector3(14.0, -25.0, 0.0), "scale": Vector3(1.55, 1.55, 1.55), "wet": false, "moss": 0.0},
		{"path": "res://assets/nature/wildflower_patch_01.glb", "pos": Vector3(-2.4, 2.65, 0.85), "rot": Vector3(14.0, 35.0, 0.0), "scale": Vector3(1.45, 1.45, 1.45), "wet": false, "moss": 0.0},
		{"path": "res://assets/nature/moss_ground_patch.glb", "pos": Vector3(-5.0, 0.25, 3.8), "rot": Vector3(0.0, 40.0, 0.0), "scale": Vector3(1.8, 1.8, 1.8), "wet": false, "moss": 0.0},
		{"path": "res://assets/nature/moss_ground_patch.glb", "pos": Vector3(4.8, 0.25, 3.6), "rot": Vector3(0.0, -30.0, 0.0), "scale": Vector3(1.8, 1.8, 1.8), "wet": false, "moss": 0.0},
	]
	for p in placements:
		if not ResourceLoader.exists(p["path"]):
			continue
		var packed := load(p["path"]) as PackedScene
		if packed:
			var inst := packed.instantiate()
			inst.position = p["pos"]
			inst.rotation_degrees = p["rot"]
			inst.scale = p["scale"]
			if p["wet"]:
				_apply_wet_rock_shader(inst, float(p["moss"]))
			add_child(inst)


func _apply_wet_rock_shader(node: Node, moss_amt: float) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.name == "Cube" and mi.mesh and mi.mesh.get_surface_count() == 1:
			var aabb := mi.mesh.get_aabb()
			if aabb.size.length() > 0.1 and mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size() <= 24:
				mi.visible = false
				return
		if _wet_rock_shader:
			var mat := ShaderMaterial.new()
			mat.shader = _wet_rock_shader
			mat.set_shader_parameter("rock_albedo", _rock_tex)
			mat.set_shader_parameter("rock_normal", _rock_nor)
			mat.set_shader_parameter("moss_albedo", _moss_tex)
			mat.set_shader_parameter("moss_normal", _moss_nor)
			mat.set_shader_parameter("water_level", water_level_y)
			mat.set_shader_parameter("wet_band_height", 0.95)
			mat.set_shader_parameter("spray_zone", Vector4(global_position.x, water_level_y + 2.0, global_position.z + 1.5, 11.5))
			mat.set_shader_parameter("moss_amount", moss_amt)
			mi.material_override = mat
	for ch in node.get_children():
		_apply_wet_rock_shader(ch, moss_amt)


func _build_mist_and_spray() -> void:
	var mist_tex := _make_wispy_mist_texture(128)
	var mist_mat := StandardMaterial3D.new()
	mist_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mist_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mist_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mist_mat.albedo_texture = mist_tex
	mist_mat.albedo_color = Color(0.92, 0.97, 0.99, 0.15)
	mist_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(drop_width * 0.78, 0.5, 2.2)
	pm.direction = Vector3(0.0, 1.0, 0.35)
	pm.spread = 36.0
	pm.initial_velocity_min = 0.6
	pm.initial_velocity_max = 1.5
	pm.gravity = Vector3(0.0, -0.10, 0.0)
	pm.scale_min = 3.2
	pm.scale_max = 5.8
	pm.color = Color(1.0, 1.0, 1.0, 0.28)

	var quad := QuadMesh.new()
	quad.size = Vector2(1.0, 1.0)
	quad.material = mist_mat

	var gpu := GPUParticles3D.new()
	gpu.name = "WaterfallMistClouds"
	gpu.position = Vector3(0.0, 0.65, 2.4)
	gpu.amount = 38
	gpu.lifetime = 3.2
	gpu.preprocess = 1.8
	gpu.process_material = pm
	gpu.draw_pass_1 = quad
	gpu.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(gpu)

	# Crisp tiny sunlit spray droplets right inside the waterfall plunge impact zones (NO floating polka-dots!)
	var spray_mat := StandardMaterial3D.new()
	spray_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	spray_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	spray_mat.albedo_texture = mist_tex
	spray_mat.albedo_color = Color(0.98, 1.0, 1.0, 0.72)
	spray_mat.emission_enabled = true
	spray_mat.emission = Color(0.75, 0.92, 0.96)
	spray_mat.emission_energy_multiplier = 0.25

	var spm := ParticleProcessMaterial.new()
	spm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	spm.emission_box_extents = Vector3(drop_width * 0.62, 0.28, 1.1)
	spm.direction = Vector3(0.0, 1.0, 0.45)
	spm.spread = 42.0
	spm.initial_velocity_min = 2.4
	spm.initial_velocity_max = 4.6
	spm.gravity = Vector3(0.0, -9.8, 0.0)
	spm.scale_min = 0.06
	spm.scale_max = 0.14

	var s_quad := QuadMesh.new()
	s_quad.size = Vector2(0.7, 0.7)
	s_quad.material = spray_mat

	var spray := GPUParticles3D.new()
	spray.name = "WaterfallFineSpray"
	spray.position = Vector3(0.0, 0.25, 2.1)
	spray.amount = 140
	spray.lifetime = 0.85
	spray.preprocess = 0.8
	spray.process_material = spm
	spray.draw_pass_1 = s_quad
	spray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(spray)

	# FogVolume uses Godot's fog shader type, which OpenGL Compatibility cannot compile.
	# The animated mist sprites above remain as the low-cost fallback in that renderer.
	if RenderingServer.get_current_rendering_method() == "forward_plus":
		var fv := FogVolume.new()
		fv.name = "WaterfallGorgeMistVolume"
		fv.size = Vector3(drop_width * 2.8, 10.5, 16.0)
		fv.position = Vector3(0.0, 4.5, 3.0)
		var fm := FogMaterial.new()
		fm.density = 0.048
		fm.albedo = Color(0.88, 0.95, 0.96)
		fm.edge_fade = 0.62
		fv.material = fm
		add_child(fv)


func _make_wispy_mist_texture(sz: int) -> ImageTexture:
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var half := float(sz - 1) * 0.5
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.fractal_octaves = 4
	noise.frequency = 0.045
	noise.seed = 417
	for y in sz:
		for x in sz:
			var dx := (float(x) - half) / half
			var dy := (float(y) - half) / half
			var r := sqrt(dx * dx + dy * dy)
			var n := clampf(noise.get_noise_2d(float(x), float(y)) * 0.55 + 0.62, 0.0, 1.0)
			var radial := pow(clampf(1.0 - r, 0.0, 1.0), 2.15)
			var a := clampf(radial * n, 0.0, 1.0)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	return ImageTexture.create_from_image(img)


func _build_audio() -> void:
	var stream := AudioManager.get_stream("waterfall") if AudioManager else null
	if stream:
		if stream is AudioStreamOggVorbis:
			(stream as AudioStreamOggVorbis).loop = true
		var ap := AudioStreamPlayer3D.new()
		ap.name = "WaterfallAudio3D"
		ap.stream = stream
		ap.bus = "Ambient"
		ap.unit_size = 9.0
		ap.max_distance = 55.0
		ap.volume_db = -3.0
		ap.autoplay = true
		ap.position = Vector3(0.0, 2.5, 2.0)
		add_child(ap)
		if not OS.has_feature("dedicated_server") and DisplayServer.get_name() != "headless":
			ap.play()

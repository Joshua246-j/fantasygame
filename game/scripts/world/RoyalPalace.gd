extends Node3D

## Walkable opening chapter. Geometry and collision share the same measured dimensions.
## The camera tour is rendered in-engine; skipping it returns control without changing quest state.

const HALL_FRONT := -32.0
const HALL_BACK := -108.0
const AUDIENCE_LINES := [
	"King Aldric: Kael, my daughter vanished beyond the forest ruins. The kingdom needs your courage.",
	"King Aldric: The bridge to the eastern sanctuary has fallen. Seek Elder Rowan in the valley and gather timber for its repair.",
	"King Aldric: Cross the restored bridge, defeat the guardian, and bring our princess home. Go now.",
]

var _stone: StandardMaterial3D
var _floor: StandardMaterial3D
var _gold: StandardMaterial3D
var _throne_gold: StandardMaterial3D
var _king_steel: StandardMaterial3D
var _iron: StandardMaterial3D
var _velvet: StandardMaterial3D
var _throne_velvet: StandardMaterial3D
var _carpet: StandardMaterial3D
var _carpet_ivory: StandardMaterial3D
var _sapphire: StandardMaterial3D
var _apse_night: StandardMaterial3D
var _velvet_stitch: StandardMaterial3D
var _glass: StandardMaterial3D
var _world_env: WorldEnvironment
var _player: PlayerController
var _rig: CameraRig
var _king: Node3D
var _cinema_cam: Camera3D
var _ui: CanvasLayer
var _caption: Label
var _prompt: Label
var _cinema_time := 0.0
var _cinema_active := true
var _audience_active := false
var _audience_step := 0
var _torch_lights: Array[OmniLight3D] = []
var _flame_mesh: QuadMesh
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 771923
	_make_materials()
	_make_environment()
	_build_courtyard()
	_build_facade()
	_build_hall()
	_build_throne()
	_populate_court()
	_batch_static_geometry()
	_spawn_hero()
	_build_ui()
	_start_cinematic()
	SettingsManager.settings_applied.connect(_apply_quality)
	SettingsManager.apply_runtime_settings()


func _make_materials() -> void:
	_stone = _pbr("res://assets/textures/castle_wall_slates_diff.jpg", "res://assets/textures/castle_wall_slates_nor.jpg", 0.88, 0.0, Color(0.56, 0.59, 0.62))
	_floor = _pbr("res://assets/textures/cobblestone_floor_08_diff.jpg", "res://assets/textures/cobblestone_floor_08_nor.jpg", 0.78, 0.0, Color(0.82, 0.78, 0.72))
	_stone.uv1_scale = Vector3(12.0, 12.0, 12.0)
	_floor.uv1_scale = Vector3(22.0, 22.0, 22.0)
	_gold = StandardMaterial3D.new()
	_gold.albedo_color = Color(0.67, 0.46, 0.19)
	_gold.metallic = 0.86
	_gold.roughness = 0.31
	_throne_gold = _pbr("res://assets/textures/royal/antique_gold_color.jpg", "res://assets/textures/royal/antique_gold_normal.jpg", 0.40, 0.78, Color(0.82, 0.70, 0.48), "res://assets/textures/royal/antique_gold_roughness.jpg", "res://assets/textures/royal/antique_gold_metalness.jpg")
	_throne_gold.uv1_scale = Vector3(1.4, 1.4, 1.4)
	_king_steel = StandardMaterial3D.new()
	_king_steel.albedo_color = Color(0.54, 0.58, 0.63)
	_king_steel.metallic = 0.78
	_king_steel.roughness = 0.34
	_iron = StandardMaterial3D.new()
	_iron.albedo_color = Color(0.095, 0.11, 0.13)
	_iron.metallic = 0.77
	_iron.roughness = 0.49
	_velvet = StandardMaterial3D.new()
	_velvet.albedo_color = Color(0.31, 0.025, 0.035)
	_velvet.roughness = 0.9
	_throne_velvet = _pbr("res://assets/textures/royal/blue_velvet_color.jpg", "res://assets/textures/royal/blue_velvet_normal.jpg", 0.84, 0.0, Color(0.07, 0.13, 0.42), "res://assets/textures/royal/blue_velvet_roughness.jpg")
	_throne_velvet.uv1_scale = Vector3(2.0, 2.0, 2.0)
	_carpet = _pbr("res://assets/textures/royal/carpet_color.jpg", "res://assets/textures/royal/carpet_normal.jpg", 0.94, 0.0, Color(0.52, 0.10, 0.075), "res://assets/textures/royal/carpet_roughness.jpg")
	_carpet.uv1_scale = Vector3(8.0, 1.0, 16.0)
	_carpet_ivory = _pbr("res://assets/textures/royal/carpet_color.jpg", "res://assets/textures/royal/carpet_normal.jpg", 0.94, 0.0, Color(0.74, 0.60, 0.38), "res://assets/textures/royal/carpet_roughness.jpg")
	_carpet_ivory.uv1_scale = Vector3(8.0, 1.0, 16.0)
	_sapphire = StandardMaterial3D.new()
	_sapphire.albedo_color = Color(0.018, 0.055, 0.20)
	_sapphire.metallic = 0.32
	_sapphire.roughness = 0.17
	_apse_night = StandardMaterial3D.new()
	_apse_night.albedo_color = Color(0.018, 0.030, 0.064)
	_apse_night.metallic = 0.31
	_apse_night.roughness = 0.56
	_velvet_stitch = StandardMaterial3D.new()
	_velvet_stitch.albedo_color = Color(0.025, 0.040, 0.082)
	_velvet_stitch.roughness = 0.98
	_glass = StandardMaterial3D.new()
	_glass.albedo_color = Color(0.36, 0.53, 0.60)
	_glass.metallic = 0.16
	_glass.roughness = 0.18
	_glass.emission_enabled = true
	_glass.emission = Color(0.23, 0.40, 0.46)
	_glass.emission_energy_multiplier = 0.7


func _pbr(color_path: String, normal_path: String, rough: float, metal: float, tint: Color, rough_path: String = "", metal_path: String = "") -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.roughness = rough
	mat.metallic = metal
	mat.uv1_scale = Vector3(2.0, 2.0, 2.0)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mat.albedo_texture = load(color_path) as Texture2D
	if not rough_path.is_empty():
		mat.roughness_texture = load(rough_path) as Texture2D
	if not metal_path.is_empty():
		mat.metallic_texture = load(metal_path) as Texture2D
	var normal_tex := load(normal_path) as Texture2D
	if normal_tex:
		mat.normal_enabled = true
		mat.normal_texture = normal_tex
	return mat


func _make_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var hdr := load("res://assets/env/alps_field_2k.hdr") as Texture2D
	if hdr:
		var panorama := PanoramaSkyMaterial.new()
		panorama.panorama = hdr
		panorama.energy_multiplier = 0.72
		sky.sky_material = panorama
	else:
		var pm := ProceduralSkyMaterial.new()
		pm.sky_top_color = Color(0.20, 0.32, 0.48)
		pm.sky_horizon_color = Color(0.82, 0.65, 0.48)
		pm.ground_bottom_color = Color(0.12, 0.14, 0.19)
		pm.ground_horizon_color = Color(0.55, 0.45, 0.37)
		sky.sky_material = pm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.58
	env.ambient_light_energy = 1.12
	env.reflected_light_source = Environment.REFLECTION_SOURCE_BG
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.92
	env.adjustment_enabled = true
	env.adjustment_brightness = 1.02
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 1.10
	env.glow_enabled = true
	env.glow_intensity = 0.22
	env.glow_bloom = 0.08
	env.glow_hdr_threshold = 1.18
	env.ssao_enabled = SettingsManager.ssao_enabled
	env.fog_enabled = true
	env.fog_light_color = Color(0.64, 0.69, 0.69)
	env.fog_density = 0.0013
	env.volumetric_fog_enabled = SettingsManager.volumetric_fog_enabled
	env.volumetric_fog_density = 0.0038
	env.volumetric_fog_albedo = Color(0.93, 0.78, 0.62)
	env.volumetric_fog_anisotropy = 0.63
	_world_env = WorldEnvironment.new()
	_world_env.environment = env
	_world_env.add_to_group("lumenwood_env")
	add_child(_world_env)

	var sun := DirectionalLight3D.new()
	sun.name = "PalaceMorningSun"
	sun.light_color = Color(1.0, 0.78, 0.52)
	sun.light_energy = 2.7
	sun.shadow_enabled = true
	sun.shadow_bias = 0.035
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 112.0
	sun.light_angular_distance = 0.75
	sun.light_volumetric_fog_energy = 0.55
	sun.rotation_degrees = Vector3(-28.0, -58.0, 0.0)
	sun.add_to_group("lumenwood_sun")
	add_child(sun)


func _box(n: String, pos: Vector3, sz: Vector3, mat: Material, solid: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = n
	var mesh := BoxMesh.new()
	mesh.size = sz
	mi.mesh = mesh
	mi.position = pos
	mi.material_override = mat
	add_child(mi)
	if solid:
		var body := StaticBody3D.new()
		body.name = n + "Collision"
		body.collision_layer = 1
		body.collision_mask = 0
		body.position = pos
		var shape := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = sz
		shape.shape = bx
		body.add_child(shape)
		add_child(body)
	return mi


func _cylinder(n: String, pos: Vector3, radius: float, height: float, mat: Material, solid: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = n
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 12
	mi.mesh = mesh
	mi.position = pos
	mi.material_override = mat
	add_child(mi)
	if solid:
		var body := StaticBody3D.new()
		body.name = n + "Collision"
		body.collision_layer = 1
		body.collision_mask = 0
		body.position = pos
		var shape := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = radius
		cyl.height = height
		shape.shape = cyl
		body.add_child(shape)
		add_child(body)
	return mi


func _rib(n: String, start: Vector3, finish: Vector3, width: float, mat: Material) -> void:
	var delta := finish - start
	var mi := MeshInstance3D.new()
	mi.name = n
	var mesh := BoxMesh.new()
	mesh.size = Vector3(width, delta.length(), width)
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = (start + finish) * 0.5
	mi.basis = Basis(Quaternion(Vector3.UP, delta.normalized()))
	add_child(mi)


func _sphere(n: String, pos: Vector3, scale_v: Vector3, mat: Material, segments: int = 10) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = n
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = segments
	mesh.rings = maxi(5, segments / 2)
	mi.mesh = mesh
	mi.position = pos
	mi.scale = scale_v
	mi.material_override = mat
	add_child(mi)
	return mi


func _torus(n: String, pos: Vector3, radius: float, tube: float, mat: Material, front_facing: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = n
	var mesh := TorusMesh.new()
	mesh.inner_radius = radius - tube
	mesh.outer_radius = radius
	mesh.rings = 20
	mesh.ring_segments = 6
	mi.mesh = mesh
	mi.position = pos
	if front_facing:
		mi.rotation_degrees.x = 90.0
	mi.material_override = mat
	add_child(mi)
	return mi


func _gothic_arch(n: String, x_span: float, spring_y: float, apex_y: float, z: float, width: float, mat: Material, segments: int = 12) -> void:
	var transforms: Array[Transform3D] = []
	for side in [-1.0, 1.0]:
		var start := Vector3(side * x_span, spring_y, z)
		var control_a := Vector3(side * x_span * 1.04, lerpf(spring_y, apex_y, 0.60), z)
		var control_b := Vector3(side * x_span * 0.36, lerpf(spring_y, apex_y, 0.89), z)
		var apex := Vector3(0.0, apex_y, z)
		var previous := start
		for index in range(1, segments + 1):
			var t := float(index) / float(segments)
			var u := 1.0 - t
			var point := start * (u * u * u) + control_a * (3.0 * u * u * t) + control_b * (3.0 * u * t * t) + apex * (t * t * t)
			var delta := point - previous
			var basis := Basis(Quaternion(Vector3.UP, delta.normalized())).scaled_local(Vector3(1.0, delta.length(), 1.0))
			transforms.append(Transform3D(basis, (previous + point) * 0.5))
			previous = point
	var beam_mesh := BoxMesh.new()
	beam_mesh.size = Vector3(width, 1.0, width)
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = beam_mesh
	multi.instance_count = transforms.size()
	for index in transforms.size():
		multi.set_instance_transform(index, transforms[index])
	var arch := MultiMeshInstance3D.new()
	arch.name = n
	arch.multimesh = multi
	arch.material_override = mat
	add_child(arch)


func _gothic_side_arch(x: float, center_z: float, z_span: float, spring_y: float, apex_y: float, width: float, mat: Material, segments: int = 10) -> void:
	# Lancet rib in the side-wall YZ plane, batched as one draw call.
	var transforms: Array[Transform3D] = []
	for side in [-1.0, 1.0]:
		var start := Vector3(x, spring_y, center_z + side * z_span)
		var control_a := Vector3(x, lerpf(spring_y, apex_y, 0.60), center_z + side * z_span * 1.04)
		var control_b := Vector3(x, lerpf(spring_y, apex_y, 0.89), center_z + side * z_span * 0.36)
		var apex := Vector3(x, apex_y, center_z)
		var previous := start
		for index in range(1, segments + 1):
			var t := float(index) / float(segments)
			var u := 1.0 - t
			var point := start * (u * u * u) + control_a * (3.0 * u * u * t) + control_b * (3.0 * u * t * t) + apex * (t * t * t)
			var delta := point - previous
			var basis := Basis(Quaternion(Vector3.UP, delta.normalized())).scaled_local(Vector3(1.0, delta.length(), 1.0))
			transforms.append(Transform3D(basis, (previous + point) * 0.5))
			previous = point
	var beam_mesh := BoxMesh.new()
	beam_mesh.size = Vector3(width, 1.0, width)
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = beam_mesh
	multi.instance_count = transforms.size()
	for index in transforms.size():
		multi.set_instance_transform(index, transforms[index])
	var arch := MultiMeshInstance3D.new()
	arch.name = "SideWallGothicLancet"
	arch.multimesh = multi
	arch.material_override = mat
	add_child(arch)


func _multi_spheres(n: String, transforms: Array[Transform3D], scale_v: Vector3, mat: Material) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 8
	mesh.rings = 5
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = transforms.size()
	for index in transforms.size():
		multi.set_instance_transform(index, transforms[index].scaled_local(scale_v))
	var instance := MultiMeshInstance3D.new()
	instance.name = n
	instance.multimesh = multi
	instance.material_override = mat
	add_child(instance)


func _multi_ribs(n: String, starts: Array[Vector3], finishes: Array[Vector3], width: float, mat: Material) -> void:
	var transforms: Array[Transform3D] = []
	for index in mini(starts.size(), finishes.size()):
		var delta := finishes[index] - starts[index]
		var basis := Basis(Quaternion(Vector3.UP, delta.normalized())).scaled_local(Vector3(1.0, delta.length(), 1.0))
		transforms.append(Transform3D(basis, (starts[index] + finishes[index]) * 0.5))
	var mesh := BoxMesh.new()
	mesh.size = Vector3(width, 1.0, width)
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = transforms.size()
	for index in transforms.size():
		multi.set_instance_transform(index, transforms[index])
	var instance := MultiMeshInstance3D.new()
	instance.name = n
	instance.multimesh = multi
	instance.material_override = mat
	add_child(instance)


func _batch_static_geometry() -> void:
	# Merge the room's many immobile trim blocks into one surface per material.
	# Character sub-scenes, lights, particles, collisions and MultiMeshes are left intact.
	var batches: Dictionary = {}
	for child in get_children():
		if child is MeshInstance3D and child.mesh and child.material_override:
			var material: Material = child.material_override
			if not batches.has(material):
				batches[material] = []
			batches[material].append(child as MeshInstance3D)
	for material in batches:
		var sources: Array = batches[material]
		if sources.size() < 3:
			continue
		var builder := SurfaceTool.new()
		builder.begin(Mesh.PRIMITIVE_TRIANGLES)
		for source: MeshInstance3D in sources:
			for surface in source.mesh.get_surface_count():
				builder.append_from(source.mesh, surface, source.transform)
		var combined_mesh := builder.commit()
		if not combined_mesh:
			continue
		var combined := MeshInstance3D.new()
		combined.name = "PalaceStaticBatch"
		combined.mesh = combined_mesh
		combined.material_override = material
		add_child(combined)
		for source: MeshInstance3D in sources:
			remove_child(source)
			source.queue_free()


func _build_courtyard() -> void:
	_box("KingdomGround", Vector3(0, -0.35, 23), Vector3(170, 0.7, 160), _stone, true)
	_box("CourtPaving", Vector3(0, 0.03, 10), Vector3(52, 0.09, 72), _floor)
	_box("ProcessionalPath", Vector3(0, 0.085, 22), Vector3(7.2, 0.08, 64), _floor)
	for side in [-1.0, 1.0]:
		_box("CourtWall", Vector3(side * 47, 4.2, 14), Vector3(3.0, 8.4, 108), _stone, true)
		for z in [-15.0, 13.0, 41.0]:
			_build_tower(Vector3(side * 47, 0, z), 5.0, 17.0)
		for z in [32.0, 11.0, -10.0]:
			_build_brazier(Vector3(side * 12.0, 0.95, z))
	for z in [38.0, 17.0, -5.0]:
		for side in [-1.0, 1.0]:
			_box("CourtyardPlanter", Vector3(side * 20.0, 0.37, z), Vector3(4.2, 0.75, 4.2), _stone, true)
			var p := _asset("res://assets/nature/tree_oak_golden.glb", Vector3(side * 20.0, 0.8, z), Vector3.ONE * 0.6)
			if p:
				p.rotation_degrees.y = _rng.randf_range(-45.0, 45.0)


func _build_tower(pos: Vector3, radius: float, height: float) -> void:
	_cylinder("GothicTower", pos + Vector3(0, height * 0.5, 0), radius, height, _stone, true)
	_cylinder("TowerFootCourse", pos + Vector3(0, 0.55, 0), radius + 0.38, 0.55, _stone)
	for y in [height * 0.32, height * 0.66]:
		_cylinder("TowerStringCourse", pos + Vector3(0, y, 0), radius + 0.16, 0.22, _throne_gold)
	_cylinder("TowerCornice", pos + Vector3(0, height - 0.5, 0), radius + 0.55, 1.0, _stone)
	_cylinder("TowerCorniceGiltFillet", pos + Vector3(0, height - 1.12, 0), radius + 0.32, 0.08, _throne_gold)
	for i in 12:
		var a := TAU * float(i) / 12.0
		_box("TowerBattlement", pos + Vector3(cos(a) * radius, height + 0.45, sin(a) * radius), Vector3(0.92, 1.0, 0.92), _stone)
		if i % 3 == 0:
			var finial := CylinderMesh.new()
			finial.top_radius = 0.03
			finial.bottom_radius = 0.42
			finial.height = 1.35
			finial.radial_segments = 8
			var finial_node := MeshInstance3D.new()
			finial_node.name = "TowerBattlementPinnacle"
			finial_node.mesh = finial
			finial_node.position = pos + Vector3(cos(a) * radius, height + 1.5, sin(a) * radius)
			finial_node.material_override = _stone
			add_child(finial_node)
	for h in [5.5, height * 0.58]:
		# Narrow dark embrasures on the exposed front and side faces, with stone cheeks.
		for side in [-1.0, 1.0]:
			_box("ArrowSlitRecess", pos + Vector3(side * (radius + 0.025), h, 0), Vector3(0.035, 1.65, 0.16), _iron)
			_box("ArrowSlitRecess", pos + Vector3(0, h, radius + 0.025), Vector3(0.16, 1.65, 0.035), _iron)
			_rib("ArrowSlitStoneJamb", pos + Vector3(side * (radius + 0.08), h - 0.95, 0), pos + Vector3(side * (radius + 0.08), h + 0.95, 0), 0.075, _stone)
			_rib("ArrowSlitStoneJamb", pos + Vector3(0, h - 0.95, radius + 0.08), pos + Vector3(0, h + 0.95, radius + 0.08), 0.075, _stone)


func _build_facade() -> void:
	# 74 m facade and 39 m central keep. The 8 m portal is fully walkable.
	for side in [-1.0, 1.0]:
		_box("PalaceFacade", Vector3(side * 22.0, 13.0, HALL_FRONT), Vector3(36.0, 26.0, 4.5), _stone, true)
		_build_tower(Vector3(side * 38.0, 0, HALL_FRONT), 7.0, 32.0)
		for x in [12.0, 24.0, 34.0]:
			_box("FlyingButtress", Vector3(side * x, 13.0, HALL_FRONT + 3.0), Vector3(1.0, 26.0, 2.2), _stone)
		for x in [10.0, 20.0, 30.0]:
			_window(Vector3(side * x, 14.0, HALL_FRONT + 2.34), false)
	_box("CentralKeep", Vector3(0, 30.0, HALL_FRONT - 3.0), Vector3(26.0, 18.0, 16.0), _stone)
	_box("PortalLintel", Vector3(0, 18.0, HALL_FRONT), Vector3(8.5, 15.0, 4.5), _stone, true)
	for side in [-1.0, 1.0]:
		_box("PortalPier", Vector3(side * 5.0, 7.5, HALL_FRONT + 2.3), Vector3(1.2, 15.0, 1.3), _stone, true)
		_box("GildedPortalTrim", Vector3(side * 4.35, 12.0, HALL_FRONT + 2.38), Vector3(0.16, 8.0, 0.17), _gold)
	_box("PortalHeaderGold", Vector3(0, 16.0, HALL_FRONT + 2.38), Vector3(8.6, 0.18, 0.17), _gold)
	for side in [-1.0, 1.0]:
		_rib("PortalGothicArch", Vector3(side * 4.25, 16.0, HALL_FRONT + 2.58), Vector3(0, 20.2, HALL_FRONT + 2.58), 0.8, _stone)
	for i in 12:
		_box("KeepBattlement", Vector3(-12.0 + i * 2.2, 39.5, HALL_FRONT + 3.0), Vector3(1.1, 1.8, 2.1), _stone)
	for i in 7:
		_box("FacadeBattlement", Vector3(-33.0 + i * 11.0, 26.7, HALL_FRONT + 0.9), Vector3(2.8, 1.6, 2.4), _stone)
	for z in [-24.0, -29.0]:
		_box("ArrivalStair", Vector3(0, 0.12, z), Vector3(10.0, 0.24, 3.0), _floor)


func _window(pos: Vector3, side_wall: bool) -> void:
	var pane := MeshInstance3D.new()
	pane.name = "PointedLancetGlass"
	var points := PackedVector3Array()
	if side_wall:
		points = PackedVector3Array([
			Vector3(0, -3.0, -1.08), Vector3(0, -3.0, 1.08),
			Vector3(0, 2.2, 1.08), Vector3(0, 4.15, 0), Vector3(0, 2.2, -1.08),
		])
	else:
		points = PackedVector3Array([
			Vector3(-1.08, -3.0, 0), Vector3(1.08, -3.0, 0),
			Vector3(1.08, 2.2, 0), Vector3(0, 4.15, 0), Vector3(-1.08, 2.2, 0),
		])
	var normals := PackedVector3Array()
	var pane_normal := Vector3(-signf(pos.x), 0, 0) if side_wall else Vector3.FORWARD
	for point in points:
		normals.append(pane_normal)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3, 0, 3, 4])
	var lancet_mesh := ArrayMesh.new()
	lancet_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	pane.mesh = lancet_mesh
	pane.position = pos
	pane.material_override = _glass
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pane)
	if side_wall:
		_rib("LancetMullion", pos + Vector3(-signf(pos.x) * 0.08, -3.0, 0), pos + Vector3(-signf(pos.x) * 0.08, 3.9, 0), 0.075, _throne_gold)
		_rib("LancetTransom", pos + Vector3(-signf(pos.x) * 0.08, 0.25, -1.06), pos + Vector3(-signf(pos.x) * 0.08, 0.25, 1.06), 0.065, _throne_gold)
		_gothic_side_arch(pos.x - signf(pos.x) * 0.09, pos.z, 1.28, pos.y + 2.15, pos.y + 4.28, 0.20, _stone, 12)
		_gothic_side_arch(pos.x - signf(pos.x) * 0.14, pos.z, 1.08, pos.y + 2.22, pos.y + 4.13, 0.065, _throne_gold, 12)
	else:
		_rib("LancetMullion", pos + Vector3(0, -3.0, -0.08), pos + Vector3(0, 3.9, -0.08), 0.075, _throne_gold)
		_rib("LancetTransom", pos + Vector3(-1.06, 0.25, -0.08), pos + Vector3(1.06, 0.25, -0.08), 0.065, _throne_gold)
		_gothic_arch("FacadeLancetStoneArch", 1.28, pos.y + 2.15, pos.y + 4.28, pos.z - 0.09, 0.20, _stone, 12)
		_gothic_arch("FacadeLancetGiltArch", 1.08, pos.y + 2.22, pos.y + 4.13, pos.z - 0.14, 0.065, _throne_gold, 12)


func _build_hall() -> void:
	var mid := (HALL_FRONT + HALL_BACK) * 0.5
	_box("RoyalHallFloor", Vector3(0, -0.24, mid), Vector3(39.0, 0.48, 78.0), _floor, true)
	_box("RoyalHallRoof", Vector3(0, 23.0, mid), Vector3(40.0, 2.0, 78.0), _stone)
	_box("RoyalHallRear", Vector3(0, 11.5, HALL_BACK), Vector3(40.0, 23.0, 2.0), _stone, true)
	for side in [-1.0, 1.0]:
		_box("HallWall", Vector3(side * 19.4, 11.5, mid), Vector3(1.2, 23.0, 78.0), _stone, true)
		for z in [-42.0, -54.0, -66.0, -78.0, -90.0, -102.0]:
			_cylinder("NavePillar", Vector3(side * 14.7, 9.0, z), 0.85, 18.0, _stone, true)
			# Four engaged shafts turn the round support into a clustered Gothic pier.
			for offset_x in [-0.44, 0.44]:
				for offset_z in [-0.46, 0.46]:
					_cylinder("ClusteredPierShaft", Vector3(side * 14.7 + offset_x, 9.0, z + offset_z), 0.29, 17.5, _stone)
			_box("PillarFootLower", Vector3(side * 14.7, 0.36, z), Vector3(2.75, 0.52, 2.75), _stone)
			_box("PillarFootUpper", Vector3(side * 14.7, 0.72, z), Vector3(2.25, 0.25, 2.25), _throne_gold)
			_box("PillarCapital", Vector3(side * 14.7, 18.0, z), Vector3(2.9, 0.72, 2.9), _stone)
			_box("PillarCapitalAbacus", Vector3(side * 14.7, 18.46, z), Vector3(3.25, 0.22, 3.25), _stone)
			_box("PillarCapitalGiltCourse", Vector3(side * 14.7, 18.59, z), Vector3(3.10, 0.035, 3.10), _throne_gold)
			_gothic_arch("NaveTransversePointedVault", 14.7, 18.50, 22.35, z, 0.52, _stone, 14)
			_rib("FlyingButtressSpring", Vector3(side * 14.7, 17.7, z), Vector3(side * 18.75, 21.9, z + 1.15), 0.62, _stone)
			_rib("FlyingButtressReturn", Vector3(side * 14.7, 17.7, z), Vector3(side * 18.75, 21.9, z - 1.15), 0.62, _stone)
			_window(Vector3(side * 18.76, 14.0, z), true)
			_gothic_side_arch(side * 18.72, z, 2.05, 6.2, 14.2, 0.18, _throne_gold, 12)
			for course_y in [2.8, 3.0, 18.9, 19.12]:
				_box("NaveWallMoulding", Vector3(side * 18.72, course_y, z), Vector3(0.12, 0.12, 4.1), _stone)
			if z in [-54.0, -78.0, -102.0]:
				_build_brazier(Vector3(side * 12.1, 1.0, z))
	# The vault crown and longitudinal ribs articulate the nave instead of reading as a flat ceiling.
	_rib("NaveLongitudinalCrownRib", Vector3(0.0, 22.25, -42.0), Vector3(0.0, 22.25, -102.0), 0.52, _stone)
	for side in [-1.0, 1.0]:
		_rib("NaveLongitudinalShoulderRib", Vector3(side * 10.4, 21.45, -42.0), Vector3(side * 10.4, 21.45, -102.0), 0.34, _stone)
	_build_apse()
	_box("RoyalCarpet", Vector3(0, 0.025, -68.0), Vector3(5.2, 0.05, 66.0), _carpet)
	for side in [-1.0, 1.0]:
		_box("CarpetGoldBorder", Vector3(side * 2.40, 0.058, -68.0), Vector3(0.11, 0.025, 66.0), _throne_gold)
		_box("CarpetIvoryBrocade", Vector3(side * 1.72, 0.057, -68.0), Vector3(0.24, 0.022, 66.0), _carpet_ivory)
	_box("CarpetCentralBrocade", Vector3(0.0, 0.057, -68.0), Vector3(0.13, 0.022, 66.0), _throne_gold)
	for z in [-45.0, -57.0, -69.0, -81.0, -93.0]:
		_box("CarpetRoyalMark", Vector3(0, 0.061, z), Vector3(2.4, 0.02, 0.12), _throne_gold)
		_rib("CarpetChevron", Vector3(-0.92, 0.071, z - 0.48), Vector3(0.0, 0.071, z), 0.09, _throne_gold)
		_rib("CarpetChevron", Vector3(0.92, 0.071, z - 0.48), Vector3(0.0, 0.071, z), 0.09, _throne_gold)
	# Warm window pools illuminate the nave without adding a light for every window.
	for z in [-54.0, -78.0, -99.0]:
		var fill := OmniLight3D.new()
		fill.name = "RoyalHallFill"
		fill.position = Vector3(0, 9.0, z)
		fill.light_color = Color(1.0, 0.82, 0.66)
		fill.light_energy = 3.6
		fill.omni_range = 24.0
		fill.shadow_enabled = false
		add_child(fill)
		var shaft := SpotLight3D.new()
		shaft.name = "WindowSunPool"
		shaft.position = Vector3(-15.0, 18.0, z)
		shaft.rotation_degrees = Vector3(-56.0, 0.0, -58.0)
		shaft.light_color = Color(1.0, 0.76, 0.48)
		shaft.light_energy = 2.1
		shaft.spot_range = 19.0
		shaft.spot_angle = 37.0
		shaft.light_volumetric_fog_energy = 0.8
		shaft.shadow_enabled = false
		add_child(shaft)
	_build_dust_motes()


func _build_dust_motes() -> void:
	# Sparse lit motes provide atmospheric depth through the left-window sun shafts.
	var motes := GPUParticles3D.new()
	motes.name = "WindowLitDust"
	motes.position = Vector3(-5.0, 7.0, -83.0)
	motes.amount = 72
	motes.lifetime = 18.0
	motes.preprocess = 5.0
	motes.visibility_aabb = AABB(Vector3(-15, -5, -22), Vector3(30, 20, 44))
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(10.0, 7.0, 18.0)
	process.direction = Vector3(0.0, -0.08, -0.18)
	process.spread = 8.0
	process.initial_velocity_min = 0.01
	process.initial_velocity_max = 0.06
	process.gravity = Vector3(0.0, -0.006, 0.0)
	process.scale_min = 0.018
	process.scale_max = 0.065
	process.color = Color(1.0, 0.78, 0.48, 0.21)
	motes.process_material = process
	var mesh := QuadMesh.new()
	mesh.size = Vector2(0.055, 0.055)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(1.0, 0.80, 0.52, 0.52)
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mesh.material = material
	motes.draw_pass_1 = mesh
	add_child(motes)


func _build_apse() -> void:
	# Layered stone tracery behind the throne gives the dais a cathedral-scale focal frame.
	var z := -106.78
	var field := ArrayMesh.new()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	var verts := PackedVector3Array([
		Vector3(-7.2, 2.4, z - 0.28), Vector3(7.2, 2.4, z - 0.28),
		Vector3(7.2, 12.8, z - 0.28), Vector3(0, 20.0, z - 0.28),
		Vector3(-7.2, 12.8, z - 0.28),
	])
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3, 0, 3, 4])
	field.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var niche := MeshInstance3D.new()
	niche.name = "SapphireGothicApseNiche"
	niche.mesh = field
	niche.material_override = _apse_night
	add_child(niche)
	_gothic_arch("GreatApseOuterArch", 10.1, 5.2, 19.8, z, 0.84, _stone, 15)
	_gothic_arch("GreatApseInnerArch", 8.35, 5.0, 17.1, z + 0.08, 0.27, _throne_gold, 14)
	for side in [-1.0, 1.0]:
		_box("ApsePier", Vector3(side * 9.65, 10.0, z + 0.16), Vector3(1.05, 16.0, 0.88), _stone)
		_box("ApsePierFoot", Vector3(side * 9.65, 2.0, z + 0.10), Vector3(1.8, 0.48, 1.25), _stone)
		_box("ApseCapital", Vector3(side * 9.65, 17.9, z + 0.10), Vector3(1.8, 0.62, 1.15), _stone)
		_rib("ApsePierGilt", Vector3(side * 9.2, 2.5, z + 0.64), Vector3(side * 9.2, 17.3, z + 0.64), 0.075, _throne_gold)
		for y in [5.0, 8.0, 11.0, 14.0, 17.0]:
			_box("ApseMasonryCourse", Vector3(side * 7.05, y, z + 0.18), Vector3(2.7, 0.09, 0.12), _throne_gold)
	for y in [2.8, 3.15, 18.35, 18.62]:
		_box("ApseCornice", Vector3(0.0, y, z + 0.15), Vector3(19.6 if y < 4.0 else 18.4, 0.16, 0.72), _stone)
	# A restrained eight-point star rose joins the stone ribs at the apse centre.
	var rose_center := Vector3(0, 12.8, z + 0.50)
	_torus("ApseRoseRing", rose_center, 1.6, 0.12, _throne_gold)
	_torus("ApseRoseInnerRing", rose_center + Vector3(0, 0, 0.035), 0.82, 0.075, _stone)
	for index in 8:
		var angle := TAU * float(index) / 8.0
		var end := rose_center + Vector3(cos(angle) * 1.52, sin(angle) * 1.52, -0.04)
		_rib("ApseRoseSpoke", rose_center, end, 0.11, _throne_gold)
		_sphere("ApseRoseBoss", end, Vector3(0.19, 0.19, 0.12), _throne_gold, 8)


func _build_throne() -> void:
	# Four-meter-class carved seat on a broad, realistically scaled three-tier dais.
	_box("ThroneDais", Vector3(0, 0.25, -99.0), Vector3(13.5, 0.5, 15.0), _stone, true)
	_box("ThroneDaisReveal", Vector3(0, 0.54, -99.0), Vector3(13.2, 0.08, 14.7), _stone)
	for side in [-1.0, 1.0]:
		_box("DaisGoldInlay", Vector3(side * 6.46, 0.59, -99.0), Vector3(0.075, 0.025, 14.5), _throne_gold)
		_box("DaisGoldInlay", Vector3(side * 4.42, 1.065, -102.0), Vector3(0.06, 0.02, 7.35), _throne_gold)
	_box("ThroneDaisUpper", Vector3(0, 0.78, -102.0), Vector3(9.2, 0.48, 7.7), _stone, true)
	_box("ThroneDaisUpperGilt", Vector3(0, 1.04, -102.0), Vector3(9.0, 0.055, 7.5), _throne_gold)
	_box("ThroneDaisTop", Vector3(0, 1.19, -103.0), Vector3(6.8, 0.28, 4.9), _stone, true)
	# Original 4.4 m placeholder seat replaced by an authored, 3.9 m Blender hero prop.
	var throne_scene := load("res://assets/architecture/royal_throne_gothic.glb") as PackedScene
	if throne_scene:
		var throne := throne_scene.instantiate() as Node3D
		throne.name = "GothicRoyalThrone"
		throne.position = Vector3(0, 1.35, -103.50)
		throne.rotation_degrees.y = 0.0
		add_child(throne)
		for mesh_node in throne.find_children("*", "MeshInstance3D", true, false):
			var lower_name := mesh_node.name.to_lower()
			var surface_mat: Material = _iron
			if lower_name.contains("antique_gilt"):
				surface_mat = _throne_gold
			elif lower_name.contains("midnight_sapphire"):
				surface_mat = _throne_velvet
			elif lower_name.contains("lapis"):
				surface_mat = _sapphire
			for surface in mesh_node.mesh.get_surface_count():
				mesh_node.set_surface_override_material(surface, surface_mat)
	else:
		push_error("Missing generated Gothic royal throne asset")
	# Side standards and banners carry the same dark-blue / antique-gold palette.
	for side in [-1.0, 1.0]:
		_box("RoyalBanner", Vector3(side * 8.9, 12.4, -106.45), Vector3(2.5, 9.8, 0.14), _velvet)
		_box("BannerTopRail", Vector3(side * 8.9, 17.35, -106.30), Vector3(3.1, 0.16, 0.28), _throne_gold)
		_cylinder("ThroneTorchPost", Vector3(side * 4.2, 2.1, -102.0), 0.12, 3.4, _iron)
		_cylinder("ThroneTorchCollar", Vector3(side * 4.2, 3.1, -102.0), 0.21, 0.13, _throne_gold)
		_build_brazier(Vector3(side * 4.2, 3.7, -102.0))
	var audience_light := SpotLight3D.new()
	audience_light.name = "KingAudienceKeyLight"
	audience_light.position = Vector3(-8.0, 13.0, -94.5)
	audience_light.look_at_from_position(Vector3(-8.0, 13.0, -94.5), Vector3(0, 3.0, -103.0), Vector3.UP)
	audience_light.light_color = Color(1.0, 0.86, 0.68)
	audience_light.light_energy = 3.8
	audience_light.spot_range = 22.0
	audience_light.spot_angle = 37.0
	audience_light.light_volumetric_fog_energy = 1.0
	audience_light.shadow_enabled = true
	add_child(audience_light)
	var rim := OmniLight3D.new()
	rim.name = "KingCoolRimLight"
	rim.position = Vector3(5.2, 6.0, -107.0)
	rim.light_color = Color(0.36, 0.54, 0.88)
	rim.light_energy = 1.2
	rim.omni_range = 7.0
	rim.shadow_enabled = false
	add_child(rim)
	var king_key := OmniLight3D.new()
	king_key.name = "KingWarmFaceFill"
	king_key.position = Vector3(0.0, 3.5, -99.7)
	king_key.light_color = Color(1.0, 0.87, 0.72)
	king_key.light_energy = 1.9
	king_key.omni_range = 6.0
	king_key.shadow_enabled = false
	add_child(king_key)
	var throne_probe := ReflectionProbe.new()
	throne_probe.name = "ThroneHallReflectionProbe"
	throne_probe.position = Vector3(0.0, 7.0, -99.0)
	throne_probe.extents = Vector3(12.0, 10.0, 15.0)
	throne_probe.box_projection = true
	throne_probe.max_distance = 30.0
	throne_probe.intensity = 0.85
	throne_probe.update_mode = ReflectionProbe.UPDATE_ONCE
	add_child(throne_probe)
	_king = _asset("res://assets/characters/HeroAdventurer.glb", Vector3(0, 1.34, -102.15), Vector3.ONE * 1.08)
	if _king:
		_king.name = "ArmoredKing"
		_king.rotation_degrees.y = 0.0
		for mesh_node in _king.find_children("*", "MeshInstance3D", true, false):
			var lower_name := mesh_node.name.to_lower()
			for surface in mesh_node.mesh.get_surface_count():
				var base_mat: Material = mesh_node.get_active_material(surface)
				if not base_mat is StandardMaterial3D:
					continue
				var king_mat := (base_mat as StandardMaterial3D).duplicate() as StandardMaterial3D
				var material_name := ((base_mat as StandardMaterial3D).resource_name + " " + lower_name).to_lower()
				if material_name.contains("cloak") or material_name.contains("gambeson") or material_name.contains("baldric"):
					king_mat.albedo_color = Color(1.65, 0.44, 0.34)
					king_mat.roughness = 0.82
				elif material_name.contains("fur"):
					king_mat.albedo_color = Color(0.72, 0.58, 0.37)
					king_mat.roughness = 0.88
				elif material_name.contains("steel") or material_name.contains("chainmail") or material_name.contains("matknighthelm"):
					king_mat.albedo_color = Color(0.78, 0.75, 0.69)
					king_mat.metallic = 0.76
					king_mat.roughness = 0.38
				mesh_node.set_surface_override_material(surface, king_mat)
		_pose_king_seated(_king)
		_torus("RoyalCrownLowerCirclet", Vector3(0, 3.39, -102.15), 0.23, 0.035, _throne_gold)
		_torus("RoyalCrownUpperCirclet", Vector3(0, 3.47, -102.15), 0.19, 0.022, _throne_gold)
		for i in 8:
			var a := TAU * float(i) / 8.0
			_rib("CrownPoint", Vector3(cos(a) * 0.19, 3.45, -102.15 + sin(a) * 0.19), Vector3(cos(a) * 0.22, 3.64, -102.15 + sin(a) * 0.22), 0.035, _throne_gold)
			_sphere("CrownPearl", Vector3(cos(a) * 0.22, 3.62, -102.15 + sin(a) * 0.22), Vector3.ONE * 0.045, _throne_gold, 8)
		_sphere("CrownSapphire", Vector3(0.0, 3.46, -101.91), Vector3(0.08, 0.10, 0.035), _sapphire, 10)


func _populate_court() -> void:
	for z in [-44.0, -58.0, -72.0, -87.0]:
		for side in [-1.0, 1.0]:
			var guard := _asset("res://assets/characters/TrailKnight.glb", Vector3(side * 8.6, 0, z), Vector3.ONE)
			if guard:
				guard.name = "RoyalGuard"
				_animate(guard, "Idle_Loop")
				var guard_anim := _find_animation(guard)
				if guard_anim:
					guard_anim.speed_scale = _rng.randf_range(0.93, 1.07)
					guard_anim.seek(_rng.randf_range(0.0, 1.4), true)
	for x in [-15.0, 15.0]:
		for z in [18.0, -5.0]:
			var guard := _asset("res://assets/characters/TrailKnight.glb", Vector3(x, 0, z), Vector3.ONE)
			if guard:
				guard.name = "CourtyardGuard"
				_animate(guard, "Idle_Loop")
				var guard_anim := _find_animation(guard)
				if guard_anim:
					guard_anim.speed_scale = _rng.randf_range(0.93, 1.07)
					guard_anim.seek(_rng.randf_range(0.0, 1.4), true)


func _asset(path: String, pos: Vector3, scale_v: Vector3) -> Node3D:
	var ps := load(path) as PackedScene
	if not ps:
		return null
	var instance := ps.instantiate() as Node3D
	instance.position = pos
	instance.scale = scale_v
	add_child(instance)
	return instance


func _animate(root: Node, prefix: String) -> void:
	var anim := _find_animation(root)
	if anim:
		var wanted := prefix.trim_suffix("_Loop")
		for name in anim.get_animation_list():
			if name == prefix or name == wanted:
				var clip := anim.get_animation(name)
				if clip:
					clip.loop_mode = Animation.LOOP_LINEAR
				anim.play(name)
				return


func _find_animation(root: Node) -> AnimationPlayer:
	if root is AnimationPlayer:
		return root as AnimationPlayer
	for child in root.get_children():
		var found := _find_animation(child)
		if found:
			return found
	return null


func _find_skeleton(root: Node) -> Skeleton3D:
	if root is Skeleton3D:
		return root as Skeleton3D
	for child in root.get_children():
		var found := _find_skeleton(child)
		if found:
			return found
	return null


func _pose_king_seated(root: Node) -> void:
	var animation := _find_animation(root)
	if animation:
		animation.stop()
		animation.active = false
	var skeleton := _find_skeleton(root)
	if not skeleton:
		return
	skeleton.reset_bone_poses()
	var bend := deg_to_rad(-76.0)
	var fold := deg_to_rad(88.0)
	for side in ["L", "R"]:
		var thigh := skeleton.find_bone("DEF-thigh." + side)
		var shin := skeleton.find_bone("DEF-shin." + side)
		var foot := skeleton.find_bone("DEF-foot." + side)
		if thigh >= 0:
			skeleton.set_bone_pose_rotation(thigh, Quaternion(Vector3.RIGHT, bend))
		if shin >= 0:
			skeleton.set_bone_pose_rotation(shin, Quaternion(Vector3.RIGHT, fold))
		if foot >= 0:
			skeleton.set_bone_pose_rotation(foot, Quaternion(Vector3.RIGHT, deg_to_rad(-10.0)))
		# The imported rig's local X axis swings the upper arm and flexes the elbow;
		# the signs mirror the left and right hands into a relaxed seated pose.
		var shoulder := skeleton.find_bone("DEF-shoulder." + side)
		var upper_arm := skeleton.find_bone("DEF-upper_arm." + side)
		var forearm := skeleton.find_bone("DEF-forearm." + side)
		var hand := skeleton.find_bone("DEF-hand." + side)
		if upper_arm >= 0:
			skeleton.set_bone_pose_rotation(upper_arm, Quaternion(Vector3.RIGHT, deg_to_rad(-24.0)))
		if forearm >= 0:
			skeleton.set_bone_pose_rotation(forearm, Quaternion(Vector3.RIGHT, deg_to_rad(-42.0)))
		for finger in ["index", "middle", "ring", "pinky", "thumb"]:
			for joint in ["01", "02", "03"]:
				var finger_bone := skeleton.find_bone("DEF-f_" + finger + "." + joint + "." + side)
				if finger_bone >= 0:
					skeleton.set_bone_pose_rotation(finger_bone, Quaternion(Vector3.BACK, deg_to_rad(14.0)))
	skeleton.force_update_all_bone_transforms()


func _build_brazier(pos: Vector3) -> void:
	_cylinder("BrazierStem", pos - Vector3(0, 0.47, 0), 0.09, 0.92, _iron)
	_cylinder("BrazierBowl", pos, 0.48, 0.19, _iron)
	var glow := OmniLight3D.new()
	glow.position = pos + Vector3(0, 0.45, 0)
	glow.light_color = Color(1.0, 0.44, 0.15)
	glow.light_energy = 1.25
	glow.omni_range = 5.2
	glow.shadow_enabled = false
	add_child(glow)
	_torch_lights.append(glow)
	var flames := GPUParticles3D.new()
	flames.name = "BrazierFlames"
	flames.position = pos + Vector3(0, 0.2, 0)
	flames.amount = 24
	flames.lifetime = 0.72
	flames.preprocess = 0.35
	var process_mat := ParticleProcessMaterial.new()
	process_mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process_mat.emission_sphere_radius = 0.15
	process_mat.direction = Vector3.UP
	process_mat.spread = 11.0
	process_mat.initial_velocity_min = 0.35
	process_mat.initial_velocity_max = 0.82
	process_mat.gravity = Vector3(0, 0.1, 0)
	process_mat.scale_min = 0.55
	process_mat.scale_max = 1.35
	process_mat.color = Color(1.0, 0.50, 0.19, 0.88)
	flames.process_material = process_mat
	if not _flame_mesh:
		_flame_mesh = QuadMesh.new()
		_flame_mesh.size = Vector2(0.25, 0.58)
		var flame_mat := StandardMaterial3D.new()
		flame_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		flame_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		flame_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		flame_mat.albedo_color = Color(1.0, 0.70, 0.42, 0.82)
		flame_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		flame_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		flame_mat.albedo_texture = _make_fire_texture()
		_flame_mesh.material = flame_mat
	flames.draw_pass_1 = _flame_mesh
	add_child(flames)
	var embers := GPUParticles3D.new()
	embers.name = "BrazierSparks"
	embers.position = pos + Vector3(0.0, 0.42, 0.0)
	embers.amount = 8
	embers.lifetime = 1.25
	var ember_process := ParticleProcessMaterial.new()
	ember_process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	ember_process.emission_sphere_radius = 0.18
	ember_process.direction = Vector3(0.0, 1.0, 0.0)
	ember_process.spread = 28.0
	ember_process.initial_velocity_min = 0.55
	ember_process.initial_velocity_max = 1.25
	ember_process.gravity = Vector3(0.0, -0.42, 0.0)
	ember_process.scale_min = 0.06
	ember_process.scale_max = 0.14
	ember_process.color = Color(1.0, 0.63, 0.24, 0.9)
	embers.process_material = ember_process
	var ember_mesh := SphereMesh.new()
	ember_mesh.radius = 0.08
	ember_mesh.height = 0.16
	var ember_material := StandardMaterial3D.new()
	ember_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ember_material.albedo_color = Color(1.0, 0.54, 0.18)
	ember_material.emission_enabled = true
	ember_material.emission = Color(1.0, 0.30, 0.08)
	ember_material.emission_energy_multiplier = 2.2
	ember_mesh.material = ember_material
	embers.draw_pass_1 = ember_mesh
	add_child(embers)


func _make_fire_texture() -> ImageTexture:
	var image := Image.create(64, 96, false, Image.FORMAT_RGBA8)
	for y in 96:
		var h := float(y) / 95.0
		var width := (0.11 + 0.63 * sin(PI * pow(h, 0.73))) * (1.0 - 0.66 * h)
		for x in 64:
			var u := (float(x) - 31.5) / 31.5
			var waviness := 0.035 * sin(h * 23.0 + u * 4.0) + 0.018 * sin(h * 41.0 - u * 6.0)
			var edge := width + waviness
			var alpha := 1.0 - smoothstep(edge - 0.10, edge + 0.10, absf(u))
			alpha *= smoothstep(0.0, 0.09, h) * (1.0 - smoothstep(0.91, 1.0, h))
			var heat := clampf(1.0 - absf(u) / maxf(width, 0.01), 0.0, 1.0)
			var color := Color(1.0, 0.16 + 0.60 * heat, 0.015 + 0.12 * heat, alpha)
			image.set_pixel(x, y, color)
	return ImageTexture.create_from_image(image)


func _spawn_hero() -> void:
	_player = PlayerController.new()
	_player.name = "PlayerHero"
	_player.add_to_group("player")
	_player.water_enabled = false
	_player.position = Vector3(0, 0.2, 29.0)
	_player.world_ref = self
	add_child(_player)
	_rig = CameraRig.new()
	_rig.name = "PalaceCameraRig"
	add_child(_rig)
	_player.camera_rig = _rig
	_rig.set_target(_player, 0.0)
	_cinema_cam = Camera3D.new()
	_cinema_cam.name = "CinematicCamera"
	_cinema_cam.fov = 57.0
	_cinema_cam.near = 0.1
	_cinema_cam.far = 250.0
	add_child(_cinema_cam)


func _build_ui() -> void:
	_ui = CanvasLayer.new()
	_ui.layer = 10
	add_child(_ui)
	var top := ColorRect.new()
	top.color = Color(0, 0, 0, 0.83)
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.custom_minimum_size.y = 57
	_ui.add_child(top)
	_caption = Label.new()
	_caption.add_theme_font_size_override("font_size", 22)
	_caption.add_theme_color_override("font_color", Color(0.98, 0.88, 0.65))
	_caption.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.position.y = 14
	_ui.add_child(_caption)
	var bottom := ColorRect.new()
	bottom.color = Color(0, 0, 0, 0.64)
	bottom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_top = -89
	bottom.offset_bottom = 0
	_ui.add_child(bottom)
	_prompt = Label.new()
	_prompt.add_theme_font_size_override("font_size", 18)
	_prompt.add_theme_color_override("font_color", Color(0.97, 0.92, 0.78))
	_prompt.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_prompt.offset_left = 130
	_prompt.offset_right = -130
	_prompt.offset_top = -82
	_prompt.offset_bottom = -5
	_ui.add_child(_prompt)


func _start_cinematic() -> void:
	_cinema_active = true
	_cinema_time = 0.0
	_player.set_physics_process(false)
	_rig.set_physics_process(false)
	_cinema_cam.current = true
	if DisplayServer.get_name() != "headless":
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_prompt.text = "SPACE / ENTER  ·  Skip opening"


func _finish_cinematic() -> void:
	_cinema_active = false
	_player.set_physics_process(true)
	_rig.set_physics_process(true)
	_rig.get_node("YawPivot/PitchPivot/SpringArm/PlayerCamera").current = true
	_caption.text = "ROYAL PALACE · THE KING'S AUDIENCE"
	if DisplayServer.get_name() != "headless":
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func _advance_audience() -> void:
	if not _audience_active:
		_audience_active = true
		_audience_step = 0
		_player.set_physics_process(false)
		if DisplayServer.get_name() != "headless":
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	elif _audience_step < AUDIENCE_LINES.size() - 1:
		_audience_step += 1
	else:
		SceneManager.transition_to_scene(SceneManager.SCENE_WORLD, "The quest begins beyond the royal gates...")
		return
	_caption.text = "THE KING'S CHARGE"
	_prompt.text = AUDIENCE_LINES[_audience_step] + "\nE  ·  Continue"


func _process(delta: float) -> void:
	if _cinema_active:
		_cinema_time += delta
		var views := [
			[Vector3(31, 15, 77), Vector3(0, 22, -36), "LUMENWOOD · THE ROYAL KINGDOM"],
			[Vector3(-19, 6, 35), Vector3(0, 11, -34), "THE KING'S SUMMONS"],
			[Vector3(0, 7.0, -73), Vector3(0, 5.0, -101), "THE GRAND THRONE HALL"],
			[Vector3(4.8, 3.2, -91), Vector3(0, 2.4, -101), "AN AUDIENCE WITH THE KING"],
			[Vector3(4.3, 3.8, -96.1), Vector3(0, 3.1, -102.5), "THE ROYAL THRONE · AGE OF GOLD"],
		]
		var shot := mini(int(_cinema_time / 4.0), views.size() - 1)
		var t := clampf(fposmod(_cinema_time, 4.0) / 4.0, 0.0, 1.0)
		var view: Array = views[shot]
		_cinema_cam.global_position = view[0] + Vector3(-1.7 * t, 0.2 * t, -1.4 * t)
		_cinema_cam.look_at(view[1], Vector3.UP)
		_caption.text = view[2]
		if _cinema_time >= 20.0:
			_finish_cinematic()
	elif not _audience_active:
		if _player.global_position.distance_to(Vector3(0, 1.0, -101.0)) < 5.5:
			_prompt.text = "E  ·  Speak with the King"
		else:
			_prompt.text = "WASD move  ·  Mouse orbit  ·  Approach the throne"
	for light in _torch_lights:
		light.light_energy = 1.25 + 0.11 * sin(Time.get_ticks_msec() * 0.006 + light.position.x)


func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if _cinema_active and (event.keycode == KEY_SPACE or event.keycode == KEY_ENTER):
		_finish_cinematic()
	elif not _cinema_active and event.keycode == KEY_E and (_audience_active or _player.global_position.distance_to(Vector3(0, 1.0, -101.0)) < 5.5):
		_advance_audience()
	elif event.keycode == KEY_ESCAPE and not _cinema_active:
		SceneManager.transition_to_scene(SceneManager.SCENE_MAIN_MENU, "Returning to main menu...")


func _apply_quality() -> void:
	if _world_env and _world_env.environment:
		_world_env.environment.ssao_enabled = SettingsManager.ssao_enabled
		_world_env.environment.volumetric_fog_enabled = SettingsManager.volumetric_fog_enabled
	for torch in _torch_lights:
		torch.visible = SettingsManager.preset > SettingsManager.Preset.PERFORMANCE

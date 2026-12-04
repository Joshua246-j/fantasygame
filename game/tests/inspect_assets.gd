extends SceneTree

func _init() -> void:
	for p in [
		"res://assets/equipment/hero_longsword.glb",
		"res://assets/equipment/hero_shield.glb",
		"res://assets/nature/grass_tuft_lush.glb",
		"res://assets/props/treasure_chest.glb",
		"res://assets/architecture/ruined_chapel.glb",
		"res://assets/architecture/temple_arch_01.glb",
		"res://assets/architecture/sanctuary_rotunda.glb",
	]:
		var ps := load(p) as PackedScene
		var inst := ps.instantiate() if ps else null
		print("=== ", p, " ===")
		if not inst:
			print("  MISSING")
			continue
		_dump(inst, 0)
		inst.free()
	quit(0)

func _dump(n: Node, depth: int) -> void:
	var pad := "  ".repeat(depth)
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		var aabb := mi.mesh.get_aabb() if mi.mesh else AABB()
		var mats: Array = []
		if mi.mesh:
			for s in mi.mesh.get_surface_count():
				var m := mi.mesh.surface_get_material(s)
				if m is StandardMaterial3D:
					var sm := m as StandardMaterial3D
					mats.append("alb=%s tex=%s" % [sm.albedo_color, sm.albedo_texture.resource_path if sm.albedo_texture else "NONE"])
		print(pad, mi.name, " aabb=", aabb, " mats=", mats)
	for ch in n.get_children():
		_dump(ch, depth + 1)

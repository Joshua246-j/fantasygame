extends SceneTree

func _initialize() -> void:
	for path in ["res://assets/characters/TrailKnight.glb", "res://assets/characters/HeroAdventurer.glb"]:
		var scene := load(path) as PackedScene
		var instance := scene.instantiate()
		print("CHARACTER ", path)
		_scan(instance)
		instance.free()
	quit(0)

func _scan(node: Node) -> void:
	if node is AnimationPlayer:
		print("  ANIM ", (node as AnimationPlayer).get_animation_list())
	if node is Skeleton3D:
		print("  BONES ", (node as Skeleton3D).get_bone_count())
	for child in node.get_children():
		_scan(child)

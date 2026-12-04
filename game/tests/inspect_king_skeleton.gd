extends SceneTree
func _initialize() -> void:
 var ps:=load("res://assets/characters/TrailKnight.glb") as PackedScene
 var root:=ps.instantiate()
 _scan(root)
 root.free()
 quit(0)
func _scan(n:Node)->void:
 if n is Skeleton3D: print("SK",n.get_path()," bones=",(n as Skeleton3D).get_bone_count())
 if n is MeshInstance3D:
  var mi:=n as MeshInstance3D
  print("MI",mi.name," path=",mi.get_path()," skeleton_path=",mi.skeleton," skin=",mi.skin)
 for c in n.get_children(): _scan(c)

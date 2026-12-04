extends SceneTree
func _initialize() -> void:
 change_scene_to_file("res://scenes/world/RoyalPalace.tscn")
 await process_frame
 await process_frame
 var root := current_scene.get_node("ArmoredKing")
 var sk := _find(root)
 print("KING",root," skeleton=",sk)
 for name in ["DEF-shoulder.L","DEF-upper_arm.L","DEF-forearm.L","DEF-hand.L"]:
  var i=sk.find_bone(name)
  print(name," pose_rot=",sk.get_bone_pose_rotation(i).get_euler()," global_pose=",sk.get_bone_global_pose(i).origin," rest=",sk.get_bone_global_rest(i).origin)
 quit(0)
func _find(n:Node)->Skeleton3D:
 if n is Skeleton3D:return n
 for c in n.get_children():
  var s:=_find(c)
  if s:return s
 return null

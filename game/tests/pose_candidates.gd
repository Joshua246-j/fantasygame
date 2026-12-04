extends SceneTree
func _initialize()->void:
 var ps:=load("res://assets/characters/TrailKnight.glb") as PackedScene
 var root:=ps.instantiate();get_root().add_child(root);await process_frame
 var sk:=_find(root)
 for side in ["L","R"]:
  var up:=sk.find_bone("DEF-upper_arm."+side);var fo:=sk.find_bone("DEF-forearm."+side);var ha:=sk.find_bone("DEF-hand."+side)
  for s in [-1.0,1.0]:
   sk.reset_bone_poses()
   sk.set_bone_pose_rotation(up,Quaternion(Vector3.RIGHT,deg_to_rad(s*24.0)))
   sk.set_bone_pose_rotation(fo,Quaternion(Vector3.RIGHT,deg_to_rad(s*42.0)))
   sk.force_update_all_bone_transforms()
   print(side," sign",s," hand=",sk.get_bone_global_pose(ha).origin)
 root.free();quit(0)
func _find(n:Node)->Skeleton3D:
 if n is Skeleton3D:return n
 for c in n.get_children():
  var s:=_find(c)
  if s:return s
 return null

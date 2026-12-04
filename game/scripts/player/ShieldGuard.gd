extends SkeletonModifier3D

# Raise the shield over locomotion while the lower body follows its stride.
var upper := -1
var lower := -1
var hand := -1
var shield: Node3D


func _ready() -> void:
	var rig := get_skeleton()
	upper = rig.find_bone("DEF-upper_arm.L")
	lower = rig.find_bone("DEF-forearm.L")
	hand = rig.find_bone("DEF-hand.L")


func _process_modification_with_delta(_delta: float) -> void:
	if influence <= 0.0 or upper < 0 or lower < 0 or hand < 0:
		return
	var rig := get_skeleton()
	# The imported character faces +Z in model space. Compute the side from
	# the bind pose so the forearm folds inward across the chest.
	var side := rig.get_bone_global_rest(upper).origin - rig.get_bone_global_rest(rig.find_bone("DEF-spine.003")).origin
	var outward := Vector3(signf(side.x), 0, 0)
	var forward := Vector3.BACK
	_aim(rig, upper, lower, forward * 0.8 + Vector3.DOWN * 0.52 + outward * 0.22)
	_aim(rig, lower, hand, -outward * 0.8 + Vector3.UP * 0.56 + forward * 0.18)
	if shield:
		var forearm := rig.get_bone_global_pose(lower).basis.orthonormalized()
		# Keep the face of the shield over the chest while the elbow bends.
		var guard_basis := Basis(Vector3.UP, -0.18) * Basis(Vector3.RIGHT, -0.12)
		shield.quaternion = forearm.get_rotation_quaternion().inverse() * guard_basis.get_rotation_quaternion()


func _aim(rig: Skeleton3D, bone: int, child: int, direction: Vector3) -> void:
	var pose := rig.get_bone_global_pose(bone)
	var axis := rig.get_bone_global_pose(child).origin - pose.origin
	if axis.length_squared() > 0.00001:
		pose.basis = Basis(Quaternion(axis.normalized(), direction.normalized())) * pose.basis
		rig.set_bone_global_pose(bone, pose)

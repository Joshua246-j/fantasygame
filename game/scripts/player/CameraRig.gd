extends Node3D
class_name CameraRig

## Over-the-Shoulder Third-Person Fantasy RPG Camera Rig
## Supports smooth orbit yaw/pitch, mouse wheel zoom (2.8m - 6.2m), collision-safe SpringArm3D,
## subtle aim/sprint FOV breathing, and clean capture/release mouse handling.

@export var target_path: NodePath
@export var min_dist: float = 2.8
@export var max_dist: float = 7.4
@export var default_dist: float = 5.15
@export var shoulder_offset := Vector3(0.22, 1.28, 0.0) # Behind-character RPG scale framing (Reference 05)
@export var base_fov: float = 60.0

var _yaw_pivot: Node3D
var _pitch_pivot: Node3D
var _spring_arm: SpringArm3D
var _camera: Camera3D
var _target: Node3D

var _yaw: float = 0.0
var _pitch: float = deg_to_rad(-4.5)
var _dist: float = default_dist
var _desired_dist: float = default_dist
var _shake_amp: float = 0.0


func _ready() -> void:
	_yaw_pivot = Node3D.new()
	_yaw_pivot.name = "YawPivot"
	add_child(_yaw_pivot)

	_pitch_pivot = Node3D.new()
	_pitch_pivot.name = "PitchPivot"
	_pitch_pivot.position = shoulder_offset
	_yaw_pivot.add_child(_pitch_pivot)

	_spring_arm = SpringArm3D.new()
	_spring_arm.name = "SpringArm"
	_spring_arm.spring_length = _dist
	_spring_arm.margin = 0.28
	_spring_arm.collision_mask = 1 # Collides with World terrain & ruins only, NOT player (layer 2)
	_pitch_pivot.add_child(_spring_arm)

	_camera = Camera3D.new()
	_camera.name = "PlayerCamera"
	_camera.fov = base_fov
	_camera.near = 0.12
	_camera.far = 360.0
	_camera.current = true
	_spring_arm.add_child(_camera)

	if not target_path.is_empty():
		_target = get_node_or_null(target_path) as Node3D


func set_target(t: Node3D, initial_yaw: float = 0.0) -> void:
	_target = t
	_yaw = initial_yaw
	if is_instance_valid(_target):
		global_position = _target.global_position
		_yaw_pivot.rotation.y = _yaw
		_pitch_pivot.rotation.x = _pitch


func add_shake(amount: float) -> void:
	_shake_amp = minf(0.35, _shake_amp + amount)


func get_yaw_basis() -> Basis:
	return Basis(Vector3.UP, _yaw)


func _unhandled_input(event: InputEvent) -> void:
	if get_tree().paused:
		return
	if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED and event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		var sens: float = SettingsManager.mouse_sensitivity if SettingsManager else 0.0028
		var inv: float = -1.0 if (SettingsManager and SettingsManager.invert_y) else 1.0
		_yaw -= mm.relative.x * sens
		_pitch = clampf(_pitch - mm.relative.y * sens * inv, deg_to_rad(-46.0), deg_to_rad(56.0))
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed:
			if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
				_desired_dist = clampf(_desired_dist - 0.35, min_dist, max_dist)
			elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				_desired_dist = clampf(_desired_dist + 0.35, min_dist, max_dist)
			elif Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED and DisplayServer.get_name() != "headless":
				Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func _physics_process(delta: float) -> void:
	if is_instance_valid(_target):
		global_position = global_position.lerp(_target.global_position, minf(1.0, delta * 18.0))
		if _target is CharacterBody3D:
			var hvel := Vector2((_target as CharacterBody3D).velocity.x, (_target as CharacterBody3D).velocity.z).length()
			var target_fov := base_fov + clampf((hvel - 4.5) * 1.1, 0.0, 6.0)
			_camera.fov = lerpf(_camera.fov, target_fov, minf(1.0, delta * 6.0))
	_yaw_pivot.rotation.y = _yaw
	_pitch_pivot.rotation.x = _pitch
	_dist = lerpf(_dist, _desired_dist, minf(1.0, delta * 12.0))
	_spring_arm.spring_length = _dist

	if _shake_amp > 0.001:
		_camera.h_offset = randf_range(-_shake_amp, _shake_amp)
		_camera.v_offset = randf_range(-_shake_amp, _shake_amp)
		_shake_amp = maxf(0.0, _shake_amp - delta * 1.4)
	else:
		_camera.h_offset = 0.0
		_camera.v_offset = 0.0

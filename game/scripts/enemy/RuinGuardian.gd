extends CharacterBody3D
class_name RuinGuardian

## Boss Encounter: Ruin Sentinel Guardian patrolling the East Courtyard
## Combines realistic knight statue armor (~2.7m tall) + helmet-aligned glowing amber visor core,
## great-sword telegraph/cleave combat AI, knockback physics, and quest progression hook.

signal health_changed(show_bar: bool, hp: float, max_hp: float)

const AGGRO_RANGE := 18.0
const ATTACK_RANGE := 2.85
const MOVE_SPEED := 3.9

@export var max_hp: float = 140.0
var hp: float = 140.0
var is_dead: bool = false

var _home_pos: Vector3
var _player: Node3D
var _visuals: Node3D
var _core_mat: StandardMaterial3D
var _animation_player: AnimationPlayer
var _attack_recover: float = 0.0
var _attack_hit_done: bool = false
var _swing_cd: float = 0.0
var _windup: float = 0.0
var _flash_timer: float = 0.0


func _ready() -> void:
	collision_layer = 4 # Enemy layer
	collision_mask = 1 # World terrain/solids
	_home_pos = global_position
	_build_collider()
	_build_visuals()


func _build_collider() -> void:
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.62
	cap.height = 2.6
	cs.shape = cap
	cs.position = Vector3(0.0, 1.3, 0.0)
	add_child(cs)


func _build_visuals() -> void:
	_visuals = Node3D.new()
	_visuals.name = "GuardianMesh"
	add_child(_visuals)

	var ps := load("res://assets/characters/ForestStalker.glb") as PackedScene
	if ps:
		var m := ps.instantiate()
		m.name = "RiggedForestStalker"
		# Source character measures roughly 38 source units; 0.085 maps it to a grounded 3.2m creature.
		m.scale = Vector3.ONE * 0.085
		_visuals.add_child(m)
		_animation_player = _find_animation_player(m)
		_play_creature_animation("Idle")

	# The creature's chest core is a readable combat tell; the rig supplies its silhouette and motion.
	_core_mat = StandardMaterial3D.new()
	_core_mat.albedo_color = Color(0.95, 0.42, 0.14)
	_core_mat.emission_enabled = true
	_core_mat.emission = Color(1.0, 0.48, 0.12)
	_core_mat.emission_energy_multiplier = 2.6

	var visor := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(0.14, 0.035, 0.10)
	visor.mesh = sm
	visor.position = Vector3(0.0, 2.38, -0.14)
	visor.material_override = _core_mat
	_visuals.add_child(visor)



func _find_animation_player(root: Node) -> AnimationPlayer:
	if root is AnimationPlayer:
		return root as AnimationPlayer
	for child in root.get_children():
		var found := _find_animation_player(child)
		if found:
			return found
	return null


func _play_creature_animation(clip: String) -> void:
	if _animation_player and _animation_player.has_animation(clip) and _animation_player.current_animation != clip:
		_animation_player.play(clip, 0.18)


func apply_player_hit(damage: float, from_pos: Vector3) -> void:
	if is_dead:
		return
	hp = maxf(0.0, hp - damage)
	_flash_timer = 0.18
	var push := (global_position - from_pos)
	push.y = 0.0
	if push.length_squared() > 0.001:
		velocity += push.normalized() * 4.5
	if _core_mat:
		_core_mat.emission = Color(1.0, 0.9, 0.85)
		_core_mat.emission_energy_multiplier = 4.5
	emit_signal("health_changed", true, hp, max_hp)
	if hp <= 0.0:
		_die()


func _die() -> void:
	is_dead = true
	collision_layer = 0
	emit_signal("health_changed", false, 0.0, max_hp)
	QuestManager.on_guardian_defeated()
	var tw := create_tween()
	tw.tween_property(_visuals, "rotation_degrees:x", -88.0, 0.55)
	tw.parallel().tween_property(_visuals, "position:y", -0.6, 0.55)
	tw.tween_interval(3.0)
	tw.tween_callback(queue_free)


func _physics_process(delta: float) -> void:
	if is_dead or get_tree().paused:
		return
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node3D
		if not is_instance_valid(_player):
			return

	if not is_on_floor():
		velocity.y -= 18.0 * delta

	if _flash_timer > 0.0:
		_flash_timer -= delta
		if _flash_timer <= 0.0 and _core_mat:
			_core_mat.emission = Color(1.0, 0.48, 0.12)
			_core_mat.emission_energy_multiplier = 2.6

	if _swing_cd > 0.0:
		_swing_cd -= delta

	var dist := global_position.distance_to(_player.global_position)
	var engaged := dist < AGGRO_RANGE and QuestManager.bridge_repaired
	emit_signal("health_changed", engaged, hp, max_hp)

	if not engaged:
		var back := _home_pos - global_position
		back.y = 0.0
		if back.length() > 1.2:
			_play_creature_animation("Walk")
			var bd := back.normalized()
			velocity.x = move_toward(velocity.x, bd.x * (MOVE_SPEED * 0.6), 12.0 * delta)
			velocity.z = move_toward(velocity.z, bd.z * (MOVE_SPEED * 0.6), 12.0 * delta)
			_visuals.rotation.y = lerp_angle(_visuals.rotation.y, atan2(-bd.x, -bd.z), 8.0 * delta)
		else:
			_play_creature_animation("Idle")
			velocity.x = move_toward(velocity.x, 0.0, 12.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 12.0 * delta)
		move_and_slide()
		return

	var to_p := _player.global_position - global_position
	to_p.y = 0.0
	var dir := to_p.normalized() if to_p.length_squared() > 0.001 else Vector3.FORWARD
	_visuals.rotation.y = lerp_angle(_visuals.rotation.y, atan2(-dir.x, -dir.z), 9.0 * delta)

	if _windup > 0.0:
		_play_creature_animation("Melee_Hold")
		_windup -= delta
		_visuals.rotation_degrees.z = sin(_windup * 12.0) * 8.0
		velocity.x = move_toward(velocity.x, 0.0, 14.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 14.0 * delta)
		if _windup <= 0.0:
			_visuals.rotation_degrees.z = 0.0
			_swing_cd = 1.65
			_attack_recover = 1.25
			_attack_hit_done = false
			_play_creature_animation("Attack")
			AudioManager.play_sfx("sword_swing", 0.12, 1.0)
	elif _attack_recover > 0.0:
		_attack_recover -= delta
		if not _attack_hit_done and _attack_recover < 0.78:
			_attack_hit_done = true
			if dist <= ATTACK_RANGE + 0.65 and _player.has_method("take_damage"):
				_player.take_damage(22.0)
	elif dist <= ATTACK_RANGE and _swing_cd <= 0.0:
		_windup = 0.55
		_play_creature_animation("Melee_Hold")
		if _core_mat:
			_core_mat.emission_energy_multiplier = 5.5
	elif dist > ATTACK_RANGE * 0.85:
		_play_creature_animation("Walk")
		velocity.x = move_toward(velocity.x, dir.x * MOVE_SPEED, 14.0 * delta)
		velocity.z = move_toward(velocity.z, dir.z * MOVE_SPEED, 14.0 * delta)
		_visuals.position.y = absf(sin(Time.get_ticks_msec() * 0.007)) * 0.08
	else:
		_play_creature_animation("Idle")
		velocity.x = move_toward(velocity.x, 0.0, 12.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 12.0 * delta)

	move_and_slide()

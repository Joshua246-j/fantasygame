extends CharacterBody3D
class_name PlayerController

## Kael of Lumenwood — Native Third-Person RPG Hero Controller
## Drives CharacterBody3D movement, jumping, sprinting, dodging, sword combos, blocking,
## river wading/swimming detection, and TrailKnight.glb skeletal animations + weapon sockets.

signal vitals_changed(hp: float, max_hp: float, stamina: float, max_stamina: float)
signal interact_prompt_changed(text_str: String)
signal enemy_hit_landed(damage: float)

const WALK_SPEED := 3.8
const JOG_SPEED := 6.2
const SPRINT_SPEED := 9.0
const SWIM_SPEED := 3.2
const JUMP_VELOCITY := 6.6
const GRAVITY := 18.0

@export var max_hp: float = 100.0
@export var max_stamina: float = 100.0
@export var water_enabled: bool = true

var hp: float = 100.0
var stamina: float = 100.0
var camera_rig: CameraRig
var world_ref: Node

var _model_root: Node3D
var _skeleton: Skeleton3D
var _anim: AnimationPlayer
var _sword_trail: MeshInstance3D
var _sword_hitbox: Area3D

var _sword: Node3D
var _grip_socket: BoneAttachment3D
var _hip_socket: BoneAttachment3D
var _sword_drawn := true
var _draw_timer := 0.0
var _draw_transferred := false
var _guard_pose: SkeletonModifier3D
var _shield: Node3D
var _arm_socket: BoneAttachment3D
var _back_socket: BoneAttachment3D
var _shield_drawn := false

var _cur_anim: String = ""
var _attack_timer: float = 0.0
var _attack_hit_done: bool = false
var _dodge_timer: float = 0.0
var _dodge_dir: Vector3 = Vector3.ZERO
var _hit_stun: float = 0.0
var _step_accum: float = 0.0
var _is_blocking: bool = false
var _safe_pos: Vector3 = Vector3(0.0, 2.0, 12.0)
var _nearby_interactable: Node = null


func _ready() -> void:
	collision_layer = 2 # Player layer
	collision_mask = 1 # World terrain + solids + repaired bridge
	floor_snap_length = 0.36
	floor_max_angle = deg_to_rad(46.0)
	floor_block_on_wall = true
	safe_margin = 0.04
	_build_collider()
	_build_hero_visuals()
	emit_signal("vitals_changed", hp, max_hp, stamina, max_stamina)


func _build_collider() -> void:
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.36
	cap.height = 1.72
	cs.shape = cap
	cs.position = Vector3(0.0, 0.86, 0.0)
	add_child(cs)


func _build_hero_visuals() -> void:
	var packed := load("res://assets/characters/TrailKnight.glb") as PackedScene
	if not packed:
		push_error("Missing TrailKnight.glb")
		return
	var hero_inst := packed.instantiate() as Node3D
	# UAL/Daniel exported +Z front from glTF; wrap inside -Z forward pivot so movement & over-shoulder camera align naturally!
	_model_root = Node3D.new()
	_model_root.name = "HeroModel"
	hero_inst.rotation.y = PI
	_model_root.add_child(hero_inst)
	add_child(_model_root)

	_skeleton = _find_node(hero_inst, "Skeleton3D") as Skeleton3D
	_anim = _find_node(hero_inst, "AnimationPlayer") as AnimationPlayer
	_configure_loop_flags()
	_attach_weapons_and_trail()
	_play_anim("Idle", 0.05)


func _find_node(root: Node, type_name: String) -> Node:
	if root.get_class() == type_name:
		return root
	for ch in root.get_children():
		var found := _find_node(ch, type_name)
		if found:
			return found
	return null


func _configure_loop_flags() -> void:
	if not _anim:
		return
	var loop_names := {
		"Idle": true, "Walk": true, "Jog_Fwd": true, "Sprint": true,
		"Jump": true, "Swim_Idle": true, "Swim_Fwd": true,
		"Crouch_Idle": true, "Crouch_Fwd": true, "Sword_Idle": true, "Spell_Simple_Idle": true,
	}
	for aname in _anim.get_animation_list():
		if aname.ends_with("_Loop") or loop_names.has(aname):
			var a := _anim.get_animation(aname)
			if a:
				a.loop_mode = Animation.LOOP_LINEAR


func _attach_weapons_and_trail() -> void:
	if not _skeleton:
		return
	_guard_pose = preload("res://scripts/player/ShieldGuard.gd").new()
	_guard_pose.influence = 0.0
	_skeleton.add_child(_guard_pose)
	# Right-Hand Medieval Longsword Socket
	var sock_r := BoneAttachment3D.new()
	sock_r.name = "SwordSocketR"
	sock_r.bone_name = "DEF-hand.R"
	_skeleton.add_child(sock_r)

	var sw_ps := load("res://assets/equipment/hero_longsword.glb") as PackedScene
	if sw_ps:
		var sw := sw_ps.instantiate() as Node3D
		_sword = sw
		_grip_socket = sock_r
		_hip_socket = BoneAttachment3D.new()
		_hip_socket.bone_name = "DEF-spine.001"
		_skeleton.add_child(_hip_socket)
		# PolyHaven antique_estoc: grip at origin, blade +Y (1.49m base -> 1.07m scaled). Fits inside right gauntlet palm pointing forward-down.
		sw.position = Vector3(-0.010, 0.068, -0.022)
		sw.rotation_degrees = Vector3(84.0, 14.0, 12.0)
		sw.scale = Vector3.ONE * 0.72
		sock_r.add_child(sw)

	# Sword Swing Trail Ribbon
	var trail_mat := ShaderMaterial.new()
	trail_mat.shader = load("res://shaders/effects/sword_trail.gdshader")
	_sword_trail = MeshInstance3D.new()
	var t_quad := QuadMesh.new()
	t_quad.size = Vector2(0.45, 1.05)
	_sword_trail.mesh = t_quad
	_sword_trail.position = Vector3(0.0, 0.58, -0.02)
	_sword_trail.rotation_degrees = Vector3(0.0, 90.0, 0.0)
	_sword_trail.material_override = trail_mat
	_sword_trail.visible = false
	sock_r.add_child(_sword_trail)

	# Left-Forearm Knight Heater Shield Socket
	var sock_l := BoneAttachment3D.new()
	sock_l.name = "ShieldSocketL"
	sock_l.bone_name = "DEF-forearm.L"
	_skeleton.add_child(sock_l)

	var sh_ps := load("res://assets/equipment/hero_shield.glb") as PackedScene
	if sh_ps:
		var sh := sh_ps.instantiate() as Node3D
		_shield = sh
		_arm_socket = sock_l
		_back_socket = BoneAttachment3D.new()
		_back_socket.name = "ShieldCarrySocket"
		_back_socket.bone_name = "DEF-spine.003"
		_skeleton.add_child(_back_socket)
		# PolyHaven kite_shield (1.39m base -> 0.78m scaled); mounted on outer left forearm with painted crest outward.
		sh.position = Vector3(-0.065, 0.12, 0.032)
		sh.rotation_degrees = Vector3(8.0, -88.0, 174.0)
		sh.scale = Vector3.ONE * 0.56
		sock_l.add_child(sh)
		_set_shield_drawn(false)

	# Forward Melee Hit Area
	_sword_hitbox = Area3D.new()
	_sword_hitbox.name = "MeleeHitArea"
	_sword_hitbox.collision_layer = 0
	_sword_hitbox.collision_mask = 4 # Enemy layer 4
	var hcs := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 1.85
	hcs.shape = sph
	hcs.position = Vector3(0.0, 1.1, -1.25)
	_sword_hitbox.add_child(hcs)
	_model_root.add_child(_sword_hitbox)


func _set_shield_drawn(drawn: bool) -> void:
	if not _shield:
		return
	_shield_drawn = drawn
	_guard_pose.set("shield", _shield if drawn else null)
	_shield.reparent(_arm_socket if drawn else _back_socket, false)
	_shield.visible = drawn
	_shield.position = Vector3(-0.065, 0.12, 0.032) if drawn else Vector3(0.0, -0.06, -0.20)
	_shield.rotation_degrees = Vector3(8, -88, 174) if drawn else Vector3(0, 180, 8)


func _play_anim(aname: String, blend: float = 0.14) -> void:
	if not _anim or _cur_anim == aname:
		return
	var resolved := aname
	var trimmed := aname.trim_suffix("_Loop")
	if not _anim.has_animation(resolved):
		if _anim.has_animation(trimmed):
			resolved = trimmed
		else:
			for candidate in _anim.get_animation_list():
				if candidate == trimmed + "_Loop":
					resolved = candidate
					break
	if not _anim.has_animation(resolved):
		for candidate in _anim.get_animation_list():
			if candidate == aname + ".001" or candidate == trimmed + "_Loop.001" or candidate == trimmed + ".001":
				resolved = candidate
				break
	if _anim.has_animation(resolved):
		_anim.play(resolved, blend)
		_cur_anim = aname


func take_damage(amount: float) -> void:
	if _dodge_timer > 0.05:
		return # Roll i-frames!
	var final_dmg := amount * (0.25 if _is_blocking else 1.0)
	hp = maxf(0.0, hp - final_dmg)
	if camera_rig:
		camera_rig.add_shake(0.18 if not _is_blocking else 0.06)
	AudioManager.play_sfx("sword_clash", 0.12, -2.0 if _is_blocking else 1.0)
	if not _is_blocking and hp > 0.0:
		_hit_stun = 0.25
		_play_anim("Hit_Chest", 0.06)
	if hp <= 0.0:
		hp = max_hp
		stamina = max_stamina
		global_position = _safe_pos
		velocity = Vector3.ZERO
		QuestManager.emit_signal("toast_requested", "You staggered back to the last safe trail camp.")
	emit_signal("vitals_changed", hp, max_hp, stamina, max_stamina)


func _physics_process(delta: float) -> void:
	if get_tree().paused:
		return

	if Input.is_action_just_pressed("quicksave"):
		SaveManager.save_world_state(self)

	_update_timers(delta)
	_check_interactables()

	if Input.is_action_just_pressed("interact") and is_instance_valid(_nearby_interactable):
		if _nearby_interactable.has_method("interact"):
			_nearby_interactable.interact(self)

	_handle_combat_inputs()
	if _guard_pose:
		_guard_pose.influence = move_toward(_guard_pose.influence, 1.0 if _is_blocking else 0.0, delta * 6.0)
	_handle_movement(delta)
	emit_signal("vitals_changed", hp, max_hp, stamina, max_stamina)


func _update_timers(delta: float) -> void:
	if _draw_timer > 0.0:
		_draw_timer = maxf(_draw_timer - delta, 0.0)
		if not _draw_transferred and _draw_timer <= 0.32:
			_draw_transferred = true
			_sword_drawn = not _sword_drawn
			_sword.reparent(_grip_socket if _sword_drawn else _hip_socket, false)
			_sword.position = Vector3(-0.010, 0.068, -0.022) if _sword_drawn else Vector3(0.19, 0.02, 0.02)
			_sword.rotation_degrees = Vector3(84, 14, 12) if _sword_drawn else Vector3(-148, 0, -8)
	if _hit_stun > 0.0:
		_hit_stun = maxf(0.0, _hit_stun - delta)
	if _dodge_timer > 0.0:
		_dodge_timer = maxf(0.0, _dodge_timer - delta)
	if _attack_timer > 0.0:
		_attack_timer = maxf(0.0, _attack_timer - delta)
		if _sword_trail:
			_sword_trail.visible = _attack_timer > 0.10 and _attack_timer < 0.42
		if not _attack_hit_done and _attack_timer < 0.34:
			_attack_hit_done = true
			_apply_melee_hits()
	elif _sword_trail:
		_sword_trail.visible = false

	# Stamina regeneration when not sprinting or swinging
	if not Input.is_action_pressed("sprint") and _attack_timer <= 0.0 and _dodge_timer <= 0.0:
		stamina = minf(max_stamina, stamina + delta * (14.0 if _is_blocking else 24.0))


func _handle_combat_inputs() -> void:
	if _draw_timer > 0.0:
		return
	if Input.is_action_just_pressed("toggle_sword") and _sword and not _is_blocking and _attack_timer <= 0.0 and _dodge_timer <= 0.0 and is_on_floor():
		_draw_timer = 0.68
		_draw_transferred = false
		_play_anim("Interact", 0.09)
		return
	_is_blocking = Input.is_action_pressed("block") and _attack_timer <= 0.0 and _dodge_timer <= 0.0
	if _is_blocking != _shield_drawn:
		_set_shield_drawn(_is_blocking)
	if Input.is_action_just_pressed("attack") and _sword_drawn and not _is_blocking and _attack_timer <= 0.0 and _dodge_timer <= 0.0 and stamina >= 16.0:
		stamina -= 16.0
		_attack_timer = 0.52
		_attack_hit_done = false
		_play_anim("Sword_Attack", 0.06)
		AudioManager.play_sfx("sword_swing", 0.10, -2.0)

	if Input.is_action_just_pressed("dodge") and _dodge_timer <= 0.0 and not _is_blocking and _attack_timer <= 0.0 and is_on_floor() and stamina >= 22.0:
		stamina -= 22.0
		_dodge_timer = 0.48
		_dodge_dir = -_model_root.global_transform.basis.z.normalized()
		_play_anim("Roll", 0.06)
		AudioManager.play_sfx("footstep", 0.12, -3.0)


func _apply_melee_hits() -> void:
	if not is_instance_valid(_sword_hitbox):
		return
	var hit_any := false
	for body in _sword_hitbox.get_overlapping_bodies():
		if body.has_method("apply_player_hit"):
			body.apply_player_hit(28.0, global_position)
			hit_any = true
	if hit_any:
		AudioManager.play_sfx("sword_clash", 0.10, 0.0)
		if camera_rig:
			camera_rig.add_shake(0.14)
		emit_signal("enemy_hit_landed", 28.0)


func _handle_movement(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= GRAVITY * delta

	var input_vec := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var cam_basis := camera_rig.get_yaw_basis() if camera_rig else Basis.IDENTITY
	var move_dir := cam_basis * Vector3(input_vec.x, 0.0, input_vec.y)

	var prev_ws: int = get_meta("_water_state", WaterBody.WaterState.DRY)
	var water_eval: Dictionary = WaterBody.evaluate_state(prev_ws, global_position, Vector3(velocity.x, 0.0, velocity.z)) if water_enabled else {
		"state": WaterBody.WaterState.DRY, "in_water": false, "immersion": 0.0,
		"swimming": false, "hazard": false, "hazard_push": Vector3.ZERO, "flow": Vector3.ZERO,
	}
	set_meta("_water_state", int(water_eval["state"]))
	set_meta("_water_eval", water_eval)
	var in_river: bool = water_enabled and (bool(water_eval["in_water"]) or WaterBody.is_within_channel(global_position))
	var immersion: float = float(water_eval["immersion"])
	var in_water: bool = bool(water_eval["in_water"])
	var swimming: bool = bool(water_eval["swimming"])
	if in_water:
		var push_v: Vector3 = water_eval["hazard_push"] if bool(water_eval["hazard"]) else (water_eval["flow"] if swimming else Vector3.ZERO)
		velocity.x += push_v.x * get_physics_process_delta_time() * 2.2
		velocity.z += push_v.z * get_physics_process_delta_time() * 2.2
	if in_water:
		# Shallow riverbed / plunge pool splash & gentle buoyancy above bed
		if swimming:
			velocity.y = move_toward(velocity.y, minf(2.0, immersion - 0.82), delta * 28.0)
		if global_position.y < -2.35:
			take_damage(15.0)
			return

	if _dodge_timer > 0.0:
		velocity.x = _dodge_dir.x * 9.8
		velocity.z = _dodge_dir.z * 9.8
	elif _draw_timer > 0.0 or _hit_stun > 0.0 or _attack_timer > 0.15:
		velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
	else:
		var sprinting := Input.is_action_pressed("sprint") and move_dir.length_squared() > 0.1 and stamina > 4.0 and not _is_blocking and not in_water
		if sprinting:
			stamina = maxf(0.0, stamina - delta * 18.0)
		var spd := SWIM_SPEED if swimming else (SPRINT_SPEED if sprinting else (WALK_SPEED if _is_blocking else JOG_SPEED))
		if is_on_floor() and not swimming:
			spd *= lerpf(1.0, 0.65, clampf(immersion / 0.82, 0.0, 1.0)) * clampf(get_floor_normal().y, 0.72, 1.0)
		velocity.x = move_toward(velocity.x, move_dir.x * spd, (14.0 if is_on_floor() else 6.0) * delta * 3.0)
		velocity.z = move_toward(velocity.z, move_dir.z * spd, (14.0 if is_on_floor() else 6.0) * delta * 3.0)

		if move_dir.length_squared() > 0.01:
			var target_yaw := atan2(-move_dir.x, -move_dir.z)
			_model_root.rotation.y = lerp_angle(_model_root.rotation.y, target_yaw, minf(1.0, delta * 12.0))

	if Input.is_action_just_pressed("jump") and is_on_floor() and _dodge_timer <= 0.0 and not in_water:
		velocity.y = JUMP_VELOCITY
		_play_anim("Jump_Start", 0.06)

	move_and_slide()

	if is_on_floor() and not in_water and global_position.y > 0.65:
		_safe_pos = global_position

	# State Animation Driver
	var horiz_spd := Vector2(get_real_velocity().x, get_real_velocity().z).length()
	if is_on_floor() and horiz_spd > 1.2 and _attack_timer <= 0.0 and _dodge_timer <= 0.0:
		_step_accum += horiz_spd * delta
		if _step_accum > 2.4:
			_step_accum = 0.0
			AudioManager.play_sfx("water_splash" if in_water else "footstep", 0.15, -9.0)

	if _draw_timer > 0.0 or _attack_timer > 0.0 or _dodge_timer > 0.0 or _hit_stun > 0.0:
		return
	if not is_on_floor() and not in_water:
		_play_anim("Jump", 0.10)
	elif swimming:
		_play_anim("Swim_Fwd" if horiz_spd > 0.8 else "Swim_Idle", 0.18)
	elif _is_blocking:
		_play_anim("Walk" if horiz_spd > 0.6 else "Sword_Idle", 0.12)
	elif horiz_spd > 7.4:
		_play_anim("Sprint", 0.12)
	elif horiz_spd > 2.2:
		_play_anim("Jog_Fwd", 0.12)
	elif horiz_spd > 0.35:
		_play_anim("Walk", 0.12)
	else:
		_play_anim("Idle", 0.16)


func _check_interactables() -> void:
	var best: Node = null
	var best_d := 3.4
	for node in get_tree().get_nodes_in_group("interactables"):
		if node is Node3D and node.visible:
			if node.has_method("can_interact") and not node.can_interact(self):
				continue
			var d := global_position.distance_to((node as Node3D).global_position)
			if d < best_d:
				best_d = d
				best = node
	_nearby_interactable = best
	if is_instance_valid(best) and best.has_method("get_prompt_text"):
		emit_signal("interact_prompt_changed", best.get_prompt_text())
	else:
		emit_signal("interact_prompt_changed", "")

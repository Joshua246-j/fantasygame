extends Area3D
class_name WaterBody

## Authoritative river & plunge-pool water system for Lumenwood.
## Single source of truth for surface elevation, channel boundaries, bathymetry depth,
## flow vector, immersion state transitions with hysteresis, and waterfall hazard pushback.

enum WaterState {
	DRY = 0,
	SHALLOW_WADING = 1,
	DEEP_WADING = 2,
	SURFACE_SWIMMING = 3,
	WATER_EXIT = 4,
	HAZARD = 5,
}

const SURFACE_LEVEL: float = -0.35
const MIN_Z: float = -39.5
const MAX_Z: float = 82.0

# Hysteresis thresholds (m of foot immersion below water surface)
const ENTER_WADE_DEPTH: float = 0.04
const EXIT_WADE_DEPTH: float = 0.015
const ENTER_DEEP_WADE_DEPTH: float = 0.58
const EXIT_DEEP_WADE_DEPTH: float = 0.48
const ENTER_SWIM_DEPTH: float = 1.18
const EXIT_SWIM_DEPTH: float = 0.96

const WATERFALL_PLUNGE_CENTER := Vector2(1.4, -34.2)
const WATERFALL_HAZARD_RADIUS: float = 2.85

@export var water_level: float = SURFACE_LEVEL


func _ready() -> void:
	name = "WaterBody"
	collision_layer = 0
	collision_mask = 0
	monitorable = false
	monitoring = false


static func is_within_channel(world_pos: Vector3) -> bool:
	if world_pos.z < MIN_Z or world_pos.z > MAX_Z:
		return false
	var rcx: float = WorldTerrain.river_center_x(world_pos.z)
	var rw: float = WorldTerrain.river_half_width(world_pos.z)
	return absf(world_pos.x - rcx) <= rw + 5.2


static func surface_height_at(world_pos: Vector3) -> float:
	# Subtle rise right inside the plunge pool boil zone
	var d_plunge: float = Vector2(world_pos.x - WATERFALL_PLUNGE_CENTER.x, world_pos.z - WATERFALL_PLUNGE_CENTER.y).length()
	var boil_lift: float = clampf(1.0 - d_plunge / 6.5, 0.0, 1.0) * 0.04
	return SURFACE_LEVEL + boil_lift


static func bed_height_at(world_pos: Vector3) -> float:
	return WorldTerrain.height_at(world_pos.x, world_pos.z)


static func water_depth_at(world_pos: Vector3) -> float:
	if not is_within_channel(world_pos):
		return 0.0
	var surf: float = surface_height_at(world_pos)
	var bed: float = bed_height_at(world_pos)
	return maxf(0.0, surf - bed)


static func immersion_at(feet_pos: Vector3) -> float:
	if not is_within_channel(feet_pos):
		return 0.0
	var bed: float = bed_height_at(feet_pos)
	var surf: float = surface_height_at(feet_pos)
	if bed >= surf - 0.01:
		return 0.0
	return maxf(0.0, surf - feet_pos.y)


static func flow_velocity_at(world_pos: Vector3) -> Vector3:
	if not is_within_channel(world_pos):
		return Vector3.ZERO
	var rcx: float = WorldTerrain.river_center_x(world_pos.z)
	var next_rcx: float = WorldTerrain.river_center_x(world_pos.z + 1.0)
	var tangent := Vector3(next_rcx - rcx, 0.0, 1.0).normalized()
	var d_plunge := Vector2(world_pos.x - WATERFALL_PLUNGE_CENTER.x, world_pos.z - WATERFALL_PLUNGE_CENTER.y)
	var speed: float = 1.15
	if d_plunge.length() < 6.5:
		# Strong radial push away from waterfall impact zone + downstream flow
		var push_dir := Vector3(d_plunge.x, 0.0, maxf(d_plunge.y, 0.2)).normalized()
		return push_dir * lerpf(3.2, 1.4, clampf(d_plunge.length() / 6.5, 0.0, 1.0))
	return tangent * speed


static func evaluate_state(prev_state: WaterState, feet_pos: Vector3, desired_move: Vector3 = Vector3.ZERO) -> Dictionary:
	var in_chan := is_within_channel(feet_pos)
	var surf := surface_height_at(feet_pos)
	var bed := bed_height_at(feet_pos)
	var col_depth := maxf(0.0, surf - bed) if in_chan else 0.0
	var imm := maxf(0.0, surf - feet_pos.y) if (in_chan and col_depth > 0.01) else 0.0

	var d_plunge := Vector2(feet_pos.x - WATERFALL_PLUNGE_CENTER.x, feet_pos.z - WATERFALL_PLUNGE_CENTER.y).length()
	var hazard_dir := Vector3.ZERO
	if in_chan and d_plunge < WATERFALL_HAZARD_RADIUS:
		hazard_dir = Vector3(feet_pos.x - WATERFALL_PLUNGE_CENTER.x, 0.0, maxf(feet_pos.z - WATERFALL_PLUNGE_CENTER.y, 0.35)).normalized()

	var next_state := prev_state
	if not in_chan or col_depth <= 0.01:
		next_state = WaterState.DRY
	elif d_plunge < WATERFALL_HAZARD_RADIUS and imm > 0.35:
		next_state = WaterState.HAZARD
	else:
		match prev_state:
			WaterState.DRY, WaterState.WATER_EXIT:
				if imm >= ENTER_SWIM_DEPTH:
					next_state = WaterState.SURFACE_SWIMMING
				elif imm >= ENTER_DEEP_WADE_DEPTH:
					next_state = WaterState.DEEP_WADING
				elif imm >= ENTER_WADE_DEPTH:
					next_state = WaterState.SHALLOW_WADING
				else:
					next_state = WaterState.DRY
			WaterState.SHALLOW_WADING:
				if imm >= ENTER_SWIM_DEPTH:
					next_state = WaterState.SURFACE_SWIMMING
				elif imm >= ENTER_DEEP_WADE_DEPTH:
					next_state = WaterState.DEEP_WADING
				elif imm < EXIT_WADE_DEPTH:
					next_state = WaterState.DRY
			WaterState.DEEP_WADING:
				if imm >= ENTER_SWIM_DEPTH:
					next_state = WaterState.SURFACE_SWIMMING
				elif imm < EXIT_DEEP_WADE_DEPTH:
					next_state = WaterState.SHALLOW_WADING if imm >= EXIT_WADE_DEPTH else WaterState.DRY
			WaterState.SURFACE_SWIMMING, WaterState.HAZARD:
				# Smooth shoreline exit when swimming toward shallow bank
				var ahead_pos := feet_pos + desired_move.normalized() * 0.75 if desired_move.length_squared() > 0.04 else feet_pos
				var ahead_depth := water_depth_at(ahead_pos)
				if imm < EXIT_SWIM_DEPTH:
					if desired_move.length_squared() > 0.04 and ahead_depth < 0.45:
						next_state = WaterState.WATER_EXIT
					else:
						next_state = WaterState.DEEP_WADING if imm >= EXIT_DEEP_WADE_DEPTH else WaterState.SHALLOW_WADING
				elif imm < EXIT_WADE_DEPTH:
					next_state = WaterState.DRY
				else:
					next_state = WaterState.SURFACE_SWIMMING

	var move_scale := 1.0
	match next_state:
		WaterState.SHALLOW_WADING:
			move_scale = 0.88
		WaterState.DEEP_WADING:
			move_scale = 0.66
		WaterState.SURFACE_SWIMMING:
			move_scale = 0.74
		WaterState.HAZARD:
			move_scale = 0.55
		WaterState.WATER_EXIT:
			move_scale = 0.85

	return {
		"state": next_state,
		"in_water": next_state != WaterState.DRY,
		"swimming": next_state == WaterState.SURFACE_SWIMMING or next_state == WaterState.HAZARD,
		"hazard": next_state == WaterState.HAZARD,
		"water_surface_y": surf,
		"bed_y": bed,
		"column_depth": col_depth,
		"immersion": imm,
		"flow": flow_velocity_at(feet_pos),
		"hazard_push": hazard_dir * 4.2,
		"move_scale": move_scale,
		"target_swim_y": surf - 1.26,
	}

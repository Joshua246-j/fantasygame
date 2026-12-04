extends Node3D
class_name WorldInteractable

## Interactive World Objects: TimberPickup, ElderMentor, BridgeRepairAnchor, LoreTablet, SanctuaryBeacon.
## Uses subtle diegetic golden/azure wisp glints rather than distracting debug spheres.

enum Kind { TIMBER = 0, ELDER = 1, BRIDGE_ANCHOR = 2, LORE_TABLET = 3, SANCTUARY_BEACON = 4 }

@export var kind: int = Kind.TIMBER
@export var item_id: String = ""
@export var lore_summary: String = ""

var _glint_mesh: MeshInstance3D
var _bob_phase: float = 0.0


func _ready() -> void:
	add_to_group("interactables")
	_bob_phase = randf() * TAU
	_build_subtle_glint()


func _build_subtle_glint() -> void:
	# Elder NPC does not need a floating orb above his head; prompt appears on approach!
	if kind == Kind.ELDER:
		return
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.95, 0.80, 0.42, 0.72) if kind != Kind.LORE_TABLET else Color(0.36, 0.85, 0.92, 0.72)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.78, 0.35) if kind != Kind.LORE_TABLET else Color(0.35, 0.85, 0.92)
	mat.emission_energy_multiplier = 1.6

	_glint_mesh = MeshInstance3D.new()
	var tm := SphereMesh.new()
	tm.radius = 0.045
	tm.height = 0.09
	_glint_mesh.mesh = tm
	_glint_mesh.position = Vector3(0.0, 0.52, 0.0)
	_glint_mesh.material_override = mat
	add_child(_glint_mesh)


func _process(delta: float) -> void:
	_bob_phase += delta * 2.4
	if is_instance_valid(_glint_mesh) and _glint_mesh.visible:
		_glint_mesh.position.y = 0.52 + sin(_bob_phase) * 0.08


func can_interact(_player: Node) -> bool:
	match kind:
		Kind.TIMBER:
			return not QuestManager.collected_pickup_ids.has(item_id)
		Kind.BRIDGE_ANCHOR:
			return not QuestManager.bridge_repaired
		Kind.SANCTUARY_BEACON:
			return not QuestManager.sanctuary_restored
		_:
			return true


func get_prompt_text() -> String:
	match kind:
		Kind.TIMBER:
			return "[E] Gather Timber Bundle (%d/%d)" % [QuestManager.timber_collected, QuestManager.REQUIRED_TIMBER]
		Kind.ELDER:
			return "[E] Speak with Elder Rowan"
		Kind.BRIDGE_ANCHOR:
			if QuestManager.timber_collected >= QuestManager.REQUIRED_TIMBER:
				return "[E] Rebuild Broken Stone Arch Bridge"
			return "Need %d / %d Timber Bundles to Repair Bridge" % [QuestManager.timber_collected, QuestManager.REQUIRED_TIMBER]
		Kind.LORE_TABLET:
			return "[E] Read Ancient Valley Inscription"
		Kind.SANCTUARY_BEACON:
			if QuestManager.guardian_defeated:
				return "[E] Kindle the Eternal Sanctuary Beacon"
			return "Defeat the Ruin Sentinel Guardian first"
		_:
			return "[E] Interact"


func interact(_player: Node) -> void:
	match kind:
		Kind.TIMBER:
			if QuestManager.collect_timber(item_id):
				AudioManager.play_sfx("footstep", 0.12, -2.0)
				visible = false
		Kind.ELDER:
			QuestManager.talk_to_elder()
		Kind.BRIDGE_ANCHOR:
			if QuestManager.attempt_repair_bridge():
				AudioManager.play_sfx("sword_clash", 0.10, -2.0)
		Kind.LORE_TABLET:
			QuestManager.record_lore(item_id, lore_summary)
		Kind.SANCTUARY_BEACON:
			if QuestManager.restore_sanctuary():
				AudioManager.play_sfx("sword_clash", 0.05, 0.0)
				if is_instance_valid(_glint_mesh):
					_glint_mesh.visible = false

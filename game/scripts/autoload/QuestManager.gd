extends Node

## Manages Lumenwood's connected action-adventure quest chain, timber gathering,
## bridge reconstruction, guardian encounter, and sanctuary beacon restoration.

signal quest_updated(stage: int, title: String, objective: String)
signal toast_requested(message: String)
signal bridge_repaired_event
signal guardian_defeated_event
signal sanctuary_restored_event

enum Stage {
	TALK_ELDER = 0,
	GATHER_TIMBER = 1,
	REPAIR_BRIDGE = 2,
	DEFEAT_GUARDIAN = 3,
	KINDLE_SANCTUARY = 4,
	VICTORY = 5,
}

const REQUIRED_TIMBER := 5

var stage: int = Stage.TALK_ELDER
var timber_collected: int = 0
var collected_pickup_ids: Array[String] = []
var lore_found_ids: Array[String] = []
var bridge_repaired: bool = false
var guardian_defeated: bool = false
var sanctuary_restored: bool = false


func reset_quests() -> void:
	stage = Stage.TALK_ELDER
	timber_collected = 0
	collected_pickup_ids.clear()
	lore_found_ids.clear()
	bridge_repaired = false
	guardian_defeated = false
	sanctuary_restored = false
	_emit_current()


func talk_to_elder() -> void:
	if stage == Stage.TALK_ELDER:
		stage = Stage.GATHER_TIMBER
		emit_signal("toast_requested", "Elder Rowan: The river took the old span at dawn. Five heartwood bundles can bind the arch again. Follow the water east, Kael; the valley still remembers who broke it.")
		_emit_current()
	elif stage == Stage.GATHER_TIMBER:
		emit_signal("toast_requested", "Elder Rowan: %d of %d bundles. Search the watchfire trail and the river clearings; leave the living trees standing." % [timber_collected, REQUIRED_TIMBER])
	elif stage == Stage.REPAIR_BRIDGE:
		emit_signal("toast_requested", "Elder Rowan: The bridge was raised by both banks. Set the heartwood at the western abutment and the old stones will hold.")
	elif stage == Stage.DEFEAT_GUARDIAN:
		emit_signal("toast_requested", "Elder Rowan: That sentinel once guarded the Beacon. The oath has outlived its keepers. Cross the bridge and lay the restless watch to peace.")
	elif stage == Stage.KINDLE_SANCTUARY:
		emit_signal("toast_requested", "Elder Rowan: The guardian's watch is ended. Climb to the rotunda and kindle the Beacon; its light will carry home across the river.")
	else:
		emit_signal("toast_requested", "Elder Rowan: Look to the river, Kael. The light has found both banks again.")


func collect_timber(pickup_id: String) -> bool:
	if collected_pickup_ids.has(pickup_id):
		return false
	collected_pickup_ids.append(pickup_id)
	timber_collected = mini(REQUIRED_TIMBER, timber_collected + 1)
	if stage < Stage.GATHER_TIMBER:
		stage = Stage.GATHER_TIMBER
	if timber_collected >= REQUIRED_TIMBER and stage == Stage.GATHER_TIMBER:
		stage = Stage.REPAIR_BRIDGE
		emit_signal("toast_requested", "The heartwood is ready. Return to the western abutment and restore the crossing.")
	else:
		emit_signal("toast_requested", "Timber Gathered (%d / %d)" % [timber_collected, REQUIRED_TIMBER])
	_emit_current()
	return true


func attempt_repair_bridge() -> bool:
	if bridge_repaired:
		return false
	if timber_collected < REQUIRED_TIMBER:
		emit_signal("toast_requested", "Need %d / %d Timber Bundles to rebuild the broken bridge!" % [timber_collected, REQUIRED_TIMBER])
		return false
	bridge_repaired = true
	if stage < Stage.DEFEAT_GUARDIAN:
		stage = Stage.DEFEAT_GUARDIAN
	emit_signal("bridge_repaired_event")
	emit_signal("toast_requested", "The arch locks into place. For the first time since dawn, the valley has a road east. Cross into the ruined watch-court.")
	_emit_current()
	return true


func on_guardian_defeated() -> void:
	if guardian_defeated:
		return
	guardian_defeated = true
	if stage < Stage.KINDLE_SANCTUARY:
		stage = Stage.KINDLE_SANCTUARY
	emit_signal("guardian_defeated_event")
	emit_signal("toast_requested", "The sentinel lowers its weapon. The oath is fulfilled. Climb the sanctuary steps and kindle the Beacon.")
	_emit_current()


func restore_sanctuary() -> bool:
	if sanctuary_restored:
		return false
	if not guardian_defeated:
		emit_signal("toast_requested", "Defeat the Ruin Guardian guarding the courtyard before awakening the Sanctuary Beacon!")
		return false
	sanctuary_restored = true
	stage = Stage.VICTORY
	emit_signal("sanctuary_restored_event")
	emit_signal("toast_requested", "The Beacon answers across the river. The eastern ruins glow, and the trail back to camp is open beneath a kinder sky.")
	_emit_current()
	return true


func record_lore(lore_id: String, summary: String) -> bool:
	if lore_found_ids.has(lore_id):
		emit_signal("toast_requested", summary)
		return false
	lore_found_ids.append(lore_id)
	emit_signal("toast_requested", "Lore Discovered: " + summary)
	return true


func get_stage_title() -> String:
	match stage:
		Stage.TALK_ELDER:
			return "Prologue: The River Takes the Road"
		Stage.GATHER_TIMBER:
			return "Act I: Heartwood and Stone"
		Stage.REPAIR_BRIDGE:
			return "Act I: The Crossing Restored"
		Stage.DEFEAT_GUARDIAN:
			return "Act II: The Oath Beyond the River"
		Stage.KINDLE_SANCTUARY:
			return "Act III: The Beacon's Return"
		_:
			return "Epilogue: Light on Both Banks"


func get_objective_text() -> String:
	match stage:
		Stage.TALK_ELDER:
			return "Hear Rowan's account at the Watchfire Camp [E]"
		Stage.GATHER_TIMBER:
			return "Find heartwood bundles along the river trail (%d / %d)" % [timber_collected, REQUIRED_TIMBER]
		Stage.REPAIR_BRIDGE:
			return "Set the heartwood at the western abutment [E]"
		Stage.DEFEAT_GUARDIAN:
			return "Cross the restored arch and end the sentinel's oath"
		Stage.KINDLE_SANCTUARY:
			return "Climb the rotunda and kindle the Beacon [E]"
		_:
			return "The river road is open. Explore the valley (%d inscriptions found)" % lore_found_ids.size()


func _emit_current() -> void:
	emit_signal("quest_updated", stage, get_stage_title(), get_objective_text())


func to_dict() -> Dictionary:
	return {
		"stage": stage,
		"timber_collected": timber_collected,
		"collected_pickup_ids": collected_pickup_ids,
		"lore_found_ids": lore_found_ids,
		"bridge_repaired": bridge_repaired,
		"guardian_defeated": guardian_defeated,
		"sanctuary_restored": sanctuary_restored,
	}


func from_dict(data: Dictionary) -> void:
	stage = int(data.get("stage", Stage.TALK_ELDER))
	timber_collected = int(data.get("timber_collected", 0))
	collected_pickup_ids.clear()
	for id_val in data.get("collected_pickup_ids", []):
		collected_pickup_ids.append(str(id_val))
	lore_found_ids.clear()
	for id_val in data.get("lore_found_ids", []):
		lore_found_ids.append(str(id_val))
	bridge_repaired = bool(data.get("bridge_repaired", false))
	guardian_defeated = bool(data.get("guardian_defeated", false))
	sanctuary_restored = bool(data.get("sanctuary_restored", false))
	_emit_current()

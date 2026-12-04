extends Node

## Serializes hero state, inventory/quest progress, health/stamina, and world state offline to user://savegame.json.

const SAVE_PATH := "user://savegame.json"

var pending_load_data: Dictionary = {}


func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func save_world_state(player: Node3D) -> bool:
	if not is_instance_valid(player):
		return false
	var payload := {
		"version": 1,
		"timestamp": Time.get_datetime_string_from_system(),
		"player": {
			"pos": [player.global_position.x, player.global_position.y, player.global_position.z],
			"rot_y": player.rotation.y,
			"hp": player.get("hp") if player.get("hp") != null else 100.0,
			"stamina": player.get("stamina") if player.get("stamina") != null else 100.0,
		},
		"quests": QuestManager.to_dict(),
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if not f:
		return false
	f.store_string(JSON.stringify(payload, "  "))
	f.close()
	QuestManager.emit_signal("toast_requested", "Progress Saved to Disk")
	return true


func load_save_file() -> Dictionary:
	if not has_save():
		return {}
	var txt := FileAccess.get_file_as_string(SAVE_PATH)
	var parsed: Variant = JSON.parse_string(txt)
	if typeof(parsed) == TYPE_DICTIONARY:
		return parsed as Dictionary
	return {}


func prepare_continue_game() -> bool:
	var data := load_save_file()
	if data.is_empty():
		return false
	pending_load_data = data
	if data.has("quests") and typeof(data["quests"]) == TYPE_DICTIONARY:
		QuestManager.from_dict(data["quests"])
	return true


func clear_pending_load() -> void:
	pending_load_data.clear()


func delete_save() -> void:
	if has_save():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	pending_load_data.clear()

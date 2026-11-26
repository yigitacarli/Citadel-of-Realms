extends Node

const SAVE_PATH := "user://save.json"
const SAVE_VERSION: int = 1


func _ready() -> void:
	load_game()


func save_game() -> bool:
	var payload: Dictionary = {
		"version": SAVE_VERSION,
		"state": GameState.to_save_dict(),
	}
	var json_text: String = JSON.stringify(payload, "\t")
	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("SaveManager: failed to open %s for writing" % SAVE_PATH)
		return false
	file.store_string(json_text)
	file.close()
	return true


func load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var text: String = FileAccess.get_file_as_string(SAVE_PATH)
	var json := JSON.new()
	if json.parse(text) != OK or not (json.data is Dictionary):
		push_warning("SaveManager: corrupt save file at %s, ignoring" % SAVE_PATH)
		return false
	var root: Dictionary = json.data as Dictionary
	var state_dict: Variant = root.get("state", {})
	if state_dict is Dictionary:
		GameState.load_from_dict(state_dict as Dictionary)
		return true
	return false


func delete_save() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	GameState.reset_all()

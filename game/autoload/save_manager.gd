extends Node

const SAVE_PATH := "user://save.json"
const SAVE_VERSION: int = 3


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
	var version: int = int(root.get("version", 1))
	var state_dict: Variant = root.get("state", {})
	if state_dict is Dictionary:
		var migrated: Dictionary = _migrate_state(state_dict as Dictionary, version)
		GameState.load_from_dict(migrated)
		if version < SAVE_VERSION:
			save_game()
		return true
	return false


func delete_save() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	GameState.reset_all()


func _migrate_state(state: Dictionary, from_version: int) -> Dictionary:
	var s: Dictionary = state.duplicate(true)
	if from_version < 2:
		if not s.has("owned_weapons"):
			s["owned_weapons"] = {"hunter_bow": {"level": 1, "tier": 1}}
			s["equipped_weapon"] = "hunter_bow"
		if not s.has("owned_turrets"):
			s["owned_turrets"] = {"arcane_turret": {"level": 1}}
			s["equipped_turrets"] = ["arcane_turret", "arcane_turret"]
		if not s.has("owned_walls"):
			s["owned_walls"] = ["stone_wall"]
			s["equipped_wall"] = "stone_wall"
		if not s.has("owned_moats"):
			s["owned_moats"] = ["lava_moat"]
			s["equipped_moat"] = "lava_moat"
		if not s.has("owned_skills"):
			s["owned_skills"] = {"lightning_strike": 1, "fire_rain": 1, "frost_nova": 1}
			s["equipped_skills"] = ["lightning_strike", "fire_rain", "frost_nova"]
		if not s.has("relics"):
			s["relics"] = {}
			s["equipped_relics"] = ["", "", "", ""]
		if not s.has("materials"):
			s["materials"] = {}
	if from_version < 3:
		if not s.has("endless_best_wave"):
			s["endless_best_wave"] = 0
		if not s.has("endless_high_scores"):
			s["endless_high_scores"] = []
		if not s.has("stats"):
			s["stats"] = {"total_kills": 0, "bosses_killed": 0, "spells_cast": 0}
		if not s.has("claimed_achievements"):
			s["claimed_achievements"] = []
	return s

extends Node

const ENEMIES_PATH := "res://data/enemies.json"
const STAGES_PATH := "res://data/stages.json"
const UPGRADES_PATH := "res://data/upgrades.json"
const SKILLS_PATH := "res://data/skills.json"

var _enemies: Dictionary = {}
var _stages: Dictionary = {}
var _upgrades: Dictionary = {}
var _upgrade_order: Array[String] = []
var _skills: Dictionary = {}
var _skill_order: Array[String] = []


func _ready() -> void:
	_load_enemies()
	_load_stages()
	_load_upgrades()
	_load_skills()


func has_enemy(id: String) -> bool:
	return _enemies.has(id)


func get_enemy(id: String) -> Dictionary:
	if not _enemies.has(id):
		push_warning("DataDB: unknown enemy id '%s'" % id)
		return {}
	return (_enemies[id] as Dictionary).duplicate(true)


func get_stage(stage_id: int) -> Dictionary:
	if not _stages.has(stage_id):
		push_warning("DataDB: unknown stage id %d" % stage_id)
		return {}
	return (_stages[stage_id] as Dictionary).duplicate(true)


func get_stage_count() -> int:
	return _stages.size()


func get_upgrade(id: String) -> Dictionary:
	if not _upgrades.has(id):
		return {}
	return (_upgrades[id] as Dictionary).duplicate(true)


func get_all_upgrades() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for id in _upgrade_order:
		result.append((_upgrades[id] as Dictionary).duplicate(true))
	return result


func get_skill(id: String) -> Dictionary:
	if not _skills.has(id):
		return {}
	return (_skills[id] as Dictionary).duplicate(true)


func get_all_skills() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for id in _skill_order:
		result.append((_skills[id] as Dictionary).duplicate(true))
	return result


func _load_skills() -> void:
	_skills.clear()
	_skill_order.clear()
	if not FileAccess.file_exists(SKILLS_PATH):
		return
	var parsed: Variant = _read_json(SKILLS_PATH)
	if parsed is Array:
		for item in parsed:
			if item is Dictionary and item.has("id"):
				var sid: String = str(item["id"])
				_skills[sid] = item
				_skill_order.append(sid)


func _load_upgrades() -> void:
	_upgrades.clear()
	_upgrade_order.clear()
	if not FileAccess.file_exists(UPGRADES_PATH):
		return
	var parsed: Variant = _read_json(UPGRADES_PATH)
	if parsed is Array:
		for item in parsed:
			if item is Dictionary and item.has("id"):
				var uid: String = str(item["id"])
				_upgrades[uid] = item
				_upgrade_order.append(uid)


func _load_enemies() -> void:
	_enemies.clear()
	var parsed: Variant = _read_json(ENEMIES_PATH)
	if parsed is Array:
		for item in parsed:
			if item is Dictionary and item.has("id"):
				_enemies[str(item["id"])] = item


func _load_stages() -> void:
	_stages.clear()
	var parsed: Variant = _read_json(STAGES_PATH)
	if parsed is Array:
		for item in parsed:
			if item is Dictionary and item.has("id"):
				_stages[int(item["id"])] = item


func _read_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		push_error("DataDB: missing JSON file at %s" % path)
		return null
	var text: String = FileAccess.get_file_as_string(path)
	var json := JSON.new()
	var err: Error = json.parse(text)
	if err != OK:
		push_error("DataDB: JSON parse error in %s at line %d: %s" % [path, json.get_error_line(), json.get_error_message()])
		return null
	return json.data

extends Node

const ENEMIES_PATH := "res://data/enemies.json"
const STAGES_PATH := "res://data/stages.json"
const UPGRADES_PATH := "res://data/upgrades.json"
const SKILLS_PATH := "res://data/skills.json"
const REALMS_PATH := "res://data/realms.json"

var _enemies: Dictionary = {}
var _stages: Dictionary = {}
var _upgrades: Dictionary = {}
var _upgrade_order: Array[String] = []
var _skills: Dictionary = {}
var _skill_order: Array[String] = []
var _realms: Array[Dictionary] = []


func _ready() -> void:
	_load_enemies()
	_load_stages()
	_load_upgrades()
	_load_skills()
	_load_realms()


func has_enemy(id: String) -> bool:
	return _enemies.has(id)


func get_enemy(id: String) -> Dictionary:
	if not _enemies.has(id):
		push_warning("DataDB: unknown enemy id '%s'" % id)
		return {}
	return (_enemies[id] as Dictionary).duplicate(true)


func get_stage(stage_id: int) -> Dictionary:
	if _stages.has(stage_id):
		var st: Dictionary = (_stages[stage_id] as Dictionary).duplicate(true)
		var r: Dictionary = StageGenerator.get_realm_for_stage(stage_id, _realms)
		if not st.has("world_name"):
			st["world_name"] = str(r.get("name", "Karanlık Orman"))
		return st
	return StageGenerator.build_stage(stage_id, _realms)


func get_stage_count() -> int:
	return StageGenerator.MAX_SUPPORTED_STAGE


func get_all_realms() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for r in _realms:
		out.append(r.duplicate(true))
	return out


func get_realm_for_stage(stage_id: int) -> Dictionary:
	return StageGenerator.get_realm_for_stage(stage_id, _realms).duplicate(true)


func get_upgrade(id: String) -> Dictionary:
	if not _upgrades.has(id):
		return {}
	return (_upgrades[id] as Dictionary).duplicate(true)


func get_all_upgrades(category_filter: String = "") -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for id in _upgrade_order:
		var u: Dictionary = _upgrades[id] as Dictionary
		if category_filter.is_empty() or str(u.get("category", "")) == category_filter:
			result.append(u.duplicate(true))
	return result


func get_upgrade_cost(upg: Dictionary, current_level: int) -> int:
	var base_cost: float = float(upg.get("base_cost", 40.0))
	if upg.has("cost_step"):
		var step: float = float(upg.get("cost_step", 20.0))
		var tier_mult: float = float(upg.get("cost_tier_mult", 1.12))
		var tier: int = current_level / 5
		return maxi(1, int(round((base_cost + step * float(current_level)) * pow(tier_mult, float(tier)))))
	var growth: float = float(upg.get("cost_growth", 1.45))
	return maxi(1, int(round(base_cost * pow(growth, float(current_level)))))


func get_skill(id: String) -> Dictionary:
	if not _skills.has(id):
		return {}
	return (_skills[id] as Dictionary).duplicate(true)


func get_all_skills() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for id in _skill_order:
		result.append((_skills[id] as Dictionary).duplicate(true))
	return result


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


func _load_realms() -> void:
	_realms.clear()
	if not FileAccess.file_exists(REALMS_PATH):
		return
	var parsed: Variant = _read_json(REALMS_PATH)
	if parsed is Array:
		for item in parsed:
			if item is Dictionary and item.has("id"):
				_realms.append(item)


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

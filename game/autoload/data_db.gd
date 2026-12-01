extends Node

const ENEMIES_PATH := "res://data/enemies.json"
const STAGES_PATH := "res://data/stages.json"
const UPGRADES_PATH := "res://data/upgrades.json"
const SKILLS_PATH := "res://data/skills.json"
const REALMS_PATH := "res://data/realms.json"
const WEAPONS_PATH := "res://data/weapons.json"
const TURRETS_PATH := "res://data/turrets.json"
const FORTRESS_PATH := "res://data/fortress.json"
const RELICS_PATH := "res://data/relics.json"
const MATERIALS_PATH := "res://data/materials.json"
const SHOP_PATH := "res://data/shop.json"
const FORMATIONS_PATH := "res://data/formations.json"
const WAVE_CARDS_PATH := "res://data/wave_cards.json"
const ACHIEVEMENTS_PATH := "res://data/achievements.json"

var _enemies: Dictionary = {}
var _stages: Dictionary = {}
var _upgrades: Dictionary = {}
var _upgrade_order: Array[String] = []
var _skills: Dictionary = {}
var _skill_order: Array[String] = []
var _realms: Array[Dictionary] = []
var _weapons: Dictionary = {}
var _weapon_order: Array[String] = []
var _turrets: Dictionary = {}
var _turret_order: Array[String] = []
var _walls: Dictionary = {}
var _wall_order: Array[String] = []
var _moats: Dictionary = {}
var _moat_order: Array[String] = []
var _relics: Dictionary = {}
var _relic_order: Array[String] = []
var _materials: Dictionary = {}
var _material_order: Array[String] = []
var _chests: Dictionary = {}
var _chest_order: Array[String] = []
var _market: Dictionary = {}
var _market_order: Array[String] = []
var _formations: Dictionary = {}
var _formation_order: Array[String] = []
var _wave_cards: Dictionary = {}
var _wave_card_order: Array[String] = []
var _achievements: Dictionary = {}
var _achievement_order: Array[String] = []


func _ready() -> void:
	load_all()


func load_all() -> void:
	_load_enemies()
	_load_stages()
	_load_realms()
	_load_indexed_array(UPGRADES_PATH, _upgrades, _upgrade_order)
	_load_indexed_array(SKILLS_PATH, _skills, _skill_order)
	_load_indexed_array(WEAPONS_PATH, _weapons, _weapon_order)
	_load_indexed_array(TURRETS_PATH, _turrets, _turret_order)
	_load_indexed_array(RELICS_PATH, _relics, _relic_order)
	_load_indexed_array(MATERIALS_PATH, _materials, _material_order)
	_load_indexed_array(FORMATIONS_PATH, _formations, _formation_order)
	_load_indexed_array(WAVE_CARDS_PATH, _wave_cards, _wave_card_order)
	_load_indexed_array(ACHIEVEMENTS_PATH, _achievements, _achievement_order)
	_load_fortress()
	_load_shop()


func has_enemy(id: String) -> bool:
	return _enemies.has(id)


func get_enemy(id: String) -> Dictionary:
	return _get_copy(_enemies, id, "enemy")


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


func get_achievement(id: String) -> Dictionary:
	return _get_copy(_achievements, id)


func get_all_achievements() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id in _achievement_order:
		out.append((_achievements[id] as Dictionary).duplicate(true))
	return out


func get_realm_for_stage(stage_id: int) -> Dictionary:
	return StageGenerator.get_realm_for_stage(stage_id, _realms).duplicate(true)


func get_upgrade(id: String) -> Dictionary:
	return _get_copy(_upgrades, id)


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
	return _get_copy(_skills, id)


func get_all_skills() -> Array[Dictionary]:
	return _get_ordered_copies(_skills, _skill_order)


func get_weapon(id: String) -> Dictionary:
	return _get_copy(_weapons, id)


func get_all_weapons() -> Array[Dictionary]:
	return _get_ordered_copies(_weapons, _weapon_order)


func get_turret(id: String) -> Dictionary:
	return _get_copy(_turrets, id)


func get_all_turrets() -> Array[Dictionary]:
	return _get_ordered_copies(_turrets, _turret_order)


func get_wall(id: String) -> Dictionary:
	return _get_copy(_walls, id)


func get_all_walls() -> Array[Dictionary]:
	return _get_ordered_copies(_walls, _wall_order)


func get_moat(id: String) -> Dictionary:
	return _get_copy(_moats, id)


func get_all_moats() -> Array[Dictionary]:
	return _get_ordered_copies(_moats, _moat_order)


func get_relic(id: String) -> Dictionary:
	return _get_copy(_relics, id)


func get_all_relics() -> Array[Dictionary]:
	return _get_ordered_copies(_relics, _relic_order)


func get_material(id: String) -> Dictionary:
	return _get_copy(_materials, id)


func get_all_materials() -> Array[Dictionary]:
	return _get_ordered_copies(_materials, _material_order)


func get_essence_for_realm(realm_id: String) -> String:
	for id in _material_order:
		var m: Dictionary = _materials[id] as Dictionary
		if str(m.get("category", "")) == "essence" and str(m.get("realm", "")) == realm_id:
			return id
	return "essence_forest"


func get_chest(id: String) -> Dictionary:
	return _get_copy(_chests, id)


func get_all_chests() -> Array[Dictionary]:
	return _get_ordered_copies(_chests, _chest_order)


func get_market_item(id: String) -> Dictionary:
	return _get_copy(_market, id)


func get_all_market_items() -> Array[Dictionary]:
	return _get_ordered_copies(_market, _market_order)


func get_formation(id: String) -> Dictionary:
	return _get_copy(_formations, id)


func get_all_wave_cards() -> Array[Dictionary]:
	return _get_ordered_copies(_wave_cards, _wave_card_order)


func _get_copy(store: Dictionary, id: String, warn_kind: String = "") -> Dictionary:
	if not store.has(id):
		if not warn_kind.is_empty():
			push_warning("DataDB: unknown %s id '%s'" % [warn_kind, id])
		return {}
	return (store[id] as Dictionary).duplicate(true)


func _get_ordered_copies(store: Dictionary, order: Array[String]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id in order:
		out.append((store[id] as Dictionary).duplicate(true))
	return out


func _load_indexed_array(path: String, target: Dictionary, order: Array[String]) -> void:
	target.clear()
	order.clear()
	if not FileAccess.file_exists(path):
		return
	var parsed: Variant = _read_json(path)
	if parsed is Array:
		_index_array(parsed as Array, target, order)


func _index_array(arr: Array, target: Dictionary, order: Array[String]) -> void:
	for item in arr:
		if item is Dictionary and item.has("id"):
			var id: String = str(item["id"])
			target[id] = item
			order.append(id)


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


func _load_realms() -> void:
	_realms.clear()
	if not FileAccess.file_exists(REALMS_PATH):
		return
	var parsed: Variant = _read_json(REALMS_PATH)
	if parsed is Array:
		for item in parsed:
			if item is Dictionary and item.has("id"):
				_realms.append(item)


func _load_fortress() -> void:
	_walls.clear()
	_wall_order.clear()
	_moats.clear()
	_moat_order.clear()
	if not FileAccess.file_exists(FORTRESS_PATH):
		return
	var parsed: Variant = _read_json(FORTRESS_PATH)
	if parsed is Dictionary:
		var root: Dictionary = parsed as Dictionary
		if root.get("walls") is Array:
			_index_array(root["walls"] as Array, _walls, _wall_order)
		if root.get("moats") is Array:
			_index_array(root["moats"] as Array, _moats, _moat_order)


func _load_shop() -> void:
	_chests.clear()
	_chest_order.clear()
	_market.clear()
	_market_order.clear()
	if not FileAccess.file_exists(SHOP_PATH):
		return
	var parsed: Variant = _read_json(SHOP_PATH)
	if parsed is Dictionary:
		var root: Dictionary = parsed as Dictionary
		if root.get("chests") is Array:
			_index_array(root["chests"] as Array, _chests, _chest_order)
		if root.get("market") is Array:
			_index_array(root["market"] as Array, _market, _market_order)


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

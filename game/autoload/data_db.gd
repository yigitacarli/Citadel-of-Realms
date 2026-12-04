extends Node

const PATHS: Dictionary = {
	"enemies": "res://data/enemies.json",
	"stages": "res://data/stages.json",
	"upgrades": "res://data/upgrades.json",
	"skills": "res://data/skills.json",
	"realms": "res://data/realms.json",
	"weapons": "res://data/weapons.json",
	"turrets": "res://data/turrets.json",
	"fortress": "res://data/fortress.json",
	"trophies": "res://data/trophies.json",
	"unlocks": "res://data/unlocks.json",
	"stage_rhythm": "res://data/stage_rhythm.json",
	"stage_curve": "res://data/stage_curve.json",
	"encounters": "res://data/encounters.json",
	"cycles": "res://data/cycles.json",
	"bosses": "res://data/bosses.json",
	"wave_cards": "res://data/wave_cards.json",
	"achievements": "res://data/achievements.json",
}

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
var _wall_tiers: Array[Dictionary] = []
var _moats: Dictionary = {}
var _moat_order: Array[String] = []
var _trophies: Dictionary = {}
var _trophy_order: Array[String] = []
var _unlocks: Array[Dictionary] = []
var _stage_rhythm: Dictionary = {}
var _stage_curve: Dictionary = {}
var _encounters: Dictionary = {}
var _encounter_order: Array[String] = []
var _cycles: Array[Dictionary] = []
var _bosses: Dictionary = {}
var _boss_order: Array[String] = []
var _wave_cards: Dictionary = {}
var _wave_card_order: Array[String] = []
var _achievements: Dictionary = {}
var _achievement_order: Array[String] = []


func _ready() -> void:
	load_all()


func load_all() -> void:
	_load_id_dict(PATHS["enemies"], _enemies, false)
	_load_id_dict(PATHS["stages"], _stages, true)
	_load_array_store(PATHS["realms"], _realms)
	_load_indexed(PATHS["upgrades"], _upgrades, _upgrade_order)
	_load_indexed(PATHS["skills"], _skills, _skill_order)
	_load_indexed(PATHS["weapons"], _weapons, _weapon_order)
	_load_indexed(PATHS["turrets"], _turrets, _turret_order)
	_load_indexed(PATHS["trophies"], _trophies, _trophy_order)
	_load_indexed(PATHS["encounters"], _encounters, _encounter_order)
	_load_indexed(PATHS["bosses"], _bosses, _boss_order)
	_load_indexed(PATHS["wave_cards"], _wave_cards, _wave_card_order)
	_load_indexed(PATHS["achievements"], _achievements, _achievement_order)
	_load_fortress()
	_load_array_store(PATHS["unlocks"], _unlocks)
	_load_array_store(PATHS["cycles"], _cycles)
	_load_stage_rhythm()
	var curve: Variant = _read_json(PATHS["stage_curve"])
	_stage_curve = (curve as Dictionary) if curve is Dictionary else {}


func has_enemy(id: String) -> bool: return _enemies.has(id)
func get_enemy(id: String) -> Dictionary: return _get_copy(_enemies, id, "enemy")
func get_stage_count() -> int: return StageGenerator.MAX_SUPPORTED_STAGE
func get_all_realms() -> Array[Dictionary]: return _copy_arr(_realms)
func get_realm_for_stage(stage_id: int) -> Dictionary: return StageGenerator.get_realm_for_stage(stage_id, _realms).duplicate(true)
func get_upgrade(id: String) -> Dictionary: return _get_copy(_upgrades, id)
func get_skill(id: String) -> Dictionary: return _get_copy(_skills, id)
func get_all_skills() -> Array[Dictionary]: return _get_ordered(_skills, _skill_order)
func get_weapon(id: String) -> Dictionary: return _get_copy(_weapons, id)
func get_all_weapons() -> Array[Dictionary]: return _get_ordered(_weapons, _weapon_order)
func get_turret(id: String) -> Dictionary: return _get_copy(_turrets, id)
func get_all_turrets() -> Array[Dictionary]: return _get_ordered(_turrets, _turret_order)
func get_moat(id: String) -> Dictionary: return _get_copy(_moats, id)
func get_all_moats() -> Array[Dictionary]: return _get_ordered(_moats, _moat_order)
func get_trophy(id: String) -> Dictionary: return _get_copy(_trophies, id)
func get_all_trophies() -> Array[Dictionary]: return _get_ordered(_trophies, _trophy_order)
func get_encounter(id: String) -> Dictionary: return _get_copy(_encounters, id)
func get_all_encounters() -> Array[Dictionary]: return _get_ordered(_encounters, _encounter_order)
func get_boss(id: String) -> Dictionary: return _get_copy(_bosses, id)
func get_all_bosses() -> Array[Dictionary]: return _get_ordered(_bosses, _boss_order)
func get_all_unlocks() -> Array[Dictionary]: return _copy_arr(_unlocks)
func get_all_cycles() -> Array[Dictionary]: return _copy_arr(_cycles)
func get_stage_curve() -> Dictionary: return _stage_curve.duplicate(true)
func get_wall_tiers() -> Array[Dictionary]: return _copy_arr(_wall_tiers)
func get_all_wave_cards() -> Array[Dictionary]: return _get_ordered(_wave_cards, _wave_card_order)
func get_achievement(id: String) -> Dictionary: return _get_copy(_achievements, id)
func get_all_achievements() -> Array[Dictionary]: return _get_ordered(_achievements, _achievement_order)


func get_all_enemy_ids() -> Array[String]:
	var out: Array[String] = []
	for k in _enemies.keys():
		out.append(str(k))
	return out


func get_stage(stage_id: int) -> Dictionary:
	if _stages.has(stage_id):
		var st: Dictionary = (_stages[stage_id] as Dictionary).duplicate(true)
		var r: Dictionary = StageGenerator.get_realm_for_stage(stage_id, _realms)
		if not st.has("world_name"):
			st["world_name"] = str(r.get("name", "Karanlık Orman"))
		return st
	return StageGenerator.build_stage(stage_id, _realms)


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
		var tier_mult: float = float(upg.get("cost_tier_mult", 1.10))
		return maxi(1, int(round((base_cost + step * float(current_level)) * pow(tier_mult, float(current_level / 5)))))
	return maxi(1, int(round(base_cost * pow(float(upg.get("cost_growth", 1.12)), float(current_level)))))


func get_item_price(item: Dictionary) -> Dictionary:
	if item.get("price") is Dictionary:
		var p: Dictionary = item["price"] as Dictionary
		return {"currency": str(p.get("currency", "gold")), "amount": int(p.get("amount", 0))}
	return {"currency": str(item.get("cost_currency", "gold")), "amount": int(item.get("cost_amount", 0))}


func get_trophy_for_boss(boss_id: String) -> Dictionary:
	for id in _trophy_order:
		var t: Dictionary = _trophies[id] as Dictionary
		if str(t.get("boss", "")) == boss_id:
			return t.duplicate(true)
	return {}


func get_boss_for_realm(realm_id: String) -> Dictionary:
	for id in _boss_order:
		var b: Dictionary = _bosses[id] as Dictionary
		if str(b.get("realm", "")) == realm_id:
			return b.duplicate(true)
	return {}


func get_unlock(id: String) -> Dictionary:
	for u in _unlocks:
		if str(u.get("id", "")) == id:
			return u.duplicate(true)
	return {}


func get_stage_rhythm(slot: int) -> Dictionary:
	var key: int = clampi(slot, 1, 10)
	return (_stage_rhythm[key] as Dictionary).duplicate(true) if _stage_rhythm.has(key) else {}


func get_all_stage_rhythm() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for slot in range(1, 11):
		if _stage_rhythm.has(slot):
			out.append((_stage_rhythm[slot] as Dictionary).duplicate(true))
	return out


func get_cycle(cycle_num: int) -> Dictionary:
	for c in _cycles:
		if int(c.get("cycle", 1)) == cycle_num:
			return c.duplicate(true)
	return _cycles[0].duplicate(true) if not _cycles.is_empty() else {}


func get_wall_tier_for_level(wall_hp_level: int) -> Dictionary:
	var best: Dictionary = {}
	for t in _wall_tiers:
		if wall_hp_level >= int(t.get("min_level", 0)):
			best = t
	return best.duplicate(true)


# Transitional adapters kept runnable until R3/R4 remove legacy hub/formation callers
func get_formation(id: String) -> Dictionary:
	if not _encounters.has(id):
		return {}
	var enc: Dictionary = _encounters[id] as Dictionary
	return {"id": id, "name": str(enc.get("name", id)), "units": (enc.get("legacy_units", []) as Array).duplicate(true)}


func get_wall(id: String) -> Dictionary:
	for t in _wall_tiers:
		if str(t.get("id", "")) == id:
			return t.duplicate(true)
	return _wall_tiers[0].duplicate(true) if not _wall_tiers.is_empty() else {}


func get_all_walls() -> Array[Dictionary]: return get_wall_tiers()
func get_relic(_id: String) -> Dictionary: return {}
func get_all_relics() -> Array[Dictionary]: return []
func get_material(_id: String) -> Dictionary: return {}
func get_all_materials() -> Array[Dictionary]: return []
func get_essence_for_realm(_realm_id: String) -> String: return ""
func get_chest(_id: String) -> Dictionary: return {}
func get_all_chests() -> Array[Dictionary]: return []
func get_market_item(_id: String) -> Dictionary: return {}
func get_all_market_items() -> Array[Dictionary]: return []


func _get_copy(store: Dictionary, id: String, warn_kind: String = "") -> Dictionary:
	if not store.has(id):
		if not warn_kind.is_empty():
			push_warning("DataDB: unknown %s id '%s'" % [warn_kind, id])
		return {}
	return (store[id] as Dictionary).duplicate(true)


func _get_ordered(store: Dictionary, order: Array[String]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id in order:
		out.append((store[id] as Dictionary).duplicate(true))
	return out


func _copy_arr(arr: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for d in arr:
		out.append(d.duplicate(true))
	return out


func _load_indexed(path: String, target: Dictionary, order: Array[String]) -> void:
	target.clear()
	order.clear()
	var parsed: Variant = _read_json(path)
	if parsed is Array:
		for item in (parsed as Array):
			if item is Dictionary and item.has("id"):
				var id: String = str(item["id"])
				target[id] = item
				order.append(id)


func _load_id_dict(path: String, target: Dictionary, int_key: bool) -> void:
	target.clear()
	var parsed: Variant = _read_json(path)
	if parsed is Array:
		for item in (parsed as Array):
			if item is Dictionary and item.has("id"):
				target[int(item["id"]) if int_key else str(item["id"])] = item


func _load_array_store(path: String, target: Array[Dictionary]) -> void:
	target.clear()
	var parsed: Variant = _read_json(path)
	if parsed is Array:
		for item in (parsed as Array):
			if item is Dictionary:
				target.append(item as Dictionary)


func _load_fortress() -> void:
	_wall_tiers.clear()
	_moats.clear()
	_moat_order.clear()
	var parsed: Variant = _read_json(PATHS["fortress"])
	if parsed is Dictionary:
		var root: Dictionary = parsed as Dictionary
		for t in (root.get("wall_tiers", []) as Array):
			if t is Dictionary:
				_wall_tiers.append(t as Dictionary)
		for m in (root.get("moats", []) as Array):
			if m is Dictionary and m.has("id"):
				var id: String = str(m["id"])
				_moats[id] = m
				_moat_order.append(id)


func _load_stage_rhythm() -> void:
	_stage_rhythm.clear()
	var parsed: Variant = _read_json(PATHS["stage_rhythm"])
	if parsed is Array:
		for item in (parsed as Array):
			if item is Dictionary and item.has("slot"):
				_stage_rhythm[int(item["slot"])] = item


func _read_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		push_error("DataDB: missing JSON file at %s" % path)
		return null
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK:
		push_error("DataDB: JSON parse error in %s at line %d: %s" % [path, json.get_error_line(), json.get_error_message()])
		return null
	return json.data

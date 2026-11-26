extends Node

signal currencies_changed(gold: int, gems: int)
signal upgrades_changed
signal progress_changed

var gold: int = 0
var gems: int = 0
var highest_unlocked_stage: int = 500 # DEV: all stages unlocked for playtesting
var current_stage: int = 1
var stage_stars: Dictionary = {}
var upgrade_levels: Dictionary = {}
var equipped_element: String = "none"


func add_currencies(add_gold: int, add_gems: int = 0) -> void:
	if add_gold <= 0 and add_gems <= 0:
		return
	gold = maxi(0, gold + add_gold)
	gems = maxi(0, gems + add_gems)
	currencies_changed.emit(gold, gems)


func can_afford(currency: String, amount: int) -> bool:
	if amount <= 0:
		return true
	if currency == "gems":
		return gems >= amount
	return gold >= amount


func spend_currency(currency: String, amount: int) -> bool:
	if not can_afford(currency, amount):
		return false
	if currency == "gems":
		gems -= amount
	else:
		gold -= amount
	currencies_changed.emit(gold, gems)
	return true


func get_upgrade_level(upgrade_id: String) -> int:
	return int(upgrade_levels.get(upgrade_id, 0))


func set_upgrade_level(upgrade_id: String, level: int) -> void:
	upgrade_levels[upgrade_id] = maxi(0, level)
	upgrades_changed.emit()


func get_upgrade_value(upgrade_id: String, fallback_base: float, fallback_growth: float) -> float:
	var lvl: int = get_upgrade_level(upgrade_id)
	var u: Dictionary = DataDB.get_upgrade(upgrade_id)
	if u.is_empty():
		return fallback_base + fallback_growth * float(lvl)
	var base_val: float = float(u.get("base_value", fallback_base))
	var growth_val: float = float(u.get("value_growth", fallback_growth))
	return base_val + growth_val * float(lvl)


func get_bow_damage() -> int:
	return maxi(1, int(round(get_upgrade_value("bow_damage", 12.0, 4.0))))


func get_fire_interval() -> float:
	var rate: float = maxf(1.0, get_upgrade_value("fire_rate", 3.8, 0.35))
	return clampf(1.0 / rate, 0.06, 0.6)


func get_arrow_count() -> int:
	return clampi(int(round(get_upgrade_value("multishot", 1.0, 1.0))), 1, 5)


func get_crit_chance() -> float:
	return clampf(get_upgrade_value("crit_chance", 5.0, 2.0) / 100.0, 0.0, 0.75)


func get_arrow_knockback() -> float:
	return maxf(0.0, get_upgrade_value("knockback", 18.0, 3.5))


func get_bonus_gold_mult() -> float:
	return 1.0 + maxf(0.0, get_upgrade_value("bonus_gold", 0.0, 10.0) / 100.0)


func get_wall_max_hp() -> int:
	return maxi(50, int(round(get_upgrade_value("wall_hp", 200.0, 65.0))))


func get_turret_slots() -> int:
	return clampi(int(round(get_upgrade_value("turret_slots", 0.0, 1.0))), 0, 2)


func get_turret_damage() -> int:
	return maxi(5, int(round(get_upgrade_value("turret_damage", 18.0, 6.0))))


func has_lava_moat() -> bool:
	return get_upgrade_level("lava_moat") > 0


func get_lava_dps() -> int:
	return maxi(4, int(round(get_upgrade_value("lava_damage", 10.0, 4.0))))


func get_max_mana() -> float:
	return maxf(40.0, get_upgrade_value("mana_max", 100.0, 25.0))


func get_mana_regen() -> float:
	return maxf(2.0, get_upgrade_value("mana_regen", 6.0, 1.5))


func get_spell_power_mult() -> float:
	return maxf(1.0, get_upgrade_value("spell_power", 100.0, 15.0) / 100.0)


func get_stage_stars(stage_id: int) -> int:
	return int(stage_stars.get(str(stage_id), 0))


func record_stage_victory(stage_id: int, stars: int, reward_gold: int, reward_gems: int) -> void:
	var key: String = str(stage_id)
	var prev_stars: int = int(stage_stars.get(key, 0))
	if stars > prev_stars:
		stage_stars[key] = clampi(stars, 1, 3)
	var max_stage: int = maxi(1, DataDB.get_stage_count())
	if stage_id >= highest_unlocked_stage and stage_id < max_stage:
		highest_unlocked_stage = stage_id + 1
	add_currencies(reward_gold, reward_gems)
	progress_changed.emit()


func to_save_dict() -> Dictionary:
	return {
		"gold": gold,
		"gems": gems,
		"highest_unlocked_stage": highest_unlocked_stage,
		"current_stage": current_stage,
		"stage_stars": stage_stars.duplicate(true),
		"upgrade_levels": upgrade_levels.duplicate(true),
		"equipped_element": equipped_element,
	}


func load_from_dict(data: Dictionary) -> void:
	gold = maxi(0, int(data.get("gold", 0)))
	gems = maxi(0, int(data.get("gems", 0)))
	highest_unlocked_stage = maxi(500, int(data.get("highest_unlocked_stage", 500))) # DEV: keep all 500 unlocked
	current_stage = maxi(1, int(data.get("current_stage", 1)))
	var raw_stars: Variant = data.get("stage_stars", {})
	stage_stars = (raw_stars as Dictionary).duplicate(true) if raw_stars is Dictionary else {}
	var raw_upg: Variant = data.get("upgrade_levels", {})
	upgrade_levels = (raw_upg as Dictionary).duplicate(true) if raw_upg is Dictionary else {}
	equipped_element = str(data.get("equipped_element", "none"))
	currencies_changed.emit(gold, gems)
	upgrades_changed.emit()
	progress_changed.emit()


func reset_all() -> void:
	gold = 0
	gems = 0
	highest_unlocked_stage = 1
	current_stage = 1
	stage_stars.clear()
	upgrade_levels.clear()
	equipped_element = "none"
	currencies_changed.emit(gold, gems)
	upgrades_changed.emit()
	progress_changed.emit()

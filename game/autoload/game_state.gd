extends Node

signal currencies_changed(gold: int, gems: int)
signal upgrades_changed
signal progress_changed
signal inventory_changed
signal loadout_changed

const INITIAL_UNLOCKED_STAGE: int = 1

var gold: int = 0
var gems: int = 0
var highest_unlocked_stage: int = INITIAL_UNLOCKED_STAGE
var max_cleared_stage: int = 0
var current_stage: int = INITIAL_UNLOCKED_STAGE
var stage_stars: Dictionary = {}
var upgrade_levels: Dictionary = {}
var equipped_element: String = "none"

# Equipment & loadouts (Save v3)
var owned_weapons: Dictionary = {"hunter_bow": {"level": 1}}
var equipped_weapon: String = "hunter_bow"
var owned_turrets: Dictionary = {"arcane_turret": {"level": 1}}
var equipped_turrets: Array[String] = ["arcane_turret", "arcane_turret"]
var owned_walls: Array[String] = ["stone_wall"]
var equipped_wall: String = "stone_wall"
var owned_moats: Dictionary = {"lava_moat": 1}
var equipped_moat: String = "lava_moat"
var owned_skills: Dictionary = {"lightning_strike": 1, "fire_rain": 1, "frost_nova": 1}
var equipped_skills: Array[String] = ["lightning_strike", "fire_rain", "frost_nova"]
var trophies: Array[String] = []
var seen_flags: Array[String] = []
var settings: Dictionary = {}
var relics: Dictionary = {}
var equipped_relics: Array[String] = ["", "", "", ""]
var materials: Dictionary = {}

# Endless Mode & offline Achievements (Save v3)
var is_endless_mode: bool = false
var endless_best_wave: int = 0
var endless_high_scores: Array[Dictionary] = []
var stats: Dictionary = {"total_kills": 0, "bosses_killed": 0, "spells_cast": 0}
var claimed_achievements: Array[String] = []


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


func add_material(material_id: String, amount: int) -> void:
	if material_id.is_empty() or amount <= 0:
		return
	materials[material_id] = int(materials.get(material_id, 0)) + amount
	inventory_changed.emit()


func consume_material(material_id: String, amount: int) -> bool:
	if amount <= 0:
		return true
	var cur: int = int(materials.get(material_id, 0))
	if cur < amount:
		return false
	materials[material_id] = cur - amount
	inventory_changed.emit()
	return true


func get_material_count(material_id: String) -> int:
	return int(materials.get(material_id, 0))


func add_relic_shards(relic_id: String, shards: int) -> void:
	if relic_id.is_empty() or shards <= 0:
		return
	var entry: Dictionary = relics.get(relic_id, {"stars": 0, "shards": 0}) as Dictionary
	var stars: int = int(entry.get("stars", 0))
	var cur_shards: int = int(entry.get("shards", 0)) + shards
	if stars == 0 and cur_shards >= 1:
		stars = 1
		cur_shards -= 1
	relics[relic_id] = {"stars": stars, "shards": cur_shards}
	inventory_changed.emit()


func apply_loot_bundle(loot: Dictionary) -> void:
	var mats: Variant = loot.get("materials", {})
	if mats is Dictionary:
		for mid in (mats as Dictionary).keys():
			add_material(str(mid), int(mats[mid]))
	var rels: Variant = loot.get("relic_shards", {})
	if rels is Dictionary:
		for rid in (rels as Dictionary).keys():
			add_relic_shards(str(rid), int(rels[rid]))


func get_moat_level(moat_id: String) -> int:
	return int(owned_moats.get(moat_id, 0))


func set_moat_level(moat_id: String, level: int) -> void:
	if moat_id.is_empty():
		return
	owned_moats[moat_id] = maxi(1, level)


func grant_trophy(trophy_id: String) -> bool:
	if trophy_id.is_empty() or (trophy_id in trophies):
		return false
	trophies.append(trophy_id)
	inventory_changed.emit()
	return true


func mark_seen(flag_id: String) -> void:
	if not flag_id.is_empty() and not (flag_id in seen_flags):
		seen_flags.append(flag_id)


func has_seen(flag_id: String) -> bool:
	return flag_id in seen_flags


func get_battle_bonuses() -> Dictionary:
	return LoadoutService.compute_battle_bonuses(self, DataDB)


func get_battle_loadout() -> Dictionary:
	return BattleLoadout.build(self, DataDB)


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
	var b: Dictionary = get_battle_bonuses()
	var base: float = get_upgrade_value("bow_damage", 12.0, 4.0) + float(b["weapon_dmg_flat"])
	var mult: float = 1.0 + float(b["bow_dmg_pct"]) + float(b["all_dmg_pct"])
	return maxi(1, int(round(base * mult)))


func get_fire_interval() -> float:
	var b: Dictionary = get_battle_bonuses()
	var rate: float = maxf(0.8, get_upgrade_value("fire_rate", 1.75, 0.22))
	rate *= float(b["weapon_fire_rate_mult"]) * (1.0 + float(b["fire_rate_pct"]))
	return clampf(1.0 / rate, 0.055, 0.85)


func get_arrow_count() -> int:
	return clampi(int(round(get_upgrade_value("multishot", 1.0, 1.0))), 1, 5)


func get_crit_chance() -> float:
	var b: Dictionary = get_battle_bonuses()
	var base: float = get_upgrade_value("crit_chance", 5.0, 2.0) / 100.0
	return clampf(base + float(b["weapon_crit_bonus"]) + float(b["crit_chance"]), 0.0, 0.85)


func get_arrow_knockback() -> float:
	var b: Dictionary = get_battle_bonuses()
	return maxf(0.0, get_upgrade_value("knockback", 8.0, 3.0) * (1.0 + float(b["knockback_pct"])))


func get_bonus_gold_mult() -> float:
	var b: Dictionary = get_battle_bonuses()
	return 1.0 + maxf(0.0, get_upgrade_value("bonus_gold", 0.0, 10.0) / 100.0) + float(b["gold_pct"])


func get_wall_max_hp() -> int:
	var b: Dictionary = get_battle_bonuses()
	return maxi(50, int(round(get_upgrade_value("wall_hp", 200.0, 65.0) * float(b["wall_hp_mult"]))))


func get_turret_slots() -> int:
	return clampi(maxi(UnlockService.get_unlocked_turret_slots(self, DataDB), int(round(get_upgrade_value("turret_slots", 0.0, 1.0)))), 0, 2)


func get_turret_damage() -> int:
	var b: Dictionary = get_battle_bonuses()
	var base: float = 18.0 + float(get_upgrade_level("bow_damage")) * 2.2
	return maxi(5, int(round(base * (1.0 + float(b["turret_dmg_pct"]) + float(b["all_dmg_pct"])))))


func has_lava_moat() -> bool:
	return UnlockService.is_moat_unlocked(self, DataDB) or get_upgrade_level("lava_moat") > 0


func get_lava_dps() -> int:
	var b: Dictionary = get_battle_bonuses()
	var moat_lvl: int = maxi(1, get_moat_level(equipped_moat))
	var moat_def: Dictionary = DataDB.get_moat(equipped_moat)
	var base_dps: float = float(moat_def.get("base_dps", 12.0)) * (1.0 + 0.10 * float(moat_lvl - 1))
	return maxi(4, int(round(base_dps * (1.0 + float(b["moat_dmg_pct"])))))


func get_max_mana() -> float:
	return maxf(40.0, get_upgrade_value("mana_max", 100.0, 25.0))


func get_mana_regen() -> float:
	var b: Dictionary = get_battle_bonuses()
	return maxf(2.0, get_upgrade_value("mana_regen", 6.0, 1.5) + float(b["mana_regen_flat"]))


func get_spell_power_mult() -> float:
	var b: Dictionary = get_battle_bonuses()
	return maxf(1.0, (get_upgrade_value("spell_power", 100.0, 15.0) / 100.0) * (1.0 + float(b["spell_pct"]) + float(b["all_dmg_pct"])))


func is_screen_shake_enabled() -> bool:
	return bool(settings.get("screen_shake", true))


func set_setting(key: String, value: Variant) -> void:
	settings[key] = value


func get_stage_stars(stage_id: int) -> int:
	return int(stage_stars.get(str(stage_id), 0))


func record_stage_victory(stage_id: int, stars: int, reward_gold: int, reward_gems: int) -> void:
	var key: String = str(stage_id)
	var prev_stars: int = int(stage_stars.get(key, 0))
	if stars > prev_stars:
		stage_stars[key] = clampi(stars, 1, 3)
	max_cleared_stage = maxi(max_cleared_stage, stage_id)
	if stage_id >= highest_unlocked_stage:
		highest_unlocked_stage = stage_id + 1
	add_currencies(reward_gold, reward_gems)
	progress_changed.emit()


func record_stat(stat_key: String, delta: int = 1) -> void:
	if stat_key.is_empty() or delta <= 0:
		return
	stats[stat_key] = int(stats.get(stat_key, 0)) + delta


func record_endless_run(waves_cleared: int, kills: int, earned_gold: int) -> bool:
	var is_new_best: bool = waves_cleared > endless_best_wave
	if is_new_best:
		endless_best_wave = waves_cleared
	var score: int = waves_cleared * 1000 + kills * 25 + earned_gold
	var entry: Dictionary = {
		"wave": waves_cleared,
		"kills": kills,
		"gold": earned_gold,
		"score": score,
		"date": Time.get_date_string_from_system(),
	}
	endless_high_scores.append(entry)
	endless_high_scores.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var wa: int = int(a.get("wave", 0))
		var wb: int = int(b.get("wave", 0))
		if wa != wb:
			return wa > wb
		return int(a.get("score", 0)) > int(b.get("score", 0))
	)
	if endless_high_scores.size() > 5:
		endless_high_scores.resize(5)
	progress_changed.emit()
	return is_new_best


func to_save_dict() -> Dictionary:
	return {
		"gold": gold,
		"gems": gems,
		"highest_unlocked_stage": highest_unlocked_stage,
		"max_cleared_stage": max_cleared_stage,
		"current_stage": current_stage,
		"stage_stars": stage_stars.duplicate(true),
		"upgrade_levels": upgrade_levels.duplicate(true),
		"equipped_element": equipped_element,
		"owned_weapons": owned_weapons.duplicate(true),
		"equipped_weapon": equipped_weapon,
		"owned_turrets": owned_turrets.duplicate(true),
		"equipped_turrets": equipped_turrets.duplicate(),
		"owned_moats": owned_moats.duplicate(true),
		"equipped_moat": equipped_moat,
		"owned_skills": owned_skills.duplicate(true),
		"equipped_skills": equipped_skills.duplicate(),
		"trophies": trophies.duplicate(),
		"seen_flags": seen_flags.duplicate(),
		"settings": settings.duplicate(true),
		"endless_best_wave": endless_best_wave,
		"endless_high_scores": endless_high_scores.duplicate(true),
		"stats": stats.duplicate(true),
		"claimed_achievements": claimed_achievements.duplicate(),
	}


func sanitize_unlocked_stage(raw_stage: int) -> int:
	return maxi(INITIAL_UNLOCKED_STAGE, raw_stage)


func dev_grant_test_pack() -> bool:
	if not OS.is_debug_build():
		return false
	add_currencies(50000, 200)
	return true


func dev_unlock_all_stages() -> bool:
	if not OS.is_debug_build():
		return false
	highest_unlocked_stage = maxi(INITIAL_UNLOCKED_STAGE, DataDB.get_stage_count())
	progress_changed.emit()
	return true


func dev_jump_to_stage(stage_id: int) -> bool:
	if not OS.is_debug_build():
		return false
	var target: int = sanitize_unlocked_stage(stage_id)
	highest_unlocked_stage = maxi(highest_unlocked_stage, target)
	current_stage = target
	progress_changed.emit()
	return true


func load_from_dict(data: Dictionary) -> void:
	gold = maxi(0, int(data.get("gold", 0)))
	gems = maxi(0, int(data.get("gems", 0)))
	highest_unlocked_stage = sanitize_unlocked_stage(int(data.get("highest_unlocked_stage", INITIAL_UNLOCKED_STAGE)))
	current_stage = clampi(int(data.get("current_stage", INITIAL_UNLOCKED_STAGE)), INITIAL_UNLOCKED_STAGE, highest_unlocked_stage)
	stage_stars = _dict_or_default(data.get("stage_stars"), {})
	max_cleared_stage = maxi(0, int(data.get("max_cleared_stage", 0)))
	for k in stage_stars.keys():
		if int(stage_stars[k]) > 0:
			max_cleared_stage = maxi(max_cleared_stage, int(str(k)))
	upgrade_levels = _dict_or_default(data.get("upgrade_levels"), {})
	equipped_element = str(data.get("equipped_element", "none"))
	owned_weapons = _dict_or_default(data.get("owned_weapons"), {"hunter_bow": {"level": 1}})
	if not owned_weapons.has("hunter_bow"):
		owned_weapons["hunter_bow"] = {"level": 1}
	equipped_weapon = str(data.get("equipped_weapon", "hunter_bow"))
	if not owned_weapons.has(equipped_weapon):
		equipped_weapon = "hunter_bow"
	owned_turrets = _dict_or_default(data.get("owned_turrets"), {"arcane_turret": {"level": 1}})
	if not owned_turrets.has("arcane_turret"):
		owned_turrets["arcane_turret"] = {"level": 1}
	equipped_turrets = _str_array_fixed(data.get("equipped_turrets"), ["arcane_turret", "arcane_turret"])
	owned_walls = _str_array_nonempty(data.get("owned_walls"), ["stone_wall"])
	equipped_wall = str(data.get("equipped_wall", "stone_wall"))
	owned_moats = _moats_dict(data.get("owned_moats"))
	equipped_moat = str(data.get("equipped_moat", "lava_moat"))
	if not owned_moats.has(equipped_moat):
		equipped_moat = "lava_moat"
	owned_skills = _dict_or_default(data.get("owned_skills"), {"lightning_strike": 1, "fire_rain": 1, "frost_nova": 1})
	equipped_skills = _str_array_fixed(data.get("equipped_skills"), ["lightning_strike", "fire_rain", "frost_nova"])
	trophies = _str_array_any(data.get("trophies"))
	seen_flags = _str_array_any(data.get("seen_flags"))
	settings = _dict_or_default(data.get("settings"), {})
	if AudioManager != null and AudioManager.has_method("apply_settings"):
		AudioManager.apply_settings(settings)
	LocalizationService.set_locale(str(settings.get("locale", "tr")))
	relics = {}
	equipped_relics = ["", "", "", ""]
	materials = {}
	endless_best_wave = maxi(0, int(data.get("endless_best_wave", 0)))
	endless_high_scores = _dict_array(data.get("endless_high_scores"))
	stats = _dict_or_default(data.get("stats"), {"total_kills": 0, "bosses_killed": 0, "spells_cast": 0})
	claimed_achievements = _str_array_any(data.get("claimed_achievements"))
	currencies_changed.emit(gold, gems)
	upgrades_changed.emit()
	progress_changed.emit()
	inventory_changed.emit()
	loadout_changed.emit()


func reset_all() -> void:
	gold = 0
	gems = 0
	highest_unlocked_stage = INITIAL_UNLOCKED_STAGE
	max_cleared_stage = 0
	current_stage = INITIAL_UNLOCKED_STAGE
	stage_stars.clear()
	upgrade_levels.clear()
	equipped_element = "none"
	owned_weapons = {"hunter_bow": {"level": 1}}
	equipped_weapon = "hunter_bow"
	owned_turrets = {"arcane_turret": {"level": 1}}
	equipped_turrets = ["arcane_turret", "arcane_turret"]
	owned_walls = ["stone_wall"]
	equipped_wall = "stone_wall"
	owned_moats = {"lava_moat": 1}
	equipped_moat = "lava_moat"
	owned_skills = {"lightning_strike": 1, "fire_rain": 1, "frost_nova": 1}
	equipped_skills = ["lightning_strike", "fire_rain", "frost_nova"]
	trophies.clear()
	seen_flags.clear()
	settings.clear()
	relics.clear()
	equipped_relics = ["", "", "", ""]
	materials.clear()
	is_endless_mode = false
	endless_best_wave = 0
	endless_high_scores.clear()
	stats = {"total_kills": 0, "bosses_killed": 0, "spells_cast": 0}
	claimed_achievements.clear()
	currencies_changed.emit(gold, gems)
	upgrades_changed.emit()
	progress_changed.emit()
	inventory_changed.emit()
	loadout_changed.emit()


func _moats_dict(raw: Variant) -> Dictionary:
	var out: Dictionary = {"lava_moat": 1}
	if raw is Dictionary:
		for k in (raw as Dictionary).keys():
			out[str(k)] = maxi(1, int((raw as Dictionary)[k]))
	elif raw is Array:
		for v in (raw as Array):
			var mid: String = str(v)
			if not mid.is_empty():
				out[mid] = maxi(1, int(out.get(mid, 1)))
	return out


func _dict_or_default(raw: Variant, fallback: Dictionary) -> Dictionary:
	return (raw as Dictionary).duplicate(true) if raw is Dictionary else fallback.duplicate(true)


func _str_array_nonempty(raw: Variant, fallback: Array[String]) -> Array[String]:
	if raw is Array and not (raw as Array).is_empty():
		var out: Array[String] = []
		for v in (raw as Array):
			out.append(str(v))
		return out
	return fallback.duplicate()


func _str_array_fixed(raw: Variant, fallback: Array[String]) -> Array[String]:
	var out: Array[String] = fallback.duplicate()
	if raw is Array:
		var arr: Array = raw as Array
		for i in range(mini(out.size(), arr.size())):
			out[i] = str(arr[i])
	return out


func _str_array_any(raw: Variant) -> Array[String]:
	var out: Array[String] = []
	if raw is Array:
		for v in (raw as Array):
			out.append(str(v))
	return out


func _dict_array(raw: Variant) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if raw is Array:
		for v in (raw as Array):
			if v is Dictionary:
				out.append((v as Dictionary).duplicate(true))
	return out

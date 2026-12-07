class_name EndlessWaveGenerator
extends RefCounted

const BASE_ENEMY_POOL: Array[String] = ["grunt", "runner", "flyer", "ranged", "tank"]


static func build_wave(wave_number: int, realms: Array[Dictionary]) -> Dictionary:
	var w: int = maxi(1, wave_number)
	var realm_idx: int = ((w - 1) / 5) % maxi(1, realms.size())
	var realm: Dictionary = realms[realm_idx] if not realms.is_empty() else {
		"id": "forest",
		"name": "Karanlık Orman",
		"enemies": BASE_ENEMY_POOL,
		"boss": "boss_forest",
	}
	var pool: Array = realm.get("enemies", BASE_ENEMY_POOL)
	if pool.is_empty():
		pool = BASE_ENEMY_POOL
	var role_ids: Dictionary = realm.get("formation_enemy_map", {})

	var hp_mult: float = 1.0 + float(w - 1) * 0.28 + pow(float(w - 1), 1.32) * 0.06
	var atk_mult: float = 1.0 + float(w - 1) * 0.14
	var is_enrage: bool = w > CombatFeel.ENDLESS_ENRAGE_START_WAVE
	if is_enrage:
		var ew: int = w - CombatFeel.ENDLESS_ENRAGE_START_WAVE
		hp_mult += pow(float(ew), 1.55) * 0.35
		atk_mult += float(ew) * 0.10
	var def_bonus: int = (w - 1) / 3

	var groups: int = mini(4, 2 + (w / 4))
	var spawns: Array[Dictionary] = []
	for g in range(groups):
		var enemy_id: String = str(pool[(w + g) % pool.size()])
		var count: int = 5 + mini(w, 18) + g * 2
		if enemy_id == str(role_ids.get("tank", "tank")):
			count = maxi(2, count / 2)
		elif enemy_id == str(role_ids.get("ranged", "ranged")):
			count = maxi(2, int(round(float(count) * 0.65)))
		var interval: float = maxf(0.38, 1.25 - float(mini(w, 20)) * 0.035 + float(g) * 0.18)
		spawns.append({
			"enemy": enemy_id,
			"count": count,
			"start": 0.4 + float(g) * 1.4,
			"interval": snappedf(interval, 0.01),
		})

	var is_boss_wave: bool = (w % 5 == 0)
	var boss_id: String = str(realm.get("boss", "boss_forest")) if is_boss_wave else ""
	return {
		"wave_number": w,
		"realm_id": str(realm.get("id", "forest")),
		"realm_name": str(realm.get("name", "Karanlık Orman")),
		"formation_enemy_map": role_ids,
		"hp_mult": snappedf(hp_mult, 0.01),
		"atk_mult": snappedf(atk_mult, 0.01),
		"def_bonus": def_bonus,
		"spawns": spawns,
		"formations": [],
		"boss": boss_id,
		"enrage": is_enrage,
	}


static func compute_endless_rewards(waves_cleared: int, kills: int) -> Dictionary:
	var bonus_gold: int = waves_cleared * 45 + kills * 3
	var bonus_gems: int = (waves_cleared / 5) * 5
	return {
		"gold": bonus_gold,
		"gems": bonus_gems,
		"materials": {},
	}

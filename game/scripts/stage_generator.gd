class_name StageGenerator
extends RefCounted

const MAX_SUPPORTED_STAGE: int = 500


static func build_stage(stage_id: int, realms: Array[Dictionary]) -> Dictionary:
	var clamped_id: int = clampi(stage_id, 1, MAX_SUPPORTED_STAGE)
	var realm: Dictionary = get_realm_for_stage(clamped_id, realms)
	var pool: Array = realm.get("enemies", ["grunt", "runner", "flyer", "ranged", "tank"])
	var tier: int = (clamped_id - 1) / 10
	var sub_stage: int = ((clamped_id - 1) % 10) + 1
	var wave_count: int = 3 if sub_stage < 4 else 4
	var is_boss_stage: bool = (clamped_id % 10 == 0)
	var is_mega_boss: bool = (clamped_id % 50 == 0)

	var waves: Array = []
	for w in range(wave_count):
		var spawns: Array = []
		var groups: int = mini(3, 2 + (1 if w >= 2 else 0))
		for g in range(groups):
			var enemy_id: String = str(pool[(clamped_id + w + g) % pool.size()])
			var base_count: int = 5 + tier + w * 2 - g
			if enemy_id == "tank":
				base_count = maxi(2, base_count / 2)
			elif enemy_id == "ranged":
				base_count = maxi(2, int(round(float(base_count) * 0.6)))
			var interval: float = maxf(0.45, 1.35 - float(tier) * 0.04 - float(w) * 0.08 + float(g) * 0.25)
			spawns.append({
				"enemy": enemy_id,
				"count": clampi(base_count, 2, 22),
				"start": 0.4 + float(g) * 1.35,
				"interval": interval,
			})
		waves.append({"spawns": spawns})

	var reward_gold: int = int(round(55.0 + float(clamped_id) * 28.0 + float(tier * tier) * 18.0))
	var reward_gems: int = 1 + (1 if sub_stage >= 5 else 0) + (5 if is_boss_stage else 0) + (10 if is_mega_boss else 0)
	var hp_mult: float = 1.0 + float(clamped_id - 1) * 0.14 + float(tier * tier) * 0.08
	var atk_mult: float = 1.0 + float(clamped_id - 1) * 0.05

	return {
		"id": clamped_id,
		"world": str(realm.get("id", "forest")),
		"world_name": str(realm.get("name", "Karanlık Orman")),
		"hp_mult": hp_mult,
		"atk_mult": atk_mult,
		"waves": waves,
		"boss": str(realm.get("boss", "boss_forest")) if is_boss_stage else null,
		"reward": {"gold": reward_gold, "gems": reward_gems},
	}


static func get_realm_for_stage(stage_id: int, realms: Array[Dictionary]) -> Dictionary:
	if realms.is_empty():
		return {"id": "forest", "name": "Karanlık Orman", "tint": "#ffffff", "enemies": ["grunt", "runner", "flyer"], "boss": "boss_forest"}
	var idx: int = ((maxi(1, stage_id) - 1) / 10) % realms.size()
	return realms[idx]

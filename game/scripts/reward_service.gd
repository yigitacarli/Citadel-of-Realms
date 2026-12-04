class_name RewardService
extends RefCounted


static func compute_stage_reward(
	gs: Node,
	db: Node,
	stage_id: int,
	stars: int,
	kill_gold: int,
	is_victory: bool
) -> Dictionary:
	var safe_kills_gold: int = maxi(0, kill_gold)
	if not is_victory:
		return {
			"won": false,
			"gold": safe_kills_gold,
			"kill_gold": safe_kills_gold,
			"stage_gold": 0,
			"gems": 0,
			"gem_reasons": [],
			"trophy_id": "",
			"is_first_clear": false,
		}

	var stage: Dictionary = db.get_stage(stage_id)
	var curve: Dictionary = db.get_stage_curve()
	var prev_stars: int = gs.get_stage_stars(stage_id)
	var is_first_clear: bool = (prev_stars == 0)

	var reward_cfg: Dictionary = stage.get("reward", {}) as Dictionary
	var base_stage_gold: int = int(reward_cfg.get("gold", _curve_stage_gold(stage_id, curve)))
	var replay_mult: float = float(curve.get("replay_gold_mult", 0.65))
	var stage_gold: int = base_stage_gold if is_first_clear else maxi(10, int(round(float(base_stage_gold) * replay_mult)))

	var gems: int = 0
	var gem_reasons: Array[String] = []
	if stars >= 3 and prev_stars < 3:
		gems += int(curve.get("first_3star_gems", 3))
		gem_reasons.append("İlk 3 Yıldız")

	var is_boss: bool = (stage_id % 10 == 0) or (stage.get("boss", null) != null)
	if is_first_clear and is_boss:
		gems += int(curve.get("boss_first_gems", 10))
		gem_reasons.append("İlk Boss Zaferi")

	if is_first_clear and stage_id > 0 and stage_id % 100 == 0:
		gems += int(curve.get("siege_gems", 25))
		gem_reasons.append("Kale Kuşatması")

	var trophy_id: String = ""
	if is_boss:
		var boss_id: String = str(stage.get("boss", ""))
		if boss_id.is_empty():
			var realm: Dictionary = db.get_realm_for_stage(stage_id)
			boss_id = str(realm.get("boss", ""))
		var trophy: Dictionary = db.get_trophy_for_boss(boss_id)
		var tid: String = str(trophy.get("id", ""))
		if not tid.is_empty() and not (tid in gs.trophies):
			trophy_id = tid

	return {
		"won": true,
		"gold": safe_kills_gold + stage_gold,
		"kill_gold": safe_kills_gold,
		"stage_gold": stage_gold,
		"gems": gems,
		"gem_reasons": gem_reasons,
		"trophy_id": trophy_id,
		"is_first_clear": is_first_clear,
	}


static func apply_stage_reward(gs: Node, db: Node, stage_id: int, stars: int, reward: Dictionary) -> Array[Dictionary]:
	var prev_cleared: int = UnlockService.get_max_cleared_stage(gs)
	var gold_amt: int = maxi(0, int(reward.get("gold", 0)))
	var gem_amt: int = maxi(0, int(reward.get("gems", 0)))

	if bool(reward.get("won", false)):
		gs.record_stage_victory(stage_id, stars, gold_amt, gem_amt)
		var tid: String = str(reward.get("trophy_id", ""))
		if not tid.is_empty():
			gs.grant_trophy(tid)
		var new_cleared: int = UnlockService.get_max_cleared_stage(gs)
		var unlocked: Array[Dictionary] = UnlockService.newly_unlocked(prev_cleared, new_cleared, db)
		UnlockService.apply_unlock_grants(gs, db, unlocked)
		return unlocked

	if gold_amt > 0 or gem_amt > 0:
		gs.add_currencies(gold_amt, gem_amt)
	return []


static func _curve_stage_gold(stage_id: int, curve: Dictionary) -> int:
	var g0: float = float(curve.get("gold_base", 40.0))
	var g1: float = float(curve.get("gold_linear", 14.0))
	var g_exp: float = float(curve.get("gold_exp", 1.18))
	return maxi(20, int(round(g0 + g1 * pow(float(maxi(0, stage_id - 1)), g_exp))))

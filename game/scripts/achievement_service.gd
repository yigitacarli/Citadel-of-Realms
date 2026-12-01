class_name AchievementService
extends RefCounted


static func get_stat_value(state: Node, stat_name: String) -> int:
	match stat_name:
		"total_kills":
			return int(state.stats.get("total_kills", 0))
		"bosses_killed":
			return int(state.stats.get("bosses_killed", 0))
		"spells_cast":
			return int(state.stats.get("spells_cast", 0))
		"endless_best_wave":
			return int(state.endless_best_wave)
		"highest_cleared_stage":
			var best: int = 0
			for key in state.stage_stars.keys():
				if int(state.stage_stars[key]) > 0:
					best = maxi(best, int(str(key)))
			return best
		"total_stars":
			var total: int = 0
			for key in state.stage_stars.keys():
				total += int(state.stage_stars[key])
			return total
		_:
			return 0


static func is_claimed(state: Node, achievement_id: String) -> bool:
	return achievement_id in state.claimed_achievements


static func is_unlocked(state: Node, ach: Dictionary) -> bool:
	var target: int = maxi(1, int(ach.get("target", 1)))
	return get_stat_value(state, str(ach.get("stat", ""))) >= target


static func can_claim(state: Node, ach: Dictionary) -> bool:
	var id: String = str(ach.get("id", ""))
	return not id.is_empty() and not is_claimed(state, id) and is_unlocked(state, ach)


static func get_claimable_count(state: Node, db: Node) -> int:
	var count: int = 0
	for ach in db.get_all_achievements():
		if can_claim(state, ach):
			count += 1
	return count


static func claim_achievement(state: Node, db: Node, achievement_id: String) -> Dictionary:
	var ach: Dictionary = db.get_achievement(achievement_id)
	if ach.is_empty() or not can_claim(state, ach):
		return {"ok": false}
	state.claimed_achievements.append(achievement_id)
	var reward_gold: int = int(ach.get("reward_gold", 0))
	var reward_gems: int = int(ach.get("reward_gems", 0))
	state.add_currencies(reward_gold, reward_gems)
	var reward_mats: Variant = ach.get("reward_materials", {})
	if reward_mats is Dictionary:
		for mid in (reward_mats as Dictionary).keys():
			state.add_material(str(mid), int(reward_mats[mid]))
	state.progress_changed.emit()
	return {
		"ok": true,
		"gold": reward_gold,
		"gems": reward_gems,
		"materials": (reward_mats as Dictionary).duplicate(true) if reward_mats is Dictionary else {},
	}

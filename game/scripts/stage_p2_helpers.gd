class_name StageP2Helpers
extends RefCounted

# Deterministic P2 stage pacing & threat helpers:
# 1) Seeded gap-fill trickle inside waves (eliminates dead-air gaps without breaking determinism).
# 2) Stage 30+ surprise Siege Catapults on pre-boss climax waves (non-100 stages award bonus gold).
# 3) Cycle 2+ dual-boss escort selection for boss milestones.


static func fill_wave_gaps(
	timed_spawns: Array[Dictionary],
	realm: Dictionary,
	stage_id: int,
	wave_target_s: float,
	rng: RandomNumberGenerator
) -> int:
	if timed_spawns.is_empty():
		return 0
	var role_map: Dictionary = realm.get("formation_enemy_map", {}) as Dictionary
	var tokens: Array[String] = _trickle_tokens_for_stage(stage_id)
	var times: Array[float] = []
	for sp in timed_spawns:
		times.append(float(sp.get("time", 0.0)))
	times.sort()

	var gap_threshold: float = clampf(2.7 - float(stage_id - 1) * 0.03, 1.9, 2.7)
	var step_s: float = clampf(1.85 - float(stage_id - 1) * 0.015, 1.25, 1.85)
	var max_trickle: int = mini(6, 2 + stage_id / 8)
	var added: int = 0

	var windows: Array[Array] = []
	for i in range(times.size() - 1):
		windows.append([times[i], times[i + 1]])
	var last_t: float = times[times.size() - 1]
	var tail_end: float = minf(maxf(last_t, wave_target_s - 5.0), last_t + 3.0)
	if tail_end - last_t > gap_threshold:
		windows.append([last_t, tail_end])

	for win in windows:
		if added >= max_trickle:
			break
		var t_start: float = float(win[0])
		var t_end: float = float(win[1])
		if t_end - t_start <= gap_threshold:
			continue
		var t: float = t_start + step_s * 0.85
		while t <= t_end - 0.85 and added < max_trickle:
			var tok: String = tokens[rng.randi_range(0, tokens.size() - 1)]
			var enemy_id: String = str(role_map.get(tok, tok))
			timed_spawns.append({
				"enemy": enemy_id,
				"time": snappedf(t, 0.02),
				"y": snappedf(rng.randf_range(210.0, 860.0), 1.0),
				"offset_x": 0.0,
				"elite": false,
				"affix": "",
				"trickle": true,
			})
			added += 1
			t += step_s

	if added > 0:
		sort_timed_spawns(timed_spawns)
	return added


static func inject_surprise_siege_catapults(
	timed_spawns: Array[Dictionary],
	realm: Dictionary,
	stage_id: int,
	slot: int,
	wave_idx: int,
	wave_count: int,
	is_siege_stage: bool
) -> int:
	if is_siege_stage or stage_id < 30:
		return 0
	var count: int = 0
	var is_final_wave: bool = (wave_idx == wave_count - 1)
	if slot == 9 and is_final_wave:
		count = 2 if stage_id >= 70 else 1
	elif slot == 8 and stage_id >= 38 and is_final_wave:
		count = 1
	elif stage_id == 30 and wave_idx == 0:
		count = 1
	if count <= 0:
		return 0

	var role_map: Dictionary = realm.get("formation_enemy_map", {}) as Dictionary
	var siege_enemy: String = str(role_map.get("ranged", "ranged"))
	var lanes: Array[float] = [250.0, 830.0]
	if count < 2:
		lanes = [260.0]
	for sy in lanes:
		timed_spawns.append({
			"enemy": siege_enemy,
			"time": 1.6,
			"y": sy,
			"offset_x": 0.0,
			"elite": false,
			"affix": "",
			"is_siege_engine": true,
			"siege_reward": "gold",
		})
	sort_timed_spawns(timed_spawns)
	return lanes.size()


static func pick_escort_boss(
	cycle: int,
	is_boss: bool,
	main_boss_id: String,
	realms: Array[Dictionary],
	db: Node,
	rng: RandomNumberGenerator
) -> String:
	if not is_boss or cycle < 2 or main_boss_id.is_empty():
		return ""
	var candidates: Array[String] = []
	for r in realms:
		var bid: String = str(r.get("boss", ""))
		if not bid.is_empty() and bid != main_boss_id and db.has_enemy(bid) and not (bid in candidates):
			candidates.append(bid)
	if candidates.is_empty():
		return main_boss_id if db.has_enemy(main_boss_id) else ""
	return candidates[rng.randi_range(0, candidates.size() - 1)]


static func sort_timed_spawns(timed_spawns: Array[Dictionary]) -> void:
	timed_spawns.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ta: float = float(a.get("time", 0.0))
		var tb: float = float(b.get("time", 0.0))
		if not is_equal_approx(ta, tb):
			return ta < tb
		return float(a.get("y", 0.0)) < float(b.get("y", 0.0))
	)


static func _trickle_tokens_for_stage(stage_id: int) -> Array[String]:
	if stage_id <= 1:
		return ["grunt"]
	if stage_id == 2:
		return ["grunt", "runner"]
	if stage_id <= 5:
		return ["grunt", "runner", "flyer"]
	return ["grunt", "runner", "flyer", "ranged"]

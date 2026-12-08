class_name StageGenerator
extends RefCounted

const REALMS_PER_CYCLE: int = 8
const STAGES_PER_REALM: int = 10
const STAGES_PER_CYCLE: int = REALMS_PER_CYCLE * STAGES_PER_REALM
const DEFAULT_DISPLAY_STAGES: int = 500
const HIGH_CYCLE_START: int = 6
const FIRST_HIGH_CYCLE_STAGE: int = (HIGH_CYCLE_START - 1) * STAGES_PER_CYCLE + 1
const ELITE_AFFIXES: Array[String] = ["shielded", "fast", "regen", "resilient", "splitter"]
const HIGH_CYCLE_ELITE_AFFIXES: Array[String] = ["frenzied"]
const EXTRA_CYCLE_RULES: Array[String] = ["elites_in_pool", "cross_realm_mix", "boss_phase2_all", "shielded_variants", "fog", "haste", "regen_aura", "long_range"]

const LANE_Y: Dictionary = {
	"top": 230.0,
	"upper": 380.0,
	"mid": 540.0,
	"lower": 700.0,
	"bottom": 850.0,
}


static func get_stage_address(stage_id: int) -> Dictionary:
	var n: int = maxi(1, stage_id)
	var cycle: int = ((n - 1) / STAGES_PER_CYCLE) + 1
	var realm_index: int = ((n - 1) % STAGES_PER_CYCLE) / STAGES_PER_REALM
	var slot: int = ((n - 1) % STAGES_PER_REALM) + 1
	return {
		"stage_id": n,
		"cycle": cycle,
		"realm_index": realm_index,
		"slot": slot,
		"is_boss": slot == 10,
		"is_big_boss": (n % 50 == 0) and (n % 100 != 0),
		"is_siege": (n % 100 == 0),
		"seed": _stable_seed(n),
	}


static func get_realm_for_stage(stage_id: int, realms: Array[Dictionary]) -> Dictionary:
	if realms.is_empty():
		return {"id": "forest", "name": "Karanlık Orman", "tint": "#ffffff", "enemies": ["grunt", "runner", "flyer"], "boss": "boss_forest"}
	var idx: int = ((maxi(1, stage_id) - 1) / STAGES_PER_REALM) % realms.size()
	return realms[idx]


static func get_cycle_def(cycle_num: int, db: Node, rng: RandomNumberGenerator) -> Dictionary:
	var cycles: Array[Dictionary] = db.get_all_cycles()
	for c in cycles:
		if int(c.get("cycle", 1)) == cycle_num:
			return c.duplicate(true)
	# Cycle 6+: rotate atmospheres from cycles 2..5 and combine 2 seeded rules
	var base_idx: int = ((cycle_num - 2) % 4) + 2
	var base_c: Dictionary = db.get_cycle(base_idx)
	var rules: Array[String] = []
	var pool: Array[String] = EXTRA_CYCLE_RULES.duplicate()
	for _i in range(2):
		if pool.is_empty():
			break
		var pick: int = rng.randi_range(0, pool.size() - 1)
		rules.append(pool[pick])
		pool.remove_at(pick)
	return {
		"cycle": cycle_num,
		"name": "%s +%d" % [str(base_c.get("name", "Gece")), cycle_num - 5],
		"atmosphere": (base_c.get("atmosphere", {}) as Dictionary).duplicate(true),
		"rules": rules,
		"hp_bonus": 1.60 + 0.15 * float(maxi(0, cycle_num - 5)),
	}


static func build(stage_id: int, db: Node) -> Dictionary:
	var addr: Dictionary = get_stage_address(stage_id)
	var n: int = int(addr["stage_id"])
	var cycle: int = int(addr["cycle"])
	var slot: int = int(addr["slot"])
	var rng := RandomNumberGenerator.new()
	rng.seed = int(addr["seed"])

	var realms: Array[Dictionary] = db.get_all_realms()
	var realm: Dictionary = get_realm_for_stage(n, realms)
	var realm_id: String = str(realm.get("id", "forest"))
	var role: Dictionary = db.get_stage_rhythm(slot)
	var curve: Dictionary = db.get_stage_curve()
	var cycle_def: Dictionary = get_cycle_def(cycle, db, rng)
	var cycle_rules: Array = cycle_def.get("rules", []) as Array

	var b0: float = float(curve.get("budget_base", 8.0))
	var b1: float = float(curve.get("budget_sqrt", 2.2))
	var bmax: float = float(curve.get("budget_max", 60.0))
	var budget: float = float(role.get("budget_mult", 1.0)) * minf(bmax, b0 + b1 * sqrt(float(n)))
	var hp_mult: float = pow(1.0 + float(curve.get("hp_linear", 0.05)) * float(n - 1), float(curve.get("hp_exp", 1.5))) * float(cycle_def.get("hp_bonus", 1.0))
	var atk_mult: float = pow(1.0 + float(curve.get("atk_linear", 0.03)) * float(n - 1), float(curve.get("atk_exp", 1.15)))
	var def_bonus: int = (n - 1) / 15
	var g0: float = float(curve.get("gold_base", 40.0))
	var g1: float = float(curve.get("gold_linear", 14.0))
	var g_exp: float = float(curve.get("gold_exp", 1.18))
	var reward_gold: int = maxi(25, int(round((g0 + g1 * pow(float(n - 1), g_exp)) * float(role.get("gold_mult", 1.0)))))

	var is_boss: bool = bool(addr["is_boss"])
	var is_big_boss: bool = bool(addr["is_big_boss"])
	var is_siege: bool = bool(addr["is_siege"])
	var handcrafted: Dictionary = db.get_handcrafted_stage(n) if db.has_method("get_handcrafted_stage") else {}
	var hc_waves: Array = handcrafted.get("waves", []) as Array
	var is_handcrafted: bool = not hc_waves.is_empty()
	var wave_count: int = hc_waves.size() if is_handcrafted else maxi(1, int(role.get("waves", 3)))
	var target_range: Array = role.get("target_duration_s", [60, 90]) as Array
	var target_mid_s: float = (float(target_range[0]) + float(target_range[1])) * 0.5 if target_range.size() >= 2 else 75.0
	var gap_s: float = float(role.get("gap_s", 3.5))
	var elite_quota: int = int(role.get("elites", 0))
	if "elites_in_pool" in cycle_rules and not is_boss:
		elite_quota = maxi(elite_quota, 1)
	var elite_affixes: Array[String] = ELITE_AFFIXES
	if cycle >= HIGH_CYCLE_START:
		elite_affixes = ELITE_AFFIXES + HIGH_CYCLE_ELITE_AFFIXES

	var pool: Array[Dictionary] = _build_encounter_pool(db, realm_id, slot, n, cycle_rules)
	var recent_ids: Array[String] = []
	var tag_counts: Dictionary = {}
	var encounter_ids_used: Array[String] = []
	var waves: Array[Dictionary] = []
	var elites_left: int = elite_quota
	var total_est_s: float = 0.0
	var per_wave_target_s: float = maxf(12.0, (target_mid_s - gap_s * float(maxi(0, wave_count - 1))) / float(wave_count))

	for w in range(wave_count):
		var picked_encs: Array[Dictionary] = []
		var hc_wave: Dictionary = hc_waves[w] as Dictionary if is_handcrafted and hc_waves[w] is Dictionary else {}
		if is_handcrafted:
			for eid_v in hc_wave.get("encounters", []) as Array:
				var enc_d: Dictionary = db.get_encounter(str(eid_v))
				if not enc_d.is_empty():
					picked_encs.append(enc_d)
		if picked_encs.is_empty():
			var weight: float = (0.75 + 0.50 * (float(w) / float(maxi(1, wave_count - 1)))) / float(wave_count)
			var wave_budget: float = maxf(2.0, budget * weight)
			picked_encs = _pick_wave_encounters(pool, wave_budget, slot, w, n, recent_ids, tag_counts, rng)
		var timed_spawns: Array[Dictionary] = []
		var cursor_t: float = 0.5
		var pace_step: float = maxf(3.0, (per_wave_target_s - 6.0) / float(maxi(1, picked_encs.size())))

		for enc in picked_encs:
			var eid: String = str(enc["id"])
			if not (eid in encounter_ids_used):
				encounter_ids_used.append(eid)
			var use_realm: Dictionary = realm
			if not is_handcrafted and "cross_realm_mix" in cycle_rules and realms.size() > 1 and rng.randf() < 0.25:
				use_realm = realms[rng.randi_range(0, realms.size() - 1)]
			_expand_encounter(enc, use_realm, cursor_t, rng, timed_spawns)
			cursor_t += pace_step

		if is_handcrafted:
			var hc_affix: String = str(hc_wave.get("elite_affix", ""))
			if not hc_affix.is_empty() and not timed_spawns.is_empty():
				timed_spawns[0]["elite"] = true
				timed_spawns[0]["affix"] = hc_affix
		elif elites_left > 0 and not timed_spawns.is_empty():
			var assign_here: int = elites_left if w == wave_count - 1 else mini(elites_left, 1)
			for _e in range(assign_here):
				var idx: int = rng.randi_range(0, timed_spawns.size() - 1)
				timed_spawns[idx]["elite"] = true
				timed_spawns[idx]["affix"] = elite_affixes[rng.randi_range(0, elite_affixes.size() - 1)]
				elites_left -= 1

		StageP2Helpers.fill_wave_gaps(timed_spawns, realm, n, per_wave_target_s, rng)
		StageP2Helpers.inject_surprise_siege_catapults(timed_spawns, realm, n, slot, w, wave_count, is_siege)

		var wave_gap: float = float(hc_wave.get("gap_after", gap_s)) if is_handcrafted else gap_s
		var wave_est: float = clampf(cursor_t + 6.0, per_wave_target_s * 0.85, per_wave_target_s * 1.15)
		total_est_s += wave_est + (wave_gap if w < wave_count - 1 else 0.0)
		waves.append({
			"spawns": [],
			"timed_spawns": timed_spawns,
			"formations": [],
			"gap_after": wave_gap,
			"is_siege_wave": is_siege and w == wave_count - 1,
		})

	var boss_id: String = str(realm.get("boss", "boss_forest")) if is_boss else ""
	var escort_boss_id: String = StageP2Helpers.pick_escort_boss(cycle, is_boss, boss_id, realms, db, rng)
	var boss_def: Dictionary = db.get_boss(boss_id) if is_boss else {}
	var boss_hp_mult: float = hp_mult * (float(curve.get("big_boss_hp_mult", 1.6)) if is_big_boss else 1.0)
	if is_boss:
		total_est_s = clampf(total_est_s, float(target_range[0]), float(target_range[1]))

	return {
		"id": n,
		"cycle": cycle,
		"cycle_name": str(cycle_def.get("name", "Gündüz")),
		"cycle_rules": cycle_rules.duplicate(),
		"atmosphere": (cycle_def.get("atmosphere", {}) as Dictionary).duplicate(true),
		"slot": slot,
		"role": str(role.get("role", "mix")),
		"role_name": str(role.get("name", "Karışım")),
		"world": realm_id,
		"world_name": str(realm.get("name", "Karanlık Orman")),
		"handcrafted": is_handcrafted,
		"stage_title": str(handcrafted.get("title", "")),
		"tactical_hint": str(handcrafted.get("tactical_hint", "")),
		"budget": snappedf(budget, 0.01),
		"hp_mult": snappedf(hp_mult, 0.001),
		"boss_hp_mult": snappedf(boss_hp_mult, 0.001),
		"atk_mult": snappedf(atk_mult, 0.001),
		"def_bonus": def_bonus,
		"waves": waves,
		"encounters_used": encounter_ids_used,
		"estimated_duration_s": snappedf(total_est_s, 0.1),
		"boss": boss_id if is_boss else null,
		"escort_boss": escort_boss_id if not escort_boss_id.is_empty() else null,
		"escort_boss_hp_scale": 0.55,
		"boss_config": boss_def,
		"is_big_boss": is_big_boss,
		"is_siege": is_siege,
		"max_alive_enemies": int(curve.get("max_alive_enemies", 45)),
		"reward": {"gold": reward_gold, "gems": 0},
	}


static func build_stage(stage_id: int, _realms: Array[Dictionary]) -> Dictionary:
	return build(stage_id, DataDB)


static func _build_encounter_pool(db: Node, realm_id: String, slot: int, stage_id: int, _rules: Array) -> Array[Dictionary]:
	var all_encs: Array[Dictionary] = db.get_all_encounters()
	var realm_exact: Array[Dictionary] = []
	var mixed_c2: Array[Dictionary] = []
	var exact: Array[Dictionary] = []
	var realm_ok: Array[Dictionary] = []
	var wildcard: Array[Dictionary] = []
	var high_cycle: bool = stage_id >= FIRST_HIGH_CYCLE_STAGE
	for enc in all_encs:
		var realms_arr: Array = enc.get("realms", ["*"]) as Array
		var slots_arr: Array = enc.get("slots", []) as Array
		var min_st: int = int(enc.get("min_stage", 1))
		var is_dedicated: bool = realm_id in realms_arr
		var matches_realm: bool = is_dedicated or ("*" in realms_arr)
		# JSON slots are floats. Preserve the original encounter pools in cycles 1–5.
		var matches_slot: bool = slots_arr.is_empty() or (slot in slots_arr) or (high_cycle and float(slot) in slots_arr)
		if is_dedicated and matches_slot and min_st <= stage_id:
			realm_exact.append(enc)
		if stage_id >= 81 and ("*" in realms_arr) and min_st >= 81 and matches_slot and min_st <= stage_id:
			mixed_c2.append(enc)
		if matches_realm and matches_slot and min_st <= stage_id:
			exact.append(enc)
		if matches_realm and min_st <= stage_id:
			realm_ok.append(enc)
		if "*" in realms_arr:
			wildcard.append(enc)
	if not mixed_c2.is_empty():
		var blended: Array[Dictionary] = realm_exact.duplicate()
		for me in mixed_c2:
			if not (me in blended):
				blended.append(me)
		if blended.size() >= 2:
			return blended
	if realm_exact.size() >= 2:
		return realm_exact
	if not realm_exact.is_empty():
		var combined: Array[Dictionary] = realm_exact.duplicate()
		for e in exact:
			if not (e in combined):
				combined.append(e)
		return combined
	if not exact.is_empty():
		return exact
	if not realm_ok.is_empty():
		return realm_ok
	if not wildcard.is_empty():
		return wildcard
	push_warning("StageGenerator: fallback to all encounters for stage %d" % stage_id)
	return all_encs


static func _pick_wave_encounters(
	pool: Array[Dictionary],
	wave_budget: float,
	slot: int,
	wave_idx: int,
	stage_id: int,
	recent_ids: Array[String],
	tag_counts: Dictionary,
	rng: RandomNumberGenerator
) -> Array[Dictionary]:
	var picked: Array[Dictionary] = []
	var spent: float = 0.0
	var max_packs: int = 4
	var wave_ids: Array[String] = []

	while (picked.is_empty() or spent < wave_budget) and picked.size() < max_packs:
		var candidates: Array[Dictionary] = []
		for enc in pool:
			var eid: String = str(enc["id"])
			if eid in recent_ids or eid in wave_ids:
				continue
			if _exceeds_tag_cap(enc, slot, tag_counts):
				continue
			candidates.append(enc)
		if candidates.is_empty():
			for enc in pool:
				if not (str(enc["id"]) in wave_ids):
					candidates.append(enc)
		if candidates.is_empty():
			candidates = pool

		var chosen: Dictionary = candidates[0]
		if slot == 1 and wave_idx == 0 and picked.is_empty():
			var sigs: Array[Dictionary] = []
			for c in candidates:
				if "signature" in (c.get("tags", []) as Array) or int(c.get("min_stage", 1)) == stage_id:
					sigs.append(c)
			chosen = sigs[rng.randi_range(0, sigs.size() - 1)] if not sigs.is_empty() else candidates[rng.randi_range(0, candidates.size() - 1)]
		elif stage_id % 100 == 0 and picked.is_empty():
			var pincers: Array[Dictionary] = []
			for c in candidates:
				if "pincer" in (c.get("tags", []) as Array):
					pincers.append(c)
			chosen = pincers[rng.randi_range(0, pincers.size() - 1)] if not pincers.is_empty() else candidates[rng.randi_range(0, candidates.size() - 1)]
		else:
			chosen = candidates[rng.randi_range(0, candidates.size() - 1)]

		picked.append(chosen)
		wave_ids.append(str(chosen["id"]))
		spent += maxf(1.0, float(chosen.get("cost", 3)))
		for t in (chosen.get("tags", []) as Array):
			var ts: String = str(t)
			tag_counts[ts] = int(tag_counts.get(ts, 0)) + 1

	for wid in wave_ids:
		recent_ids.append(wid)
	while recent_ids.size() > 4:
		recent_ids.pop_front()
	return picked


static func _exceeds_tag_cap(enc: Dictionary, slot: int, tag_counts: Dictionary) -> bool:
	for t in (enc.get("tags", []) as Array):
		var ts: String = str(t)
		if slot == 5 and ts == "rush":
			continue
		if int(tag_counts.get(ts, 0)) >= 2:
			return true
	return false


static func _expand_encounter(enc: Dictionary, realm: Dictionary, base_t: float, rng: RandomNumberGenerator, out: Array[Dictionary]) -> void:
	var role_map: Dictionary = realm.get("formation_enemy_map", {}) as Dictionary
	var realm_enemies: Array = realm.get("enemies", ["grunt"]) as Array
	for sp in (enc.get("spawns", []) as Array):
		if not (sp is Dictionary):
			continue
		var s: Dictionary = sp as Dictionary
		var unit: String = str(s.get("unit", "grunt"))
		var resolved: String = str(role_map.get(unit, unit))
		if unit == "signature" and not realm_enemies.is_empty():
			resolved = str(realm_enemies[realm_enemies.size() - 1])
		var count: int = maxi(1, int(s.get("count", 1)))
		var lane: String = str(s.get("lane", "mid"))
		var shape: String = str(s.get("shape", "line"))
		var t0: float = base_t + float(s.get("t", 0.0))
		var off_x: float = float(s.get("offset_x", 0.0))
		var arch: String = str(s.get("archetype", ""))

		for i in range(count):
			var y: float = _resolve_lane_y(lane, shape, i, count, rng)
			var dt: float = 0.0
			if shape == "column":
				dt = float(i) * 0.45
			elif shape == "wedge" or shape == "arc":
				dt = absf(float(i) - float(count - 1) * 0.5) * 0.35
			elif shape == "scatter":
				dt = rng.randf_range(0.0, 1.4)
			else:
				dt = float(i) * 0.14
			var entry: Dictionary = {
				"enemy": resolved,
				"time": snappedf(t0 + dt, 0.02),
				"y": clampf(y, 170.0, 910.0),
				"offset_x": off_x,
				"elite": false,
				"affix": "",
			}
			if not arch.is_empty():
				entry["archetype"] = arch
			out.append(entry)


static func _resolve_lane_y(lane: String, shape: String, idx: int, count: int, rng: RandomNumberGenerator) -> float:
	if lane == "spread":
		return lerpf(210.0, 870.0, float(idx) / float(maxi(1, count - 1))) if count > 1 else 540.0
	if lane == "pincer":
		var half: float = float(idx / 2) * 52.0
		return (220.0 + half) if (idx % 2 == 0) else (860.0 - half)
	if lane == "random":
		return rng.randf_range(200.0, 880.0)
	var center_y: float = float(LANE_Y.get(lane, 540.0))
	if shape == "column":
		return center_y + rng.randf_range(-24.0, 24.0)
	var offset: float = (float(idx) - float(count - 1) * 0.5) * 68.0
	return center_y + offset


static func _stable_seed(n: int) -> int:
	# Deterministic FNV-1a mix for "defender4:<n>"
	var h: int = 2166136261
	var key: String = "defender4:%d" % n
	for i in range(key.length()):
		h = ((h ^ key.unicode_at(i)) * 16777619) & 0x7FFFFFFF
	return maxi(1, h)

extends Node

# R9.1 Headless 1->1000 Balance Simulator ("Reasonable Upgrader").
# Runs real BattleScene instances with a deterministic auto-aimer and spell caster
# at sampled anchor stages from Stage 1 to Stage 1000.

const ANCHOR_STAGES: Array[int] = [1, 5, 10, 11, 20, 40, 80, 100, 200, 500, 1000]
const REPLAY_FACTOR_PER_REALM: float = 0.15  # ~1.5 replays per 10-stage realm


func _ready() -> void:
	var original: Dictionary = GameState.to_save_dict()
	print("=== CITADEL OF REALMS 1->1000 BALANCE SIMULATION ===")
	print("Stage | Role       | Result  | Time(s) | WallHP% | Kills | BowDmg | Rate/s | Arr | Upgr/Win | StageHP    | StageGold | EstDur")

	# Baseline check: Stage 1 fresh save (0 upgrades, 0 spells)
	await _run_anchor(1, 0, false)
	# Reasonable upgrader (~1.5 replays/realm) across anchors 5..1000
	for st in [5, 10, 11, 20, 40, 80, 100, 200, 500, 1000]:
		await _run_anchor(st, st - 1, true)

	# Zero-replay pressure check (verifies bosses create motivation for 1-2 replays/realm)
	print("--- Zero-Replay Pressure Check (0 replays/realm) ---")
	for st in [10, 20, 80, 500, 1000]:
		await _run_anchor(st, st - 1, true, 0.0)

	GameState.load_from_dict(original)
	print("=== SIMULATION DONE ===")
	get_tree().quit(0)


func _run_anchor(stage_id: int, cleared_up_to: int, use_spells: bool, replay_rate: float = REPLAY_FACTOR_PER_REALM) -> void:
	var upg_per_win: float = _setup_reasonable_profile(cleared_up_to, replay_rate)
	GameState.current_stage = stage_id
	GameState.highest_unlocked_stage = maxi(GameState.highest_unlocked_stage, stage_id)

	var stage_data: Dictionary = DataDB.get_stage(stage_id)
	var nominal_hp: int = _calc_stage_nominal_hp(stage_data)
	var nominal_gold: int = _calc_stage_nominal_gold(stage_data)
	var est_dur: float = float(stage_data.get("estimated_duration_s", 75.0))
	var role_str: String = str(stage_data.get("role", "mix"))

	var battle: BattleScene = load("res://scenes/battle/battle.tscn").instantiate() as BattleScene
	battle.enable_wave_cards = false
	add_child(battle)

	var bow_dmg: int = battle.archer.arrow_damage
	var rate: float = 1.0 / maxf(0.01, battle.archer.fire_interval)
	var arrows: int = battle.archer.arrow_count

	var dt: float = 1.0 / 60.0
	var elapsed: float = 0.0
	var max_sim: float = 160.0
	var aim_timer: float = 0.0
	var spell_timer: float = 0.0

	battle.archer._is_holding = true
	while not battle._is_battle_over and elapsed < max_sim:
		await get_tree().physics_frame
		elapsed += dt
		aim_timer += dt
		spell_timer += dt

		if aim_timer >= 0.22:
			aim_timer = 0.0
			var target: EnemyBase = _pick_priority_enemy(battle)
			if target != null:
				var lead_x: float = target.global_position.x - target.move_speed * 0.12
				var aim_pos: Vector2 = Vector2(lead_x, target.global_position.y - 36.0)
				var dir: Vector2 = aim_pos - battle.archer._bow_pivot.global_position
				if dir.x < 16.0:
					dir.x = 16.0
				var human_jitter: float = deg_to_rad(sin(elapsed * 7.3) * 3.2)
				battle.archer._target_angle = clampf(dir.angle() + human_jitter, deg_to_rad(-65.0), deg_to_rad(65.0))
				battle.archer._is_holding = true
			else:
				battle.archer._is_holding = false

		if use_spells and spell_timer >= 1.1:
			spell_timer = 0.0
			var boss_pos: Vector2 = _find_charging_boss(battle)
			if boss_pos != Vector2.ZERO:
				for slot in range(3):
					if battle._skill_controller.commit_slot_at(slot, boss_pos):
						break
			else:
				var cluster: Vector2 = _find_cluster_center(battle, 3)
				if cluster != Vector2.ZERO:
					for slot in range(3):
						if battle._skill_controller.commit_slot_at(slot, cluster):
							break

	var res_str: String = "WIN" if (battle._is_battle_over and battle.castle.current_hp > 0) else ("LOSE" if battle._is_battle_over else "TIMEOUT")
	var hp_pct: int = int(round(battle.castle.get_hp_ratio() * 100.0))
	print("%5d | %-10s | %-7s | %7.1f | %6d%% | %5d | %6d | %6.2f | %3d | %8.2f | %10d | %9d | %5.1fs" % [
		stage_id, role_str, res_str, elapsed, hp_pct, battle._kills, bow_dmg, rate, arrows, upg_per_win, nominal_hp, nominal_gold, est_dur
	])

	battle.queue_free()
	await get_tree().process_frame


func _pick_priority_enemy(battle: BattleScene) -> EnemyBase:
	var best: EnemyBase = null
	var best_score: float = 99999.0
	for child in battle.entities.get_children():
		if child is EnemyBase:
			var e: EnemyBase = child as EnemyBase
			if e.state == EnemyBase.State.DEAD or e.position.x >= 1940.0:
				continue
			var score: float = e.position.x - (140.0 if e.flying else 0.0) - (100.0 if e.ranged else 0.0)
			if score < best_score:
				best_score = score
				best = e
	return best


func _find_charging_boss(battle: BattleScene) -> Vector2:
	if battle._active_boss != null and is_instance_valid(battle._active_boss) and battle._active_boss_behavior != null:
		if battle._active_boss_behavior.is_charging:
			return battle._active_boss.global_position
	return Vector2.ZERO


func _find_cluster_center(battle: BattleScene, min_count: int) -> Vector2:
	var living: Array[EnemyBase] = []
	for child in battle.entities.get_children():
		if child is EnemyBase:
			var e: EnemyBase = child as EnemyBase
			if e.state != EnemyBase.State.DEAD and e.position.x < 1750.0:
				living.append(e)
	if living.size() < min_count:
		return Vector2.ZERO
	var best_pos: Vector2 = Vector2.ZERO
	var best_cnt: int = 0
	for e in living:
		var cnt: int = 0
		for o in living:
			if e.position.distance_to(o.position) <= 260.0:
				cnt += 1
		if cnt > best_cnt:
			best_cnt = cnt
			best_pos = e.position
	return best_pos if best_cnt >= min_count else Vector2.ZERO


func _setup_reasonable_profile(cleared_up_to: int, replay_rate: float) -> float:
	GameState.reset_all()
	if cleared_up_to <= 0:
		return 0.0
	GameState.max_cleared_stage = cleared_up_to
	GameState.highest_unlocked_stage = cleared_up_to + 1

	# Grant boss trophies earned along the way
	var trophy_list: Array[Dictionary] = DataDB.get_all_trophies()
	for i in range(trophy_list.size()):
		if cleared_up_to >= (i + 1) * 10:
			GameState.grant_trophy(str(trophy_list[i]["id"]))

	# Apply unlock grants up to cleared_up_to
	var unlocked: Array[Dictionary] = UnlockService.newly_unlocked(0, cleared_up_to, DataDB)
	UnlockService.apply_unlock_grants(GameState, DataDB, unlocked)

	# Accumulate realistic earned gold & gems (first clear + ~1.5 replays/realm)
	var curve: Dictionary = DataDB.get_stage_curve()
	var replay_mult: float = float(curve.get("replay_gold_mult", 0.65))
	var total_gold: int = 0
	var total_gems: int = 0
	for s in range(1, cleared_up_to + 1):
		var st: Dictionary = DataDB.get_stage(s)
		var g_stage: int = _calc_stage_nominal_gold(st)
		total_gold += g_stage
		if replay_rate > 0.0:
			total_gold += int(round(float(g_stage) * replay_mult * replay_rate))
		# Assume 60% of stages 3-starred on first/second pass, plus first boss & siege gems
		if s % 2 == 1:
			total_gems += int(curve.get("first_3star_gems", 3))
		if s % 10 == 0:
			total_gems += int(curve.get("boss_first_gems", 10))
		if s % 100 == 0:
			total_gems += int(curve.get("siege_gems", 25)) + 4
	# Account for moderate bonus_gold growth over campaign
	var avg_gold_mult: float = 1.0 + minf(1.2, float(cleared_up_to) * 0.008)
	GameState.gold = int(round(float(total_gold) * avg_gold_mult))
	GameState.gems = total_gems

	# Buy & equip best unlocked crossbow, turrets, moat, and spells
	_equip_best_unlocked("weapon", cleared_up_to + 1)
	_equip_best_unlocked("turret", cleared_up_to + 1)
	_equip_best_unlocked("moat", cleared_up_to + 1)
	_equip_best_unlocked("skill", cleared_up_to + 1)

	# Spend gold evenly like a reasonable player (multishot when affordable without starving damage, then balanced stats + gear)
	var upgrades_bought: int = 0
	for _m in range(4):
		var m_cost: int = ShopService.get_stat_upgrade_cost(GameState, DataDB, "multishot")
		if m_cost > 0 and m_cost <= int(float(GameState.gold) * 0.55) and ShopService.buy_stat_upgrade(GameState, DataDB, "multishot"):
			upgrades_bought += 1
		else:
			break

	var stat_cycle: Array[String] = ["bow_damage", "fire_rate", "wall_hp", "bow_damage", "crit_chance", "mana_regen", "bonus_gold", "mana_max"]
	var safety: int = 0
	while safety < 2400:
		safety += 1
		var bought_any: bool = false
		for uid in stat_cycle:
			if UnlockService.is_upgrade_unlocked(GameState, DataDB, uid) and ShopService.buy_stat_upgrade(GameState, DataDB, uid):
				upgrades_bought += 1
				bought_any = true
		if ShopService.upgrade_item(GameState, DataDB, "weapon", GameState.equipped_weapon):
			upgrades_bought += 1
			bought_any = true
		for t_slot in range(UnlockService.get_unlocked_turret_slots(GameState, DataDB)):
			if ShopService.upgrade_item(GameState, DataDB, "turret", GameState.equipped_turrets[t_slot]):
				upgrades_bought += 1
				bought_any = true
		if UnlockService.is_moat_unlocked(GameState, DataDB):
			if ShopService.upgrade_item(GameState, DataDB, "moat", GameState.equipped_moat):
				upgrades_bought += 1
				bought_any = true
		for s_slot in range(UnlockService.get_unlocked_spell_slots(GameState, DataDB)):
			if ShopService.upgrade_item(GameState, DataDB, "skill", GameState.equipped_skills[s_slot]):
				upgrades_bought += 1
				bought_any = true
		if not bought_any:
			break

	return float(upgrades_bought) / float(maxi(1, cleared_up_to))


func _equip_best_unlocked(category: String, max_stage: int) -> void:
	var items: Array[Dictionary] = []
	match category:
		"weapon": items = DataDB.get_all_weapons()
		"turret": items = DataDB.get_all_turrets()
		"moat": items = DataDB.get_all_moats()
		"skill": items = DataDB.get_all_skills()
	items.reverse()
	var picked: Array[String] = []
	for item in items:
		var id: String = str(item["id"])
		if int(item.get("unlock_stage", 1)) > max_stage:
			continue
		if not ShopService.is_owned(GameState, category, id):
			ShopService.buy_item(GameState, DataDB, category, id)
		if ShopService.is_owned(GameState, category, id):
			picked.append(id)
			if category in ["weapon", "moat"] and picked.size() >= 1:
				break
			if category == "turret" and picked.size() >= 2:
				break
			if category == "skill" and picked.size() >= 3:
				break
	if picked.is_empty():
		return
	match category:
		"weapon": LoadoutService.equip_weapon(GameState, DataDB, picked[0])
		"moat": LoadoutService.equip_moat(GameState, picked[0])
		"turret":
			for i in range(mini(2, picked.size())):
				LoadoutService.equip_turret(GameState, i, picked[i])
		"skill":
			for i in range(mini(3, picked.size())):
				LoadoutService.equip_skill(GameState, i, picked[i])


func _calc_stage_nominal_hp(stage: Dictionary) -> int:
	var hp_mult: float = float(stage.get("hp_mult", 1.0))
	var boss_hp_mult: float = float(stage.get("boss_hp_mult", hp_mult))
	var total: int = 0
	for w in (stage.get("waves", []) as Array):
		for sp in ((w as Dictionary).get("timed_spawns", []) as Array):
			var d: Dictionary = sp as Dictionary
			var ed: Dictionary = DataDB.get_enemy(str(d.get("enemy", "grunt")))
			var mult: float = 3.0 if bool(d.get("elite", false)) else 1.0
			total += maxi(10, int(round(float(ed.get("hp", 30)) * hp_mult * mult)))
	var boss: Variant = stage.get("boss", null)
	if boss != null:
		var bd: Dictionary = DataDB.get_enemy(str(boss))
		total += maxi(10, int(round(float(bd.get("hp", 780)) * boss_hp_mult)))
	return total


func _calc_stage_nominal_gold(stage: Dictionary) -> int:
	var rew: Dictionary = stage.get("reward", {}) as Dictionary
	var total: int = int(rew.get("gold", 0))
	for w in (stage.get("waves", []) as Array):
		for sp in ((w as Dictionary).get("timed_spawns", []) as Array):
			var d: Dictionary = sp as Dictionary
			var ed: Dictionary = DataDB.get_enemy(str(d.get("enemy", "grunt")))
			var mult: int = 4 if bool(d.get("elite", false)) else 1
			total += int(ed.get("gold", 4)) * mult
	var boss: Variant = stage.get("boss", null)
	if boss != null:
		var bd: Dictionary = DataDB.get_enemy(str(boss))
		total += int(bd.get("gold", 120))
	return total

extends Node

# Headless 1->500 progression & combat curve simulator.
# Runs real BattleScene instances with a deterministic auto-aimer at key anchor stages.

const ANCHOR_STAGES: Array[int] = [1, 5, 10, 11, 20, 50, 80, 81, 100, 200, 500]


func _ready() -> void:
	var original: Dictionary = GameState.to_save_dict()
	print("=== DEFENDER IV 1->500 BALANCE SIMULATION ===")
	print("Stage | Setup | Result | Time(s) | WallHP | Kills | BowDmg | Rate/s | Arrows | StageHP | StageGold")

	# 1) Stage 1 clean start (0 upgrades, no spells)
	await _run_case(1, "Clean(0)", false, func() -> void:
		GameState.reset_all()
	)

	# 2) Stage 5 clean vs light early spend (~1000g, 5 gems earned in 1-4)
	await _run_case(5, "Clean(0)", false, func() -> void:
		GameState.reset_all()
	)
	await _run_case(5, "Earned(1-4)", true, func() -> void:
		_setup_earned_profile(4)
	)

	# 3) Stage 10 clean vs earned (1-9)
	await _run_case(10, "Clean(0)", false, func() -> void:
		GameState.reset_all()
	)
	await _run_case(10, "Earned(1-9)", true, func() -> void:
		_setup_earned_profile(9)
	)

	# 4) Stage 11 with earned (1-10 incl. Stage 10 boss)
	await _run_case(11, "Earned(1-10)", true, func() -> void:
		_setup_earned_profile(10)
	)

	# 5) Mid & late anchors with realistic earned budgets
	for st in [20, 50, 80, 81, 100, 200, 500]:
		await _run_case(st, "Earned(1-%d)" % (st - 1), true, func() -> void:
			_setup_earned_profile(st - 1)
		)

	# 6) Maxed stress test on Stage 500
	await _run_case(500, "Maxed", true, func() -> void:
		_setup_maxed_profile()
	)

	GameState.load_from_dict(original)
	print("=== SIMULATION DONE ===")
	get_tree().quit(0)


func _run_case(stage_id: int, label: String, use_spells: bool, setup_fn: Callable) -> void:
	setup_fn.call()
	GameState.current_stage = stage_id
	GameState.highest_unlocked_stage = maxi(GameState.highest_unlocked_stage, stage_id)

	var stage_data: Dictionary = DataDB.get_stage(stage_id)
	var nominal_hp: int = _calc_stage_nominal_hp(stage_data)
	var nominal_gold: int = _calc_stage_nominal_gold(stage_data)

	var battle: BattleScene = load("res://scenes/battle/battle.tscn").instantiate() as BattleScene
	battle.enable_wave_cards = false
	add_child(battle)

	var bow_dmg: int = battle.archer.arrow_damage
	var rate: float = 1.0 / maxf(0.01, battle.archer.fire_interval)
	var arrows: int = battle.archer.arrow_count

	# Step simulation with real Godot physics frames (--fixed-fps 60)
	var dt: float = 1.0 / 60.0
	var elapsed: float = 0.0
	var max_sim: float = 140.0
	var aim_timer: float = 0.0
	var spell_timer: float = 0.0

	battle.archer._is_holding = true
	while not battle._is_battle_over and elapsed < max_sim:
		await get_tree().physics_frame
		elapsed += dt
		aim_timer += dt
		spell_timer += dt

		if aim_timer >= 0.10:
			aim_timer = 0.0
			var target: EnemyBase = _pick_front_enemy(battle)
			if target != null:
				var lead_x: float = target.global_position.x - target.move_speed * 0.14
				var aim_pos: Vector2 = Vector2(lead_x, target.global_position.y - 36.0)
				var dir: Vector2 = aim_pos - battle.archer._bow_pivot.global_position
				if dir.x < 16.0:
					dir.x = 16.0
				battle.archer._target_angle = clampf(dir.angle(), deg_to_rad(-65.0), deg_to_rad(65.0))
				battle.archer._is_holding = true
			else:
				battle.archer._is_holding = false

		if use_spells and spell_timer >= 1.2:
			spell_timer = 0.0
			var cluster: Vector2 = _find_cluster_center(battle, 3)
			if cluster != Vector2.ZERO:
				for slot in range(3):
					if battle._skill_controller.commit_slot_at(slot, cluster):
						break

	var res_str: String = "WIN" if (battle._is_battle_over and battle.castle.current_hp > 0) else ("LOSE" if battle._is_battle_over else "TIMEOUT")
	var hp_str: String = "%d/%d" % [battle.castle.current_hp, battle.castle.max_hp]
	print("%5d | %-14s | %-7s | %6.1f | %-11s | %5d | %6d | %6.2f | %6d | %9d | %9d" % [
		stage_id, label, res_str, elapsed, hp_str, battle._kills, bow_dmg, rate, arrows, nominal_hp, nominal_gold
	])

	battle.queue_free()
	await get_tree().process_frame


func _step_tree(root: Node, dt: float) -> void:
	if root.is_processing():
		root._process(dt)
	if root.is_physics_processing():
		root._physics_process(dt)
	for child in root.get_children():
		if is_instance_valid(child) and not child.is_queued_for_deletion():
			_step_tree(child, dt)


func _pick_front_enemy(battle: BattleScene) -> EnemyBase:
	var best: EnemyBase = null
	var best_x: float = 99999.0
	for child in battle.entities.get_children():
		if child is EnemyBase:
			var e: EnemyBase = child as EnemyBase
			if e.state != EnemyBase.State.DEAD and e.position.x < best_x and e.position.x < 1940.0:
				best_x = e.position.x
				best = e
	return best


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


func _setup_earned_profile(cleared_up_to: int) -> void:
	GameState.reset_all()
	GameState.highest_unlocked_stage = cleared_up_to + 1
	var total_gold: int = 0
	var total_gems: int = 0
	for s in range(1, cleared_up_to + 1):
		var st: Dictionary = DataDB.get_stage(s)
		total_gold += _calc_stage_nominal_gold(st)
		var rew: Dictionary = st.get("reward", {}) as Dictionary
		total_gems += int(rew.get("gems", 0))
	GameState.gold = total_gold
	GameState.gems = total_gems

	# Buy best available weapon & equip
	var weapons: Array[Dictionary] = DataDB.get_all_weapons()
	weapons.reverse()
	for w in weapons:
		var wid: String = str(w["id"])
		if int(w.get("unlock_stage", 1)) <= cleared_up_to + 1:
			if not GameState.owned_weapons.has(wid):
				InventoryService.unlock_weapon(GameState, DataDB, wid)
			if GameState.owned_weapons.has(wid):
				InventoryService.equip_weapon(GameState, DataDB, wid)
				break

	# Spend gems sensibly: multishot -> turret_slots -> lava_moat
	for uid in ["multishot", "turret_slots", "lava_moat", "multishot", "turret_slots", "multishot", "multishot"]:
		_try_buy_upgrade(uid)

	# Buy arrow_turret for slot 1 if unlocked
	if cleared_up_to + 1 >= 3:
		InventoryService.unlock_turret(GameState, DataDB, "arrow_turret")
		InventoryService.equip_turret(GameState, 1, "arrow_turret")

	# Spend gold greedily across bow_damage, fire_rate, weapon level, wall_hp, turret_damage, mana_regen
	var safety: int = 0
	while safety < 600:
		safety += 1
		var bought: bool = false
		for uid in ["bow_damage", "fire_rate", "crit_chance", "wall_hp", "turret_damage", "spell_power", "mana_regen"]:
			if _try_buy_upgrade(uid):
				bought = true
		if InventoryService.level_up_weapon(GameState, DataDB, GameState.equipped_weapon):
			bought = true
		if not bought:
			break


func _setup_maxed_profile() -> void:
	GameState.reset_all()
	GameState.highest_unlocked_stage = 500
	GameState.gold = 99999999
	GameState.gems = 9999
	for u in DataDB.get_all_upgrades():
		GameState.set_upgrade_level(str(u["id"]), int(u.get("max_level", 10)))
	InventoryService.unlock_weapon(GameState, DataDB, "void_bow")
	GameState.owned_weapons["void_bow"] = {"level": 50, "tier": 3}
	InventoryService.equip_weapon(GameState, DataDB, "void_bow")
	InventoryService.unlock_turret(GameState, DataDB, "laser_turret")
	GameState.owned_turrets["laser_turret"] = {"level": 40}
	InventoryService.equip_turret(GameState, 0, "laser_turret")
	InventoryService.unlock_turret(GameState, DataDB, "lightning_turret")
	GameState.owned_turrets["lightning_turret"] = {"level": 40}
	InventoryService.equip_turret(GameState, 1, "lightning_turret")
	InventoryService.unlock_wall(GameState, DataDB, "cyber_wall")
	InventoryService.equip_wall(GameState, "cyber_wall")
	InventoryService.unlock_moat(GameState, DataDB, "acid_moat")
	InventoryService.equip_moat(GameState, "acid_moat")


func _try_buy_upgrade(uid: String) -> bool:
	var u: Dictionary = DataDB.get_upgrade(uid)
	if u.is_empty():
		return false
	var lvl: int = GameState.get_upgrade_level(uid)
	if lvl >= int(u.get("max_level", 1)):
		return false
	var cost: int = DataDB.get_upgrade_cost(u, lvl)
	var cur: String = str(u.get("currency", "gold"))
	if GameState.spend_currency(cur, cost):
		GameState.set_upgrade_level(uid, lvl + 1)
		return true
	return false


func _calc_stage_nominal_hp(stage: Dictionary) -> int:
	var hp_mult: float = float(stage.get("hp_mult", 1.0))
	var total: int = 0
	for w in (stage.get("waves", []) as Array):
		for sp in ((w as Dictionary).get("spawns", []) as Array):
			var ed: Dictionary = DataDB.get_enemy(str((sp as Dictionary).get("enemy", "grunt")))
			var hp: int = maxi(10, int(round(float(ed.get("hp", 30)) * hp_mult)))
			total += hp * int((sp as Dictionary).get("count", 1))
	var boss: Variant = stage.get("boss", null)
	if boss != null:
		var bd: Dictionary = DataDB.get_enemy(str(boss))
		total += maxi(10, int(round(float(bd.get("hp", 780)) * hp_mult)))
	return total


func _calc_stage_nominal_gold(stage: Dictionary) -> int:
	var rew: Dictionary = stage.get("reward", {}) as Dictionary
	var total: int = int(rew.get("gold", 0))
	for w in (stage.get("waves", []) as Array):
		for sp in ((w as Dictionary).get("spawns", []) as Array):
			var ed: Dictionary = DataDB.get_enemy(str((sp as Dictionary).get("enemy", "grunt")))
			total += int(ed.get("gold", 4)) * int((sp as Dictionary).get("count", 1))
	var boss: Variant = stage.get("boss", null)
	if boss != null:
		var bd: Dictionary = DataDB.get_enemy(str(boss))
		total += int(bd.get("gold", 120))
	return total

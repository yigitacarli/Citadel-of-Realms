extends Node

const EndlessWaveGen = preload("res://scripts/endless_wave_generator.gd")
const ENEMY_SCENE: PackedScene = preload("res://scenes/enemies/enemy_base.tscn")
const ENEMY_PROJ_SCENE: PackedScene = preload("res://scenes/projectiles/enemy_projectile.tscn")

var _passed: int = 0
var _failed: int = 0


func _ready() -> void:
	var original: Dictionary = GameState.to_save_dict()
	_test_deterministic_trickle_flow()
	await _test_stage30_siege_spell_vuln_and_parabolic_arc()
	await _test_cycle2_dual_boss_and_hud_failover()
	_test_endless_wave15_enrage()
	GameState.load_from_dict(original)
	print("P2 flow & siege tests finished: %d passed, %d failed" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _check(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("FAIL [%s]" % label)


func _test_deterministic_trickle_flow() -> void:
	for n in [1, 10, 30, 39, 90, 100, 500]:
		var a: Dictionary = StageGenerator.build(n, DataDB)
		var b: Dictionary = StageGenerator.build(n, DataDB)
		_check(JSON.stringify(a) == JSON.stringify(b), "P2 stage %d remains 100%% deterministic" % n)

	var trickle_total: int = 0
	var stage1_non_grunt_trickle: int = 0
	var s1: Dictionary = StageGenerator.build(1, DataDB)
	for w in (s1.get("waves", []) as Array):
		for sp in ((w as Dictionary).get("timed_spawns", []) as Array):
			var d: Dictionary = sp as Dictionary
			if bool(d.get("trickle", false)):
				trickle_total += 1
				if str(d.get("enemy", "")) != "grunt":
					stage1_non_grunt_trickle += 1
	for n in range(2, 16):
		var st: Dictionary = StageGenerator.build(n, DataDB)
		for w in (st.get("waves", []) as Array):
			for sp in ((w as Dictionary).get("timed_spawns", []) as Array):
				if bool((sp as Dictionary).get("trickle", false)):
					trickle_total += 1
	_check(trickle_total >= 15, "Deterministic gap-fill trickle populates idle windows across stages 1..15 (got %d)" % trickle_total)
	_check(stage1_non_grunt_trickle == 0, "Stage 1 trickle only spawns grunts")
	_check(is_equal_approx(CombatFeel.WAVE_BREATHER_S, 1.0), "Wave breather tightened to 1.0s")


func _test_stage30_siege_spell_vuln_and_parabolic_arc() -> void:
	_check(_count_stage_catapults(29) == 0, "Stage 29 (<30) has no surprise siege catapults")
	_check(_count_stage_catapults(30) == 1, "Stage 30 introduces 1 surprise siege catapult")
	_check(_count_stage_catapults(38) == 1, "Stage 38 (slot 8) has 1 surprise siege catapult")
	_check(_count_stage_catapults(39) == 1, "Stage 39 (slot 9) has 1 surprise siege catapult")
	_check(_count_stage_catapults(79) == 2, "Stage 79 (slot 9, >=70) has 2 surprise siege catapults")

	# Parabolic arc test on heavy EnemyProjectile
	var proj: EnemyProjectile = ENEMY_PROJ_SCENE.instantiate() as EnemyProjectile
	add_child(proj)
	var landed: Dictionary = {"hit": false, "heavy": false, "dmg": 0}
	proj.hit_wall.connect(func(d: int, h: bool) -> void:
		landed["hit"] = true
		landed["heavy"] = h
		landed["dmg"] = d
	)
	var start_y: float = 600.0
	proj.setup(Vector2(1260.0, start_y), 260.0, 35, true, 500.0)
	var min_y: float = start_y
	for _step in range(150):
		if not is_instance_valid(proj) or bool(landed["hit"]):
			break
		proj._physics_process(0.02)
		if is_instance_valid(proj):
			min_y = minf(min_y, proj.position.y)
	_check(min_y < start_y - 60.0, "Heavy siege boulder arcs upward mid-flight (min_y=%.1f < %.1f)" % [min_y, start_y - 60.0])
	_check(bool(landed["hit"]) and bool(landed["heavy"]) and int(landed["dmg"]) == 35, "Heavy siege boulder delivers hit_wall(35, true)")

	# Spell vulnerability + gold-only reward for non-100 surprise catapult
	GameState.reset_all()
	GameState.highest_unlocked_stage = 39
	GameState.current_stage = 39
	var battle: BattleScene = load("res://scenes/battle/battle.tscn").instantiate() as BattleScene
	add_child(battle)
	await get_tree().process_frame

	var normal_e: EnemyBase = ENEMY_SCENE.instantiate() as EnemyBase
	var siege_e: EnemyBase = ENEMY_SCENE.instantiate() as EnemyBase
	battle.entities.add_child(normal_e)
	battle.entities.add_child(siege_e)
	normal_e.position = Vector2(900.0, 500.0)
	siege_e.position = Vector2(920.0, 500.0)
	normal_e.setup_from_dict({"id": "ranged", "hp": 1000, "atk": 10, "def": 0, "speed": 60.0, "element": "none"}, 260.0)
	siege_e.setup_from_dict({"id": "ranged", "hp": 1000, "atk": 10, "def": 0, "speed": 60.0, "element": "none"}, 260.0)
	siege_e.set_meta("is_siege_engine", true)
	siege_e.set_meta("siege_reward", "gold")

	var targets: Array[EnemyBase] = [normal_e, siege_e]
	battle._skill_controller.call("_execute_skill", "lightning_strike", "wind", Vector2(910.0, 500.0), 100, 260.0, {"stun_duration": 1.0}, targets)
	var dmg_normal: int = 1000 - normal_e.current_hp
	var dmg_siege: int = 1000 - siege_e.current_hp
	_check(dmg_siege >= int(round(float(dmg_normal) * CombatFeel.SIEGE_SPELL_DAMAGE_MULT)) - 2, "Spells deal 1.9x bonus damage to Siege Catapults (%d vs %d)" % [dmg_siege, dmg_normal])

	var gold_before: int = battle._gold_earned
	var gems_before: int = battle._siege_bonus_gems
	battle._on_siege_engine_destroyed(siege_e)
	_check(battle._gold_earned >= gold_before + 80, "Non-100 surprise catapult awards bonus gold")
	_check(battle._siege_bonus_gems == gems_before, "Non-100 surprise catapult does not farm gems")

	battle.queue_free()
	await get_tree().process_frame


func _test_cycle2_dual_boss_and_hud_failover() -> void:
	var s10: Dictionary = StageGenerator.build(10, DataDB)
	var s80: Dictionary = StageGenerator.build(80, DataDB)
	var s90: Dictionary = StageGenerator.build(90, DataDB)
	var s100: Dictionary = StageGenerator.build(100, DataDB)
	_check(s10.get("escort_boss", null) == null and s80.get("escort_boss", null) == null, "Cycle 1 bosses have no escort boss")
	var eb90: String = str(s90.get("escort_boss", ""))
	var eb100: String = str(s100.get("escort_boss", ""))
	_check(not eb90.is_empty() and DataDB.has_enemy(eb90), "Stage 90 (Cycle 2) assigns valid escort boss (%s)" % eb90)
	_check(not eb100.is_empty() and DataDB.has_enemy(eb100), "Stage 100 (Cycle 2 Siege) assigns valid escort boss (%s)" % eb100)

	GameState.reset_all()
	GameState.highest_unlocked_stage = 90
	GameState.current_stage = 90
	var battle: BattleScene = load("res://scenes/battle/battle.tscn").instantiate() as BattleScene
	add_child(battle)
	await get_tree().process_frame

	var total_waves: int = (battle._stage_def.get("waves", []) as Array).size()
	battle.wave_spawner._current_wave = total_waves - 2
	battle.wave_spawner.call("_begin_next_wave")
	var queued_bosses: int = 0
	var queued_escorts: int = 0
	for entry in battle.wave_spawner._spawn_queue:
		var d: Dictionary = entry as Dictionary
		if bool(d.get("is_boss", false)):
			queued_bosses += 1
			if bool(d.get("is_escort_boss", false)):
				queued_escorts += 1
	_check(queued_bosses == 2 and queued_escorts == 1, "Stage 90 final wave queues main boss + 1 escort boss")

	# Verify HUD failover when main boss dies while escort boss survives
	var main_b: EnemyBase = battle.wave_spawner.call("_spawn_enemy", str(s90["boss"]), true, 760.0) as EnemyBase
	var escort_b: EnemyBase = battle.wave_spawner.call("_spawn_enemy", eb90, true, 330.0, 0.0, false, "", 0.55, false, "gems", true) as EnemyBase
	_check(battle._active_boss == main_b, "Main boss stays primary HUD boss after escort spawns")
	main_b.take_hit(main_b.max_hp * 5, 0.0, "none", false, 1.0)
	_check(battle._active_boss == escort_b, "HUD seamlessly switches to surviving escort boss when main boss dies")
	_check(bool(battle._battle_hud.call("is_boss_bar_visible")), "Boss HP bar stays visible for surviving escort boss")
	escort_b.take_hit(escort_b.max_hp * 5, 0.0, "none", false, 1.0)
	_check(not bool(battle._battle_hud.call("is_boss_bar_visible")), "Boss HP bar hides once both bosses are defeated")

	battle.queue_free()
	await get_tree().process_frame


func _test_endless_wave15_enrage() -> void:
	var realms: Array[Dictionary] = DataDB.get_all_realms()
	var w10: Dictionary = EndlessWaveGen.build_wave(10, realms)
	var w15: Dictionary = EndlessWaveGen.build_wave(15, realms)
	var w16: Dictionary = EndlessWaveGen.build_wave(16, realms)
	var w20: Dictionary = EndlessWaveGen.build_wave(20, realms)

	_check(not bool(w15.get("enrage", false)), "Endless wave 15 is not enraged yet")
	_check(bool(w16.get("enrage", false)) and bool(w20.get("enrage", false)), "Endless waves 16 and 20 activate enrage")
	var pre_jump: float = float(w15["hp_mult"]) - float(w10["hp_mult"])
	var enrage_jump: float = float(w20["hp_mult"]) - float(w15["hp_mult"])
	_check(enrage_jump > pre_jump * 1.8, "Endless enrage dramatically steepens HP scaling after wave 15 (%.2f vs %.2f)" % [enrage_jump, pre_jump])


func _count_stage_catapults(stage_id: int) -> int:
	var st: Dictionary = StageGenerator.build(stage_id, DataDB)
	var count: int = 0
	for w in (st.get("waves", []) as Array):
		for sp in ((w as Dictionary).get("timed_spawns", []) as Array):
			if bool((sp as Dictionary).get("is_siege_engine", false)):
				count += 1
	return count

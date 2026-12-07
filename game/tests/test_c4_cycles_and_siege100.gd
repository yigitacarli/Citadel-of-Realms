extends Node

var _passed: int = 0
var _failed: int = 0


func _ready() -> void:
	var original: Dictionary = GameState.to_save_dict()
	_test_c4_mixed_encounters()
	await _test_cycles_2_and_3_rules_and_atmospheres()
	await _test_siege_100_setpiece()
	GameState.load_from_dict(original)
	print("C4 Cycles 2-3 & Siege 100 tests finished: %d passed, %d failed" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _check(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("FAIL [%s]" % label)


func _test_c4_mixed_encounters() -> void:
	var c4_encs: Array[Dictionary] = []
	for enc in DataDB.get_all_encounters():
		if str(enc.get("id", "")).begins_with("c4_"):
			c4_encs.append(enc)
			_check(not str(enc.get("question", "")).strip_edges().is_empty(), "%s has tactical question" % str(enc["id"]))
	_check(c4_encs.size() >= 10, "C4 adds >= 10 mixed cross-realm encounters (%d)" % c4_encs.size())

	# Verify Cycle 2-3 stages pick C4 mixed encounters while Cycle 1 never picks them
	var c1_picked_c4: int = 0
	for n in range(1, 81):
		var st: Dictionary = StageGenerator.build(n, DataDB)
		for eid in (st.get("encounters_used", []) as Array):
			if str(eid).begins_with("c4_"):
				c1_picked_c4 += 1
	_check(c1_picked_c4 == 0, "Cycle 1 stages 1..80 never leak C4 mixed encounters")

	var c23_used: Dictionary = {}
	for n in range(81, 241):
		var st: Dictionary = StageGenerator.build(n, DataDB)
		for eid in (st.get("encounters_used", []) as Array):
			if str(eid).begins_with("c4_"):
				c23_used[str(eid)] = true
	_check(c23_used.size() >= 8, "Cycles 2-3 actively showcase C4 mixed encounters (%d/10 distinct)" % c23_used.size())


func _test_cycles_2_and_3_rules_and_atmospheres() -> void:
	# Cycle 2 (Stage 81): Gece + MoonlightWash + elites_in_pool
	var st81: Dictionary = StageGenerator.build(81, DataDB)
	_check(int(st81.get("cycle", 0)) == 2 and "elites_in_pool" in (st81.get("cycle_rules", []) as Array), "Stage 81 is Cycle 2 with elites_in_pool")
	var atmo2 := RealmAtmosphere.new()
	add_child(atmo2)
	atmo2.setup("forest", 260.0)
	atmo2.apply_cycle_atmosphere(2, "Gece", st81.get("atmosphere", {}) as Dictionary)
	_check(atmo2.get_node_or_null("MoonlightWash") != null, "Cycle 2 Gece adds MoonlightWash atmosphere node")
	_check(atmo2.get_node_or_null("CycleParticles") != null, "Cycle 2 Gece spawns fireflies particles")
	atmo2.queue_free()

	# Cycle 3 (Stage 161): Firtina + StormLightningFlash + cross_realm_mix
	var st161: Dictionary = StageGenerator.build(161, DataDB)
	_check(int(st161.get("cycle", 0)) == 3 and "cross_realm_mix" in (st161.get("cycle_rules", []) as Array), "Stage 161 is Cycle 3 with cross_realm_mix")
	var atmo3 := RealmAtmosphere.new()
	add_child(atmo3)
	atmo3.setup("forest", 260.0)
	atmo3.apply_cycle_atmosphere(3, "Fırtına", st161.get("atmosphere", {}) as Dictionary)
	_check(atmo3.get_node_or_null("StormLightningFlash") != null, "Cycle 3 Firtina adds StormLightningFlash overlay")
	atmo3._lightning_timer = 0.01
	atmo3._process(0.02)
	_check(atmo3._flash_alpha > 0.1, "Cycle 3 storm lightning flash pulses cleanly")
	atmo3.queue_free()
	await get_tree().process_frame


func _test_siege_100_setpiece() -> void:
	var st100: Dictionary = StageGenerator.build(100, DataDB)
	_check(bool(st100.get("is_siege", false)), "Stage 100 is Siege stage")
	_check(st100.get("escort_boss", null) != null, "Stage 100 has Cycle 2 escort boss")

	# Verify pincer encounter picked on Siege 100
	var has_pincer: bool = false
	for eid in (st100.get("encounters_used", []) as Array):
		for enc in DataDB.get_all_encounters():
			if str(enc.get("id", "")) == str(eid) and "pincer" in (enc.get("tags", []) as Array):
				has_pincer = true
	_check(has_pincer, "Siege 100 includes two-front pincer encounter")

	GameState.reset_all()
	GameState.highest_unlocked_stage = 100
	GameState.current_stage = 100
	var battle: BattleScene = load("res://scenes/battle/battle.tscn").instantiate() as BattleScene
	add_child(battle)
	await get_tree().process_frame
	var total_waves: int = (battle._stage_def.get("waves", []) as Array).size()
	battle.wave_spawner._current_wave = total_waves - 2
	battle.wave_spawner.call("_begin_next_wave")
	var cats: int = 0
	var bosses: int = 0
	for entry in battle.wave_spawner._spawn_queue:
		var d: Dictionary = entry as Dictionary
		if bool(d.get("is_siege_engine", false)):
			cats += 1
		if bool(d.get("is_boss", false)):
			bosses += 1
	_check(cats == 2 and bosses == 2, "Siege 100 final wave queues 2 catapults + 2 bosses (cats=%d, bosses=%d)" % [cats, bosses])
	battle.queue_free()
	await get_tree().process_frame

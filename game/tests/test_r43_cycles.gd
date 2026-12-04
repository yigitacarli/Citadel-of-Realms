extends Node

var _passed: int = 0
var _failed: int = 0


func _ready() -> void:
	var original: Dictionary = GameState.to_save_dict()
	await _test_four_cycle_atmospheres_and_rules()
	await _test_cycle_6_extra_rules()
	GameState.load_from_dict(original)
	print("R4.3 Cycles & Atmosphere tests finished: %d passed, %d failed" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _check(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("FAIL [%s]" % label)


func _spawn_battle_at(stage_id: int) -> BattleScene:
	GameState.reset_all()
	GameState.highest_unlocked_stage = stage_id
	GameState.current_stage = stage_id
	var battle: BattleScene = load("res://scenes/battle/battle.tscn").instantiate() as BattleScene
	add_child(battle)
	await get_tree().process_frame
	return battle


func _test_four_cycle_atmospheres_and_rules() -> void:
	var seen_particles: Dictionary = {}
	var seen_tints: Dictionary = {}

	# 1) Stage 81 — Cycle 2: Gece (fireflies + elites_in_pool)
	var b81: BattleScene = await _spawn_battle_at(81)
	var a81: Node = b81._atmosphere
	_check(int(a81.get("active_cycle")) == 2, "Stage 81 is Cycle 2 (Gece)")
	_check(str(a81.get("active_cycle_particles")) == "fireflies", "Stage 81 uses fireflies particles")
	_check(a81.get_node_or_null("CycleColorVeil") != null and a81.get_node_or_null("CycleParticles") != null, "Stage 81 renders night veil & particles")
	seen_particles[str(a81.get("active_cycle_particles"))] = true
	seen_tints[(a81.get("active_tint") as Color).to_html()] = true

	var st81_elites: int = 0
	for w in (b81._stage_def.get("waves", []) as Array):
		for sp in ((w as Dictionary).get("timed_spawns", []) as Array):
			if bool((sp as Dictionary).get("elite", false)):
				st81_elites += 1
	_check(st81_elites >= 1, "Cycle 2 rule (elites_in_pool) adds elite to slot-1 stage 81 (got %d)" % st81_elites)
	b81.queue_free()
	await get_tree().process_frame

	# 2) Stage 161 — Cycle 3: Fırtına (rain + cross_realm_mix)
	var b161: BattleScene = await _spawn_battle_at(161)
	var a161: Node = b161._atmosphere
	_check(int(a161.get("active_cycle")) == 3, "Stage 161 is Cycle 3 (Fırtına)")
	_check(str(a161.get("active_cycle_particles")) == "rain", "Stage 161 uses rain particles")
	seen_particles[str(a161.get("active_cycle_particles"))] = true
	seen_tints[(a161.get("active_tint") as Color).to_html()] = true

	var non_forest_found: bool = false
	for sid in range(161, 166):
		var st: Dictionary = StageGenerator.build(sid, DataDB)
		for w in (st.get("waves", []) as Array):
			for sp in ((w as Dictionary).get("timed_spawns", []) as Array):
				var eid: String = str((sp as Dictionary).get("enemy", ""))
				if not (eid in ["grunt", "runner", "flyer", "ranged", "tank"]):
					non_forest_found = true
	_check(non_forest_found, "Cycle 3 rule (cross_realm_mix) mixes enemies from other realms in 161..165")
	b161.queue_free()
	await get_tree().process_frame

	# 3) Stage 241 (+ boss test at 260) — Cycle 4: Kan Ayı (embers + boss_phase2_all)
	var b241: BattleScene = await _spawn_battle_at(241)
	var a241: Node = b241._atmosphere
	_check(int(a241.get("active_cycle")) == 4, "Stage 241 is Cycle 4 (Kan Ayı)")
	_check(str(a241.get("active_cycle_particles")) == "embers", "Stage 241 uses embers particles")
	seen_particles[str(a241.get("active_cycle_particles"))] = true
	seen_tints[(a241.get("active_tint") as Color).to_html()] = true
	b241.queue_free()
	await get_tree().process_frame

	# Non-50 boss stage 260 in Cycle 4 must enable Phase 2 because of boss_phase2_all!
	var b260: BattleScene = await _spawn_battle_at(260)
	var boss260: EnemyBase = b260.wave_spawner.call("_spawn_enemy", "boss_desert", true) as EnemyBase
	var bb260: BossBehavior = boss260.get_node_or_null("BossBehavior") as BossBehavior
	_check(bb260 != null and bb260.allow_phase2, "Cycle 4 rule (boss_phase2_all) enables Phase 2 on regular boss stage 260")
	b260.queue_free()
	await get_tree().process_frame

	# 4) Stage 321 — Cycle 5: Sis (fog + shielded_variants)
	var b321: BattleScene = await _spawn_battle_at(321)
	var a321: Node = b321._atmosphere
	_check(int(a321.get("active_cycle")) == 5, "Stage 321 is Cycle 5 (Sis)")
	_check(str(a321.get("active_cycle_particles")) == "fog", "Stage 321 uses fog particles")
	_check(a321.get_node_or_null("FogBankSprite") != null, "Stage 321 renders right-side FogBankSprite")
	seen_particles[str(a321.get("active_cycle_particles"))] = true
	seen_tints[(a321.get("active_tint") as Color).to_html()] = true

	var tank321: EnemyBase = b321.wave_spawner.call("_spawn_enemy", "tank", false, 540.0) as EnemyBase
	_check(tank321 != null and tank321.front_shield_ratio >= 0.49, "Cycle 5 rule (shielded_variants) gives tank 50%% front shield")
	tank321.position.x = 1620.0
	CycleRules.tick_battle_rules(b321.entities, b321._stage_def.get("cycle_rules", []) as Array, 0.05)
	_check(tank321.modulate.a < 0.45, "Cycle 5 rule (fog) fades enemy on right 35%% of arena (alpha=%.2f)" % tank321.modulate.a)
	tank321.position.x = 750.0
	CycleRules.tick_battle_rules(b321.entities, b321._stage_def.get("cycle_rules", []) as Array, 0.05)
	_check(tank321.modulate.a >= 0.98, "Cycle 5 rule (fog) reveals enemy after leaving fog band")

	b321.queue_free()
	await get_tree().process_frame

	_check(seen_particles.size() == 4, "All 4 cycles (81/161/241/321) have distinct particle styles (%d == 4)" % seen_particles.size())
	_check(seen_tints.size() == 4, "All 4 cycles (81/161/241/321) have distinct tint colors (%d == 4)" % seen_tints.size())


func _test_cycle_6_extra_rules() -> void:
	# Verify haste and regen_aura rule functions directly
	var packed_g: PackedScene = load("res://scenes/enemies/grunt.tscn") as PackedScene
	var packed_r: PackedScene = load("res://scenes/enemies/ranged.tscn") as PackedScene
	var container := Node2D.new()
	add_child(container)

	var grunt: EnemyBase = packed_g.instantiate() as EnemyBase
	container.add_child(grunt)
	grunt.setup_from_dict(DataDB.get_enemy("grunt"), 260.0)
	var base_spd: float = grunt.move_speed
	CycleRules.apply_on_enemy_spawn(grunt, ["haste"])
	_check(grunt.move_speed > base_spd * 1.09, "haste rule increases speed by +10%%")

	var healer: EnemyBase = packed_r.instantiate() as EnemyBase
	container.add_child(healer)
	healer.setup_from_dict(DataDB.get_enemy("ranged"), 260.0)
	grunt.position = Vector2(900.0, 540.0)
	healer.position = Vector2(980.0, 540.0)
	CycleRules.apply_on_enemy_spawn(healer, ["regen_aura"])
	grunt.current_hp = maxi(1, grunt.max_hp / 2)
	var hp_before: int = grunt.current_hp
	CycleRules.tick_battle_rules(container, ["regen_aura"], 2.1)
	_check(grunt.current_hp > hp_before, "regen_aura rule heals nearby ally")

	container.queue_free()

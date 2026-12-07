extends Node

const ENEMY_SCENE: PackedScene = preload("res://scenes/enemies/enemy_base.tscn")

var _passed: int = 0
var _failed: int = 0


func _ready() -> void:
	var original: Dictionary = GameState.to_save_dict()
	await _test_four_boss_personalities()
	await _test_hopper_and_seed_turret_archetypes()
	GameState.load_from_dict(original)
	print("P4 boss personalities & archetypes tests finished: %d passed, %d failed" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _check(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("FAIL [%s]" % label)


func _test_four_boss_personalities() -> void:
	# Verify bosses.json assigns all 4 distinct personalities across the 8 realm bosses
	var seen: Dictionary = {}
	for bid in ["boss_forest", "boss_desert", "boss_snow", "boss_volcano", "boss_shadow", "boss_steampunk", "boss_cyberpunk", "boss_cosmic"]:
		var bcfg: Dictionary = DataDB.get_boss(bid)
		var p: String = str(bcfg.get("personality", ""))
		_check(p in ["dasher", "barrier", "summoner", "barrage"], "%s has valid personality (%s)" % [bid, p])
		seen[p] = true
	_check(seen.size() == 4, "All 4 boss personalities represented in bosses.json")

	GameState.reset_all()
	GameState.max_cleared_stage = 60
	GameState.highest_unlocked_stage = 61
	GameState.current_stage = 40
	var battle: BattleScene = load("res://scenes/battle/battle.tscn").instantiate() as BattleScene
	add_child(battle)
	await get_tree().process_frame

	# 1) Barrier boss (boss_forest): raises 55% front shield, spell shatters it
	var b_bar: EnemyBase = battle.wave_spawner.call("_spawn_enemy", "boss_forest", true) as EnemyBase
	var bb_bar: BossBehavior = b_bar.get_node_or_null("BossBehavior") as BossBehavior
	_check(bb_bar != null and bb_bar.personality == "barrier", "boss_forest attached with 'barrier' personality")
	_check(bb_bar.trigger_personality_action_now(), "barrier boss activates barrier")
	_check(bb_bar.barrier_active and b_bar.front_shield_ratio >= 0.50, "barrier grants >=50% frontal shield")
	var broken: Dictionary = {"ok": false}
	bb_bar.barrier_broken.connect(func(_p: Vector2) -> void: broken["ok"] = true)
	var hp_before: int = b_bar.current_hp
	_check(bb_bar.on_spell_hit(100), "spell hit shatters boss barrier")
	_check(not bb_bar.barrier_active and b_bar.front_shield_ratio <= 0.01 and bool(broken["ok"]) and b_bar.current_hp < hp_before, "shattered barrier clears shield & deals bonus damage")

	# 2) Dasher boss (boss_volcano): surges forward across battlefield
	var b_dash: EnemyBase = battle.wave_spawner.call("_spawn_enemy", "boss_volcano", true) as EnemyBase
	var bb_dash: BossBehavior = b_dash.get_node_or_null("BossBehavior") as BossBehavior
	b_dash.position.x = 1400.0
	var start_x: float = b_dash.position.x
	_check(bb_dash.personality == "dasher" and bb_dash.trigger_personality_action_now(), "boss_volcano triggers dasher surge")
	for _i in range(25):
		bb_dash._process(0.02)
	_check(b_dash.position.x < start_x - 120.0, "dasher boss surges forward (%.1f < %.1f)" % [b_dash.position.x, start_x - 120.0])

	# 3) Summoner boss (boss_shadow): calls adds immediately on personality action
	var b_sum: EnemyBase = battle.wave_spawner.call("_spawn_enemy", "boss_shadow", true) as EnemyBase
	var bb_sum: BossBehavior = b_sum.get_node_or_null("BossBehavior") as BossBehavior
	var cnt_before: int = battle.entities.get_child_count()
	_check(bb_sum.personality == "summoner" and bb_sum.trigger_personality_action_now(), "boss_shadow triggers summoner action")
	_check(battle.entities.get_child_count() >= cnt_before + 2, "summoner boss spawns reinforcements")

	# 4) Barrage boss (boss_steampunk): launches 3 heavy projectiles in spread
	var b_brg: EnemyBase = battle.wave_spawner.call("_spawn_enemy", "boss_steampunk", true) as EnemyBase
	var bb_brg: BossBehavior = b_brg.get_node_or_null("BossBehavior") as BossBehavior
	var proj_before: int = battle.projectiles.get_child_count()
	_check(bb_brg.personality == "barrage" and bb_brg.trigger_personality_action_now(), "boss_steampunk triggers 3-shot barrage")
	_check(battle.projectiles.get_child_count() >= proj_before + 3, "barrage boss spawns 3 artillery projectiles")

	battle.queue_free()
	await get_tree().process_frame


func _test_hopper_and_seed_turret_archetypes() -> void:
	GameState.reset_all()
	GameState.current_stage = 21
	var battle: BattleScene = load("res://scenes/battle/battle.tscn").instantiate() as BattleScene
	add_child(battle)
	await get_tree().process_frame

	# 1) Hopper archetype: hops forward while temporarily airborne
	var hop_e: EnemyBase = battle.wave_spawner.call("_spawn_enemy", "snow_runner", false, 520.0, 0.0, false, "", 1.0, false, "gems", false, "hopper") as EnemyBase
	var hop_comp: EnemyArchetype = hop_e.get_node_or_null("EnemyArchetype") as EnemyArchetype
	_check(hop_comp != null and hop_comp.archetype == "hopper", "Hopper EnemyArchetype attached via WaveSpawner")
	hop_e.position.x = 1200.0
	var x0: float = hop_e.position.x
	_check(hop_comp.trigger_hop_now() and hop_comp.is_hopping and hop_e.flying, "Hopper enters airborne hop state")
	for _i in range(25):
		hop_comp._physics_process(0.02)
	_check(not hop_comp.is_hopping and not hop_e.flying and hop_e.position.x < x0 - 100.0, "Hopper lands forward & clears airborne flag")

	# 2) Seed-Turret archetype: roots at mid-field and fires bolts
	var seed_e: EnemyBase = battle.wave_spawner.call("_spawn_enemy", "volcano_ranged", false, 600.0, 0.0, false, "", 1.0, false, "gems", false, "seed_turret") as EnemyBase
	var seed_comp: EnemyArchetype = seed_e.get_node_or_null("EnemyArchetype") as EnemyArchetype
	_check(seed_comp != null and seed_comp.archetype == "seed_turret", "Seed-Turret EnemyArchetype attached via WaveSpawner")
	seed_e.position.x = EnemyArchetype.SEED_DEPLOY_X - 20.0
	var proj_before: int = battle.projectiles.get_child_count()
	seed_comp._physics_process(0.05)
	_check(seed_comp.is_deployed and is_equal_approx(seed_e.move_speed, 0.0), "Seed-Turret roots in place once crossing deploy line")
	for _k in range(15):
		seed_comp._physics_process(0.15)
	_check(seed_comp.seed_shots_fired >= 1 and battle.projectiles.get_child_count() > proj_before, "Deployed Seed-Turret fires bolts toward castle")

	battle.queue_free()
	await get_tree().process_frame

extends Node

var _passed: int = 0
var _failed: int = 0


func _ready() -> void:
	var original: Dictionary = GameState.to_save_dict()
	await _test_stage_10_boss_telegraph_spell_interrupt_and_hud()
	await _test_stage_50_big_boss_phase2()
	await _test_stage_100_siege_catapults()
	GameState.load_from_dict(original)
	print("R4.2 Boss & Siege tests finished: %d passed, %d failed" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _check(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("FAIL [%s]" % label)


func _test_stage_10_boss_telegraph_spell_interrupt_and_hud() -> void:
	GameState.reset_all()
	GameState.highest_unlocked_stage = 10
	GameState.current_stage = 10

	var battle: BattleScene = load("res://scenes/battle/battle.tscn").instantiate() as BattleScene
	add_child(battle)
	await get_tree().process_frame

	_check(not bool(battle._battle_hud.call("is_boss_bar_visible")), "Boss HP bar hidden before boss spawns")

	var boss: EnemyBase = battle.wave_spawner.call("_spawn_enemy", "boss_forest", true) as EnemyBase
	_check(boss != null, "Forest boss spawned")
	var bb: BossBehavior = boss.get_node_or_null("BossBehavior") as BossBehavior
	_check(bb != null, "BossBehavior attached to boss_forest")
	_check(not bb.allow_phase2, "Stage 10 regular boss does not enable phase 2")
	_check(bool(battle._battle_hud.call("is_boss_bar_visible")), "Boss HP bar visible after boss spawns")

	# Trigger telegraph and interrupt it with a real spell cast via SkillController
	var interrupted: Dictionary = {"hit": false}
	bb.charge_interrupted.connect(func(_pos: Vector2) -> void: interrupted["hit"] = true)
	bb.trigger_charge_now()
	_check(bb.is_charging, "Forest boss telegraph is active")

	var spell_enemies: Array[EnemyBase] = [boss]
	battle._skill_controller.call("_execute_skill", "lightning_strike", "wind", boss.position, 40, 260.0, {"stun_duration": 1.0}, spell_enemies)
	_check(not bb.is_charging, "Spell hit interrupted forest boss telegraph")
	_check(bool(interrupted["hit"]), "charge_interrupted signal emitted on spell hit")

	# Boss adds summon works
	var count_before_adds: int = battle.entities.get_child_count()
	bb.adds_requested.emit("runner", 2)
	_check(battle.entities.get_child_count() >= count_before_adds + 2, "Boss adds spawned into battle")

	# Killing boss hides Boss HP bar
	boss.take_hit(boss.max_hp * 5, 0.0, "none", false, 1.0)
	_check(not bool(battle._battle_hud.call("is_boss_bar_visible")), "Boss HP bar hidden when boss dies")

	battle.queue_free()
	await get_tree().process_frame


func _test_stage_50_big_boss_phase2() -> void:
	GameState.reset_all()
	GameState.highest_unlocked_stage = 50
	GameState.current_stage = 50

	var battle: BattleScene = load("res://scenes/battle/battle.tscn").instantiate() as BattleScene
	add_child(battle)
	await get_tree().process_frame

	var boss: EnemyBase = battle.wave_spawner.call("_spawn_enemy", "boss_shadow", true) as EnemyBase
	var bb: BossBehavior = boss.get_node_or_null("BossBehavior") as BossBehavior
	_check(bb != null and bb.allow_phase2, "Stage 50 Big Boss enables Phase 2")
	_check(bb.phase == 1, "Big Boss starts in Phase 1")

	var base_interval: float = boss.attack_interval
	var p2_fired: Dictionary = {"ok": false}
	bb.phase2_entered.connect(func(_n: String) -> void: p2_fired["ok"] = true)

	# Drop HP below 50%
	boss.current_hp = int(float(boss.max_hp) * 0.45)
	boss.take_hit(10, 0.0, "none", false, 1.0)
	_check(bb.phase == 2, "Stage 50 boss entered Phase 2 below 50%% HP")
	_check(bool(p2_fired["ok"]), "phase2_entered signal emitted")
	_check(boss.attack_interval < base_interval, "Phase 2 speeds up boss attack interval")

	battle.queue_free()
	await get_tree().process_frame


func _test_stage_100_siege_catapults() -> void:
	GameState.reset_all()
	GameState.highest_unlocked_stage = 100
	GameState.current_stage = 100

	var battle: BattleScene = load("res://scenes/battle/battle.tscn").instantiate() as BattleScene
	add_child(battle)
	await get_tree().process_frame

	_check(bool(battle._stage_def.get("is_siege", false)), "Stage 100 marked as Siege stage")
	# Advance to final siege wave
	var total_waves: int = (battle._stage_def.get("waves", []) as Array).size()
	battle.wave_spawner._current_wave = total_waves - 2
	battle.wave_spawner.call("_begin_next_wave")

	var queued_catapults: int = 0
	for entry in battle.wave_spawner._spawn_queue:
		if bool((entry as Dictionary).get("is_siege_engine", false)):
			queued_catapults += 1
	_check(queued_catapults == 2, "Siege stage final wave queues 2 Siege Catapults (got %d)" % queued_catapults)

	# Spawn a catapult and destroy it -> grants bonus gems
	var cat: EnemyBase = battle.wave_spawner.call("_spawn_enemy", "ranged", false, 250.0, 0.0, false, "", 1.0, true) as EnemyBase
	_check(cat != null and bool(cat.get_meta("is_siege_engine", false)), "Siege Catapult spawned with metadata")
	var gems_before: int = battle._siege_bonus_gems
	cat.take_hit(cat.max_hp * 5, 0.0, "none", false, 1.0)
	_check(battle._siege_bonus_gems == gems_before + 2, "Destroying Siege Catapult grants +2 bonus gems")

	battle.queue_free()
	await get_tree().process_frame

extends Node

var _passed: int = 0
var _failed: int = 0


func _ready() -> void:
	var original: Dictionary = GameState.to_save_dict()
	await _test_victory_end_lock()
	await _test_defeat_end_lock()
	GameState.load_from_dict(original)
	SaveManager.save_game()
	print("Battle end lock tests finished: %d passed, %d failed" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _check(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("FAIL [%s]" % label)


func _test_victory_end_lock() -> void:
	GameState.reset_all()
	GameState.current_stage = 1
	GameState.highest_unlocked_stage = 1
	GameState.set_upgrade_level("turret_slots", 2)
	GameState.set_upgrade_level("lava_moat", 1)

	var battle: BattleScene = load("res://scenes/battle/battle.tscn").instantiate() as BattleScene
	add_child(battle)
	await get_tree().process_frame

	# Spawn an in-flight enemy projectile right near the wall BEFORE victory
	var wall_x: float = battle.castle.wall_front_x
	battle._on_enemy_fired_projectile(Vector2(wall_x + 12.0, 540.0), 45, true)
	var inflight_proj: EnemyProjectile = null
	for child in battle.projectiles.get_children():
		if child is EnemyProjectile:
			inflight_proj = child as EnemyProjectile
			break
	_check(inflight_proj != null, "in-flight enemy projectile spawned before victory")

	battle._gold_earned = 60
	battle._kills = 8
	battle._on_all_waves_cleared()

	var hp_after: int = battle.castle.current_hp
	var gold_after: int = GameState.gold
	var earned_after: int = battle._gold_earned
	var kills_after: int = battle._kills

	_check(battle._is_battle_over, "battle marked over on victory")
	_check(battle.castle.battle_frozen, "castle frozen on victory")
	_check(not battle.archer.firing_enabled, "archer firing disabled on victory")
	_check(not battle.wave_spawner._running, "wave spawner stopped on victory")
	_check(inflight_proj != null and inflight_proj.frozen, "in-flight projectile frozen on victory")
	for t in battle._turrets:
		_check(not t.active, "turret inactive on victory")
	_check(battle._moat != null and not battle._moat.active, "moat inactive on victory")

	# Attempt to fire a new enemy projectile AFTER victory
	var proj_count_before: int = battle.projectiles.get_child_count()
	battle._on_enemy_fired_projectile(Vector2(wall_x + 4.0, 540.0), 99, true)
	_check(battle.projectiles.get_child_count() == proj_count_before, "no new enemy projectile spawned after victory")

	# Manually pump physics frames and emit hit_wall / enemy died signals after victory
	if inflight_proj != null:
		inflight_proj._physics_process(0.1)
		inflight_proj.hit_wall.emit(45, true)
	battle._on_enemy_died(null, 50)
	battle.castle.take_damage(75, true)
	for _i in range(4):
		await get_tree().physics_frame

	_check(battle.castle.current_hp == hp_after, "wall HP unchanged after post-victory projectile/damage (%d == %d)" % [battle.castle.current_hp, hp_after])
	_check(GameState.gold == gold_after, "GameState.gold unchanged after post-victory death (%d == %d)" % [GameState.gold, gold_after])
	_check(battle._gold_earned == earned_after, "session gold unchanged after post-victory death")
	_check(battle._kills == kills_after, "kills unchanged after post-victory death")

	battle.queue_free()
	await get_tree().process_frame


func _test_defeat_end_lock() -> void:
	GameState.reset_all()
	GameState.current_stage = 1
	GameState.highest_unlocked_stage = 1

	var battle: BattleScene = load("res://scenes/battle/battle.tscn").instantiate() as BattleScene
	add_child(battle)
	await get_tree().process_frame

	battle._gold_earned = 35
	battle._kills = 5
	battle.castle.take_damage(battle.castle.max_hp + 500, true)

	var gold_after: int = GameState.gold
	var earned_after: int = battle._gold_earned
	var kills_after: int = battle._kills

	_check(battle._is_battle_over, "battle marked over on defeat")
	_check(battle.castle.current_hp == 0, "castle HP is 0 on defeat")
	_check(not battle.wave_spawner._running, "spawner stopped on defeat")

	# Attempt post-defeat enemy death and victory trigger
	battle._on_enemy_died(null, 100)
	battle._on_all_waves_cleared()
	for _i in range(3):
		await get_tree().physics_frame

	_check(GameState.gold == gold_after, "GameState.gold unchanged after defeat (%d == %d)" % [GameState.gold, gold_after])
	_check(battle._gold_earned == earned_after, "session gold unchanged after defeat")
	_check(battle._kills == kills_after, "kills unchanged after defeat")

	battle.queue_free()
	await get_tree().process_frame

extends Node

var _passed: int = 0
var _failed: int = 0


func _ready() -> void:
	var original: Dictionary = GameState.to_save_dict()
	await _test_wave_card_intermission()
	await _test_boss_interrupt_and_slam()
	GameState.load_from_dict(original)
	print("Wave cards & boss tests finished: %d passed, %d failed" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _check(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("FAIL [%s]" % label)


func _test_wave_card_intermission() -> void:
	GameState.reset_all()
	GameState.max_cleared_stage = 6
	GameState.highest_unlocked_stage = 7
	GameState.current_stage = 7
	var battle: BattleScene = load("res://scenes/battle/battle.tscn").instantiate() as BattleScene
	add_child(battle)
	await get_tree().process_frame

	var base_dmg: int = battle.archer.arrow_damage
	var base_rate: float = battle.archer.fire_interval
	var base_pierce: float = battle.archer.armor_pierce
	battle.castle.current_hp = 100

	battle._on_wave_cleared(1, 3)
	_check(battle._is_card_picking, "wave cleared enters card picking state")
	_check(battle._card_picker.visible, "card picker overlay is visible")
	_check(battle.wave_spawner._intermission_paused, "wave spawner paused during card pick")
	_check(not battle.archer.firing_enabled, "archer firing paused during card pick")

	# Apply specific card directly to verify buff & unfreeze
	var repair_card: Dictionary = {"id": "card_wall_repair", "effect": "heal_wall_pct", "value": 0.25}
	battle._on_wave_card_selected(repair_card)
	_check(not battle._is_card_picking, "card selected exits card picking state")
	_check(not battle.wave_spawner._intermission_paused, "wave spawner resumes after card pick")
	_check(battle.archer.firing_enabled, "archer firing resumes after card pick")
	_check(battle.castle.current_hp == 150, "wall repair healed 25% of 200 HP (100 -> 150)")

	battle._apply_wave_card({"effect": "bow_dmg_pct", "value": 0.20})
	_check(battle.archer.arrow_damage > base_dmg, "bow_dmg_pct increased battle damage")
	battle._apply_wave_card({"effect": "fire_rate_pct", "value": 0.18})
	_check(battle.archer.fire_interval < base_rate, "fire_rate_pct lowered fire interval")
	battle._apply_wave_card({"effect": "armor_pierce", "value": 0.35})
	_check(battle.archer.armor_pierce > base_pierce, "armor_pierce increased battle pierce")
	_check(GameState.get_bow_damage() == base_dmg, "wave cards stay temporary and do not mutate GameState")

	battle.queue_free()
	await get_tree().process_frame


func _test_boss_interrupt_and_slam() -> void:
	GameState.reset_all()
	GameState.current_stage = 10
	var battle: BattleScene = load("res://scenes/battle/battle.tscn").instantiate() as BattleScene
	battle.enable_wave_cards = false
	add_child(battle)
	await get_tree().process_frame

	# Spawn forest boss directly and verify BossBehavior attached
	var bdata: Dictionary = DataDB.get_enemy("boss_forest")
	var boss: EnemyBase = load(str(bdata["scene"])).instantiate() as EnemyBase
	boss.position = Vector2(battle.castle.wall_front_x + 200.0, 540.0)
	battle.entities.add_child(boss)
	boss.setup_from_dict(bdata, battle.castle.wall_front_x)
	battle._on_enemy_spawned(boss)

	var bb: BossBehavior = null
	for child in boss.get_children():
		if child is BossBehavior:
			bb = child as BossBehavior
	_check(bb != null, "BossBehavior attached automatically to boss_forest")

	# 1) Test interrupt path
	var interrupted: Array[bool] = [false]
	bb.charge_interrupted.connect(func(_pos: Vector2) -> void: interrupted[0] = true)
	bb._begin_charge()
	_check(bb.is_charging, "boss enters charge state")
	var hp_before: int = battle.castle.current_hp
	boss.take_hit(200, 0.0, "wind")
	_check(not bb.is_charging and interrupted[0], "sufficient damage interrupts boss charge")
	_check(battle.castle.current_hp == hp_before, "interrupted charge deals 0 wall damage")
	_check(boss._armor_shred_ratio >= 0.45, "interrupted boss suffers armor shred vulnerability")

	# 2) Test uninterrupted slam path
	bb._begin_charge()
	bb._charge_timer = 0.05
	bb._process(0.1)
	_check(not bb.is_charging, "slam ends charge state")
	_check(battle.castle.current_hp < hp_before, "uninterrupted slam deals heavy wall damage")

	battle.queue_free()
	await get_tree().process_frame

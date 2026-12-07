extends Node

var _passed: int = 0
var _failed: int = 0


func _ready() -> void:
	var original: Dictionary = GameState.to_save_dict()
	await _test_speed_toggle_and_time_scale_safety()
	await _test_kill_streak_surge_and_decay()
	await _test_low_hp_vignette_and_boss_banner()
	GameState.load_from_dict(original)
	Engine.time_scale = 1.0
	print("Q1 battle juice tests finished: %d passed, %d failed" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _check(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("FAIL [%s]" % label)


func _test_speed_toggle_and_time_scale_safety() -> void:
	GameState.reset_all()
	GameState.current_stage = 1
	var battle: BattleScene = load("res://scenes/battle/battle.tscn").instantiate() as BattleScene
	add_child(battle)
	await get_tree().process_frame

	var speed_btn: Button = battle._battle_hud.find_child("SpeedButton", true, false) as Button
	_check(speed_btn != null and speed_btn.visible, "SpeedButton visible in BattleHud")
	_check(speed_btn.text == "1×" and is_equal_approx(Engine.time_scale, 1.0), "Battle starts at 1x speed")

	speed_btn.pressed.emit()
	_check(speed_btn.text == "2×" and is_equal_approx(Engine.time_scale, 2.0), "Tapping SpeedButton toggles to 2x")

	# Pause must restore Engine.time_scale to 1.0, unpause restores 2.0
	battle.set_battle_paused(true)
	_check(is_equal_approx(Engine.time_scale, 1.0), "Pausing restores Engine.time_scale to 1.0")
	battle.set_battle_paused(false)
	_check(is_equal_approx(Engine.time_scale, 2.0), "Resuming restores selected 2x battle speed")

	# Battle end lock must reset Engine.time_scale to 1.0
	battle._on_all_waves_cleared()
	_check(is_equal_approx(Engine.time_scale, 1.0), "Battle end resets Engine.time_scale to 1.0")

	battle.queue_free()
	await get_tree().process_frame
	_check(is_equal_approx(Engine.time_scale, 1.0), "Exiting battle keeps Engine.time_scale at 1.0")


func _test_kill_streak_surge_and_decay() -> void:
	GameState.reset_all()
	GameState.current_stage = 1
	var battle: BattleScene = load("res://scenes/battle/battle.tscn").instantiate() as BattleScene
	add_child(battle)
	await get_tree().process_frame

	var fb: BattleFeedbackLayer = battle._feedback_layer as BattleFeedbackLayer
	_check(fb != null, "BattleFeedbackLayer mounted in battle HUD")

	for _i in range(CombatFeel.STREAK_SURGE_THRESHOLD):
		battle._on_enemy_died(null, 5)
	_check(battle._kill_streak == CombatFeel.STREAK_SURGE_THRESHOLD, "Kill streak increments accurately")
	_check(fb.surge_active, "Streak surge activates at threshold (%d)" % CombatFeel.STREAK_SURGE_THRESHOLD)
	var mana_mult: float = BattleFlow.tick_kill_streak(battle, 0.1)
	_check(mana_mult > 1.15, "Streak surge boosts mana regen multiplier (%.2f)" % mana_mult)

	# Decay past timeout resets streak and surge
	BattleFlow.tick_kill_streak(battle, CombatFeel.STREAK_TIMEOUT_S + 0.2)
	_check(battle._kill_streak == 0 and not fb.surge_active, "Kill streak decays after timeout")
	_check(battle._best_kill_streak == CombatFeel.STREAK_SURGE_THRESHOLD, "Best kill streak preserved after decay")

	battle.queue_free()
	await get_tree().process_frame


func _test_low_hp_vignette_and_boss_banner() -> void:
	GameState.reset_all()
	GameState.highest_unlocked_stage = 10
	GameState.current_stage = 10
	var battle: BattleScene = load("res://scenes/battle/battle.tscn").instantiate() as BattleScene
	add_child(battle)
	await get_tree().process_frame

	var fb: BattleFeedbackLayer = battle._feedback_layer as BattleFeedbackLayer
	_check(fb.wall_hp_ratio > 0.99, "Wall HP ratio starts at 1.0")

	var dmg_to_low: int = int(round(float(battle.castle.max_hp) * 0.78))
	battle.castle.take_damage(dmg_to_low, false)
	_check(fb.wall_hp_ratio <= CombatFeel.LOW_HP_VIGNETTE_RATIO and fb.wall_hp_ratio > 0.0, "Low HP vignette threshold triggered below 30%% wall HP")

	# Boss spawn displays boss banner with personality hint
	var boss: EnemyBase = battle.wave_spawner.call("_spawn_enemy", "boss_forest", true) as EnemyBase
	_check(boss != null and fb.banner_active, "Boss spawn activates cinematic boss banner")
	_check(fb.banner_subtitle.contains("BARİYER"), "Boss banner displays boss personality tactical hint (%s)" % fb.banner_subtitle)

	# Battle end clears active feedback banner
	battle._on_all_waves_cleared()
	_check(fb.battle_over and not fb.banner_active, "Battle end clears feedback banner")

	battle.queue_free()
	await get_tree().process_frame

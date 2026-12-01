extends Node

var _passed: int = 0
var _failed: int = 0


func _ready() -> void:
	var original: Dictionary = GameState.to_save_dict()
	await _test_pacing_and_stage_curve()
	await _test_battle_loadout_wiring()
	await _test_stage_10_boss_reward_and_freeze()
	GameState.load_from_dict(original)
	print("Battle loadout loop tests finished: %d passed, %d failed" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _check(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("FAIL [%s]" % label)


func _test_pacing_and_stage_curve() -> void:
	GameState.reset_all()
	var interval: float = GameState.get_fire_interval()
	_check(interval > 0.45 and interval < 0.60, "base fire interval ~0.54s (got %.3f)" % interval)
	_check(GameState.highest_unlocked_stage == 1, "fresh game unlocks stage 1")

	var st11: Dictionary = DataDB.get_stage(11)
	var st12: Dictionary = DataDB.get_stage(12)
	var st50: Dictionary = DataDB.get_stage(50)
	var st80: Dictionary = DataDB.get_stage(80)
	var st81: Dictionary = DataDB.get_stage(81)
	var st500: Dictionary = DataDB.get_stage(500)
	_check(float(st11.get("hp_mult", 0.0)) > 1.05 and float(st11.get("hp_mult", 99.0)) < 1.35, "smooth stage 10->11 hp_mult")
	_check(float(st12.get("hp_mult", 0.0)) > float(st11.get("hp_mult", 0.0)), "stage 12 > stage 11 hp_mult")
	_check(float(st81.get("hp_mult", 0.0)) > float(st80.get("hp_mult", 0.0)), "no 80->81 hp_mult drop")
	_check(float(st500.get("hp_mult", 0.0)) > float(st50.get("hp_mult", 0.0)), "stage 500 > stage 50 hp_mult")


func _test_battle_loadout_wiring() -> void:
	GameState.reset_all()
	GameState.gold = 5000
	GameState.gems = 50
	GameState.highest_unlocked_stage = 25
	GameState.current_stage = 10
	GameState.set_upgrade_level("turret_slots", 2)
	GameState.set_upgrade_level("lava_moat", 1)

	_check(InventoryService.unlock_weapon(GameState, DataDB, "storm_bow"), "unlock storm_bow")
	_check(InventoryService.equip_weapon(GameState, DataDB, "storm_bow"), "equip storm_bow")
	_check(InventoryService.unlock_skill(GameState, DataDB, "wind_blade"), "unlock wind_blade")
	_check(InventoryService.level_up_skill(GameState, DataDB, "wind_blade"), "level up wind_blade")
	_check(InventoryService.equip_skill(GameState, 0, "wind_blade"), "equip wind_blade slot 0")
	_check(InventoryService.unlock_turret(GameState, DataDB, "arrow_turret"), "unlock arrow_turret")
	_check(InventoryService.equip_turret(GameState, 0, "arcane_turret"), "equip arcane_turret slot 0")
	_check(InventoryService.equip_turret(GameState, 1, "arrow_turret"), "equip arrow_turret slot 1")
	_check(InventoryService.unlock_wall(GameState, DataDB, "thorn_wall"), "unlock thorn_wall")
	_check(InventoryService.equip_wall(GameState, "thorn_wall"), "equip thorn_wall")
	_check(InventoryService.unlock_moat(GameState, DataDB, "frost_moat"), "unlock frost_moat")
	_check(InventoryService.equip_moat(GameState, "frost_moat"), "equip frost_moat")

	var battle: BattleScene = load("res://scenes/battle/battle.tscn").instantiate() as BattleScene
	add_child(battle)
	await get_tree().process_frame

	_check(battle.archer.weapon_element == "wind", "archer uses storm_bow element wind")
	_check(battle.archer.weapon_special == "chain_spark", "archer uses chain_spark special")
	_check(battle._skill_controller.get_equipped_skill_id(0) == "wind_blade", "skill slot 0 is wind_blade")
	_check(battle.lightning_btn.tooltip_text.begins_with("Rüzgâr Kasırgası") or battle.lightning_btn.text.begins_with("Rüzgâr Kasırgası"), "HUD button 0 shows Rüzgâr Kasırgası")
	_check(battle._turrets.size() == 2, "2 turrets spawned")
	_check(battle._turrets[0].turret_id == "arcane_turret", "turret 0 is arcane_turret")
	_check(battle._turrets[1].turret_id == "arrow_turret", "turret 1 is arrow_turret")
	_check(battle._turrets[1].fire_interval < battle._turrets[0].fire_interval, "arrow_turret fires faster than arcane_turret")
	_check(battle.castle.wall_armor > 0.0 and battle.castle.wall_reflect > 0.0, "thorn_wall armor & reflect wired")
	_check(battle._moat != null and battle._moat.moat_id == "frost_moat", "frost_moat wired")

	battle.queue_free()
	await get_tree().process_frame


func _test_stage_10_boss_reward_and_freeze() -> void:
	GameState.reset_all()
	GameState.highest_unlocked_stage = 10
	GameState.current_stage = 10
	var start_gold: int = GameState.gold

	var battle: BattleScene = load("res://scenes/battle/battle.tscn").instantiate() as BattleScene
	add_child(battle)
	await get_tree().process_frame

	# Simulate victory on Stage 10 boss
	battle._gold_earned = 120
	battle._kills = 15
	battle._on_all_waves_cleared()
	var hp_after_win: int = battle.castle.current_hp
	battle.castle.take_damage(50, true)
	_check(battle.castle.current_hp == hp_after_win, "castle frozen after victory (no post-win damage)")

	var expected_gold: int = start_gold + 120 + 400
	_check(GameState.gold == expected_gold, "stage 10 gold committed once (%d == %d)" % [GameState.gold, expected_gold])
	_check(battle.gold_label.text.begins_with("Altın: %d" % expected_gold), "HUD gold matches GameState (no double count)")
	_check(GameState.highest_unlocked_stage == 11, "stage 10 victory unlocks stage 11")
	_check(GameState.get_material_count("essence_forest") >= 4, "stage 10 boss grants essence_forest")
	_check(GameState.get_material_count("evolve_rune") >= 1, "stage 10 boss grants evolve_rune")
	_check(GameState.get_material_count("chest_key") >= 1, "stage 10 boss grants chest_key")
	_check(not GameState.relics.is_empty(), "stage 10 boss grants guaranteed relic shard")

	battle.queue_free()
	await get_tree().process_frame

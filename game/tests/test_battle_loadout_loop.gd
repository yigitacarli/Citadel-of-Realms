extends Node

var _passed: int = 0
var _failed: int = 0


func _ready() -> void:
	var original: Dictionary = GameState.to_save_dict()
	await _test_pacing_and_stage_curve()
	await _test_scenario_two_different_turrets()
	await _test_scenario_moat_types()
	await _test_scenario_three_spell_slots_with_levels()
	await _test_scenario_arrow_elements()
	await _test_scenario_wall_tiers()
	await _test_scenario_trophies()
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

	var st10: Dictionary = DataDB.get_stage(10)
	var st11: Dictionary = DataDB.get_stage(11)
	var st12: Dictionary = DataDB.get_stage(12)
	var st50: Dictionary = DataDB.get_stage(50)
	var st80: Dictionary = DataDB.get_stage(80)
	var st81: Dictionary = DataDB.get_stage(81)
	var st500: Dictionary = DataDB.get_stage(500)
	var ratio_10_11: float = float(st11.get("hp_mult", 0.0)) / maxf(0.01, float(st10.get("hp_mult", 1.0)))
	_check(ratio_10_11 > 1.01 and ratio_10_11 < 1.15, "smooth stage 10->11 hp_mult (ratio %.3f)" % ratio_10_11)
	_check(float(st12.get("hp_mult", 0.0)) > float(st11.get("hp_mult", 0.0)), "stage 12 > stage 11 hp_mult")
	_check(float(st81.get("hp_mult", 0.0)) > float(st80.get("hp_mult", 0.0)), "no 80->81 hp_mult drop")
	_check(float(st500.get("hp_mult", 0.0)) > float(st50.get("hp_mult", 0.0)), "stage 500 > stage 50 hp_mult")


func _test_scenario_two_different_turrets() -> void:
	GameState.reset_all()
	GameState.gold = 30000
	GameState.gems = 80
	GameState.highest_unlocked_stage = 45
	GameState.max_cleared_stage = 40
	GameState.current_stage = 10

	_check(ShopService.buy_item(GameState, DataDB, "turret", "frost_turret"), "buy frost_turret")
	_check(ShopService.buy_item(GameState, DataDB, "turret", "flame_turret"), "buy flame_turret")
	_check(LoadoutService.equip_turret(GameState, 0, "frost_turret"), "equip frost_turret top")
	_check(LoadoutService.equip_turret(GameState, 1, "flame_turret"), "equip flame_turret bottom")

	var battle: BattleScene = load("res://scenes/battle/battle.tscn").instantiate() as BattleScene
	add_child(battle)
	await get_tree().process_frame

	_check(battle._turrets.size() == 2, "2 distinct turrets mounted in battle")
	_check(battle._turrets[0].turret_id == "frost_turret" and battle._turrets[1].turret_id == "flame_turret", "top=frost_turret, bottom=flame_turret")

	var e: EnemyBase = battle.wave_spawner.call("_spawn_enemy", "tank", false, 540.0) as EnemyBase
	e.position = Vector2(battle.castle.wall_front_x + 300.0, 540.0)
	battle._turrets[0].call("_resolve_hit", e, e.global_position)
	_check(e._chill_timer > 0.0, "frost_turret hit chills enemy")
	battle._turrets[1].call("_resolve_hit", e, e.global_position)
	_check(e._burn_timer > 0.0, "flame_turret hit burns enemy")

	battle.queue_free()
	await get_tree().process_frame


func _test_scenario_moat_types() -> void:
	GameState.reset_all()
	GameState.gold = 30000
	GameState.gems = 80
	GameState.highest_unlocked_stage = 45
	GameState.max_cleared_stage = 40
	GameState.current_stage = 10
	_check(ShopService.buy_item(GameState, DataDB, "moat", "acid_moat"), "buy acid_moat")
	_check(LoadoutService.equip_moat(GameState, "acid_moat"), "equip acid_moat")

	var battle: BattleScene = load("res://scenes/battle/battle.tscn").instantiate() as BattleScene
	add_child(battle)
	await get_tree().process_frame

	_check(battle._moat != null and battle._moat.moat_id == "acid_moat", "acid_moat active in battle")
	var e: EnemyBase = battle.wave_spawner.call("_spawn_enemy", "tank", false, 540.0) as EnemyBase
	e.position = Vector2((battle._moat.moat_min_x + battle._moat.moat_max_x) * 0.5, 540.0)
	var hp_before: int = e.current_hp
	battle._moat._process(0.7)
	_check(e.current_hp < hp_before, "acid_moat deals tick damage inside moat band")
	_check(e._armor_shred_ratio > 0.0, "acid_moat applies armor shred")

	battle.queue_free()
	await get_tree().process_frame


func _test_scenario_three_spell_slots_with_levels() -> void:
	GameState.reset_all()
	GameState.gold = 50000
	GameState.gems = 80
	GameState.highest_unlocked_stage = 30
	GameState.max_cleared_stage = 25
	GameState.current_stage = 10

	_check(ShopService.buy_item(GameState, DataDB, "skill", "wind_blade"), "buy wind_blade")
	_check(LoadoutService.equip_skill(GameState, 0, "wind_blade"), "equip wind_blade slot 0")
	_check(LoadoutService.equip_skill(GameState, 1, "fire_rain"), "equip fire_rain slot 1")
	_check(LoadoutService.equip_skill(GameState, 2, "frost_nova"), "equip frost_nova slot 2")

	var loadout_lv1: Dictionary = GameState.get_battle_loadout()
	var dmg_lv1: int = int(((loadout_lv1["skills"][0] as Dictionary)["params"] as Dictionary)["damage"])
	for _i in range(4):
		ShopService.upgrade_item(GameState, DataDB, "skill", "wind_blade")
	var loadout_lv5: Dictionary = GameState.get_battle_loadout()
	var dmg_lv5: int = int(((loadout_lv5["skills"][0] as Dictionary)["params"] as Dictionary)["damage"])
	_check(dmg_lv5 > dmg_lv1, "upgrading spell Lv1->Lv5 increases battle spell damage (%d -> %d)" % [dmg_lv1, dmg_lv5])

	var battle: BattleScene = load("res://scenes/battle/battle.tscn").instantiate() as BattleScene
	add_child(battle)
	await get_tree().process_frame

	_check(battle._skill_controller.get_equipped_skill_id(0) == "wind_blade", "spell slot 0 = wind_blade")
	_check(battle._skill_controller.get_equipped_skill_id(1) == "fire_rain", "spell slot 1 = fire_rain")
	_check(battle._skill_controller.get_equipped_skill_id(2) == "frost_nova", "spell slot 2 = frost_nova")
	_check(battle.lightning_btn.visible and battle.fire_rain_btn.visible and battle.frost_nova_btn.visible, "all 3 spell slots visible after Stage 20")

	battle.queue_free()
	await get_tree().process_frame


func _test_scenario_arrow_elements() -> void:
	GameState.reset_all()
	GameState.gold = 30000
	GameState.gems = 80
	GameState.highest_unlocked_stage = 35
	GameState.max_cleared_stage = 30
	GameState.current_stage = 10

	_check(ShopService.buy_item(GameState, DataDB, "weapon", "frost_bow"), "buy frost_bow (water element)")
	_check(LoadoutService.equip_weapon(GameState, DataDB, "frost_bow"), "equip frost_bow")

	var battle: BattleScene = load("res://scenes/battle/battle.tscn").instantiate() as BattleScene
	add_child(battle)
	await get_tree().process_frame

	_check(battle.archer.weapon_element == "water", "archer carries water element from frost_bow")
	battle.archer.call("_fire_volley")
	var arrow_el: String = ""
	for child in battle.projectiles.get_children():
		if child is Arrow:
			arrow_el = (child as Arrow).atk_element
			break
	_check(arrow_el == "water", "spawned Arrow inherits water element from equipped crossbow")

	battle.queue_free()
	await get_tree().process_frame


func _test_scenario_wall_tiers() -> void:
	# Tier 2 (Lv 25): thorn_wall armor + reflect
	GameState.reset_all()
	GameState.set_upgrade_level("wall_hp", 25)
	var b_thorn: BattleScene = load("res://scenes/battle/battle.tscn").instantiate() as BattleScene
	add_child(b_thorn)
	await get_tree().process_frame
	_check(b_thorn.castle.wall_id == "thorn_wall" and b_thorn.castle.wall_reflect > 0.0 and b_thorn.castle.wall_armor > 0.0, "Lv 25 wall activates thorn_wall armor & reflect")
	var attacker: EnemyBase = b_thorn.wave_spawner.call("_spawn_enemy", "grunt", false) as EnemyBase
	var atk_hp: int = attacker.current_hp
	b_thorn.castle.take_damage(40, false, attacker)
	_check(attacker.current_hp < atk_hp, "thorn_wall reflects damage back to melee attacker")
	b_thorn.queue_free()
	await get_tree().process_frame

	# Tier 3 (Lv 50): runic_wall mana regen boost
	GameState.set_upgrade_level("wall_hp", 0)
	var regen_stone: float = GameState.get_mana_regen()
	GameState.set_upgrade_level("wall_hp", 50)
	var regen_runic: float = GameState.get_mana_regen()
	_check(regen_runic > regen_stone, "Lv 50 runic_wall boosts mana regen (%.1f -> %.1f)" % [regen_stone, regen_runic])

	# Tier 4 (Lv 100): cyber_wall wave shield absorbs hit & refreshes on next wave
	GameState.set_upgrade_level("wall_hp", 100)
	var b_aegis: BattleScene = load("res://scenes/battle/battle.tscn").instantiate() as BattleScene
	add_child(b_aegis)
	await get_tree().process_frame
	_check(b_aegis.castle.wall_id == "cyber_wall" and b_aegis.castle.current_shield > 0, "Lv 100 cyber_wall grants wave shield (%d)" % b_aegis.castle.current_shield)
	var hp_pre: int = b_aegis.castle.current_hp
	var sh_pre: int = b_aegis.castle.current_shield
	b_aegis.castle.take_damage(30, false)
	_check(b_aegis.castle.current_hp == hp_pre and b_aegis.castle.current_shield < sh_pre, "aegis_wall shield absorbs wall damage before HP")
	b_aegis.castle.refresh_wave_shield()
	_check(b_aegis.castle.current_shield == sh_pre, "aegis_wall shield refreshes on new wave")
	b_aegis.queue_free()
	await get_tree().process_frame


func _test_scenario_trophies() -> void:
	GameState.reset_all()
	GameState.max_cleared_stage = 25
	var base_gold_m: float = GameState.get_bonus_gold_mult()
	var base_bow: int = GameState.get_bow_damage()
	var base_crit: float = GameState.get_crit_chance()
	var base_turret: int = GameState.get_turret_damage()
	var base_spell: float = GameState.get_spell_power_mult()
	var base_loadout: Dictionary = GameState.get_battle_loadout()
	var base_pierce: float = float((base_loadout["bow"] as Dictionary)["armor_pierce"])
	var base_cd: float = float((base_loadout["skills"][0] as Dictionary)["cooldown"])

	for t in DataDB.get_all_trophies():
		GameState.grant_trophy(str(t["id"]))

	var post_loadout: Dictionary = GameState.get_battle_loadout()
	_check(GameState.get_bonus_gold_mult() > base_gold_m, "trophy_forest increases gold multiplier")
	_check(float((post_loadout["bow"] as Dictionary)["armor_pierce"]) > base_pierce, "trophy_desert increases armor pierce")
	_check(GameState.get_spell_power_mult() > base_spell, "trophy_snow + cosmic increases spell power")
	_check(GameState.get_bow_damage() > base_bow, "trophy_volcano + cosmic increases bow damage")
	_check(GameState.get_crit_chance() > base_crit, "trophy_shadow increases crit chance")
	_check(GameState.get_turret_damage() > base_turret, "trophy_steampunk + cosmic increases turret damage")
	_check(float((post_loadout["skills"][0] as Dictionary)["cooldown"]) < base_cd, "trophy_cyberpunk reduces spell cooldown")


func _test_stage_10_boss_reward_and_freeze() -> void:
	GameState.reset_all()
	GameState.highest_unlocked_stage = 10
	GameState.current_stage = 10
	var start_gold: int = GameState.gold

	var battle: BattleScene = load("res://scenes/battle/battle.tscn").instantiate() as BattleScene
	add_child(battle)
	await get_tree().process_frame

	battle._gold_earned = 120
	battle._kills = 15
	battle._on_all_waves_cleared()
	var hp_after_win: int = battle.castle.current_hp
	battle.castle.take_damage(50, true)
	_check(battle.castle.current_hp == hp_after_win, "castle frozen after victory (no post-win damage)")

	var st10_def: Dictionary = DataDB.get_stage(10)
	var st10_bonus: int = int((st10_def.get("reward", {}) as Dictionary).get("gold", 0))
	var expected_gold: int = start_gold + 120 + st10_bonus
	_check(GameState.gold == expected_gold, "stage 10 gold committed once (%d == %d)" % [GameState.gold, expected_gold])
	_check(battle.gold_label.text.begins_with("Altın: %d" % expected_gold), "HUD gold matches GameState (no double count)")
	_check(GameState.highest_unlocked_stage == 11, "stage 10 victory unlocks stage 11")
	_check("trophy_forest" in GameState.trophies, "stage 10 boss grants trophy_forest")
	_check(GameState.gems >= 10, "stage 10 first boss victory grants gems (%d)" % GameState.gems)

	battle.queue_free()
	await get_tree().process_frame

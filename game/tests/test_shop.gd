extends Node

var _passed: int = 0
var _failed: int = 0


func _ready() -> void:
	var original: Dictionary = GameState.to_save_dict()
	_test_shop_buy_upgrade_gold_only()
	_test_stat_upgrades_all_gold()
	_test_loadout_wall_tiers_and_trophies()
	_test_unlock_service()
	_test_reward_service()
	GameState.load_from_dict(original)
	print("Shop & Services v3 tests finished: %d passed, %d failed" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _check(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("FAIL [%s]" % label)


func _test_shop_buy_upgrade_gold_only() -> void:
	GameState.reset_all()
	GameState.gold = 20000
	GameState.gems = 100
	GameState.highest_unlocked_stage = 5

	# Stage-locked weapon cannot be bought early
	_check(not ShopService.can_buy_item(GameState, DataDB, "weapon", "frost_bow"), "frost_bow locked at stage 5")
	_check(not ShopService.buy_item(GameState, DataDB, "weapon", "frost_bow"), "buy_item respects unlock_stage")

	# Unlock gem-priced weapon at stage 25
	GameState.highest_unlocked_stage = 25
	var gems_before_buy: int = GameState.gems
	_check(ShopService.buy_item(GameState, DataDB, "weapon", "frost_bow"), "buy frost_bow with gems")
	_check(GameState.gems < gems_before_buy, "gem unlock consumes gems")
	_check(not ShopService.buy_item(GameState, DataDB, "weapon", "frost_bow"), "duplicate buy blocked")
	_check(ShopService.get_owned_level(GameState, "weapon", "frost_bow") == 1, "newly bought weapon is Lv 1")

	# Upgrading a gem-bought item MUST use GOLD ONLY (never gems!)
	var gems_after_buy: int = GameState.gems
	var gold_before_upg: int = GameState.gold
	_check(ShopService.upgrade_item(GameState, DataDB, "weapon", "frost_bow"), "upgrade gem-bought weapon with gold")
	_check(GameState.gems == gems_after_buy, "item upgrade never spends gems")
	_check(GameState.gold < gold_before_upg, "item upgrade spends gold")
	_check(ShopService.get_owned_level(GameState, "weapon", "frost_bow") == 2, "weapon upgraded to Lv 2")

	# Visual tier thresholds (10 / 25 / 50)
	var fdef: Dictionary = DataDB.get_weapon("frost_bow")
	_check(ShopService.get_visual_tier(fdef, 1) == 1, "Lv 1 is visual tier 1")
	_check(ShopService.get_visual_tier(fdef, 10) == 2, "Lv 10 is visual tier 2")
	_check(ShopService.get_visual_tier(fdef, 25) == 3, "Lv 25 is visual tier 3")
	_check(ShopService.get_visual_tier(fdef, 50) == 4, "Lv 50 is visual tier 4")

	# Turret, skill, and moat buy + gold upgrade
	_check(ShopService.buy_item(GameState, DataDB, "turret", "frost_turret"), "buy frost_turret")
	_check(ShopService.upgrade_item(GameState, DataDB, "turret", "frost_turret"), "upgrade frost_turret with gold")
	_check(ShopService.buy_item(GameState, DataDB, "skill", "earth_quake"), "buy earth_quake")
	_check(ShopService.upgrade_item(GameState, DataDB, "skill", "earth_quake"), "upgrade earth_quake with gold")
	_check(ShopService.buy_item(GameState, DataDB, "moat", "frost_moat"), "buy frost_moat")
	_check(ShopService.upgrade_item(GameState, DataDB, "moat", "frost_moat"), "upgrade frost_moat with gold")
	_check(GameState.get_moat_level("frost_moat") == 2, "moat upgraded to Lv 2")
	_check(GameState.gems == gems_after_buy, "no turret/skill/moat upgrade ever spent gems")


func _test_stat_upgrades_all_gold() -> void:
	GameState.reset_all()
	GameState.gold = 50000
	GameState.gems = 10
	for u in DataDB.get_all_upgrades():
		var uid: String = str(u["id"])
		var gold_before: int = GameState.gold
		_check(ShopService.buy_stat_upgrade(GameState, DataDB, uid), "stat upgrade '%s' succeeds with gold" % uid)
		_check(GameState.gold < gold_before, "stat upgrade '%s' spent gold" % uid)
		_check(GameState.gems == 10, "stat upgrade '%s' never spent gems" % uid)
	_check(GameState.get_upgrade_level("multishot") == 1, "multishot upgraded with gold")


func _test_loadout_wall_tiers_and_trophies() -> void:
	GameState.reset_all()
	GameState.gold = 20000
	GameState.gems = 50
	GameState.highest_unlocked_stage = 30
	GameState.max_cleared_stage = 20

	# Equip swaps on skills
	ShopService.buy_item(GameState, DataDB, "skill", "earth_quake")
	_check(LoadoutService.equip_skill(GameState, 0, "earth_quake"), "equip earth_quake in slot 0")
	_check(LoadoutService.equip_skill(GameState, 2, "earth_quake"), "moving earth_quake to slot 2 swaps slots")
	_check(GameState.equipped_skills[2] == "earth_quake", "earth_quake now in slot 2")
	_check(GameState.equipped_skills[0] != "earth_quake", "earth_quake swapped out of slot 0")

	# Wall tier scales automatically with wall_hp upgrade level
	GameState.set_upgrade_level("wall_hp", 0)
	var b0: Dictionary = LoadoutService.compute_battle_bonuses(GameState, DataDB)
	_check(str(b0["wall_id"]) == "stone_wall" and float(b0["wall_reflect"]) == 0.0, "wall Lv 0 is stone_wall")
	GameState.set_upgrade_level("wall_hp", 25)
	var b25: Dictionary = LoadoutService.compute_battle_bonuses(GameState, DataDB)
	_check(str(b25["wall_id"]) == "thorn_wall" and float(b25["wall_reflect"]) > 0.0, "wall Lv 25 grants thorns reflect")
	GameState.set_upgrade_level("wall_hp", 50)
	var b50: Dictionary = LoadoutService.compute_battle_bonuses(GameState, DataDB)
	_check(str(b50["wall_id"]) == "runic_wall" and float(b50["mana_regen_flat"]) > 0.0, "wall Lv 50 grants runic mana regen")
	GameState.set_upgrade_level("wall_hp", 100)
	var b100: Dictionary = LoadoutService.compute_battle_bonuses(GameState, DataDB)
	_check(str(b100["wall_id"]) == "cyber_wall" and float(b100["wall_wave_shield"]) > 0.0, "wall Lv 100 grants wave shield")

	# Boss trophy passive bonus applies automatically
	var gold_mult_before: float = GameState.get_bonus_gold_mult()
	_check(GameState.grant_trophy("trophy_forest"), "grant trophy_forest")
	_check(not GameState.grant_trophy("trophy_forest"), "duplicate trophy ignored")
	_check(GameState.get_bonus_gold_mult() > gold_mult_before, "trophy_forest boosts gold multiplier automatically")
	GameState.grant_trophy("trophy_desert")
	var loadout: Dictionary = BattleLoadout.build(GameState, DataDB)
	_check(float((loadout["bow"] as Dictionary).get("armor_pierce", 0.0)) >= 0.08, "trophy_desert grants armor_pierce in BattleLoadout")


func _test_unlock_service() -> void:
	GameState.reset_all()
	_check(not UnlockService.is_unlocked(GameState, DataDB, "shop_upgrades"), "shop_upgrades locked before stage 1")
	_check(UnlockService.get_unlocked_spell_slots(GameState, DataDB) == 0, "0 spell slots before stage 2")
	_check(UnlockService.get_unlocked_turret_slots(GameState, DataDB) == 0, "0 turret slots before stage 3")
	_check(not UnlockService.is_moat_unlocked(GameState, DataDB), "moat locked before stage 5")
	_check(str(UnlockService.next_hint(GameState, DataDB).get("id", "")) == "shop_upgrades", "first hint is shop_upgrades")

	var new_after_1: Array[Dictionary] = UnlockService.newly_unlocked(0, 1, DataDB)
	_check(new_after_1.size() == 1 and str(new_after_1[0]["id"]) == "shop_upgrades", "clearing stage 1 unlocks shop_upgrades")

	GameState.max_cleared_stage = 7
	_check(UnlockService.get_unlocked_spell_slots(GameState, DataDB) == 2, "2 spell slots after stage 7")
	_check(UnlockService.get_unlocked_turret_slots(GameState, DataDB) == 2, "2 turret slots after stage 7")
	_check(UnlockService.is_moat_unlocked(GameState, DataDB), "moat unlocked after stage 7")


func _test_reward_service() -> void:
	GameState.reset_all()
	# Defeat gives kill gold only
	var lose_r: Dictionary = RewardService.compute_stage_reward(GameState, DataDB, 1, 0, 42, false)
	_check(int(lose_r["gold"]) == 42 and int(lose_r["gems"]) == 0, "defeat returns kill gold only")

	# First 3-star clear grants full gold + 3-star gems
	var win1: Dictionary = RewardService.compute_stage_reward(GameState, DataDB, 1, 3, 50, true)
	_check(int(win1["gems"]) == 3, "first 3-star stage 1 grants 3 gems")
	_check(int(win1["stage_gold"]) > 0, "first clear grants stage gold")
	RewardService.apply_stage_reward(GameState, DataDB, 1, 3, win1)

	# Replaying same 3-star stage gives reduced replay gold and 0 gems
	var replay1: Dictionary = RewardService.compute_stage_reward(GameState, DataDB, 1, 3, 50, true)
	_check(int(replay1["gems"]) == 0, "replaying 3-star stage grants 0 gems")
	_check(int(replay1["stage_gold"]) < int(win1["stage_gold"]), "replay stage gold is lower than first clear")

	# First boss victory grants boss gems + trophy ONCE
	var boss_win: Dictionary = RewardService.compute_stage_reward(GameState, DataDB, 10, 3, 100, true)
	_check(int(boss_win["gems"]) == 13, "first 3-star boss clear grants 3 + 10 gems")
	_check(str(boss_win["trophy_id"]) == "trophy_forest", "stage 10 boss awards trophy_forest")
	RewardService.apply_stage_reward(GameState, DataDB, 10, 3, boss_win)
	_check("trophy_forest" in GameState.trophies, "trophy_forest saved into GameState")

	var boss_replay: Dictionary = RewardService.compute_stage_reward(GameState, DataDB, 10, 3, 100, true)
	_check(int(boss_replay["gems"]) == 0, "boss replay grants 0 gems")
	_check(str(boss_replay["trophy_id"]).is_empty(), "boss replay does not re-award owned trophy")

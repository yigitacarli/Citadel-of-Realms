extends Node

const EndlessWaveGen = preload("res://scripts/endless_wave_generator.gd")
const AchievementSvc = preload("res://scripts/achievement_service.gd")

var _passed: int = 0
var _failed: int = 0


func _ready() -> void:
	_test_endless_wave_generator()
	_test_endless_high_scores_and_save_roundtrip()
	_test_achievements_claim_and_guard()
	print("Endless & Achievements tests finished: %d passed, %d failed" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("FAIL: " + msg)


func _test_endless_wave_generator() -> void:
	var realms: Array[Dictionary] = DataDB.get_all_realms()
	var w1: Dictionary = EndlessWaveGen.build_wave(1, realms)
	var w5: Dictionary = EndlessWaveGen.build_wave(5, realms)
	var w6: Dictionary = EndlessWaveGen.build_wave(6, realms)
	var w10: Dictionary = EndlessWaveGen.build_wave(10, realms)

	_check(float(w5["hp_mult"]) > float(w1["hp_mult"]), "Wave 5 hp_mult scales above wave 1")
	_check(str(w1["boss"]).is_empty(), "Wave 1 has no boss")
	_check(not str(w5["boss"]).is_empty(), "Wave 5 spawns a boss")
	_check(not str(w10["boss"]).is_empty(), "Wave 10 spawns a boss")
	_check(str(w1["realm_id"]) != str(w6["realm_id"]), "Wave 6 rotates to a different realm")
	_check((w1["spawns"] as Array).size() >= 2, "Wave 1 generates spawn groups")

	var rew: Dictionary = EndlessWaveGen.compute_endless_rewards(10, 120)
	_check(int(rew["gold"]) > 0, "Endless rewards grant gold")
	_check(int(rew["gems"]) == 20, "Wave 10 grants 20 gems")
	_check(int((rew["materials"] as Dictionary).get("chest_key", 0)) >= 1, "Wave 10 grants chest_key")


func _test_endless_high_scores_and_save_roundtrip() -> void:
	var backup: Dictionary = GameState.to_save_dict()
	GameState.reset_all()

	_check(GameState.record_endless_run(4, 30, 200), "First run is a new record")
	_check(not GameState.record_endless_run(3, 25, 150), "Lower wave is not a new record")
	_check(GameState.record_endless_run(12, 110, 900), "Wave 12 beats wave 4")
	for i in range(5):
		GameState.record_endless_run(5 + i, 40 + i * 5, 300)

	_check(GameState.endless_best_wave == 12, "Best wave tracks highest (12)")
	_check(GameState.endless_high_scores.size() == 5, "High score list caps at top 5")
	_check(int(GameState.endless_high_scores[0]["wave"]) == 12, "Top high score entry is wave 12")

	var snap: Dictionary = GameState.to_save_dict()
	GameState.reset_all()
	_check(GameState.endless_best_wave == 0, "Reset clears endless_best_wave")
	GameState.load_from_dict(snap)
	_check(GameState.endless_best_wave == 12, "Save/load restores endless_best_wave")
	_check(GameState.endless_high_scores.size() == 5, "Save/load restores top 5 high scores")

	GameState.load_from_dict(backup)


func _test_achievements_claim_and_guard() -> void:
	var backup: Dictionary = GameState.to_save_dict()
	GameState.reset_all()

	var all_ach: Array[Dictionary] = DataDB.get_all_achievements()
	_check(all_ach.size() >= 10, "DataDB loads achievements.json")
	_check(AchievementSvc.get_claimable_count(GameState, DataDB) == 0, "Fresh state has 0 claimable")

	GameState.record_stat("total_kills", 55)
	GameState.record_stat("bosses_killed", 1)
	GameState.record_endless_run(6, 55, 400)
	_check(AchievementSvc.get_claimable_count(GameState, DataDB) >= 3, "Unlocked kill_50, boss_1, endless_5")

	var gold_before: int = GameState.gold
	var gems_before: int = GameState.gems
	var res: Dictionary = AchievementSvc.claim_achievement(GameState, DataDB, "kill_50")
	_check(bool(res.get("ok", false)), "Claiming unlocked kill_50 succeeds")
	_check(GameState.gold > gold_before and GameState.gems > gems_before, "Claiming grants gold and gems")

	var dup: Dictionary = AchievementSvc.claim_achievement(GameState, DataDB, "kill_50")
	_check(not bool(dup.get("ok", false)), "Double claiming kill_50 is blocked")

	var locked: Dictionary = AchievementSvc.claim_achievement(GameState, DataDB, "kill_2500")
	_check(not bool(locked.get("ok", false)), "Claiming locked kill_2500 is blocked")

	GameState.load_from_dict(backup)

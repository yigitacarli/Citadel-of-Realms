extends Node

const Validator = preload("res://scripts/data_validator.gd")

var _passed: int = 0
var _failed: int = 0


func _ready() -> void:
	_test_validation()
	_test_v3_getters()
	print("DataDB v3 validation tests finished: %d passed, %d failed" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _check(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("FAIL [%s]" % label)


func _test_validation() -> void:
	var errs: Array[String] = Validator.validate_all(DataDB)
	for err in errs:
		push_error("DataValidator: %s" % err)
	_check(errs.is_empty(), "DataDB cross-reference validation has 0 missing references (got %d)" % errs.size())


func _test_v3_getters() -> void:
	_check(DataDB.get_all_trophies().size() == 8, "8 trophies loaded")
	_check(str(DataDB.get_trophy_for_boss("boss_forest").get("id", "")) == "trophy_forest", "boss_forest maps to trophy_forest")
	_check(DataDB.get_all_bosses().size() == 8, "8 bosses loaded")
	_check(str(DataDB.get_boss_for_realm("desert").get("id", "")) == "boss_desert", "desert maps to boss_desert")
	_check(DataDB.get_all_unlocks().size() >= 10, "unlocks.json loaded")
	_check(DataDB.get_all_stage_rhythm().size() == 10, "10 stage rhythm slots loaded")
	_check(str(DataDB.get_stage_rhythm(5).get("role", "")) == "rush", "slot 5 role is rush")
	_check(bool(DataDB.get_stage_rhythm(10).get("is_boss", false)), "slot 10 is boss")
	_check(float(DataDB.get_stage_curve().get("budget_max", 0.0)) == 60.0, "stage_curve.json loaded")
	_check(DataDB.get_all_encounters().size() >= 8, "seed encounters loaded")
	_check(not DataDB.get_formation("pincer_wolves").get("units", []).is_empty(), "legacy formation adapter works for pincer_wolves")
	_check(DataDB.get_all_cycles().size() == 5, "5 base cycles loaded")
	_check(str(DataDB.get_cycle(2).get("name", "")) == "Gece", "cycle 2 is Gece")
	_check(DataDB.get_wall_tiers().size() == 4, "4 wall tiers loaded")
	_check(str(DataDB.get_wall_tier_for_level(0).get("id", "")) == "stone_wall", "wall tier Lv 0 is stone_wall")
	_check(str(DataDB.get_wall_tier_for_level(25).get("id", "")) == "thorn_wall", "wall tier Lv 25 is thorn_wall")
	_check(str(DataDB.get_wall_tier_for_level(50).get("id", "")) == "runic_wall", "wall tier Lv 50 is runic_wall")
	_check(str(DataDB.get_wall_tier_for_level(100).get("id", "")) == "cyber_wall", "wall tier Lv 100 is cyber_wall")
	_check(DataDB.get_all_upgrades().size() == 8, "8 upgrades loaded")
	_check(str(DataDB.get_upgrade("multishot").get("currency", "")) == "gold", "multishot costs gold")
	_check(not FileAccess.file_exists("res://data/materials.json"), "materials.json archived out of data/")
	_check(not FileAccess.file_exists("res://data/shop.json"), "shop.json archived out of data/")
	_check(not FileAccess.file_exists("res://data/relics.json"), "relics.json archived out of data/")
	_check(not FileAccess.file_exists("res://data/formations.json"), "formations.json archived out of data/")

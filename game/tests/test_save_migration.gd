extends Node

const TEST_SAVE_PATH := "user://test_r23_save_migration.json"

var _passed: int = 0
var _failed: int = 0


func _ready() -> void:
	var original: Dictionary = GameState.to_save_dict()
	_cleanup_test_files()
	_test_v2_fixture_migration()
	_test_atomic_write_and_truncated_backup_recovery()
	_test_unknown_future_version_refused()
	_cleanup_test_files()
	GameState.load_from_dict(original)
	print("SaveManager v3 migration tests finished: %d passed, %d failed" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _check(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("FAIL [%s]" % label)


func _cleanup_test_files() -> void:
	for p in [TEST_SAVE_PATH, TEST_SAVE_PATH + ".tmp", TEST_SAVE_PATH + ".bak"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func _write_raw(path: String, text: String) -> void:
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.flush()
	f.close()


func _test_v2_fixture_migration() -> void:
	GameState.reset_all()
	var v2_fixture: Dictionary = {
		"version": 2,
		"state": {
			"gold": 1500,
			"gems": 35,
			"highest_unlocked_stage": 23,
			"current_stage": 21,
			"stage_stars": {"1": 3, "10": 3, "20": 2},
			"upgrade_levels": {
				"bow_damage": 12,
				"wall_hp": 25,
				"turret_slots": 2,
				"lava_moat": 1,
				"knockback": 8,
			},
			"owned_weapons": {
				"hunter_bow": {"level": 10, "tier": 1},
				"sand_bow": {"level": 25, "tier": 2},
				"deleted_bogus_bow": {"level": 5, "tier": 1},
			},
			"equipped_weapon": "sand_bow",
			"owned_turrets": {
				"arcane_turret": {"level": 5},
				"frost_turret": {"level": 10},
			},
			"equipped_turrets": ["arcane_turret", "frost_turret"],
			"owned_walls": ["stone_wall", "thorn_wall"],
			"equipped_wall": "thorn_wall",
			"owned_moats": ["lava_moat", "frost_moat"],
			"equipped_moat": "frost_moat",
			"owned_skills": {"lightning_strike": 4, "fire_rain": 1, "frost_nova": 1, "wind_blade": 3},
			"equipped_skills": ["wind_blade", "lightning_strike", "frost_nova"],
			"relics": {"forest_heart": {"stars": 3, "shards": 2}},
			"equipped_relics": ["forest_heart", "", "", ""],
			"materials": {
				"essence_forest": 6,
				"essence_desert": 4,
				"evolve_rune": 3,
				"chest_key": 2,
			},
		},
	}
	_write_raw(TEST_SAVE_PATH, JSON.stringify(v2_fixture, "\t"))

	var ok: bool = SaveManager.load_game(TEST_SAVE_PATH)
	_check(ok, "v2 fixture loaded successfully")
	_check(SaveManager.last_load_status == "migrated_v3", "status is migrated_v3")

	# Materials converted at fixed rates: (6+4)*50 + 3*200 + 2*300 = 1700
	_check(SaveManager.last_migration_gold_bonus == 1700, "materials converted to 1700 gold (got %d)" % SaveManager.last_migration_gold_bonus)
	_check(GameState.gold == 3200, "gold = 1500 + 1700 = 3200 (got %d)" % GameState.gold)
	_check(GameState.gems == 35, "gems preserved (35)")
	_check(GameState.highest_unlocked_stage == 23, "highest_unlocked_stage preserved (23)")
	_check(GameState.max_cleared_stage == 20, "max_cleared_stage derived from stage_stars (20)")
	_check(GameState.get_stage_stars(10) == 3 and GameState.get_stage_stars(20) == 2, "stage_stars preserved")

	# Weapons rescaled to 1..100 cap without tier, invalid weapon dropped
	_check(not GameState.owned_weapons.has("deleted_bogus_bow"), "unknown weapon dropped on migration")
	_check(GameState.equipped_weapon == "sand_bow", "equipped_weapon preserved")
	var sand_entry: Dictionary = GameState.owned_weapons.get("sand_bow", {}) as Dictionary
	_check(int(sand_entry.get("level", 0)) == 54, "sand_bow Lv 25 T2 rescaled to Lv 54 (got %d)" % int(sand_entry.get("level", 0)))
	_check(not sand_entry.has("tier"), "retired tier key stripped from weapons")

	# Turrets, skills, moats converted & preserved
	_check(GameState.equipped_turrets[1] == "frost_turret", "equipped turrets preserved")
	_check(int((GameState.owned_turrets["frost_turret"] as Dictionary).get("level", 0)) > 10, "turret level rescaled toward 100 cap")
	_check(int(GameState.owned_skills.get("lightning_strike", 0)) == 16, "skill Lv 4 rescaled to Lv 16")
	_check(GameState.owned_moats is Dictionary and GameState.get_moat_level("frost_moat") == 1, "owned_moats Array migrated to Dictionary")
	_check(GameState.equipped_moat == "frost_moat", "equipped_moat preserved")

	# Retired stats/relics/materials dropped, boss trophies granted
	_check(GameState.get_upgrade_level("bow_damage") == 12 and GameState.get_upgrade_level("wall_hp") == 25, "valid upgrades preserved")
	_check(not GameState.upgrade_levels.has("turret_slots") and not GameState.upgrade_levels.has("knockback"), "retired upgrades dropped")
	_check(GameState.relics.is_empty() and GameState.materials.is_empty(), "relics & materials dropped")
	_check("trophy_forest" in GameState.trophies and "trophy_desert" in GameState.trophies, "boss trophies auto-awarded for cleared boss stages")

	# Migrated save persisted atomically as v3 with no leftover .tmp
	_check(not FileAccess.file_exists(TEST_SAVE_PATH + ".tmp"), "no leftover .tmp file after atomic save")
	var disk_text: String = FileAccess.get_file_as_string(TEST_SAVE_PATH)
	var parsed: Dictionary = JSON.parse_string(disk_text) as Dictionary
	_check(int(parsed.get("version", 0)) == 3 and str(parsed.get("schema", "")) == SaveManager.SCHEMA_TAG, "re-saved file has v3 schema")


func _test_atomic_write_and_truncated_backup_recovery() -> void:
	_cleanup_test_files()
	GameState.reset_all()
	GameState.gold = 7777
	GameState.highest_unlocked_stage = 15
	GameState.current_stage = 12
	_check(SaveManager.save_game(TEST_SAVE_PATH), "first v3 atomic save succeeds")

	# Second save copies previous valid save (7777) into .bak
	GameState.gold = 8888
	_check(SaveManager.save_game(TEST_SAVE_PATH), "second v3 atomic save succeeds and creates .bak")
	_check(FileAccess.file_exists(TEST_SAVE_PATH + ".bak"), ".bak backup file created")

	# Simulate interrupted/truncated write corrupting main save
	_write_raw(TEST_SAVE_PATH, "{\"version\": 3, \"schema\": \"sade_kale_v3\", \"state\": {\"gold\": 88")
	GameState.reset_all()

	var recovered: bool = SaveManager.load_game(TEST_SAVE_PATH)
	_check(recovered, "truncated save recovers automatically from .bak")
	_check(SaveManager.last_load_status == "recovered_from_backup", "status reports recovered_from_backup")
	_check(GameState.gold == 7777 and GameState.highest_unlocked_stage == 15, "backup state restored cleanly (gold=7777, stage=15)")

	# Main save should now be valid JSON again
	var repaired: Variant = JSON.parse_string(FileAccess.get_file_as_string(TEST_SAVE_PATH))
	_check(repaired is Dictionary and int((repaired as Dictionary).get("version", 0)) == 3, "repaired primary save written atomically")


func _test_unknown_future_version_refused() -> void:
	var before_gold: int = GameState.gold
	var bak_before: String = FileAccess.get_file_as_string(TEST_SAVE_PATH + ".bak")
	var future_payload: String = JSON.stringify({
		"version": 99,
		"schema": "future_v99",
		"state": {"gold": 999999},
	}, "\t")
	_write_raw(TEST_SAVE_PATH, future_payload)

	var loaded: bool = SaveManager.load_game(TEST_SAVE_PATH)
	_check(not loaded, "unknown future save version 99 is refused")
	_check(SaveManager.last_load_status == "future_version_refused", "status reports future_version_refused")
	_check(GameState.gold == before_gold, "GameState untouched when future version refused")
	_check(FileAccess.get_file_as_string(TEST_SAVE_PATH) == future_payload, "future save file kept untouched on disk")
	_check(FileAccess.get_file_as_string(TEST_SAVE_PATH + ".bak") == bak_before, "backup file kept untouched when future version refused")

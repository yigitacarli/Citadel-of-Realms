extends Node

var _passed: int = 0
var _failed: int = 0


func _ready() -> void:
	var gs_script: GDScript = load("res://autoload/game_state.gd") as GDScript
	var gs: Node = gs_script.new()
	var db: Node = DataDB
	var sm: Node = SaveManager

	_test_catalog_counts(db)
	_test_weapon_unlock_level_evolve(gs, db)
	_test_turret_and_fortress_loadout(gs, db)
	_test_relics_and_bonuses(gs, db)
	_test_stage_loot_and_merchant(gs, db)
	_test_save_migration(gs, sm)

	gs.free()

	print("Inventory tests finished: %d passed, %d failed." % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _assert_true(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("FAIL: %s" % msg)


func _assert_eq(actual: Variant, expected: Variant, msg: String) -> void:
	if actual == expected:
		_passed += 1
	else:
		_failed += 1
		push_error("FAIL: %s (expected=%s, actual=%s)" % [msg, str(expected), str(actual)])


func _test_catalog_counts(db: Node) -> void:
	_assert_eq(db.get_all_weapons().size(), 9, "9 crossbows loaded")
	_assert_eq(db.get_all_turrets().size(), 6, "6 turrets loaded")
	_assert_eq(db.get_all_walls().size(), 4, "4 walls loaded")
	_assert_eq(db.get_all_moats().size(), 3, "3 moats loaded")
	_assert_eq(db.get_all_relics().size(), 16, "16 relics loaded")
	_assert_eq(db.get_all_materials().size(), 10, "10 materials loaded")
	_assert_eq(db.get_all_chests().size(), 3, "3 chests loaded")
	_assert_eq(db.get_all_market_items().size(), 10, "10 market packs loaded")
	_assert_eq(db.get_all_skills().size(), 9, "9 active spells loaded")


func _test_weapon_unlock_level_evolve(gs: Node, db: Node) -> void:
	gs.reset_all()
	gs.highest_unlocked_stage = 10
	gs.add_currencies(50000, 100)

	_assert_true(InventoryService.unlock_weapon(gs, db, "storm_bow"), "unlock storm_bow at stage 10")
	_assert_true(not InventoryService.unlock_weapon(gs, db, "void_bow"), "cannot unlock stage-71 void_bow at stage 10")
	_assert_true(InventoryService.equip_weapon(gs, db, "storm_bow"), "equip storm_bow")
	_assert_eq(gs.equipped_weapon, "storm_bow", "equipped_weapon updated")
	_assert_eq(gs.equipped_element, "wind", "equipped_element synced to wind")

	_assert_true(not InventoryService.evolve_weapon(gs, db, "storm_bow"), "cannot evolve at level 1")
	for _i in range(9):
		_assert_true(InventoryService.level_up_weapon(gs, db, "storm_bow"), "level up storm_bow")
	_assert_eq(int((gs.owned_weapons["storm_bow"] as Dictionary)["level"]), 10, "storm_bow reached level 10")
	_assert_true(not InventoryService.evolve_weapon(gs, db, "storm_bow"), "cannot evolve without essence/rune")

	gs.add_material("essence_forest", 5)
	gs.add_material("evolve_rune", 2)
	_assert_true(InventoryService.evolve_weapon(gs, db, "storm_bow"), "evolve storm_bow to tier 2")
	_assert_eq(int((gs.owned_weapons["storm_bow"] as Dictionary)["tier"]), 2, "storm_bow tier is 2")
	_assert_eq(gs.get_material_count("essence_forest"), 1, "4 forest essence consumed")
	_assert_eq(gs.get_material_count("evolve_rune"), 1, "1 evolve rune consumed")


func _test_turret_and_fortress_loadout(gs: Node, db: Node) -> void:
	gs.reset_all()
	gs.highest_unlocked_stage = 30
	gs.add_currencies(20000, 50)

	_assert_true(InventoryService.unlock_turret(gs, db, "frost_turret"), "unlock frost_turret")
	_assert_true(InventoryService.unlock_turret(gs, db, "lightning_turret"), "unlock lightning_turret")
	_assert_true(InventoryService.equip_turret(gs, 0, "frost_turret"), "equip frost_turret top slot")
	_assert_true(InventoryService.equip_turret(gs, 1, "lightning_turret"), "equip lightning_turret bottom slot")
	_assert_eq(gs.equipped_turrets[0], "frost_turret", "slot 0 is frost_turret")
	_assert_eq(gs.equipped_turrets[1], "lightning_turret", "slot 1 is lightning_turret")

	_assert_true(InventoryService.unlock_wall(gs, db, "runic_wall"), "unlock runic_wall")
	_assert_true(InventoryService.equip_wall(gs, "runic_wall"), "equip runic_wall")
	var bonuses: Dictionary = InventoryService.compute_battle_bonuses(gs, db)
	_assert_true(float(bonuses["wall_hp_mult"]) > 1.15, "runic_wall boosts wall_hp_mult")
	_assert_true(float(bonuses["mana_regen_flat"]) >= 3.5, "runic_wall adds mana regen")


func _test_relics_and_bonuses(gs: Node, db: Node) -> void:
	gs.reset_all()
	gs.add_relic_shards("vampire_fang", 1)
	_assert_eq(int((gs.relics["vampire_fang"] as Dictionary)["stars"]), 1, "first shard unlocks relic at 1 star")
	gs.add_relic_shards("vampire_fang", 2)
	_assert_true(InventoryService.upgrade_relic_star(gs, "vampire_fang"), "upgrade vampire_fang to 2 stars")
	_assert_eq(int((gs.relics["vampire_fang"] as Dictionary)["stars"]), 2, "vampire_fang is 2 stars")
	_assert_true(InventoryService.equip_relic(gs, 0, "vampire_fang"), "equip vampire_fang in slot 0")

	var bonuses: Dictionary = InventoryService.compute_battle_bonuses(gs, db)
	_assert_true(float(bonuses["bow_dmg_pct"]) >= 0.099, "passive relic bow_dmg_pct applied for 2 stars")
	_assert_true(float(bonuses["kill_heal_wall"]) >= 4.4, "active relic kill_heal_wall applied for 2 stars")


func _test_stage_loot_and_merchant(gs: Node, db: Node) -> void:
	gs.reset_all()
	var rng := RandomNumberGenerator.new()
	rng.seed = 42

	var boss_loot: Dictionary = InventoryService.roll_stage_loot(db, 10, "forest", true, false, 3, rng)
	var mats: Dictionary = boss_loot["materials"] as Dictionary
	var rels: Dictionary = boss_loot["relic_shards"] as Dictionary
	_assert_true(int(mats.get("essence_forest", 0)) >= 4, "boss drops forest essence")
	_assert_eq(int(mats.get("chest_key", 0)), 1, "mini-boss drops 1 chest key")
	_assert_true(not rels.is_empty(), "mini-boss guarantees relic drop")

	gs.apply_loot_bundle(boss_loot)
	_assert_eq(gs.get_material_count("chest_key"), 1, "loot bundle credited chest key")

	var res: Dictionary = InventoryService.open_chest(gs, db, "legendary_chest", true, rng)
	_assert_true(bool(res.get("ok", false)), "open legendary chest using boss key")
	_assert_eq(gs.get_material_count("chest_key"), 0, "boss key consumed")
	_assert_true((res.get("rewards", []) as Array).size() >= 3, "legendary chest yields >= 3 reward entries")

	gs.add_currencies(1000, 0)
	_assert_true(InventoryService.buy_market_item(gs, db, "pack_rune_1"), "buy rune pack from free market")
	_assert_true(gs.get_material_count("evolve_rune") >= 2, "market credited evolve runes")


func _test_save_migration(gs: Node, sm: Node) -> void:
	var v1_state: Dictionary = {
		"gold": 777,
		"gems": 12,
		"highest_unlocked_stage": 15,
		"current_stage": 4,
		"stage_stars": {"1": 3},
		"upgrade_levels": {"bow_damage": 5},
		"equipped_element": "none",
	}
	var migrated: Dictionary = sm._migrate_state(v1_state, 1)
	gs.load_from_dict(migrated)
	_assert_eq(gs.gold, 777, "v1 gold preserved")
	_assert_eq(gs.equipped_weapon, "hunter_bow", "v1 migrated default weapon")
	_assert_eq(gs.equipped_turrets.size(), 2, "v1 migrated 2 turret slots")
	_assert_eq(gs.equipped_skills.size(), 3, "v1 migrated 3 skill slots")
	_assert_eq(gs.equipped_relics.size(), 4, "v1 migrated 4 relic slots")

extends Node

const ENEMY_SCENE: PackedScene = preload("res://scenes/enemies/enemy_base.tscn")

var _passed: int = 0
var _failed: int = 0


func _ready() -> void:
	var original: Dictionary = GameState.to_save_dict()
	_test_spell_tiers_and_aim_shapes()
	await _test_tier_effects_in_battle()
	await _test_anti_tank_moat_interaction()
	GameState.load_from_dict(original)
	print("P3 spells & moat tests finished: %d passed, %d failed" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _check(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("FAIL [%s]" % label)


func _test_spell_tiers_and_aim_shapes() -> void:
	_check(SpellGeometry.get_tier(1) == 0 and SpellGeometry.get_tier(9) == 0, "Lv 1..9 is tier 0")
	_check(SpellGeometry.get_tier(10) == 1 and SpellGeometry.get_tier(24) == 1, "Lv 10..24 is tier 1")
	_check(SpellGeometry.get_tier(25) == 2 and SpellGeometry.get_tier(49) == 2, "Lv 25..49 is tier 2")
	_check(SpellGeometry.get_tier(50) == 3, "Lv 50 is tier 3")
	_check(SpellGeometry.get_scaled_radius(200.0, 50) > SpellGeometry.get_scaled_radius(200.0, 10), "Higher spell tier expands scaled radius")

	# Verify all 4 aim_types exist in skills.json
	var types_seen: Dictionary = {}
	for s in DataDB.get_all_skills():
		types_seen[str(s.get("aim_type", ""))] = true
	for expected in ["point", "lane", "circle", "cone"]:
		_check(types_seen.has(expected), "skills.json includes aim_type '%s'" % expected)

	# Verify distinct hit shapes
	var center := Vector2(900.0, 540.0)
	_check(SpellGeometry.is_in_area(Vector2(1180.0, 540.0), center, 240.0, "lane"), "lane reaches horizontally further than circle")
	_check(not SpellGeometry.is_in_area(Vector2(900.0, 740.0), center, 240.0, "lane"), "lane is narrower vertically than circle")
	_check(SpellGeometry.is_in_area(Vector2(1200.0, 540.0), center, 270.0, "cone"), "cone extends rightward forward")
	_check(not SpellGeometry.is_in_area(Vector2(660.0, 540.0), center, 270.0, "cone"), "cone does not extend far behind origin")
	_check(SpellGeometry.is_point_core(Vector2(940.0, 540.0), center, 230.0, "point"), "point core detects inner precision hit")
	_check(not SpellGeometry.is_point_core(Vector2(1090.0, 540.0), center, 230.0, "point"), "point core excludes outer rim")


func _test_tier_effects_in_battle() -> void:
	GameState.reset_all()
	GameState.max_cleared_stage = 30
	GameState.highest_unlocked_stage = 31
	GameState.current_stage = 10
	GameState.owned_skills["lightning_strike"] = 25
	GameState.owned_skills["fire_rain"] = 50
	GameState.owned_skills["frost_nova"] = 10
	GameState.equipped_skills = ["lightning_strike", "fire_rain", "frost_nova"]

	var loadout: Dictionary = BattleLoadout.build(GameState, DataDB)
	var skills_cfg: Array = loadout.get("skills", []) as Array
	_check(skills_cfg.size() == 3, "3 equipped skills built in BattleLoadout")
	_check(int((skills_cfg[0] as Dictionary).get("tier", 0)) == 2, "Lv 25 lightning_strike gets tier 2")
	_check(int((skills_cfg[1] as Dictionary).get("tier", 0)) == 3, "Lv 50 fire_rain gets tier 3")
	_check(int((skills_cfg[2] as Dictionary).get("tier", 0)) == 1, "Lv 10 frost_nova gets tier 1")
	_check(float(((skills_cfg[1] as Dictionary).get("params", {}) as Dictionary).get("radius", 0.0)) > 400.0, "Tier 3 fire_rain expands radius")

	var battle: BattleScene = load("res://scenes/battle/battle.tscn").instantiate() as BattleScene
	add_child(battle)
	await get_tree().process_frame

	# Point core vs outer rim bonus + tier 2 lightning chain hitting enemy outside primary radius
	var core_e: EnemyBase = ENEMY_SCENE.instantiate() as EnemyBase
	var rim_e: EnemyBase = ENEMY_SCENE.instantiate() as EnemyBase
	var chain_e: EnemyBase = ENEMY_SCENE.instantiate() as EnemyBase
	for e in [core_e, rim_e, chain_e]:
		battle.entities.add_child(e)
		e.setup_from_dict({"id": "grunt", "hp": 1000, "atk": 5, "def": 0, "speed": 60.0, "element": "none"}, 260.0)
	core_e.position = Vector2(900.0, 540.0)
	rim_e.position = Vector2(1070.0, 540.0)
	chain_e.position = Vector2(1210.0, 540.0)  # outside radius 230, inside 230*1.65 chain reach

	var all_e: Array[EnemyBase] = [core_e, rim_e, chain_e]
	battle._skill_controller.call("_execute_skill", "lightning_strike", "wind", Vector2(900.0, 540.0), 100, 230.0, {"stun_duration": 1.0}, all_e, "point", 2)
	var core_dmg: int = 1000 - core_e.current_hp
	var rim_dmg: int = 1000 - rim_e.current_hp
	_check(core_dmg > rim_dmg, "point aim core deals bonus precision damage (%d > %d)" % [core_dmg, rim_dmg])
	_check(chain_e.current_hp < 1000, "Tier 2 lightning chains to nearby enemy outside base radius")

	# Tier 1 frost_nova chills outer enemy beyond freeze zone
	var outer_ice: EnemyBase = ENEMY_SCENE.instantiate() as EnemyBase
	battle.entities.add_child(outer_ice)
	outer_ice.position = Vector2(560.0, 540.0)  # behind cone freeze zone, within outer chill ring
	outer_ice.setup_from_dict({"id": "grunt", "hp": 500, "atk": 5, "def": 0, "speed": 60.0}, 260.0)
	var ice_targets: Array[EnemyBase] = [outer_ice]
	battle._skill_controller.call("_execute_skill", "frost_nova", "water", Vector2(900.0, 540.0), 40, 270.0, {"freeze_duration": 2.0}, ice_targets, "cone", 1)
	_check(outer_ice._chill_timer > 0.0, "Tier 1 frost_nova chills enemies in outer ring")

	battle.queue_free()
	await get_tree().process_frame


func _test_anti_tank_moat_interaction() -> void:
	var entities := Node2D.new()
	add_child(entities)
	var moat := LavaMoat.new()
	moat.entities_container = entities
	add_child(moat)
	moat.configure({"id": "lava_moat", "element": "fire", "dps": 40, "slow_ratio": 0.35, "armor_shred": 0.0})

	var light_e: EnemyBase = ENEMY_SCENE.instantiate() as EnemyBase
	var tank_e: EnemyBase = ENEMY_SCENE.instantiate() as EnemyBase
	var flyer_e: EnemyBase = ENEMY_SCENE.instantiate() as EnemyBase
	for e in [light_e, tank_e, flyer_e]:
		entities.add_child(e)
		e.position = Vector2(340.0, 540.0)
	light_e.setup_from_dict({"id": "grunt", "hp": 500, "atk": 5, "def": 0, "speed": 80.0, "is_heavy": false}, 260.0)
	tank_e.setup_from_dict({"id": "tank", "hp": 500, "atk": 5, "def": 0, "speed": 60.0, "is_heavy": true}, 260.0)
	flyer_e.setup_from_dict({"id": "flyer", "hp": 500, "atk": 5, "def": 0, "speed": 100.0, "flying": true, "is_heavy": true}, 260.0)

	moat._process(0.65)
	var light_dmg: int = 500 - light_e.current_hp
	var tank_dmg: int = 500 - tank_e.current_hp
	_check(tank_dmg > light_dmg, "Anti-tank moat deals bonus damage to heavy enemies (%d > %d)" % [tank_dmg, light_dmg])
	_check(tank_e._armor_shred_ratio >= 0.15, "Anti-tank moat softens heavy enemy armor")
	_check(tank_e._hit_slow_dr_stacks == 0, "Moat DoT ticks do not consume arrow hit-slow DR stacks")
	_check(flyer_e.current_hp == 500, "Flying enemies remain immune to moat")

	moat.queue_free()
	entities.queue_free()
	await get_tree().process_frame

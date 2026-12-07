extends Node

const FIRST_STAGE: int = 401
const LAST_SAMPLE_STAGE: int = 560

var _passed: int = 0
var _failed: int = 0


func _ready() -> void:
	_test_encounter_catalog()
	var long_range_stage: int = _test_stage_generation()
	if long_range_stage > 0:
		_test_spawn_rules(long_range_stage)
	_test_frenzied_elite()
	print("C5 Content Pack tests finished: %d passed, %d failed" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _test_encounter_catalog() -> void:
	var enemy_realms: Dictionary = {}
	for realm in DataDB.get_all_realms():
		for enemy_id in realm["enemies"]:
			enemy_realms[enemy_id] = realm["id"]

	var encounters: Dictionary = {}
	for encounter in DataDB.get_all_encounters():
		var id: String = str(encounter["id"])
		if not id.begins_with("c5_"):
			continue
		_check(not encounters.has(id), "%s has a unique ID" % id)
		encounters[id] = true
		_check(not str(encounter["question"]).strip_edges().is_empty(), "%s has a tactical question" % id)
		_check(int(encounter["min_stage"]) == FIRST_STAGE and encounter["realms"] == ["*"], "%s opens in all realms at stage 401" % id)
		_check(int(encounter["cost"]) in range(1, 11) and int(encounter["duration_s"]) in range(8, 21), "%s matches the encounter cost and duration ranges" % id)
		var realms_used: Dictionary = {}
		for spawn in encounter["spawns"]:
			var enemy_id: String = str(spawn["unit"])
			var data: Dictionary = DataDB.get_enemy(enemy_id)
			_check(not data.is_empty() and ResourceLoader.exists(str(data.get("scene", "")), "PackedScene"), "%s has a valid enemy scene for %s" % [id, enemy_id])
			if enemy_realms.has(enemy_id):
				realms_used[enemy_realms[enemy_id]] = true
		_check(realms_used.size() >= 2, "%s mixes at least two realms" % id)
	_check(encounters.size() == 10, "C5 adds exactly ten mixed encounters")


func _test_stage_generation() -> int:
	var encounter_first_stages: Dictionary = {}
	var leaked: bool = false
	var invalid_slot: bool = false
	var invalid_rule_pair: bool = false
	var has_frenzied: bool = false
	var long_range_stage: int = 0
	for stage_id in range(1, LAST_SAMPLE_STAGE + 1):
		var stage: Dictionary = StageGenerator.build(stage_id, DataDB)
		var before_c5: bool = stage_id < FIRST_STAGE
		var rules: Array = stage["cycle_rules"]
		if "long_range" in rules:
			leaked = leaked or before_c5
			if long_range_stage == 0:
				long_range_stage = stage_id
		if not before_c5 and (rules.size() != 2 or rules[0] == rules[1]):
			invalid_rule_pair = true

		for encounter_id in stage["encounters_used"]:
			if str(encounter_id).begins_with("c5_"):
				leaked = leaked or before_c5
				var encounter: Dictionary = DataDB.get_encounter(str(encounter_id))
				invalid_slot = invalid_slot or (float(stage["slot"]) not in encounter["slots"])
				if not encounter_first_stages.has(encounter_id):
					encounter_first_stages[encounter_id] = stage_id
		for wave in stage["waves"]:
			for spawn in wave["timed_spawns"]:
				if spawn.get("affix", "") == "frenzied":
					leaked = leaked or before_c5
					has_frenzied = has_frenzied or (not before_c5 and bool(spawn.get("elite", false)))

	_check(not leaked, "C5 encounters, rule and affix never appear before stage 401")
	_check(not invalid_slot, "C5 encounters respect their stage rhythm slots")
	_check(encounter_first_stages.size() == 10, "Stages 401–560 select all ten C5 encounters")
	_check(not invalid_rule_pair and long_range_stage >= FIRST_STAGE, "High cycles select two distinct rules and include long range")
	_check(has_frenzied, "High cycle elite spawning includes the frenzied affix")
	_check(StageGenerator.build(401, DataDB) == StageGenerator.build(401, DataDB), "Stage 401 remains deterministic")
	print("C5 first sampled stages by encounter: ", encounter_first_stages)
	return long_range_stage


func _test_spawn_rules(stage_id: int) -> void:
	var card := StageCardPopup.new()
	add_child(card)
	card.open_stage(stage_id)
	_check(card._badges_lbl.text.contains("Uzun menzilli düşmanlar"), "Stage card announces the long range rule")
	card.free()

	var entities := Node2D.new()
	add_child(entities)
	var spawner := WaveSpawner.new()
	add_child(spawner)
	spawner.entities_container = entities
	spawner.start_stage(stage_id)

	var ranged := spawner._spawn_enemy("snow_ranged", false, 540.0)
	var grunt := spawner._spawn_enemy("grunt", false, 540.0)
	var seed := spawner._spawn_enemy("snow_ranged", false, 540.0, 0.0, false, "", 1.0, false, "gems", false, "seed_turret")
	var catapult := spawner._spawn_enemy("snow_ranged", false, 540.0, 0.0, false, "", 1.0, true)
	var boss := spawner._spawn_enemy("boss_snow", true, 540.0)
	var base_range: float = float(DataDB.get_enemy("snow_ranged")["range"])
	var bonus_range: float = float(DataDB.get_stage_curve()["long_range_bonus_px"])
	_check(is_equal_approx(ranged.attack_range, base_range + bonus_range), "Long range increases normal ranged attack distance")
	_check(is_equal_approx(ranged.wall_stop_x, spawner.wall_front_x + ranged.attack_range), "Ranged enemy stops at its extended attack distance")
	_check(is_equal_approx(grunt.attack_range, float(DataDB.get_enemy("grunt")["range"])), "Melee range stays unchanged")
	_check(is_equal_approx(boss.attack_range, float(DataDB.get_enemy("boss_snow")["range"])), "Boss range stays unchanged")
	_check(is_equal_approx(seed.attack_range, base_range), "Seed turret range stays unchanged")
	_check(is_equal_approx(catapult.attack_range, 1080.0), "Catapult range stays unchanged")

	var splitter := spawner._spawn_enemy("grunt", false, 540.0, 0.0, true, "splitter")
	var queued_before: int = spawner._spawn_queue.size()
	var spawned_before: int = entities.get_child_count()
	splitter.take_hit(999999)
	_check(spawner._spawn_queue.size() == queued_before + 2, "Splitter death queues two copies")
	_check(entities.get_child_count() == spawned_before, "Splitter does not add physics bodies during the death signal")
	spawner._process(0.0)
	_check(entities.get_child_count() == spawned_before + 2, "Both queued copies spawn on the next wave tick")
	entities.free()
	spawner.free()


func _test_frenzied_elite() -> void:
	var enemy := preload("res://scenes/enemies/grunt.tscn").instantiate() as EnemyBase
	add_child(enemy)
	enemy.setup_from_dict(DataDB.get_enemy("grunt"), 260.0)
	enemy.atk = 100
	enemy.apply_elite("frenzied")
	var badge := enemy.get_node("EliteBadge") as Label
	enemy.take_hit(1)
	_check(enemy.atk == 100 and badge.text == "★ ÖFKELİ", "Frenzied elite keeps normal attack damage above half health")
	enemy.take_hit(enemy.current_hp - enemy.max_hp / 2)
	_check(enemy.current_hp == enemy.max_hp / 2 and enemy.atk == 135 and badge.text == "★ ÖFKELİ!", "Half health triggers the damage boost and changes the badge")
	enemy.take_hit(1)
	_check(enemy.atk == 135, "Further hits do not stack the damage boost")
	enemy.free()


func _check(ok: bool, message: String) -> void:
	if ok:
		_passed += 1
	else:
		_failed += 1
		push_error(message)

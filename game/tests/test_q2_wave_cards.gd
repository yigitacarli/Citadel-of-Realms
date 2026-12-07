extends Node

const ENEMY_SCENE: PackedScene = preload("res://scenes/enemies/enemy_base.tscn")
const ARROW_SCENE: PackedScene = preload("res://scenes/projectiles/arrow.tscn")

var _passed: int = 0
var _failed: int = 0


func _ready() -> void:
	var original: Dictionary = GameState.to_save_dict()
	_test_pool_and_picker_metadata()
	await _test_reroll_and_pause_summary()
	await _test_all_ten_new_card_synergies()
	GameState.load_from_dict(original)
	print("Q2 roguelite wave card tests finished: %d passed, %d failed" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _check(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("FAIL [%s]" % label)


func _test_pool_and_picker_metadata() -> void:
	var pool: Array[Dictionary] = DataDB.get_all_wave_cards()
	_check(pool.size() == 18, "wave_cards.json expanded to 18 cards (got %d)" % pool.size())
	for c in pool:
		var eff: String = str(c.get("effect", ""))
		_check(WaveCardPicker.EFFECT_ICONS.has(eff), "WaveCardPicker has icon mapping for '%s'" % eff)
		_check(ResourceLoader.exists(str(WaveCardPicker.EFFECT_ICONS.get(eff, ""))), "WaveCardPicker icon exists on disk for '%s'" % eff)
		_check(WaveCardPicker.EFFECT_TAGS.has(eff), "WaveCardPicker has tag mapping for '%s'" % eff)


func _test_reroll_and_pause_summary() -> void:
	GameState.reset_all()
	GameState.max_cleared_stage = 10
	GameState.highest_unlocked_stage = 11
	GameState.current_stage = 7
	var battle: BattleScene = load("res://scenes/battle/battle.tscn").instantiate() as BattleScene
	add_child(battle)
	await get_tree().process_frame

	_check(battle._card_rerolls_left == 1, "Stage starts with 1 free card reroll")
	battle._on_wave_cleared(1, 3)
	_check(battle._card_picker.visible, "WaveCardPicker visible after wave clear")

	var first_ids: Array[String] = []
	for c in battle._card_picker._current_choices:
		first_ids.append(str(c.get("id", "")))
	_check(first_ids.size() == 3, "Picker deals 3 cards")

	_check(battle._card_picker.reroll_choices(), "First reroll succeeds")
	_check(battle._card_rerolls_left == 0, "Battle decrements rerolls left to 0")
	_check(not battle._card_picker.reroll_choices(), "Second reroll is blocked once exhausted")

	var second_ids: Array[String] = []
	for c in battle._card_picker._current_choices:
		second_ids.append(str(c.get("id", "")))
	var overlap: int = 0
	for sid in second_ids:
		if sid in first_ids:
			overlap += 1
	_check(overlap == 0, "Reroll deals 3 completely fresh cards (overlap=%d)" % overlap)

	var picked_name: String = str(battle._card_picker._current_choices[0].get("name", ""))
	_check(battle._card_picker.select_index(0), "Selecting card 0 succeeds")
	_check(battle._active_cards.size() == 1, "Active cards recorded in battle")

	battle.set_battle_paused(true)
	var info_txt: String = battle._pause_overlay._info_lbl.text
	_check(info_txt.contains("Aktif Kartlar") and info_txt.contains(picked_name), "Pause menu displays active run cards (%s)" % picked_name)
	battle.set_battle_paused(false)

	battle.queue_free()
	await get_tree().process_frame


func _test_all_ten_new_card_synergies() -> void:
	GameState.reset_all()
	GameState.max_cleared_stage = 20
	GameState.highest_unlocked_stage = 21
	GameState.current_stage = 10
	GameState.set_upgrade_level("turret_slots", 1)
	GameState.set_upgrade_level("lava_moat", 1)
	var battle: BattleScene = load("res://scenes/battle/battle.tscn").instantiate() as BattleScene
	battle.enable_wave_cards = false
	add_child(battle)
	await get_tree().process_frame

	# 1) extra_arrow
	var arrows_before: int = battle.archer.arrow_count
	battle._apply_wave_card({"effect": "extra_arrow", "value": 1.0})
	_check(battle.archer.arrow_count == arrows_before + 1, "extra_arrow grants +1 arrow")

	# 2) spell_cd_reduce
	var cd_before: float = float((battle._skill_controller._skills[0] as Dictionary)["cooldown"])
	var sid0: String = str((battle._skill_controller._skills[0] as Dictionary)["id"])
	battle._skill_controller._cooldowns[sid0] = 5.0
	battle._apply_wave_card({"effect": "spell_cd_reduce", "value": 0.20})
	_check(float((battle._skill_controller._skills[0] as Dictionary)["cooldown"]) < cd_before, "spell_cd_reduce lowers skill cooldown")
	_check(float(battle._skill_controller._cooldowns[sid0]) <= 3.01, "spell_cd_reduce trims active cooldown")

	# 3) turret_dmg_pct & moat_boost_pct
	var tdmg_before: int = battle._turrets[0].damage
	battle._apply_wave_card({"effect": "turret_dmg_pct", "value": 0.30})
	_check(battle._turrets[0].damage > tdmg_before, "turret_dmg_pct increases turret damage")
	var mdps_before: int = battle._moat.dps
	var mslow_before: float = battle._moat.slow_ratio
	battle._apply_wave_card({"effect": "moat_boost_pct", "value": 0.45})
	_check(battle._moat.dps > mdps_before and battle._moat.slow_ratio > mslow_before, "moat_boost_pct increases moat DPS and slow")

	# 4) vampiric_wall & gold_fever_pct
	battle._apply_wave_card({"effect": "vampiric_wall", "value": 0.05})
	battle._apply_wave_card({"effect": "gold_fever_pct", "value": 0.50})
	battle.castle.current_hp = 100
	battle._kills = 9
	var gold_before: int = battle._gold_earned
	battle._on_enemy_died(null, 20)
	_check(battle.castle.current_hp > 100, "vampiric_wall heals castle on 10th kill")
	_check(battle._gold_earned >= gold_before + 28, "gold_fever_pct boosts session kill gold")

	# 5) arrow_chill, arrow_burn_crit, boss_slayer_pct, crit_chain_spark
	battle._apply_wave_card({"effect": "arrow_chill", "value": 0.28})
	battle._apply_wave_card({"effect": "arrow_burn_crit", "value": 0.40})
	battle._apply_wave_card({"effect": "boss_slayer_pct", "value": 0.30})
	battle._apply_wave_card({"effect": "crit_chain_spark", "value": 0.50})

	var elite_e: EnemyBase = ENEMY_SCENE.instantiate() as EnemyBase
	var normal_e: EnemyBase = ENEMY_SCENE.instantiate() as EnemyBase
	var neighbor_e: EnemyBase = ENEMY_SCENE.instantiate() as EnemyBase
	for e in [elite_e, normal_e, neighbor_e]:
		battle.entities.add_child(e)
		e.setup_from_dict({"id": "grunt", "hp": 1000, "atk": 5, "def": 0, "speed": 60.0}, 260.0)
	elite_e.position = Vector2(900.0, 500.0)
	elite_e.is_elite = true
	normal_e.position = Vector2(1400.0, 500.0)
	neighbor_e.position = Vector2(1010.0, 500.0)

	var a_elite: Arrow = ARROW_SCENE.instantiate() as Arrow
	battle.projectiles.add_child(a_elite)
	a_elite.setup(Vector2(880.0, 500.0), 0.0, 100, 1500.0, 0.0, true, "none", "steady_aim", 1, 0.0, 1.5, battle.entities)
	a_elite.card_chill = battle.archer.bonus_chill_ratio
	a_elite.card_crit_burn = battle.archer.bonus_crit_burn_ratio
	a_elite.card_boss_slayer = battle.archer.bonus_boss_slayer_pct
	a_elite.card_crit_chain = battle.archer.bonus_crit_chain_ratio
	a_elite.call("_on_area_entered", elite_e)

	var a_norm: Arrow = ARROW_SCENE.instantiate() as Arrow
	battle.projectiles.add_child(a_norm)
	a_norm.setup(Vector2(1380.0, 500.0), 0.0, 100, 1500.0, 0.0, true, "none", "steady_aim", 1, 0.0, 1.5, battle.entities)
	a_norm.card_boss_slayer = battle.archer.bonus_boss_slayer_pct
	a_norm.call("_on_area_entered", normal_e)

	var dmg_elite: int = 1000 - elite_e.current_hp
	var dmg_norm: int = 1000 - normal_e.current_hp
	_check(dmg_elite > dmg_norm, "boss_slayer_pct deals extra arrow damage to elite/boss (%d > %d)" % [dmg_elite, dmg_norm])
	_check(elite_e._chill_timer > 0.0, "arrow_chill applies chill on arrow hit")
	_check(elite_e._burn_timer > 0.0, "arrow_burn_crit ignites enemy on crit")
	_check(neighbor_e.current_hp < 1000, "crit_chain_spark arcs damage to nearby enemy on crit")

	battle.queue_free()
	await get_tree().process_frame

extends Node

var _passed: int = 0
var _failed: int = 0


func _ready() -> void:
	var original: Dictionary = GameState.to_save_dict()
	await _test_victory_gold_consistency()
	await _test_defeat_gold_consistency()
	await _test_zero_kill_defeat_consistency()
	GameState.load_from_dict(original)
	SaveManager.save_game()
	print("Gold consistency tests finished: %d passed, %d failed" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _check(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("FAIL [%s]" % label)


func _read_main_menu_gold() -> int:
	var menu: Control = load("res://scenes/ui/main_menu.tscn").instantiate() as Control
	add_child(menu)
	await get_tree().process_frame
	var row: HBoxContainer = menu.get_node_or_null("TopCurrencyPanel/CurrencyRow") as HBoxContainer
	var parsed: int = -1
	if row != null and row.get_child_count() > 0:
		var gold_chip: Node = row.get_child(0)
		for child in gold_chip.get_children():
			if child is Label:
				var digits: String = (child as Label).text.replace(".", "")
				parsed = int(digits)
				break
	menu.queue_free()
	await get_tree().process_frame
	return parsed


func _test_victory_gold_consistency() -> void:
	GameState.reset_all()
	GameState.gold = 250
	GameState.current_stage = 1
	GameState.highest_unlocked_stage = 1
	SaveManager.save_game()

	var bank_before: int = GameState.gold
	var menu_before: int = await _read_main_menu_gold()
	_check(menu_before == bank_before, "main menu starts at bank gold (%d == %d)" % [menu_before, bank_before])

	var battle: BattleScene = load("res://scenes/battle/battle.tscn").instantiate() as BattleScene
	add_child(battle)
	await get_tree().process_frame

	_check(battle.get_displayed_gold() == bank_before, "HUD starts at bank gold")
	_check(int(battle._battle_hud.get("displayed_gold")) == bank_before, "BattleHud starts at bank gold")

	# Mid-battle kills: HUD shows bank + session, GameState.gold unchanged
	battle._on_enemy_died(null, 20)
	battle._on_enemy_died(null, 15)
	_check(GameState.gold == bank_before, "GameState.gold unchanged before battle end")
	_check(battle.get_displayed_gold() == bank_before + 35, "HUD shows bank + session during battle")
	_check(int(battle._battle_hud.get("displayed_gold")) == bank_before + 35, "BattleHud shows bank + session")

	# Victory
	battle._on_all_waves_cleared()
	var result_gold: int = battle.result_screen.last_shown_gold
	var saved_delta: int = GameState.gold - bank_before
	_check(result_gold > 35, "victory includes stage bonus gold (%d)" % result_gold)
	_check(result_gold == saved_delta, "victory: result gold == GameState delta (%d == %d)" % [result_gold, saved_delta])
	_check(battle.get_displayed_gold() == GameState.gold, "victory: HUD gold == GameState.gold (no double count)")
	_check(int(battle._battle_hud.get("displayed_gold")) == GameState.gold, "victory: BattleHud gold == GameState.gold")

	# Reload from disk and check Main Menu
	SaveManager.load_game()
	var reloaded_delta: int = GameState.gold - bank_before
	_check(reloaded_delta == result_gold, "victory: disk-reloaded delta == result gold (%d == %d)" % [reloaded_delta, result_gold])

	battle.queue_free()
	await get_tree().process_frame

	var menu_after: int = await _read_main_menu_gold()
	var menu_delta: int = menu_after - menu_before
	_check(menu_delta == result_gold, "victory: main menu delta == result gold (%d == %d)" % [menu_delta, result_gold])


func _test_defeat_gold_consistency() -> void:
	GameState.reset_all()
	GameState.gold = 400
	GameState.current_stage = 1
	GameState.highest_unlocked_stage = 1
	SaveManager.save_game()

	var bank_before: int = GameState.gold
	var menu_before: int = await _read_main_menu_gold()

	var battle: BattleScene = load("res://scenes/battle/battle.tscn").instantiate() as BattleScene
	add_child(battle)
	await get_tree().process_frame

	battle._on_enemy_died(null, 25)
	battle._on_enemy_died(null, 30)
	_check(battle.get_displayed_gold() == bank_before + 55, "defeat pre-end: HUD shows bank + session")

	# Trigger defeat
	battle.castle.take_damage(battle.castle.max_hp + 500, true)
	var result_gold: int = battle.result_screen.last_shown_gold
	var saved_delta: int = GameState.gold - bank_before
	_check(result_gold == 55, "defeat keeps kill gold (%d == 55)" % result_gold)
	_check(result_gold == saved_delta, "defeat: result gold == GameState delta (%d == %d)" % [result_gold, saved_delta])
	_check(battle.get_displayed_gold() == GameState.gold, "defeat: HUD gold == GameState.gold (no double count)")
	_check(int(battle._battle_hud.get("displayed_gold")) == GameState.gold, "defeat: BattleHud gold == GameState.gold")

	SaveManager.load_game()
	var reloaded_delta: int = GameState.gold - bank_before
	_check(reloaded_delta == result_gold, "defeat: disk-reloaded delta == result gold (%d == %d)" % [reloaded_delta, result_gold])

	battle.queue_free()
	await get_tree().process_frame

	var menu_after: int = await _read_main_menu_gold()
	var menu_delta: int = menu_after - menu_before
	_check(menu_delta == result_gold, "defeat: main menu delta == result gold (%d == %d)" % [menu_delta, result_gold])


func _test_zero_kill_defeat_consistency() -> void:
	GameState.reset_all()
	GameState.gold = 120
	GameState.current_stage = 1
	SaveManager.save_game()

	var battle: BattleScene = load("res://scenes/battle/battle.tscn").instantiate() as BattleScene
	add_child(battle)
	await get_tree().process_frame

	battle.castle.take_damage(battle.castle.max_hp + 500, true)
	_check(battle.result_screen.last_shown_gold == 0, "zero-kill defeat shows 0 gold")
	_check(GameState.gold == 120, "zero-kill defeat leaves bank unchanged")
	_check(battle.get_displayed_gold() == 120, "zero-kill defeat HUD matches bank")

	battle.queue_free()
	await get_tree().process_frame

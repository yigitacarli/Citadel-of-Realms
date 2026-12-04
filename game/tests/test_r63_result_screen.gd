extends Node

var _passed: int = 0
var _failed: int = 0


func _ready() -> void:
	var original: Dictionary = GameState.to_save_dict()
	await _test_first_clear_vs_replay_3star_gem_once()
	await _test_boss_first_clear_vs_replay_and_max_one_card()
	await _test_defeat_hints_by_cause_and_cta_hierarchy()
	GameState.load_from_dict(original)
	SaveManager.save_game()
	print("R6.3 Result Screen & Gem Rules tests finished: %d passed, %d failed" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _check(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("FAIL [%s]" % label)


func _test_first_clear_vs_replay_3star_gem_once() -> void:
	GameState.reset_all()
	GameState.mark_seen("tip_aim")
	GameState.current_stage = 1

	# 1) First clear of Stage 1 with 3 stars (full HP)
	var b1: BattleScene = load("res://scenes/battle/battle.tscn").instantiate() as BattleScene
	add_child(b1)
	await get_tree().process_frame
	b1._gold_earned = 60
	b1._kills = 10
	b1._on_all_waves_cleared()

	var gems_first: int = b1.result_screen.last_shown_gems
	var gold_first: int = b1.result_screen.last_shown_gold
	_check(gems_first == 3, "First 3★ clear on Stage 1 grants +3 gems (got %d)" % gems_first)
	_check(GameState.gems == 3, "GameState bank has 3 gems after first 3★")
	_check(b1.result_screen._stats_label.text.contains("İlk 3 Yıldız"), "Result screen shows İlk 3 Yıldız gem reason")
	_check(b1.result_screen._stats_label.text.contains("öldürme 60 + bölüm"), "Result screen shows first-clear gold breakdown")
	_check(b1.result_screen._next_btn.custom_minimum_size.x > b1.result_screen._restart_btn.custom_minimum_size.x, "Victory highlights SONRAKİ as largest CTA")
	b1.queue_free()
	await get_tree().process_frame

	# 2) Replay of Stage 1 with 3 stars -> MUST grant 0 gems and reduced replay gold!
	GameState.current_stage = 1
	var gems_before_replay: int = GameState.gems
	var b2: BattleScene = load("res://scenes/battle/battle.tscn").instantiate() as BattleScene
	add_child(b2)
	await get_tree().process_frame
	b2._gold_earned = 60
	b2._kills = 10
	b2._on_all_waves_cleared()

	_check(b2.result_screen.last_shown_gems == 0, "Replay 3★ on Stage 1 grants 0 gems (got %d)" % b2.result_screen.last_shown_gems)
	_check(GameState.gems == gems_before_replay, "3★ gems are granted once only")
	_check(b2.result_screen.last_shown_gold < gold_first, "Replay gold (%d) < first-clear gold (%d)" % [b2.result_screen.last_shown_gold, gold_first])
	_check(b2.result_screen._stats_label.text.contains("tekrar bölümü"), "Replay breakdown labels tekrar bölümü")
	b2.queue_free()
	await get_tree().process_frame


func _test_boss_first_clear_vs_replay_and_max_one_card() -> void:
	GameState.reset_all()
	GameState.mark_seen("tip_aim")
	GameState.max_cleared_stage = 9
	GameState.highest_unlocked_stage = 10
	GameState.current_stage = 10

	var b10: BattleScene = load("res://scenes/battle/battle.tscn").instantiate() as BattleScene
	add_child(b10)
	await get_tree().process_frame
	b10._gold_earned = 100
	b10._kills = 20
	b10._on_all_waves_cleared()

	# Stage 10 first 3★ + first boss = 3 + 10 = 13 gems, Trophy card takes priority (max 1 card)
	_check(b10.result_screen.last_shown_gems == 13, "Stage 10 first 3★ boss clear grants 13 gems (got %d)" % b10.result_screen.last_shown_gems)
	_check(b10.result_screen.last_card_title == "YENİ KUPA", "Trophy card shown as the single feature card")
	b10.queue_free()
	await get_tree().process_frame

	# Replay Stage 10 boss 3★ -> 0 gems, no card
	var b10r: BattleScene = load("res://scenes/battle/battle.tscn").instantiate() as BattleScene
	add_child(b10r)
	await get_tree().process_frame
	b10r._gold_earned = 100
	b10r._kills = 20
	b10r._on_all_waves_cleared()
	_check(b10r.result_screen.last_shown_gems == 0, "Replay Stage 10 boss 3★ grants 0 gems")
	_check(not b10r.result_screen.has_new_unlock_card(), "Replay shows no duplicate trophy/unlock card")
	b10r.queue_free()
	await get_tree().process_frame


func _test_defeat_hints_by_cause_and_cta_hierarchy() -> void:
	# 1) Defeat with boss hits -> Boss interrupt hint
	GameState.reset_all()
	GameState.mark_seen("tip_aim")
	GameState.current_stage = 10
	var b_boss: BattleScene = load("res://scenes/battle/battle.tscn").instantiate() as BattleScene
	add_child(b_boss)
	await get_tree().process_frame
	b_boss._defeat_stats["boss_hits"] = 2
	b_boss._on_castle_destroyed()
	_check(b_boss.result_screen.last_defeat_hint.contains("Boss"), "Boss defeat produces boss interrupt hint")
	_check(b_boss.result_screen._restart_btn.custom_minimum_size.x >= 240.0, "Defeat highlights TEKRAR as largest primary CTA")
	_check(not b_boss.result_screen._next_btn.visible, "Defeat hides SONRAKİ button")
	b_boss.queue_free()
	await get_tree().process_frame

	# 2) Defeat by flyers -> Flyer counter hint
	GameState.reset_all()
	GameState.mark_seen("tip_aim")
	GameState.current_stage = 4
	var b_fly: BattleScene = load("res://scenes/battle/battle.tscn").instantiate() as BattleScene
	add_child(b_fly)
	await get_tree().process_frame
	b_fly._defeat_stats["flyer_hits"] = 3
	b_fly._on_castle_destroyed()
	_check(b_fly.result_screen.last_defeat_hint.contains("Uçan"), "Flyer defeat produces flyer counter hint")
	b_fly.queue_free()
	await get_tree().process_frame

	# 3) Defeat with low wall_hp vs bow_damage -> Wall HP hint
	GameState.reset_all()
	GameState.mark_seen("tip_aim")
	GameState.set_upgrade_level("bow_damage", 5)
	GameState.set_upgrade_level("wall_hp", 0)
	var b_wall: BattleScene = load("res://scenes/battle/battle.tscn").instantiate() as BattleScene
	add_child(b_wall)
	await get_tree().process_frame
	b_wall._on_castle_destroyed()
	_check(b_wall.result_screen.last_defeat_hint.contains("Sur Canı"), "Low wall_hp defeat suggests Sur Canı upgrade")
	b_wall.queue_free()
	await get_tree().process_frame

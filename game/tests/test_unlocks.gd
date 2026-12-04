extends Node

var _passed: int = 0
var _failed: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var original: Dictionary = GameState.to_save_dict()
	await _test_fresh_save_main_menu_and_stage1_flow()
	await _test_shop_progressive_categories_and_red_dot_cap()
	await _test_one_time_tips_and_wave_card_gate()
	await _test_auto_pause_on_focus_loss()
	GameState.load_from_dict(original)
	SaveManager.save_game()
	print("R5.3 Progressive Unlocks & Auto-Pause tests finished: %d passed, %d failed" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _check(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("FAIL [%s]" % label)


func _test_fresh_save_main_menu_and_stage1_flow() -> void:
	GameState.reset_all()
	var menu: Control = load("res://scenes/ui/main_menu.tscn").instantiate() as Control
	add_child(menu)
	await get_tree().process_frame

	var play_btn: Button = menu.find_child("PlayButton", true, false) as Button
	var shop_btn: Button = menu.find_child("HubButton", true, false) as Button
	var map_btn: Button = menu.find_child("MapButton", true, false) as Button
	var ach_btn: Button = menu.find_child("AchievementsButton", true, false) as Button
	var sec_row: Control = menu.find_child("SecondaryButtonsRow", true, false) as Control

	_check(play_btn != null and play_btn.visible, "fresh save: OYNA is visible")
	_check(shop_btn != null and not shop_btn.visible, "fresh save: Mağaza is hidden")
	_check(map_btn != null and not map_btn.visible, "fresh save: Harita is hidden")
	_check(ach_btn != null and not ach_btn.visible, "fresh save: Kupalar is hidden")
	_check(sec_row != null and not sec_row.visible, "fresh save: secondary row hidden (only OYNA)")

	menu.queue_free()
	await get_tree().process_frame

	# Enter Stage 1 battle on fresh save
	var battle: BattleScene = load("res://scenes/battle/battle.tscn").instantiate() as BattleScene
	add_child(battle)
	await get_tree().process_frame

	_check((battle._loadout.get("skills", []) as Array).is_empty(), "Stage 1 fresh save has 0 unlocked spells")
	_check(battle._turrets.is_empty(), "Stage 1 fresh save has 0 turrets")
	_check(battle._moat == null, "Stage 1 fresh save has no moat")
	_check(battle._tip_banner != null and battle._tip_banner.visible and str(battle._tip_banner.get("active_tip_id")) == "tip_aim", "Stage 1 shows one-time tip_aim")
	_check(GameState.has_seen("tip_aim"), "tip_aim saved in GameState.seen_flags")

	# Wave clear on Stage 1 must NOT trigger wave cards (unlocks after Stage 6)
	battle._on_wave_cleared(1, 3)
	_check(not battle._is_card_picking, "Stage 1 wave clear does not open wave cards")

	# Clear Stage 1 -> ResultScreen shows "YENİ AÇILDI!" card for Mağaza
	battle._gold_earned = 40
	battle._kills = 8
	battle._on_all_waves_cleared()
	_check(battle.result_screen.has_new_unlock_card(), "Stage 1 victory shows 'YENİ AÇILDI!' card")
	_check(battle.result_screen.last_card_title == "YENİ AÇILDI", "Stage 1 card title is YENİ AÇILDI")
	_check(battle.result_screen.last_card_text.contains("Mağaza"), "Stage 1 card announces Mağaza unlock")
	_check(battle.result_screen._hub_btn.visible, "ResultScreen shows Mağaza button immediately after Stage 1 win")

	battle.queue_free()
	await get_tree().process_frame

	# Back to Main Menu after Stage 1 -> Mağaza appears, Harita still hidden
	var menu2: Control = load("res://scenes/ui/main_menu.tscn").instantiate() as Control
	add_child(menu2)
	await get_tree().process_frame

	var shop2: Button = menu2.find_child("HubButton", true, false) as Button
	var map2: Button = menu2.find_child("MapButton", true, false) as Button
	_check(shop2 != null and shop2.visible, "after Stage 1: Mağaza appears on Main Menu")
	_check(bool(shop2.get_meta("new_unlock_glow", false)), "newly unlocked Mağaza glows once before seen")
	_check(map2 != null and not map2.visible, "after Stage 1: Harita still hidden until Stage 10")

	menu2.queue_free()
	await get_tree().process_frame


func _test_shop_progressive_categories_and_red_dot_cap() -> void:
	# Right after Stage 1: only GÜÇLENDİR category & 3 starter stats visible
	GameState.reset_all()
	GameState.max_cleared_stage = 1
	GameState.highest_unlocked_stage = 2
	GameState.gold = 5000

	var shop1: ShopScreen = load("res://scenes/ui/shop_screen.tscn").instantiate() as ShopScreen
	add_child(shop1)
	await get_tree().process_frame

	_check(shop1.active_category == "upgrade", "after Stage 1: Shop defaults to upgrade category")
	var h_upg: Control = shop1.find_child("CatHolder_upgrade", true, false) as Control
	var h_cas: Control = shop1.find_child("CatHolder_castle", true, false) as Control
	var h_skl: Control = shop1.find_child("CatHolder_skill", true, false) as Control
	var h_wpn: Control = shop1.find_child("CatHolder_weapon", true, false) as Control
	_check(h_upg.visible and not h_cas.visible and not h_skl.visible and not h_wpn.visible, "after Stage 1: only upgrade tab visible")
	_check(shop1.find_child("StatCard_bow_damage", true, false) != null, "starter upgrade bow_damage visible")
	_check(shop1.find_child("StatCard_multishot", true, false) == null, "multishot hidden before Stage 4")
	_check(shop1.find_child("StatTeaserLocked", true, false) != null, "next unlock teaser card shown for Stage 4 stats")

	shop1.queue_free()
	await get_tree().process_frame

	# After Stage 25 with lots of gold & gems -> all 4 categories open, but max 2 red dots visible!
	GameState.reset_all()
	GameState.max_cleared_stage = 25
	GameState.highest_unlocked_stage = 26
	GameState.gold = 50000
	GameState.gems = 100

	var shop2: ShopScreen = load("res://scenes/ui/shop_screen.tscn").instantiate() as ShopScreen
	add_child(shop2)
	await get_tree().process_frame

	var bar: ShopCategoryBar = shop2._cat_bar
	_check(bar.get_visible_dot_count() <= 2 and bar.get_visible_dot_count() >= 1, "ShopCategoryBar caps red dots to max 2 (got %d)" % bar.get_visible_dot_count())

	# Stage 10 boss victory -> Trophy card takes priority (max 1 card)
	shop2.queue_free()
	await get_tree().process_frame

	GameState.reset_all()
	GameState.max_cleared_stage = 9
	GameState.highest_unlocked_stage = 10
	GameState.current_stage = 10
	var b10: BattleScene = load("res://scenes/battle/battle.tscn").instantiate() as BattleScene
	add_child(b10)
	await get_tree().process_frame
	b10._on_all_waves_cleared()
	_check(b10.result_screen.last_card_title == "YENİ KUPA", "Stage 10 Boss victory shows Trophy card (max 1 card priority)")
	b10.queue_free()
	await get_tree().process_frame


func _test_one_time_tips_and_wave_card_gate() -> void:
	# Already saw tip_aim; after Stage 2 -> spell slot 1 open -> tip_spell shows once!
	GameState.reset_all()
	GameState.mark_seen("tip_aim")
	GameState.max_cleared_stage = 2
	GameState.highest_unlocked_stage = 3
	GameState.current_stage = 3

	var b3: BattleScene = load("res://scenes/battle/battle.tscn").instantiate() as BattleScene
	add_child(b3)
	await get_tree().process_frame
	_check((b3._loadout.get("skills", []) as Array).size() == 1, "after Stage 2: 1 spell slot unlocked")
	_check(b3._tip_banner.visible and str(b3._tip_banner.get("active_tip_id")) == "tip_spell", "shows one-time tip_spell once spell slot unlocks")
	b3.queue_free()
	await get_tree().process_frame

	# Re-entering battle does NOT repeat tip_aim or tip_spell
	var b3b: BattleScene = load("res://scenes/battle/battle.tscn").instantiate() as BattleScene
	add_child(b3b)
	await get_tree().process_frame
	_check(not b3b._tip_banner.visible, "seen tips do not repeat on subsequent battles")
	b3b.queue_free()
	await get_tree().process_frame

	# After Stage 6 -> wave cards open AND tip_cards shows once
	GameState.max_cleared_stage = 6
	GameState.highest_unlocked_stage = 7
	GameState.current_stage = 7
	var b7: BattleScene = load("res://scenes/battle/battle.tscn").instantiate() as BattleScene
	add_child(b7)
	await get_tree().process_frame
	b7._on_wave_cleared(1, 3)
	_check(b7._is_card_picking, "after Stage 6: wave cards unlock on wave clear")
	_check(b7._tip_banner.visible and str(b7._tip_banner.get("active_tip_id")) == "tip_cards", "shows one-time tip_cards on first wave card pick")
	_check(GameState.has_seen("tip_cards"), "tip_cards persisted in seen_flags")
	b7.queue_free()
	await get_tree().process_frame


func _test_auto_pause_on_focus_loss() -> void:
	GameState.reset_all()
	GameState.mark_seen("tip_aim")
	GameState.current_stage = 1
	var battle: BattleScene = load("res://scenes/battle/battle.tscn").instantiate() as BattleScene
	add_child(battle)
	await get_tree().process_frame

	_check(not battle.is_battle_paused() and not get_tree().paused, "battle starts unpaused")

	# Simulate window minimize / focus loss
	battle.notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_check(battle.is_battle_paused(), "NOTIFICATION_APPLICATION_FOCUS_OUT pauses battle")
	_check(get_tree().paused, "SceneTree.paused is true after focus loss")
	_check(battle._pause_overlay.visible, "Pause overlay becomes visible on auto-pause")

	# Resume via PauseOverlay button
	var resume_btn: Button = battle._pause_overlay.find_child("ResumeButton", true, false) as Button
	_check(resume_btn != null, "PauseOverlay has ResumeButton")
	resume_btn.pressed.emit()
	_check(not battle.is_battle_paused() and not get_tree().paused, "ResumeButton unpauses battle and SceneTree")
	_check(not battle._pause_overlay.visible, "Pause overlay hidden after resume")

	# Simulate mobile background pause notification
	battle.notification(MainLoop.NOTIFICATION_APPLICATION_PAUSED)
	_check(battle.is_battle_paused() and get_tree().paused, "NOTIFICATION_APPLICATION_PAUSED pauses battle")

	# Exiting tree cleanly restores SceneTree.paused = false
	battle.queue_free()
	await get_tree().process_frame
	_check(not get_tree().paused, "freeing paused battle restores SceneTree.paused = false")

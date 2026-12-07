extends Node

var _passed: int = 0
var _failed: int = 0


func _ready() -> void:
	AudioManager.set_audio_enabled(false)
	var original: Dictionary = GameState.to_save_dict()
	await _test_main_menu_layout_and_direct_play()
	GameState.load_from_dict(original)
	SaveManager.save_game()
	print("R5.1 Main Menu tests finished: %d passed, %d failed" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _check(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("FAIL [%s]" % label)


func _test_main_menu_layout_and_direct_play() -> void:
	GameState.reset_all()
	GameState.highest_unlocked_stage = 14
	GameState.max_cleared_stage = 13
	GameState.current_stage = 1
	GameState.grant_trophy("trophy_forest")

	var menu: Control = load("res://scenes/ui/main_menu.tscn").instantiate() as Control
	add_child(menu)
	await get_tree().process_frame

	var play_btn: Button = menu.find_child("PlayButton", true, false) as Button
	var shop_btn: Button = menu.find_child("HubButton", true, false) as Button
	var map_btn: Button = menu.find_child("MapButton", true, false) as Button
	var ach_btn: Button = menu.find_child("AchievementsButton", true, false) as Button
	var set_btn: Button = menu.find_child("SettingsButton", true, false) as Button
	var merch_btn: Button = menu.find_child("MerchantButton", true, false) as Button
	var endless_btn: Button = menu.find_child("EndlessButton", true, false) as Button
	var logo := menu.get_node("LeftColumn/TitleLogo") as TextureRect
	var icon := load(str(ProjectSettings.get_setting("application/config/icon"))) as Texture2D

	_check(logo.texture.get_size() == Vector2(1920, 1080), "title logo uses the 1920×1080 artwork")
	_check(logo.mouse_filter == Control.MOUSE_FILTER_IGNORE, "title logo does not intercept input")
	_check(logo.get_global_rect().end.y <= play_btn.get_global_rect().position.y, "title logo fits above OYNA")
	_check(icon.get_size() == Vector2(1024, 1024), "project uses the 1024×1024 application icon")
	_check(play_btn != null and play_btn.visible, "OYNA button visible")
	_check(play_btn.text.contains("OYNA") and play_btn.text.contains("14") and play_btn.text.contains("Kızıl Çöl"), "OYNA displays next stage 14 and realm name")
	_check(shop_btn != null and shop_btn.text == "Mağaza", "Mağaza button present")
	_check(map_btn != null and map_btn.text == "Harita", "Harita button present")
	_check(ach_btn != null and ach_btn.visible, "Achievements/Trophies icon present")
	_check(set_btn != null and set_btn.visible, "Settings icon present")
	_check(merch_btn == null or not merch_btn.visible, "Retired Merchant button hidden")
	_check(endless_btn == null, "Endless button moved out of Main Menu")
	_check(int(menu.call("get_next_stage_target")) == 14, "next stage target matches highest_unlocked_stage (14)")

	# Verify AchievementsOverlay shows 8-trophy shelf
	ach_btn.pressed.emit()
	await get_tree().process_frame
	var trophy_shelf: Node = menu.find_child("TrophyShelf", true, false)
	_check(trophy_shelf != null, "AchievementsOverlay displays Boss Trophy shelf")

	menu.queue_free()
	await get_tree().process_frame

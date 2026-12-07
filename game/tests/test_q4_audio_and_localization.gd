extends Node

const SettingsOverlayScript = preload("res://scenes/ui/settings_overlay.gd")

var _passed: int = 0
var _failed: int = 0


func _ready() -> void:
	var original: Dictionary = GameState.to_save_dict()
	await _test_q4_audio_wiring()
	await _test_localization_service_and_settings()
	GameState.load_from_dict(original)
	LocalizationService.set_locale("tr")
	SaveManager.save_game()
	print("Q4 audio & localization tests finished: %d passed, %d failed" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _check(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("FAIL [%s]" % label)


func _test_q4_audio_wiring() -> void:
	for track in ["shield_clang", "catapult_launch", "combo_chime", "wave_horn", "boss_roar", "card_reroll", "music_boss"]:
		_check(AudioManager.has_track(track), "AudioManager preloaded '%s'" % track)

	# Verify spawning a main boss switches music to music_boss
	GameState.reset_all()
	GameState.highest_unlocked_stage = 10
	GameState.current_stage = 10
	var battle: BattleScene = load("res://scenes/battle/battle.tscn").instantiate() as BattleScene
	add_child(battle)
	await get_tree().process_frame
	_check(AudioManager._current_music == "music_battle", "Battle starts with music_battle")

	var boss: EnemyBase = battle.wave_spawner.call("_spawn_enemy", "boss_forest", true) as EnemyBase
	_check(boss != null and AudioManager._current_music == "music_boss", "Main boss spawn switches soundtrack to music_boss")

	battle.queue_free()
	await get_tree().process_frame


func _test_localization_service_and_settings() -> void:
	LocalizationService.set_locale("tr")
	var tr_keys: Array[String] = LocalizationService.get_all_keys("tr")
	var en_keys: Array[String] = LocalizationService.get_all_keys("en")
	_check(tr_keys.size() >= 30 and en_keys.size() == tr_keys.size(), "TR and EN localization tables have matching key counts (%d == %d)" % [tr_keys.size(), en_keys.size()])
	_check(LocalizationService.tr_key("btn_play") == "OYNA", "TR locale resolves btn_play -> OYNA")

	LocalizationService.set_locale("en")
	_check(LocalizationService.tr_key("btn_play") == "PLAY", "EN locale resolves btn_play -> PLAY")
	_check(LocalizationService.tr_key("result_victory") == "VICTORY!", "EN locale resolves result_victory -> VICTORY!")
	_check(LocalizationService.tr_key("missing_key_xyz", "fallback_val") == "fallback_val", "Missing key falls back cleanly")

	# SettingsOverlay LanguageToggleButton switches & persists locale
	LocalizationService.set_locale("tr")
	GameState.reset_all()
	var settings_ui: CanvasLayer = SettingsOverlayScript.new() as CanvasLayer
	add_child(settings_ui)
	settings_ui.call("open", false, true)
	await get_tree().process_frame

	var lang_btn: Button = settings_ui.find_child("LanguageToggleButton", true, false) as Button
	_check(lang_btn != null and lang_btn.text == "Dil: Türkçe", "LanguageToggleButton starts in Turkish")
	lang_btn.pressed.emit()
	_check(LocalizationService.current_locale == "en" and lang_btn.text == "Language: English", "LanguageToggleButton toggles to English")
	_check(str(GameState.settings.get("locale", "")) == "en", "Locale persisted into GameState.settings")

	var snap: Dictionary = GameState.to_save_dict()
	LocalizationService.set_locale("tr")
	GameState.load_from_dict(snap)
	_check(LocalizationService.current_locale == "en", "Save roundtrip restores saved locale")

	settings_ui.queue_free()
	await get_tree().process_frame

extends Node

const ENEMY_SCENE: PackedScene = preload("res://scenes/enemies/enemy_base.tscn")
const ARROW_SCENE: PackedScene = preload("res://scenes/projectiles/arrow.tscn")
const SettingsOverlayScript = preload("res://scenes/ui/settings_overlay.gd")

var _passed: int = 0
var _failed: int = 0


func _ready() -> void:
	var original: Dictionary = GameState.to_save_dict()
	await _test_damage_attribution_and_result_breakdown()
	await _test_stage_card_threat_preview()
	await _test_settings_volume_and_screen_shake()
	GameState.load_from_dict(original)
	SaveManager.save_game()
	print("Q3 analytics & settings tests finished: %d passed, %d failed" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _check(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("FAIL [%s]" % label)


func _test_damage_attribution_and_result_breakdown() -> void:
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

	var e: EnemyBase = ENEMY_SCENE.instantiate() as EnemyBase
	battle.entities.add_child(e)
	e.position = Vector2(340.0, 540.0)
	e.setup_from_dict({"id": "grunt", "hp": 5000, "atk": 5, "def": 0, "speed": 60.0}, 260.0)
	battle._on_enemy_spawned(e)

	# 1) Bow hit
	var arrow: Arrow = ARROW_SCENE.instantiate() as Arrow
	battle.projectiles.add_child(arrow)
	arrow.setup(Vector2(320.0, 540.0), 0.0, 80, 1500.0, 0.0, false, "none", "steady_aim", 1, 0.0, 1.5, battle.entities)
	arrow.call("_on_area_entered", e)

	# 2) Turret hit
	battle._turrets[0].call("_resolve_hit", e, e.global_position)

	# 3) Spell hit
	var targets: Array[EnemyBase] = [e]
	battle._skill_controller.call("_execute_skill", "lightning_strike", "wind", e.position, 90, 230.0, {"stun_duration": 1.0}, targets, "point", 0)

	# 4) Moat tick
	battle._moat._process(0.65)

	_check(int(battle._damage_stats["bow"]) > 0, "Bow damage attributed (%d)" % int(battle._damage_stats["bow"]))
	_check(int(battle._damage_stats["turret"]) > 0, "Turret damage attributed (%d)" % int(battle._damage_stats["turret"]))
	_check(int(battle._damage_stats["spell"]) > 0, "Spell damage attributed (%d)" % int(battle._damage_stats["spell"]))
	_check(int(battle._damage_stats["moat"]) > 0, "Moat damage attributed (%d)" % int(battle._damage_stats["moat"]))

	battle._best_kill_streak = 14
	battle._on_all_waves_cleared()
	var summary: String = battle.result_screen.last_damage_summary
	_check(summary.contains("Arbalet") and summary.contains("Kule") and summary.contains("Büyü") and summary.contains("Hendek"), "ResultScreen displays all 4 damage sources (%s)" % summary)
	_check(summary.contains("En İyi Seri: ×14"), "ResultScreen includes best kill streak (%s)" % summary)

	battle.queue_free()
	await get_tree().process_frame


func _test_stage_card_threat_preview() -> void:
	var popup := StageCardPopup.new()
	add_child(popup)
	await get_tree().process_frame

	popup.open_stage(10)
	_check(popup._threat_tags_lbl.visible and popup._threat_tags_lbl.text.contains("Bariyer"), "Stage 10 popup previews Boss Bariyer personality (%s)" % popup._threat_tags_lbl.text)

	popup.open_stage(20)
	_check(popup._threat_tags_lbl.text.contains("Çağırıcı"), "Stage 20 popup previews Boss Cagirici personality (%s)" % popup._threat_tags_lbl.text)

	popup.open_stage(39)
	_check(popup._threat_tags_lbl.text.contains("Mancınık"), "Stage 39 popup previews Surprise Catapult threat (%s)" % popup._threat_tags_lbl.text)

	popup.open_stage(100)
	_check(popup._threat_tags_lbl.text.contains("Çift Boss") and popup._threat_tags_lbl.text.contains("Mancınık"), "Stage 100 popup previews Dual Boss + Siege Catapults (%s)" % popup._threat_tags_lbl.text)

	popup.queue_free()
	await get_tree().process_frame


func _test_settings_volume_and_screen_shake() -> void:
	GameState.reset_all()
	var settings_ui: CanvasLayer = SettingsOverlayScript.new() as CanvasLayer
	add_child(settings_ui)
	settings_ui.call("open", false, true)
	await get_tree().process_frame

	var m_slider: HSlider = settings_ui.find_child("MusicVolumeSlider", true, false) as HSlider
	var s_slider: HSlider = settings_ui.find_child("SfxVolumeSlider", true, false) as HSlider
	var shake_btn: Button = settings_ui.find_child("ScreenShakeToggleButton", true, false) as Button
	_check(m_slider != null and s_slider != null and shake_btn != null, "SettingsOverlay creates volume sliders and screen shake toggle")

	m_slider.value = 40.0
	s_slider.value = 65.0
	_check(is_equal_approx(AudioManager.music_volume, 0.40), "MusicVolumeSlider updates AudioManager.music_volume")
	_check(is_equal_approx(AudioManager.sfx_volume, 0.65), "SfxVolumeSlider updates AudioManager.sfx_volume")
	_check(is_equal_approx(float(GameState.settings.get("music_volume", 0.0)), 0.40), "Music volume saved in GameState.settings")

	# Toggle screen shake OFF and verify BattleScene respects it
	shake_btn.pressed.emit()
	_check(not GameState.is_screen_shake_enabled(), "ScreenShakeToggleButton disables screen shake")

	var battle: BattleScene = load("res://scenes/battle/battle.tscn").instantiate() as BattleScene
	add_child(battle)
	await get_tree().process_frame
	battle.trigger_shake(18.0)
	_check(is_equal_approx(battle._shake_strength, 0.0), "BattleScene suppresses camera shake when disabled")

	shake_btn.pressed.emit()
	_check(GameState.is_screen_shake_enabled(), "ScreenShakeToggleButton re-enables screen shake")
	battle.trigger_shake(14.0)
	_check(battle._shake_strength >= 14.0, "BattleScene applies camera shake when re-enabled")

	# Verify save/load roundtrip restores AudioManager volume
	var snap: Dictionary = GameState.to_save_dict()
	AudioManager.set_music_volume(1.0)
	AudioManager.set_sfx_volume(1.0)
	GameState.load_from_dict(snap)
	_check(is_equal_approx(AudioManager.music_volume, 0.40) and is_equal_approx(AudioManager.sfx_volume, 0.65), "Save roundtrip restores audio volumes")

	battle.queue_free()
	settings_ui.queue_free()
	await get_tree().process_frame

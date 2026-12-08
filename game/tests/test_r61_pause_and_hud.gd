extends Node

var _passed: int = 0
var _failed: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var original: Dictionary = GameState.to_save_dict()
	await _test_pause_menu_settings_and_quit_confirm()
	await _test_radial_spell_cooldown_and_mana_grey()
	await _test_within_wave_progress_bar()
	GameState.load_from_dict(original)
	SaveManager.save_game()
	print("R6.1 Pause & Battle HUD tests finished: %d passed, %d failed" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _check(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("FAIL [%s]" % label)


func _test_pause_menu_settings_and_quit_confirm() -> void:
	GameState.reset_all()
	GameState.mark_seen("tip_aim")
	GameState.gold = 100
	GameState.current_stage = 1
	var battle: BattleScene = load("res://scenes/battle/battle.tscn").instantiate() as BattleScene
	add_child(battle)
	await get_tree().process_frame

	_check_hud_touch_targets(battle)
	battle._gold_earned = 75
	var pause_button := battle.find_child("BattlePauseButton", true, false) as Button
	if pause_button != null:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = pause_button.get_global_rect().position + Vector2(8.0, 8.0)
		click.pressed = true
		get_viewport().push_input(click, true)
		var release := click.duplicate() as InputEventMouseButton
		release.pressed = false
		get_viewport().push_input(release, true)
	var ov: CanvasLayer = battle._pause_overlay
	_check(ov.visible and battle.is_battle_paused(), "Pause activates from the outer touch area")
	if not ov.visible:
		battle.set_battle_paused(true)
	var resume_btn: Button = ov.find_child("ResumeButton", true, false) as Button
	var restart_btn: Button = ov.find_child("PauseRestartButton", true, false) as Button
	var settings_btn: Button = ov.find_child("PauseSettingsButton", true, false) as Button
	var quit_btn: Button = ov.find_child("PauseQuitButton", true, false) as Button
	_check(resume_btn != null and restart_btn != null and settings_btn != null and quit_btn != null, "All 4 pause buttons present (Devam/Yeniden/Ayarlar/Çık)")

	# Settings opens on top without losing pause, and hides destructive save reset in battle
	settings_btn.pressed.emit()
	_check(battle._settings_overlay != null and battle._settings_overlay.visible, "Ayarlar overlay opens during pause")
	_check(battle.is_battle_paused(), "battle stays paused while Settings open")
	battle._settings_overlay.call("close")

	# Clicking Çık opens confirmation screen showing preserved session gold (does NOT quit yet)
	_check(not bool(ov.call("is_quit_confirm_visible")), "Quit confirm hidden initially")
	quit_btn.pressed.emit()
	_check(bool(ov.call("is_quit_confirm_visible")), "Clicking Çık opens quit confirmation")
	var confirm_lbl: Label = ov._confirm_lbl
	_check(confirm_lbl != null and confirm_lbl.text.contains("75"), "Quit confirm displays preserved 75 session gold")

	# Cancel returns to main pause view without spending/leaving
	var cancel_btn: Button = ov.find_child("PauseQuitCancelButton", true, false) as Button
	cancel_btn.pressed.emit()
	_check(not bool(ov.call("is_quit_confirm_visible")) and ov.visible, "Vazgeç returns to main pause view")

	# Confirming quit commits collected session gold cleanly
	var saved_gold: int = battle._commit_session_currencies(battle._gold_earned, 0, false)
	_check(saved_gold == 75 and GameState.gold == 175, "Quit preserves and commits session gold (100 + 75 = 175)")

	battle.queue_free()
	await get_tree().process_frame


func _check_hud_touch_targets(battle: BattleScene) -> void:
	var targets: Array[Rect2] = []
	for button_name: String in ["BattlePauseButton", "BattleSoundButton", "SpeedButton"]:
		var button := battle.find_child(button_name, true, false) as Button
		_check(button != null, "%s exists" % button_name)
		if button == null:
			continue
		var bounds: Rect2 = button.get_global_rect()
		_check(bounds.size.x >= 144.0 and bounds.size.y >= 144.0, "%s has a 144px touch target" % button_name)
		_check(Rect2(0.0, 0.0, 1920.0, 1080.0).encloses(bounds), "%s is inside the battle canvas" % button_name)
		for other: Rect2 in targets:
			_check(not bounds.intersects(other), "%s does not overlap another HUD touch target" % button_name)
		targets.append(bounds)
		var skin := button.get_theme_stylebox("normal") as StyleBoxTexture
		_check(skin != null and skin.texture != null and skin.texture.resource_path.begins_with(FortressStyle.V1_KIT + "hud_medallion_"), "%s uses the V1 medallion" % button_name)


func _test_radial_spell_cooldown_and_mana_grey() -> void:
	GameState.reset_all()
	GameState.max_cleared_stage = 5
	GameState.highest_unlocked_stage = 6
	GameState.current_stage = 6
	var battle: BattleScene = load("res://scenes/battle/battle.tscn").instantiate() as BattleScene
	add_child(battle)
	await get_tree().process_frame

	var slot0: SkillSlotButton = battle.lightning_btn as SkillSlotButton
	_check(slot0 != null and slot0.visible, "Skill slot 0 visible after Stage 5")
	_check(not slot0.has_text_countdown(), "SkillSlotButton hides numeric text countdown per UX_FLOW §3.2")

	# Cast slot 0 -> radial cooldown ratio starts near 1.0, drops over time
	var ok: bool = battle._skill_controller.commit_slot_at(0, Vector2(960, 540))
	_check(ok, "Skill slot 0 cast succeeded")
	var r_start: float = slot0.get_cooldown_ratio()
	_check(r_start > 0.90, "Radial cooldown starts near 1.0 (got %.2f)" % r_start)
	battle._skill_controller.tick(3.0, 100.0, false)
	var r_mid: float = slot0.get_cooldown_ratio()
	_check(r_mid < r_start and r_mid > 0.0, "Radial cooldown sweeps down over time (%.2f -> %.2f)" % [r_start, r_mid])

	# When cooldown finishes but mana is too low -> slot is mana-starved (greyed) & disabled
	battle._skill_controller.tick(30.0, 5.0, false)
	_check(slot0.get_cooldown_ratio() <= 0.01, "Cooldown finished")
	_check(slot0.is_mana_starved() and slot0.disabled, "Low mana greys out & disables spell button")

	battle.queue_free()
	await get_tree().process_frame


func _test_within_wave_progress_bar() -> void:
	GameState.reset_all()
	GameState.mark_seen("tip_aim")
	GameState.current_stage = 1
	var battle: BattleScene = load("res://scenes/battle/battle.tscn").instantiate() as BattleScene
	add_child(battle)
	await get_tree().process_frame

	var r0: float = battle.wave_spawner.get_stage_progress_ratio()
	_check(is_equal_approx(r0, 0.0), "Stage starts at progress 0.0 (got %.3f)" % r0)

	# Spawn & kill 2 enemies inside Wave 1 -> bar must advance mid-wave!
	var e1: EnemyBase = battle.wave_spawner.call("_spawn_enemy", "grunt", false) as EnemyBase
	e1.take_hit(e1.max_hp * 5, 0.0, "none", false, 1.0)
	var r1: float = battle.wave_spawner.get_stage_progress_ratio()
	_check(r1 > r0, "Killing 1 enemy advances progress bar within Wave 1 (%.3f -> %.3f)" % [r0, r1])
	_check(battle.wave_progress.value > 0.1, "HUD wave_progress updated mid-wave (%.2f)" % battle.wave_progress.value)

	var e2: EnemyBase = battle.wave_spawner.call("_spawn_enemy", "grunt", false) as EnemyBase
	e2.take_hit(e2.max_hp * 5, 0.0, "none", false, 1.0)
	var r2: float = battle.wave_spawner.get_stage_progress_ratio()
	_check(r2 > r1, "Killing 2nd enemy advances progress further within Wave 1 (%.3f -> %.3f)" % [r1, r2])

	battle.queue_free()
	await get_tree().process_frame

extends Node

const SettingsOverlayScript = preload("res://scenes/ui/settings_overlay.gd")

var _passed: int = 0
var _failed: int = 0


func _ready() -> void:
	AudioManager.set_audio_enabled(false)
	var original: Dictionary = GameState.to_save_dict()
	await _test_single_unlock_rule()
	await _test_main_menu_and_stage_select_no_dev_buttons()
	await _test_settings_dev_gating_and_double_reset()
	GameState.load_from_dict(original)
	SaveManager.save_game()
	print("R0.4 dev & unlock tests finished: %d passed, %d failed" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _check(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("FAIL [%s]" % label)


func _test_single_unlock_rule() -> void:
	SaveManager.delete_save()
	_check(GameState.highest_unlocked_stage == 1, "delete_save sets highest_unlocked_stage = 1")
	_check(GameState.current_stage == 1, "delete_save sets current_stage = 1")

	SaveManager.save_game()
	SaveManager.load_game()
	_check(GameState.highest_unlocked_stage == 1, "new save reload keeps highest_unlocked_stage = 1")

	GameState.record_stage_victory(1, 3, 50, 1)
	_check(GameState.highest_unlocked_stage == 2, "clearing stage 1 unlocks stage 2")
	SaveManager.save_game()
	GameState.reset_all()
	_check(GameState.highest_unlocked_stage == 1, "reset_all returns to stage 1")
	SaveManager.load_game()
	_check(GameState.highest_unlocked_stage == 2, "reload preserves stage 2 (never jumps to 500)")

	GameState.load_from_dict({"highest_unlocked_stage": 0, "current_stage": 50})
	_check(GameState.highest_unlocked_stage == 1, "load sanitizes stage < 1 to 1")
	_check(GameState.current_stage == 1, "load clamps current_stage to highest_unlocked_stage")


func _test_main_menu_and_stage_select_no_dev_buttons() -> void:
	var menu: Control = load("res://scenes/ui/main_menu.tscn").instantiate() as Control
	add_child(menu)
	await get_tree().process_frame

	var dev_btn: Button = menu.get_node_or_null("BottomTools/DevBoostButton") as Button
	var reset_btn: Button = menu.get_node_or_null("BottomTools/ResetButton") as Button
	var settings_btn: Button = menu.get_node_or_null("BottomTools/SettingsButton") as Button
	_check(dev_btn == null or not dev_btn.visible, "main menu hides DevBoostButton")
	_check(reset_btn == null or not reset_btn.visible, "main menu hides 1-click ResetButton")
	_check(settings_btn != null and settings_btn.visible, "main menu shows SettingsButton")

	menu.queue_free()
	await get_tree().process_frame

	var stage_sel: Control = load("res://scenes/ui/campaign_map.tscn").instantiate() as Control
	add_child(stage_sel)
	await get_tree().process_frame

	var found_jump500: bool = _has_button_with_text(stage_sel, "500")
	_check(not found_jump500, "campaign map has no Bölüm 500 dev jump button")

	stage_sel.queue_free()
	await get_tree().process_frame


func _test_settings_dev_gating_and_double_reset() -> void:
	GameState.reset_all()
	GameState.gold = 999
	GameState.highest_unlocked_stage = 5
	SaveManager.save_game()

	var overlay: CanvasLayer = SettingsOverlayScript.new() as CanvasLayer
	add_child(overlay)
	await get_tree().process_frame

	# Release mode: dev tools must NOT be visible
	overlay.call("open", false)
	_check(not bool(overlay.call("is_dev_section_visible")), "release mode hides dev tools in Settings")

	# Debug mode: dev tools ARE visible
	overlay.call("open", true)
	_check(bool(overlay.call("is_dev_section_visible")), "debug mode shows dev tools in Settings")

	# Double confirm reset flow
	var start_btn: Button = overlay.find_child("ResetStartButton", true, false) as Button
	var step1_box: Control = overlay.find_child("ResetStep1Box", true, false) as Control
	var step1_cont: Button = overlay.find_child("ResetStep1Continue", true, false) as Button
	var step2_box: Control = overlay.find_child("ResetStep2Box", true, false) as Control
	var input_edit: LineEdit = overlay.find_child("ResetConfirmInput", true, false) as LineEdit
	var final_btn: Button = overlay.find_child("ResetFinalConfirmButton", true, false) as Button

	_check(start_btn != null and step1_box != null and step2_box != null and input_edit != null and final_btn != null, "double-confirm reset widgets exist")

	start_btn.pressed.emit()
	_check(step1_box.visible and not step2_box.visible, "clicking Reset opens step 1 confirm")
	_check(GameState.gold == 999 and GameState.highest_unlocked_stage == 5, "step 1 does not delete save")

	step1_cont.pressed.emit()
	_check(not step1_box.visible and step2_box.visible, "step 1 Continue opens step 2 keyword confirm")
	_check(final_btn.disabled, "step 2 final button disabled before typing SIFIRLA")
	_check(GameState.gold == 999, "step 2 open does not delete save yet")

	input_edit.text = "evet"
	input_edit.text_changed.emit("evet")
	_check(final_btn.disabled, "wrong keyword keeps final reset button disabled")

	input_edit.text = "sıfırla"
	input_edit.text_changed.emit("sıfırla")
	_check(not final_btn.disabled, "typing SIFIRLA enables final reset button")

	final_btn.pressed.emit()
	_check(GameState.gold == 0 and GameState.highest_unlocked_stage == 1, "final confirm resets gold and stage to 1")
	_check(not FileAccess.file_exists(SaveManager.SAVE_PATH), "final confirm deletes save file")

	overlay.queue_free()
	await get_tree().process_frame


func _has_button_with_text(node: Node, needle: String) -> bool:
	if node is Button and (node as Button).text.contains(needle):
		return true
	for child in node.get_children():
		if _has_button_with_text(child, needle):
			return true
	return false

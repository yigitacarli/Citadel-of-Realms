extends Node

var _passed: int = 0
var _failed: int = 0


func _ready() -> void:
	var original: Dictionary = GameState.to_save_dict()
	await _test_campaign_map_cycle2_and_popup()
	GameState.load_from_dict(original)
	SaveManager.save_game()
	print("R5.2 Campaign Map tests finished: %d passed, %d failed" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _check(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("FAIL [%s]" % label)


func _test_campaign_map_cycle2_and_popup() -> void:
	GameState.reset_all()
	GameState.highest_unlocked_stage = 85
	GameState.max_cleared_stage = 84
	GameState.stage_stars["81"] = 3
	GameState.endless_best_wave = 18

	var cmap: CampaignMap = load("res://scenes/ui/campaign_map.tscn").instantiate() as CampaignMap
	add_child(cmap)
	await get_tree().process_frame

	_check(cmap.get_max_unlocked_cycle() == 2, "Stage 85 unlocks Cycles 1 and 2")
	var picker: OptionButton = cmap.find_child("CyclePicker", true, false) as OptionButton
	_check(picker != null and picker.item_count == 2, "CyclePicker exposes exactly 2 unlocked cycles")
	_check(cmap.current_cycle == 2 and cmap.current_realm_idx == 0, "Map opens directly on Cycle 2 Forest (Stage 81-90)")

	# Navigate to Cycle 1 Realm 3, then press GoToLast -> jumps back to Cycle 2 Realm 0
	cmap.select_cycle(1)
	cmap.select_realm_page(3)
	_check(cmap.current_cycle == 1 and cmap.current_realm_idx == 3, "Switched to Cycle 1 Volcano")
	var go_last: Button = cmap.find_child("GoToLastButton", true, false) as Button
	go_last.pressed.emit()
	await get_tree().process_frame
	_check(cmap.current_cycle == 2 and cmap.current_realm_idx == 0, "GoToLast returns to Cycle 2 Forest (Stage 85)")

	# Clicking locked Stage 86 does NOT open popup
	var locked_ok: bool = cmap.open_stage_popup(86)
	_check(not locked_ok and not cmap._popup.visible, "Locked Stage 86 cannot open StageCardPopup")

	# Clicking unlocked Cycle 2 Stage 85 opens StageCardPopup with correct info
	var node85: Button = cmap.find_child("NodeBtn_85", true, false) as Button
	_check(node85 != null, "Cycle 2 Stage 85 node button exists")
	node85.pressed.emit()
	await get_tree().process_frame
	_check(cmap._popup.visible and int(cmap._popup.get("active_stage_id")) == 85, "StageCardPopup opened for Cycle 2 Stage 85")

	# Endless Gate visible since Stage 10+ cleared
	var endless_btn: Button = cmap.find_child("EndlessGateButton", true, false) as Button
	_check(endless_btn != null and endless_btn.visible and endless_btn.text.contains("18"), "Endless Gate visible with best wave 18")

	cmap.queue_free()
	await get_tree().process_frame

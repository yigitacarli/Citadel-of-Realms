extends Node

const SHOP := preload("res://scenes/ui/shop_screen.tscn")
const MAP := preload("res://scenes/ui/campaign_map.tscn")
const BATTLE := preload("res://scenes/battle/battle.tscn")
const BASE_SIZE := Vector2(1920, 1080)

var _passed: int = 0
var _failed: int = 0
var _minimum_target: float = INF
var _scale: Vector2 = Vector2.ONE
var _capture_dir: String = ""
var _expected_size: String = ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	call_deferred("_run")


func _run() -> void:
	AudioManager.set_audio_enabled(false)
	_capture_dir = OS.get_environment("DEFENDER_R81_CAPTURE_DIR")
	_expected_size = OS.get_environment("DEFENDER_R81_EXPECT_SIZE")
	if not _capture_dir.is_empty():
		DirAccess.make_dir_recursive_absolute(_capture_dir)
	GameState.reset_all()
	GameState.highest_unlocked_stage = 88
	GameState.max_cleared_stage = 87
	GameState.gold = 12400
	GameState.gems = 85
	GameState.set_upgrade_level("wall_hp", 50)
	GameState.owned_weapons["hunter_bow"] = {"level": 25}
	GameState.stage_stars = {"11": 3, "12": 2, "13": 1, "14": 3}
	await _review_shop()
	await _review_map()
	await _review_battle_overlays()
	print("R8.1 QA: %d checks, %d failures, smallest touch target %.1f px" % [_passed + _failed, _failed, _minimum_target])
	get_tree().quit(0 if _failed == 0 else 1)


func _review_shop() -> void:
	var shop := SHOP.instantiate() as ShopScreen
	add_child(shop)
	shop.select_category("weapon")
	shop.select_item("hunter_bow")
	await _review("shop", shop)
	shop.select_item("frost_bow")
	await _review("shop-purchase", shop)
	shop.select_category("skill")
	await _review("shop-spells", shop)
	shop.select_category("castle")
	shop.select_castle_slot("wall", 0)
	await _review("shop-wall", shop)
	shop.select_castle_slot("turret", 0)
	await _review("shop-turrets", shop)
	shop.select_castle_slot("moat", 0)
	await _review("shop-moat", shop)
	shop.select_category("upgrade")
	await _review("shop-upgrades", shop)
	shop.queue_free()
	await get_tree().process_frame


func _review_map() -> void:
	var map := MAP.instantiate() as CampaignMap
	add_child(map)
	map.select_cycle(1)
	map.select_realm_page(1)
	await _review("map", map)
	map.open_stage_popup(20)
	await _review("map-stage", map._popup)
	map._popup.call("close")
	map.jump_to_stage_page(88)
	await _review("map-locked", map)
	var picker := map.find_child("CyclePicker", true, false) as OptionButton
	var choices: PopupMenu = picker.get_popup()
	var choice_font: Font = choices.get_theme_font("font")
	var choice_font_size: int = choices.get_theme_font_size("font_size")
	var row_height: float = choice_font.get_height(choice_font_size) + choices.get_theme_constant("v_separation")
	_check(row_height * _scale.y >= 96.0, "map cycle popup row height %.1f px" % (row_height * _scale.y))
	if DisplayServer.get_name() != "headless":
		picker.show_popup()
		await _review("map-cycles", map)
		choices.hide()
	map.queue_free()
	await get_tree().process_frame


func _review_battle_overlays() -> void:
	GameState.current_stage = 20
	GameState.mark_seen("tip_aim")
	GameState.mark_seen("tip_spell")
	var battle := BATTLE.instantiate() as BattleScene
	add_child(battle)
	await get_tree().process_frame
	battle.set_battle_paused(true)
	battle._pause_overlay.call("open", 1250)
	await _review("pause", battle._pause_overlay)
	battle._pause_overlay.call("_show_quit_confirm")
	await _review("pause-confirm", battle._pause_overlay)
	battle.set_battle_paused(false)
	battle.result_screen.show_result(true, 3, 109, 3760, true, 3, {
		"kill_gold": 1850, "stage_gold": 1910,
		"gem_reasons": ["İlk 3 yıldız", "Diyar zaferi"],
		"unlock": {"label": "Sefer Haritası ve Sonsuz Mod"},
	})
	await _review("result-win", battle.result_screen)
	battle.result_screen.show_result(false, 0, 43, 850, false, 0, {
		"defeat_hint": "Sur Canı'nı yükseltmeyi dene. Böylece bir sonraki savaşta daha uzun süre dayanabilirsin.",
	})
	await _review("result-loss", battle.result_screen)
	battle.queue_free()
	await get_tree().process_frame


func _review(tag: String, root: Node) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var frame: Image = get_viewport().get_texture().get_image()
		var frame_size: Vector2i = frame.get_size()
		_scale = Vector2(frame_size) / BASE_SIZE
		if not _expected_size.is_empty():
			_check("%dx%d" % [frame_size.x, frame_size.y] == _expected_size, "%s unexpected resolution %s" % [tag, frame_size])
		if not _capture_dir.is_empty():
			var path: String = _capture_dir.path_join(tag + ".png")
			_check(frame.save_png(path) == OK, "capture " + path)
	else:
		_scale = Vector2(2.0 / 3.0, 2.0 / 3.0)

	for found in root.find_children("*", "Control", true, false):
		var control := found as Control
		if not control.is_visible_in_tree():
			continue
		var label := control as Label
		var button := control as BaseButton
		if label == null and button == null:
			continue
		var name_in_screen: String = "%s/%s" % [tag, control.name]
		if button != null:
			var touch_size: Vector2 = control.size * _scale
			_minimum_target = minf(_minimum_target, minf(touch_size.x, touch_size.y))
			_check(touch_size.x >= 95.99 and touch_size.y >= 95.99, "%s touch size %s" % [name_in_screen, touch_size])
		if label != null and not label.text.is_empty():
			_check(label.get_visible_line_count() == label.get_line_count(), "%s clipped text" % name_in_screen)
		var bounds: Rect2 = control.get_global_rect()
		var scroll: ScrollContainer = _parent_scroll(control)
		if scroll != null:
			var content: Rect2 = scroll.get_global_rect().grow(1.0)
			_check(bounds.position.x >= content.position.x and bounds.end.x <= content.end.x, "%s spills horizontally out of scroll content" % name_in_screen)
		else:
			_check(Rect2(Vector2.ZERO, BASE_SIZE).grow(1.0).encloses(bounds), "%s outside the screen: %s" % [name_in_screen, bounds])


func _parent_scroll(control: Control) -> ScrollContainer:
	var parent: Node = control.get_parent()
	while parent != null:
		if parent is ScrollContainer:
			return parent as ScrollContainer
		parent = parent.get_parent()
	return null


func _check(ok: bool, message: String) -> void:
	if ok:
		_passed += 1
	else:
		_failed += 1
		if _failed <= 45:
			push_error(message)

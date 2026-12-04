extends Node

var _passed: int = 0
var _failed: int = 0


func _ready() -> void:
	var original: Dictionary = GameState.to_save_dict()
	await _test_shop_screen_navigation_and_gem_confirm()
	await _test_sand_bow_shop_to_battle_armor_pierce()
	await _test_hold_to_repeat_upgrade()
	GameState.load_from_dict(original)
	SaveManager.save_game()
	print("ShopScreen R3.1 E2E tests finished: %d passed, %d failed" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _check(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("FAIL [%s]" % label)


func _test_shop_screen_navigation_and_gem_confirm() -> void:
	GameState.reset_all()
	GameState.gold = 25000
	GameState.gems = 40
	GameState.highest_unlocked_stage = 25
	GameState.max_cleared_stage = 20

	var shop: ShopScreen = load("res://scenes/ui/shop_screen.tscn").instantiate() as ShopScreen
	add_child(shop)
	await get_tree().process_frame

	# Switch through all 4 categories
	for cat in ["weapon", "skill", "castle", "upgrade"]:
		shop.select_category(cat)
		await get_tree().process_frame
		_check(shop.active_category == cat, "switched to category '%s'" % cat)

	# Castle slots (top turret, bottom turret, moat, wall)
	shop.select_category("castle")
	shop.select_castle_slot("turret", 0)
	_check(shop.castle_slot_kind == "turret" and shop.castle_slot_idx == 0, "castle top turret slot selected")
	shop.select_castle_slot("turret", 1)
	_check(shop.castle_slot_idx == 1, "castle bottom turret slot selected")
	shop.select_castle_slot("moat", 0)
	_check(shop.castle_slot_kind == "moat", "castle moat slot selected")
	shop.select_castle_slot("wall", 0)
	_check(shop.castle_slot_kind == "wall", "castle wall tier tab selected")

	# Spell slot strip
	shop.select_category("skill")
	shop.select_spell_slot(2)
	_check(shop.spell_slot_idx == 2, "spell slot 2 selected")

	# Gem 2-tap confirmation on frost_bow (costs gems)
	shop.select_category("weapon")
	shop.select_item("frost_bow")
	await get_tree().process_frame
	var buy_btn: Button = shop.find_child("DetailBuyButton", true, false) as Button
	_check(buy_btn != null and not buy_btn.disabled, "frost_bow DetailBuyButton enabled")
	var gems_before: int = GameState.gems
	buy_btn.pressed.emit()
	_check(GameState.gems == gems_before, "first tap on gem item asks confirmation without spending gems")
	_check(buy_btn.text.contains("EMİN MİSİN"), "gem confirm label shown")
	buy_btn.pressed.emit()
	_check(GameState.gems < gems_before and ShopService.is_owned(GameState, "weapon", "frost_bow"), "second tap confirms gem purchase")

	shop.queue_free()
	await get_tree().process_frame


func _test_sand_bow_shop_to_battle_armor_pierce() -> void:
	# Acceptance test: buy Sand crossbow -> upgrade -> equip -> start battle -> arrows pierce armor (visible)
	GameState.reset_all()
	GameState.gold = 15000
	GameState.gems = 10
	GameState.highest_unlocked_stage = 15
	GameState.max_cleared_stage = 12
	GameState.current_stage = 6

	var shop: ShopScreen = load("res://scenes/ui/shop_screen.tscn").instantiate() as ShopScreen
	add_child(shop)
	await get_tree().process_frame

	shop.select_category("weapon")
	shop.select_item("sand_bow")
	await get_tree().process_frame

	# Buy Sand crossbow via ShopScreen button (gold, 1-tap)
	var buy_btn: Button = shop.find_child("DetailBuyButton", true, false) as Button
	_check(buy_btn != null and not buy_btn.disabled, "sand_bow buy button active")
	buy_btn.pressed.emit()
	await get_tree().process_frame
	_check(ShopService.is_owned(GameState, "weapon", "sand_bow"), "sand_bow bought via ShopScreen")

	# Upgrade Sand crossbow via ShopScreen button (gold only)
	var upg_btn: Button = shop.find_child("DetailUpgradeButton", true, false) as Button
	_check(upg_btn != null and not upg_btn.disabled, "sand_bow upgrade button active")
	var gems_before_upg: int = GameState.gems
	upg_btn.button_down.emit()
	upg_btn.button_up.emit()
	await get_tree().process_frame
	_check(ShopService.get_owned_level(GameState, "weapon", "sand_bow") == 2, "sand_bow upgraded to Lv 2 via ShopScreen")
	_check(GameState.gems == gems_before_upg, "sand_bow upgrade used gold only")

	# Equip Sand crossbow via ShopScreen button
	var eq_btn: Button = shop.find_child("DetailEquipButton", true, false) as Button
	_check(eq_btn != null and not eq_btn.disabled, "sand_bow equip button active")
	eq_btn.pressed.emit()
	await get_tree().process_frame
	_check(GameState.equipped_weapon == "sand_bow", "sand_bow equipped via ShopScreen")

	shop.queue_free()
	await get_tree().process_frame

	# Start battle & verify archer fires armor-piercing Sand arrows that deal more damage to armored tank
	var battle: BattleScene = load("res://scenes/battle/battle.tscn").instantiate() as BattleScene
	add_child(battle)
	await get_tree().process_frame

	_check(battle.archer.weapon_id == "sand_bow", "battle archer loaded sand_bow")
	_check(battle.archer.weapon_special == "armor_pierce", "battle archer special is armor_pierce")
	_check(battle.archer.armor_pierce >= 0.40, "battle archer has >= 40%% armor pierce (got %.2f)" % battle.archer.armor_pierce)

	var tank_data: Dictionary = DataDB.get_enemy("tank")
	var tank_def: float = float(tank_data.get("def", 12))
	var raw_dmg: float = float(battle.archer.arrow_damage)
	var dmg_no_pierce: int = Combat.calculate_damage(raw_dmg, "none", "none", 0.0, tank_def, false, 0.0)
	var dmg_with_pierce: int = Combat.calculate_damage(raw_dmg, "none", "none", 0.0, tank_def, false, battle.archer.armor_pierce)
	_check(dmg_with_pierce > dmg_no_pierce, "sand_bow arrow visibly pierces tank armor (%d > %d)" % [dmg_with_pierce, dmg_no_pierce])

	# Fire actual arrow from archer and confirm spawned Arrow carries armor_pierce
	battle.archer.call("_fire_volley")
	var found_pierce_arrow: bool = false
	for child in battle.projectiles.get_children():
		if child is Arrow and (child as Arrow).armor_pierce >= 0.40:
			found_pierce_arrow = true
			break
	_check(found_pierce_arrow, "spawned Arrow node carries sand_bow armor_pierce >= 0.40")

	battle.queue_free()
	await get_tree().process_frame


func _test_hold_to_repeat_upgrade() -> void:
	GameState.reset_all()
	GameState.gold = 20000
	var shop: ShopScreen = load("res://scenes/ui/shop_screen.tscn").instantiate() as ShopScreen
	add_child(shop)
	await get_tree().process_frame

	shop.select_category("upgrade")
	await get_tree().process_frame
	var stat_btn: Button = shop.find_child("UpgradeStatBtn_bow_damage", true, false) as Button
	_check(stat_btn != null and not stat_btn.disabled, "bow_damage stat button exists")
	stat_btn.button_down.emit()
	# Simulate holding for ~0.7s -> initial tap (Lv 1) + repeated ticks (Lv >= 4)
	shop._process(0.40)
	shop._process(0.10)
	shop._process(0.10)
	shop._process(0.10)
	stat_btn.button_up.emit()
	_check(GameState.get_upgrade_level("bow_damage") >= 4, "hold-to-repeat upgraded bow_damage multiple times (Lv %d)" % GameState.get_upgrade_level("bow_damage"))

	shop.queue_free()
	await get_tree().process_frame

class_name ShopScreen
extends Control

const MENU_SCENE := "res://scenes/ui/main_menu.tscn"
const BATTLE_SCENE := "res://scenes/battle/battle.tscn"

const HOLD_INITIAL_DELAY: float = 0.38
const HOLD_REPEAT_INTERVAL: float = 0.09

var active_category: String = "weapon"
var selected_item_id: String = ""
var castle_slot_kind: String = "turret"
var castle_slot_idx: int = 0
var spell_slot_idx: int = 0

var _cat_bar: ShopCategoryBar
var _item_grid: ShopItemGrid
var _detail_panel: ShopDetailPanel
var _gold_lbl: Label
var _gems_lbl: Label
var _shown_gold: float = 0.0

var _hold_active: bool = false
var _hold_kind: String = ""
var _hold_id: String = ""
var _hold_timer: float = 0.0


func _ready() -> void:
	_shown_gold = float(GameState.gold)
	var unlocked_cats: Array[String] = UnlockService.get_unlocked_categories(GameState, DataDB)
	var init_cat: String = str(GameState.get_meta("shop_initial_category", unlocked_cats[0]))
	GameState.set_meta("shop_initial_category", "")
	active_category = init_cat if (init_cat in unlocked_cats) else unlocked_cats[0]
	_mark_category_seen(active_category)
	_build_shell()
	_ensure_valid_selection()
	_refresh()


func _process(delta: float) -> void:
	var target_gold: float = float(GameState.gold)
	if not is_equal_approx(_shown_gold, target_gold):
		_shown_gold = move_toward(_shown_gold, target_gold, maxf(180.0, absf(target_gold - _shown_gold) * 8.0) * delta)
		if _gold_lbl != null:
			_gold_lbl.text = FortressStyle.format_int(int(round(_shown_gold)))

	if _hold_active:
		_hold_timer -= delta
		if _hold_timer <= 0.0:
			_hold_timer = HOLD_REPEAT_INTERVAL
			var ok: bool = false
			if _hold_kind == "stat":
				ok = _execute_stat_upgrade(_hold_id)
			else:
				ok = _execute_item_upgrade(_hold_kind, _hold_id)
			if not ok:
				_stop_hold()


func _input(event: InputEvent) -> void:
	if not _hold_active:
		return
	if event is InputEventMouseButton and not (event as InputEventMouseButton).pressed:
		_stop_hold()
	elif event is InputEventScreenTouch and not (event as InputEventScreenTouch).pressed:
		_stop_hold()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var k: InputEventKey = event as InputEventKey
		if k.pressed and k.keycode == KEY_ESCAPE:
			_go_back()
			get_viewport().set_input_as_handled()


func select_category(cat: String) -> void:
	var unlocked_cats: Array[String] = UnlockService.get_unlocked_categories(GameState, DataDB)
	if cat in unlocked_cats:
		_stop_hold()
		active_category = cat
		_mark_category_seen(cat)
		_detail_panel.reset_confirm()
		_ensure_valid_selection()
		_refresh()


func _mark_category_seen(cat: String) -> void:
	var unlock_map: Dictionary = {
		"weapon": "shop_weapons",
		"skill": "shop_skills",
		"castle": "turret_top",
		"upgrade": "shop_upgrades",
	}
	var uid: String = str(unlock_map.get(cat, ""))
	if not uid.is_empty() and UnlockService.is_newly_unlocked_unseen(GameState, DataDB, uid):
		UnlockService.mark_unlock_seen(GameState, uid)


func select_castle_slot(kind: String, idx: int) -> void:
	_stop_hold()
	castle_slot_kind = kind
	castle_slot_idx = clampi(idx, 0, 1)
	_detail_panel.reset_confirm()
	_ensure_valid_selection()
	_refresh()


func select_spell_slot(idx: int) -> void:
	_stop_hold()
	spell_slot_idx = clampi(idx, 0, 2)
	_refresh()


func select_item(item_id: String) -> void:
	_stop_hold()
	selected_item_id = item_id
	_detail_panel.reset_confirm()
	_refresh()


func _build_shell() -> void:
	var bg := TextureRect.new()
	bg.texture = load("res://assets/ui/hub_bg.png") as Texture2D
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var veil := ColorRect.new()
	veil.color = Color(0.03, 0.04, 0.07, 0.50)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(veil)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 20)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 14)
	margin.add_child(root)

	root.add_child(_build_header())

	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 16)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(body)

	_cat_bar = ShopCategoryBar.new()
	_cat_bar.category_selected.connect(select_category)
	body.add_child(_cat_bar)

	_item_grid = ShopItemGrid.new()
	_item_grid.item_selected.connect(select_item)
	_item_grid.castle_slot_selected.connect(select_castle_slot)
	_item_grid.spell_slot_selected.connect(select_spell_slot)
	_item_grid.stat_upgrade_pressed.connect(func(uid: String) -> void: _execute_stat_upgrade(uid))
	_item_grid.stat_hold_started.connect(func(uid: String) -> void: _start_hold("stat", uid))
	_item_grid.stat_hold_stopped.connect(_stop_hold)
	body.add_child(_item_grid)

	_detail_panel = ShopDetailPanel.new()
	_detail_panel.buy_requested.connect(_on_buy_item)
	_detail_panel.upgrade_requested.connect(func(cat: String, id: String) -> void: _execute_item_upgrade(cat, id))
	_detail_panel.upgrade_hold_started.connect(func(cat: String, id: String) -> void: _start_hold(cat, id))
	_detail_panel.upgrade_hold_stopped.connect(_stop_hold)
	_detail_panel.equip_requested.connect(_on_equip_item)
	_detail_panel.wall_upgrade_requested.connect(func() -> void: _execute_stat_upgrade("wall_hp"))
	body.add_child(_detail_panel)


func _build_header() -> Control:
	var header := Control.new()
	header.custom_minimum_size.y = FortressStyle.TOUCH_TARGET_SIZE
	header.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(FortressStyle.label("Mağaza", 48, Color("ebcc97"), false, true))
	header.add_child(center)

	var sides := HBoxContainer.new()
	sides.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sides.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(sides)

	var back := Button.new()
	back.name = "BackButton"
	back.text = "← Menü"
	FortressStyle.touch_button(back, false, 182.0, 27)
	back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(_go_back)
	sides.add_child(back)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sides.add_child(sp)

	var right := HBoxContainer.new()
	right.add_theme_constant_override("separation", 14)
	right.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sides.add_child(right)

	var cur_panel := PanelContainer.new()
	FortressStyle.iron_strip(cur_panel, 18.0, 8.0)
	var cur_row := HBoxContainer.new()
	cur_row.add_theme_constant_override("separation", 20)
	cur_panel.add_child(cur_row)
	var g_chip := FortressStyle.currency_chip("currency_gold", FortressStyle.format_int(GameState.gold), Color(1.0, 0.88, 0.44), "Altın — Yükseltmelerde kullanılır.", 30)
	_gold_lbl = g_chip.get_child(1) as Label
	cur_row.add_child(g_chip)
	var d_chip := FortressStyle.currency_chip("currency_gems", FortressStyle.format_int(GameState.gems), Color(0.56, 0.88, 1.0), "Elmas — Yeni eşya açmada kullanılır.", 30)
	_gems_lbl = d_chip.get_child(1) as Label
	cur_row.add_child(d_chip)
	right.add_child(cur_panel)

	var battle_btn := Button.new()
	battle_btn.name = "BattleButton"
	battle_btn.text = "Savaş ▶"
	FortressStyle.touch_button(battle_btn, true, 190.0, 28)
	battle_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -3.0, 0.04)
		GameState.is_endless_mode = false
		get_tree().change_scene_to_file(BATTLE_SCENE)
	)
	right.add_child(battle_btn)
	return header


func _ensure_valid_selection() -> void:
	match active_category:
		"weapon":
			if DataDB.get_weapon(selected_item_id).is_empty():
				selected_item_id = GameState.equipped_weapon
		"skill":
			if DataDB.get_skill(selected_item_id).is_empty():
				selected_item_id = str(GameState.equipped_skills[spell_slot_idx])
		"castle":
			if castle_slot_kind == "turret":
				if DataDB.get_turret(selected_item_id).is_empty():
					selected_item_id = str(GameState.equipped_turrets[castle_slot_idx])
			elif castle_slot_kind == "moat":
				if DataDB.get_moat(selected_item_id).is_empty():
					selected_item_id = GameState.equipped_moat
			else:
				var tier: Dictionary = DataDB.get_wall_tier_for_level(GameState.get_upgrade_level("wall_hp"))
				selected_item_id = str(tier.get("id", "stone_wall"))


func _refresh() -> void:
	if _gems_lbl != null:
		_gems_lbl.text = FortressStyle.format_int(GameState.gems)
	_cat_bar.refresh(active_category, GameState, DataDB)
	_item_grid.render(active_category, selected_item_id, castle_slot_kind, castle_slot_idx, spell_slot_idx, GameState, DataDB)

	if active_category == "upgrade":
		_detail_panel.visible = false
		return

	_detail_panel.visible = true
	if active_category == "castle" and castle_slot_kind == "wall":
		_detail_panel.render_wall_tier(selected_item_id, GameState, DataDB)
		return

	var kind: String = active_category if active_category != "castle" else castle_slot_kind
	var eq: bool = false
	var slot_lbl: String = ""
	match kind:
		"weapon":
			eq = (GameState.equipped_weapon == selected_item_id)
		"skill":
			eq = (GameState.equipped_skills[spell_slot_idx] == selected_item_id)
			slot_lbl = "Yuva %d" % (spell_slot_idx + 1)
		"turret":
			eq = (GameState.equipped_turrets[castle_slot_idx] == selected_item_id)
			slot_lbl = "Üst Kule" if castle_slot_idx == 0 else "Alt Kule"
		"moat":
			eq = (GameState.equipped_moat == selected_item_id)
	_detail_panel.render_item(kind, selected_item_id, eq, slot_lbl, GameState, DataDB)


func _on_buy_item(cat: String, item_id: String) -> void:
	if ShopService.buy_item(GameState, DataDB, cat, item_id):
		SaveManager.save_game()
		AudioManager.play_sfx("victory", -5.0, 0.05)
		_refresh()


func _execute_item_upgrade(cat: String, item_id: String) -> bool:
	if not ShopService.upgrade_item(GameState, DataDB, cat, item_id):
		return false
	SaveManager.save_game()
	AudioManager.play_sfx("ui_click", -4.0, 0.08)
	_refresh()
	return true


func _execute_stat_upgrade(upgrade_id: String) -> bool:
	if not ShopService.buy_stat_upgrade(GameState, DataDB, upgrade_id):
		return false
	SaveManager.save_game()
	AudioManager.play_sfx("ui_click", -4.0, 0.08)
	_refresh()
	return true


func _on_equip_item(cat: String, item_id: String) -> void:
	var ok: bool = false
	match cat:
		"weapon": ok = LoadoutService.equip_weapon(GameState, DataDB, item_id)
		"turret": ok = LoadoutService.equip_turret(GameState, castle_slot_idx, item_id)
		"skill": ok = LoadoutService.equip_skill(GameState, spell_slot_idx, item_id)
		"moat": ok = LoadoutService.equip_moat(GameState, item_id)
	if ok:
		SaveManager.save_game()
		AudioManager.play_sfx("ui_click", -3.0, 0.04)
		_refresh()


func _start_hold(kind: String, id: String) -> void:
	_hold_active = true; _hold_kind = kind; _hold_id = id; _hold_timer = HOLD_INITIAL_DELAY


func _stop_hold() -> void:
	_hold_active = false; _hold_kind = ""; _hold_id = ""


func _go_back() -> void:
	_stop_hold()
	AudioManager.play_sfx("ui_click", -3.0, 0.04)
	get_tree().change_scene_to_file(MENU_SCENE)

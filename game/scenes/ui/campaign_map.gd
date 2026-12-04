class_name CampaignMap
extends Control

const MAIN_MENU_SCENE := "res://scenes/ui/main_menu.tscn"
const BATTLE_SCENE := "res://scenes/battle/battle.tscn"
const SHOP_SCENE := "res://scenes/ui/shop_screen.tscn"
const StageCardPopupScript = preload("res://scenes/ui/stage_card_popup.gd")

const NODE_OFFSETS: Array[Vector2] = [
	Vector2(0.08, 0.68), Vector2(0.17, 0.55), Vector2(0.26, 0.70), Vector2(0.35, 0.55), Vector2(0.45, 0.68),
	Vector2(0.55, 0.54), Vector2(0.64, 0.69), Vector2(0.73, 0.55), Vector2(0.82, 0.69), Vector2(0.92, 0.56),
]

var current_cycle: int = 1
var current_realm_idx: int = 0

var _panel_art: TextureRect
var _currency_row: HBoxContainer
var _cycle_picker: OptionButton
var _realm_title: Label
var _prev_btn: Button
var _next_btn: Button
var _path_canvas: Control
var _nodes_layer: Control
var _rule_lbl: Label
var _endless_btn: Button
var _popup: CanvasLayer


func _ready() -> void:
	_build_ui()
	_sync_cycle_picker()
	jump_to_stage_page(GameState.highest_unlocked_stage)


func _unhandled_input(event: InputEvent) -> void:
	if _popup != null and _popup.visible:
		return
	if event is InputEventKey and (event as InputEventKey).pressed and (event as InputEventKey).keycode == KEY_ESCAPE:
		_go_back()
		get_viewport().set_input_as_handled()


func get_max_unlocked_cycle() -> int:
	return ((maxi(1, GameState.highest_unlocked_stage) - 1) / StageGenerator.STAGES_PER_CYCLE) + 1


func select_cycle(cycle_num: int) -> void:
	current_cycle = clampi(cycle_num, 1, get_max_unlocked_cycle())
	if _cycle_picker != null and current_cycle - 1 < _cycle_picker.item_count:
		_cycle_picker.select(current_cycle - 1)
	_refresh()


func select_realm_page(realm_idx: int) -> void:
	current_realm_idx = clampi(realm_idx, 0, maxi(1, DataDB.get_all_realms().size()) - 1)
	_refresh()


func jump_to_stage_page(stage_id: int) -> void:
	var addr: Dictionary = StageGenerator.get_stage_address(stage_id)
	current_cycle = clampi(int(addr["cycle"]), 1, get_max_unlocked_cycle())
	current_realm_idx = int(addr["realm_index"])
	_sync_cycle_picker()
	_refresh()


func open_stage_popup(stage_id: int) -> bool:
	if stage_id > GameState.highest_unlocked_stage:
		if _rule_lbl != null:
			_rule_lbl.text = "🔒 Bölüm %d kilitli — önce Bölüm %d'i geç." % [stage_id, stage_id - 1]
		return false
	if _popup != null:
		_popup.call("open_stage", stage_id)
	return true


func _build_ui() -> void:
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.055, 0.048, 0.052)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in [["margin_left", 28], ["margin_right", 28], ["margin_top", 16], ["margin_bottom", 20]]:
		margin.add_theme_constant_override(side[0], side[1])
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 14)
	margin.add_child(root)
	root.add_child(_build_header())
	root.add_child(_build_nav_strip())
	root.add_child(_build_map_panel())

	_popup = StageCardPopupScript.new() as CanvasLayer
	_popup.battle_requested.connect(_start_campaign_stage)
	_popup.shop_requested.connect(func() -> void: get_tree().change_scene_to_file(SHOP_SCENE))
	add_child(_popup)


func _build_header() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.add_child(_make_btn("BackButton", "← Menü", false, Vector2(172, 96), 25, _go_back))

	_cycle_picker = OptionButton.new()
	_cycle_picker.name = "CyclePicker"
	_cycle_picker.custom_minimum_size = Vector2(265, 96)
	_cycle_picker.add_theme_font_override("font", FortressStyle.title_font())
	_cycle_picker.add_theme_font_size_override("font_size", 25)
	_cycle_picker.item_selected.connect(func(idx: int) -> void:
		AudioManager.play_sfx("ui_click", -4.0, 0.04)
		select_cycle(idx + 1)
	)
	row.add_child(_cycle_picker)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sp)

	var cur_panel := PanelContainer.new()
	FortressStyle.iron_strip(cur_panel, 16.0, 8.0)
	_currency_row = HBoxContainer.new()
	_currency_row.add_theme_constant_override("separation", 18)
	cur_panel.add_child(_currency_row)
	row.add_child(cur_panel)

	row.add_child(_make_btn("GoToLastButton", "Son Bölüme Git", false, Vector2(238, 96), 23, func() -> void:
		jump_to_stage_page(GameState.highest_unlocked_stage)
	))
	row.add_child(_make_btn("ShopShortcutButton", "Mağaza →", true, Vector2(204, 96), 24, func() -> void:
		get_tree().change_scene_to_file(SHOP_SCENE)
	))
	return row


func _build_nav_strip() -> PanelContainer:
	var strip := PanelContainer.new()
	strip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	FortressStyle.iron_strip(strip, 20.0, 10.0)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 20)
	strip.add_child(row)

	_prev_btn = _make_btn("PrevRealmButton", "◀ Önceki Diyar", false, Vector2(245, 84), 25, func() -> void: select_realm_page(current_realm_idx - 1))
	row.add_child(_prev_btn)
	_realm_title = FortressStyle.label("KARANLIK ORMAN (1/8)", 32, Color(1.0, 0.90, 0.56), false, true)
	_realm_title.custom_minimum_size = Vector2(560, 0)
	_realm_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_realm_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(_realm_title)
	_next_btn = _make_btn("NextRealmButton", "Sonraki Diyar ▶", false, Vector2(245, 84), 25, func() -> void: select_realm_page(current_realm_idx + 1))
	row.add_child(_next_btn)
	return strip


func _build_map_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	FortressStyle.sub_panel(panel, 28.0, 24.0)

	var canvas := Control.new()
	canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	canvas.clip_contents = true
	panel.add_child(canvas)

	_panel_art = TextureRect.new()
	_panel_art.name = "RealmPanelArt"
	_panel_art.self_modulate = Color(0.76, 0.79, 0.85)
	_panel_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.add_child(_panel_art)

	_path_canvas = Control.new()
	_path_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_path_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_path_canvas.draw.connect(_draw_expedition_path)
	canvas.add_child(_path_canvas)

	_nodes_layer = Control.new()
	_nodes_layer.name = "StageNodesLayer"
	_nodes_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_nodes_layer.resized.connect(func() -> void: _refresh())
	canvas.add_child(_nodes_layer)
	var footer := _build_bottom_strip()
	footer.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	footer.offset_left = 18.0
	footer.offset_right = -18.0
	footer.offset_top = -110.0
	footer.offset_bottom = -14.0
	canvas.add_child(footer)
	return panel


func _build_bottom_strip() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	var info_box := PanelContainer.new()
	info_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	FortressStyle.iron_strip(info_box, 18.0, 10.0)
	_rule_lbl = FortressStyle.label("", 27, Color(0.88, 0.90, 0.96), true)
	_rule_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	info_box.add_child(_rule_lbl)
	row.add_child(info_box)

	_endless_btn = _make_btn("EndlessGateButton", "♾ Sonsuz Mod", false, Vector2(340, 96), 26, func() -> void:
		GameState.is_endless_mode = true
		get_tree().change_scene_to_file(BATTLE_SCENE)
	)
	row.add_child(_endless_btn)
	return row


func _make_btn(node_name: String, label: String, primary: bool, sz: Vector2, font_sz: int, cb: Callable) -> Button:
	var b := Button.new()
	b.name = node_name
	b.text = label
	FortressStyle.button(b, primary, sz, font_sz)
	b.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -3.0, 0.04)
		cb.call()
	)
	return b


func _sync_cycle_picker() -> void:
	if _cycle_picker == null:
		return
	_cycle_picker.clear()
	var max_c: int = get_max_unlocked_cycle()
	for c in range(1, max_c + 1):
		var cdef: Dictionary = DataDB.get_cycle(c)
		var cname: String = str(cdef.get("name", "Döngü %d" % c)) if c <= 5 else ("Döngü %d" % c)
		_cycle_picker.add_item("Döngü %d • %s" % [c, cname], c)
	_cycle_picker.select(clampi(current_cycle - 1, 0, max_c - 1))


func _refresh() -> void:
	FortressStyle.populate_currency_bar(_currency_row, 27)
	var realms: Array[Dictionary] = DataDB.get_all_realms()
	var realm: Dictionary = realms[current_realm_idx] if current_realm_idx < realms.size() else {"id": "forest", "name": "Karanlık Orman"}
	var realm_id: String = str(realm.get("id", "forest"))
	var start_st: int = (current_cycle - 1) * StageGenerator.STAGES_PER_CYCLE + current_realm_idx * 10 + 1
	_realm_title.text = "%s (%d/%d)  •  Bölüm %d–%d" % [str(realm.get("name", "")).to_upper(), current_realm_idx + 1, realms.size(), start_st, start_st + 9]
	_prev_btn.disabled = current_realm_idx <= 0
	_next_btn.disabled = current_realm_idx >= realms.size() - 1
	CampaignArt.set_backdrop(_panel_art, CampaignArt.realm_panel(realm_id))

	var cdef: Dictionary = DataDB.get_cycle(current_cycle)
	var rules: Array = cdef.get("rules", []) as Array
	_rule_lbl.text = "Döngü 1 — Ana Sefer: 10'luk ritimle ilerle, 10. bölümde Boss'u yen." if rules.is_empty() else ("Döngü %d (%s) — Aktif Kurallar: %s" % [current_cycle, str(cdef.get("name", "")), ", ".join(rules)])
	_endless_btn.visible = UnlockService.is_unlocked(GameState, DataDB, "endless_mode") or GameState.highest_unlocked_stage > 10
	_endless_btn.text = ("♾ Sonsuz Mod (Rekor: %d)" % GameState.endless_best_wave) if GameState.endless_best_wave > 0 else "♾ Sonsuz Mod"

	_rebuild_stage_nodes(start_st)
	_path_canvas.queue_redraw()


func _rebuild_stage_nodes(start_stage: int) -> void:
	for c in _nodes_layer.get_children():
		_nodes_layer.remove_child(c)
		c.queue_free()
	var area: Vector2 = _nodes_layer.size if _nodes_layer.size.x > 100.0 else Vector2(1800.0, 620.0)
	for i in range(10):
		var sid: int = start_stage + i
		var unlocked: bool = sid <= GameState.highest_unlocked_stage
		var is_next: bool = sid == GameState.highest_unlocked_stage
		var is_boss: bool = bool(StageGenerator.get_stage_address(sid).get("is_boss", false))
		var sz: Vector2 = Vector2(140, 140) if is_boss else Vector2(116, 122)

		var holder := VBoxContainer.new()
		holder.name = "StageNode_%d" % sid
		holder.alignment = BoxContainer.ALIGNMENT_CENTER
		holder.add_theme_constant_override("separation", 4)
		holder.position = Vector2(area.x * NODE_OFFSETS[i].x, area.y * NODE_OFFSETS[i].y) - sz * 0.5
		holder.custom_minimum_size = Vector2(sz.x, sz.y + 34)

		var btn := Button.new()
		btn.name = "NodeBtn_%d" % sid
		CampaignArt.decorate_stage_button(btn, sid, unlocked, is_next, sz)
		btn.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_click", -4.0, 0.04)
			open_stage_popup(sid)
		)
		holder.add_child(btn)

		if unlocked:
			holder.add_child(CampaignArt.stars(GameState.get_stage_stars(sid), 25.0))
		_nodes_layer.add_child(holder)


func _draw_expedition_path() -> void:
	var area: Vector2 = _path_canvas.size if _path_canvas.size.x > 100.0 else Vector2(1800.0, 620.0)
	var start_st: int = (current_cycle - 1) * StageGenerator.STAGES_PER_CYCLE + current_realm_idx * 10 + 1
	for i in range(9):
		var a: Vector2 = Vector2(area.x * NODE_OFFSETS[i].x, area.y * NODE_OFFSETS[i].y)
		var b: Vector2 = Vector2(area.x * NODE_OFFSETS[i + 1].x, area.y * NODE_OFFSETS[i + 1].y)
		var seg_open: bool = (start_st + i + 1) <= GameState.highest_unlocked_stage
		_path_canvas.draw_line(a, b, Color(0.06, 0.04, 0.03, 0.72), 7.0, true)
		_path_canvas.draw_line(a, b, Color(0.95, 0.78, 0.34, 0.80) if seg_open else Color(0.45, 0.48, 0.54, 0.62), 3.0, true)


func _start_campaign_stage(stage_id: int) -> void:
	GameState.is_endless_mode = false
	GameState.current_stage = stage_id
	SaveManager.save_game()
	get_tree().change_scene_to_file(BATTLE_SCENE)


func _go_back() -> void:
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)

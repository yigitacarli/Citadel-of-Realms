extends Control

const MAIN_MENU_SCENE := "res://scenes/ui/main_menu.tscn"
const BATTLE_SCENE := "res://scenes/battle/battle.tscn"
const HUB_SCENE := "res://scenes/ui/fortress_hub.tscn"

var _realm_page: int = 0
var _max_page: int = 49

var _bg_art: TextureRect
var _currency_row: HBoxContainer
var _prev_btn: Button
var _realm_label: Label
var _next_btn: Button
var _jump500_btn: Button
var _grid: GridContainer


func _ready() -> void:
	# Clear legacy scene nodes and build unified FortressStyle layout
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_build_ui()
	_max_page = maxi(0, (DataDB.get_stage_count() - 1) / 10)
	_realm_page = clampi((GameState.current_stage - 1) / 10, 0, _max_page)
	FortressStyle.populate_currency_bar(_currency_row)
	_populate_stages()


func _build_ui() -> void:
	_bg_art = TextureRect.new()
	_bg_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_bg_art)

	var veil := ColorRect.new()
	veil.color = Color(0.03, 0.04, 0.07, 0.62)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(veil)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 32)
	margin.add_theme_constant_override("margin_right", 32)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 24)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 18)
	margin.add_child(root)

	# Dead-center ribbon header matching FortressHub
	var header := Control.new()
	header.custom_minimum_size = Vector2(0, 96)
	header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_child(header)

	var ribbon_center := CenterContainer.new()
	ribbon_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ribbon_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ribbon_center.add_child(FortressStyle.ribbon_banner("BÖLÜM SEÇİMİ", 440.0, 24))
	header.add_child(ribbon_center)

	var sides := HBoxContainer.new()
	sides.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sides.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(sides)

	var back_btn := Button.new()
	back_btn.text = "← Ana Menü"
	FortressStyle.button(back_btn, false, Vector2(174, 54), 16)
	back_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	back_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -3.0, 0.04)
		get_tree().change_scene_to_file(MAIN_MENU_SCENE)
	)
	sides.add_child(back_btn)

	var mid_sp := Control.new()
	mid_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid_sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sides.add_child(mid_sp)

	var right_group := HBoxContainer.new()
	right_group.add_theme_constant_override("separation", 12)
	right_group.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sides.add_child(right_group)

	var cur_panel := PanelContainer.new()
	cur_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	FortressStyle.iron_strip(cur_panel, 16.0, 8.0)
	right_group.add_child(cur_panel)
	_currency_row = HBoxContainer.new()
	_currency_row.add_theme_constant_override("separation", 16)
	cur_panel.add_child(_currency_row)

	var hub_btn := Button.new()
	hub_btn.text = "Karargâh →"
	FortressStyle.button(hub_btn, true, Vector2(168, 54), 16)
	hub_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hub_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -3.0, 0.04)
		get_tree().change_scene_to_file(HUB_SCENE)
	)
	right_group.add_child(hub_btn)

	# Centered realm navigation bar
	var nav_bar := PanelContainer.new()
	FortressStyle.iron_strip(nav_bar, 20.0, 10.0)
	nav_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	root.add_child(nav_bar)

	var nav_row := HBoxContainer.new()
	nav_row.alignment = BoxContainer.ALIGNMENT_CENTER
	nav_row.add_theme_constant_override("separation", 18)
	nav_bar.add_child(nav_row)

	_prev_btn = Button.new()
	_prev_btn.text = "← Önceki Diyar"
	FortressStyle.button(_prev_btn, false, Vector2(204, 50), 15)
	_prev_btn.pressed.connect(_change_page.bind(-1))
	nav_row.add_child(_prev_btn)

	_realm_label = FortressStyle.label("Karanlık Orman  •  Bölüm 1 – 10", 24, Color(1.0, 0.90, 0.54), false, true)
	_realm_label.custom_minimum_size = Vector2(520, 0)
	_realm_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_realm_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	nav_row.add_child(_realm_label)

	_next_btn = Button.new()
	_next_btn.text = "Sonraki Diyar →"
	FortressStyle.button(_next_btn, false, Vector2(204, 50), 15)
	_next_btn.pressed.connect(_change_page.bind(1))
	nav_row.add_child(_next_btn)

	_jump500_btn = Button.new()
	_jump500_btn.text = "Bölüm 500 >>"
	FortressStyle.button(_jump500_btn, false, Vector2(162, 50), 14)
	_jump500_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -4.0, 0.04)
		_realm_page = _max_page
		_populate_stages()
	)
	nav_row.add_child(_jump500_btn)

	# Framed Stage Grid Panel
	var stage_panel := PanelContainer.new()
	stage_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	FortressStyle.sub_panel(stage_panel, 44.0, 38.0)
	root.add_child(stage_panel)

	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage_panel.add_child(center)

	_grid = GridContainer.new()
	_grid.columns = 5
	_grid.add_theme_constant_override("h_separation", 24)
	_grid.add_theme_constant_override("v_separation", 24)
	center.add_child(_grid)


func _change_page(delta_page: int) -> void:
	_realm_page = clampi(_realm_page + delta_page, 0, _max_page)
	AudioManager.play_sfx("ui_click", -5.0, 0.05)
	_populate_stages()


func _populate_stages() -> void:
	for child in _grid.get_children():
		child.queue_free()

	var start_stage: int = _realm_page * 10 + 1
	var end_stage: int = mini(DataDB.get_stage_count(), start_stage + 9)
	var realm: Dictionary = DataDB.get_realm_for_stage(start_stage)
	var realm_name: String = str(realm.get("name", "Karanlık Orman"))
	var world_id: String = str(realm.get("id", "forest"))
	var cycle: int = (_realm_page / maxi(1, DataDB.get_all_realms().size())) + 1
	var cycle_tag: String = (" (Yükseliş %d)" % cycle) if cycle > 1 else ""
	_realm_label.text = "%s%s  •  Bölüm %d – %d" % [realm_name, cycle_tag, start_stage, end_stage]
	_prev_btn.disabled = (_realm_page <= 0)
	_next_btn.disabled = (_realm_page >= _max_page)

	var bg_path: String = "res://assets/sprites/realms/bg_%s.png" % world_id
	if not ResourceLoader.exists(bg_path):
		bg_path = "res://assets/ui/hub_bg.png"
	_bg_art.texture = load(bg_path) as Texture2D

	for stage_id in range(start_stage, end_stage + 1):
		_grid.add_child(_make_stage_card(stage_id))


func _make_stage_card(stage_id: int) -> PanelContainer:
	var unlocked: bool = stage_id <= GameState.highest_unlocked_stage
	var stars: int = GameState.get_stage_stars(stage_id)
	var is_mega_boss: bool = (stage_id % 50 == 0)
	var is_boss: bool = (stage_id % 10 == 0)
	var is_current: bool = unlocked and stage_id == GameState.highest_unlocked_stage

	var rarity: String = "common"
	if is_mega_boss:
		rarity = "legendary"
	elif is_boss:
		rarity = "epic"
	elif stars >= 3:
		rarity = "rare"

	var card := FortressStyle.card_frame(rarity, is_current, Vector2(276, 206))
	if not unlocked:
		card.modulate = Color(0.62, 0.64, 0.70, 0.88)

	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 8)
	card.add_child(v)

	if is_mega_boss or is_boss:
		var badge_txt: String = "MEGA BOSS" if is_mega_boss else "DİYAR BOSSU"
		var badge_col: Color = Color(1.0, 0.82, 0.30) if is_mega_boss else Color(0.96, 0.56, 0.44)
		var badge := FortressStyle.label(badge_txt, 13, badge_col, false, true)
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(badge)

	var title_col: Color = Color(1.0, 0.94, 0.72) if unlocked else Color(0.76, 0.78, 0.84)
	var num_lbl := FortressStyle.label("BÖLÜM %d" % stage_id, 24, title_col, false, true)
	num_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(num_lbl)

	if unlocked:
		var stars_row := HBoxContainer.new()
		stars_row.alignment = BoxContainer.ALIGNMENT_CENTER
		stars_row.add_theme_constant_override("separation", 6)
		v.add_child(stars_row)
		for i in range(3):
			var earned: bool = i < stars
			var s_lbl := FortressStyle.label("★" if earned else "☆", 28, Color(1.0, 0.84, 0.28) if earned else Color(0.46, 0.48, 0.54), false, true)
			stars_row.add_child(s_lbl)

		var status_txt: String = "SIRADAKİ" if is_current else ("TAMAMLANDI" if stars > 0 else "HAZIR")
		var status_col: Color = Color(1.0, 0.86, 0.36) if is_current else (Color(0.50, 0.94, 0.64) if stars > 0 else Color(0.78, 0.84, 0.94))
		var st_lbl := FortressStyle.label(status_txt, 13, status_col, false, true)
		st_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(st_lbl)

		var click := Button.new()
		click.flat = true
		click.focus_mode = Control.FOCUS_NONE
		click.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		click.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		click.pressed.connect(_on_stage_selected.bind(stage_id))
		card.add_child(click)
	else:
		var lock_lbl := FortressStyle.label("KİLİTLİ", 16, Color(0.70, 0.72, 0.78), false, true)
		lock_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(lock_lbl)

	return card


func _on_stage_selected(stage_id: int) -> void:
	AudioManager.play_sfx("ui_click", -3.0, 0.04)
	GameState.current_stage = stage_id
	SaveManager.save_game()
	get_tree().change_scene_to_file(BATTLE_SCENE)

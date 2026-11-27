extends Control

const MENU_SCENE := "res://scenes/ui/main_menu.tscn"
const STAGE_SCENE := "res://scenes/ui/stage_select.tscn"

var active_tab: int = 0
var armory_category: String = "weapon"
var selected_armory_id: String = ""
var selected_relic_id: String = ""
var research_category: String = "bow"

var _currency_row: HBoxContainer
var _tab_buttons: Array[Button] = []
var _message_lbl: Label
var _body_host: Control
var _modal_layer: Control


func _ready() -> void:
	_build_shell()
	var init_tab: int = int(GameState.get_meta("hub_initial_tab", 0))
	GameState.set_meta("hub_initial_tab", 0)
	active_tab = clampi(init_tab, 0, 3)
	_refresh()


func _build_shell() -> void:
	var bg := TextureRect.new()
	bg.texture = load("res://assets/ui/hub_bg.png") as Texture2D
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var veil := ColorRect.new()
	veil.color = Color(0.03, 0.04, 0.07, 0.44)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(veil)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 18)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	margin.add_child(root)

	# True Mathematically Dead-Center Header using CenterContainer overlay
	var header := Control.new()
	header.custom_minimum_size = Vector2(0, 96)
	header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_child(header)

	var ribbon_center := CenterContainer.new()
	ribbon_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ribbon_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ribbon_center.add_child(FortressStyle.ribbon_banner("KALE KARARGÂHI", 480.0, 24))
	header.add_child(ribbon_center)

	var sides := HBoxContainer.new()
	sides.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sides.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(sides)

	var back := Button.new()
	back.text = "← Ana Menü"
	FortressStyle.button(back, false, Vector2(174, 54), 16)
	back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -3.0, 0.04)
		get_tree().change_scene_to_file(MENU_SCENE)
	)
	sides.add_child(back)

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

	var battle_btn := Button.new()
	battle_btn.text = "Savaş →"
	FortressStyle.button(battle_btn, true, Vector2(150, 54), 17)
	battle_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	battle_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -3.0, 0.04)
		get_tree().change_scene_to_file(STAGE_SCENE)
	)
	right_group.add_child(battle_btn)

	# Centered Fixed-Aspect Tab Bar
	var tab_row := HBoxContainer.new()
	tab_row.alignment = BoxContainer.ALIGNMENT_CENTER
	tab_row.add_theme_constant_override("separation", 16)
	root.add_child(tab_row)
	var tab_titles: Array[String] = ["Cephanelik", "Araştırma", "Çanta & Tılsım", "Tüccar"]
	for i in range(tab_titles.size()):
		var btn := Button.new()
		btn.text = tab_titles[i]
		btn.pressed.connect(_select_tab.bind(i))
		tab_row.add_child(btn)
		_tab_buttons.append(btn)

	_message_lbl = FortressStyle.label("", 16, Color(0.99, 0.88, 0.50))
	_message_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message_lbl.custom_minimum_size.y = 22
	root.add_child(_message_lbl)

	_body_host = Control.new()
	_body_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(_body_host)

	_modal_layer = Control.new()
	_modal_layer.visible = false
	_modal_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_modal_layer)


func _select_tab(idx: int) -> void:
	AudioManager.play_sfx("ui_click", -3.0, 0.04)
	active_tab = idx
	_message_lbl.text = ""
	_refresh()


func _refresh() -> void:
	_refresh_currency()
	for i in range(_tab_buttons.size()):
		FortressStyle.tab_button(_tab_buttons[i], i == active_tab)
	for c in _body_host.get_children():
		_body_host.remove_child(c)
		c.queue_free()

	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_body_host.add_child(box)

	match active_tab:
		0:
			FortressArmoryView.build(box, armory_category, selected_armory_id, _on_armory_cat, _on_armory_select, _act)
		1:
			FortressCards.build_research(box, research_category, _on_research_cat, _act)
		2:
			FortressRelicsView.build(box, selected_relic_id, _on_relic_select, _act)
		3:
			FortressCards.build_merchant(box, _open_chest, _act)


func _refresh_currency() -> void:
	for c in _currency_row.get_children():
		c.queue_free()
	_currency_row.add_child(FortressStyle.currency_chip("currency_gold", str(GameState.gold), Color(1.0, 0.88, 0.44), "Altın — Silah, kule ve araştırma yükseltmelerinde kullanılır."))
	_currency_row.add_child(FortressStyle.currency_chip("currency_gems", str(GameState.gems), Color(0.56, 0.88, 1.0), "Elmas — Nadir ekipman, büyü ve sandık açmada kullanılır."))
	_currency_row.add_child(FortressStyle.currency_chip("evolve_rune", str(GameState.get_material_count("evolve_rune")), Color(1.0, 0.78, 0.36), "Evrim Rünü — Arbaletleri üst kademeye (K1→K2→K3) evrimleştirir."))
	_currency_row.add_child(FortressStyle.currency_chip("chest_key", str(GameState.get_material_count("chest_key")), Color(1.0, 0.68, 0.32), "Sandık Anahtarı — Tüccar'da Efsanevi Kraliyet Sandığını ücretsiz açar."))


func _on_armory_cat(cat: String) -> void:
	AudioManager.play_sfx("ui_click", -3.0, 0.04)
	armory_category = cat
	selected_armory_id = ""
	_refresh()


func _on_armory_select(id: String) -> void:
	AudioManager.play_sfx("ui_click", -4.0, 0.04)
	selected_armory_id = id
	_refresh()


func _on_relic_select(id: String) -> void:
	AudioManager.play_sfx("ui_click", -4.0, 0.04)
	selected_relic_id = id
	_refresh()


func _on_research_cat(cat: String) -> void:
	AudioManager.play_sfx("ui_click", -3.0, 0.04)
	research_category = cat
	_refresh()


func _act(action: String, id: String, slot: int = -1) -> void:
	var ok: bool = FortressActions.run(action, id, slot)
	if ok:
		SaveManager.save_game()
		AudioManager.play_sfx("ui_click", -2.0, 0.06)
		_message_lbl.text = "İşlem tamamlandı."
	else:
		_message_lbl.text = "İşlem yapılamadı: seviye veya kaynak yetersiz."
	_refresh()


func _open_chest(chest_id: String, use_key: bool) -> void:
	var result: Dictionary = InventoryService.open_chest(GameState, DataDB, chest_id, use_key)
	if not bool(result.get("ok", false)):
		_message_lbl.text = "Sandık açılamadı: yeterli kaynak yok."
		return
	SaveManager.save_game()
	AudioManager.play_sfx("victory", -2.0, 0.08)
	_refresh()
	_show_chest_modal(chest_id, result.get("rewards", []) as Array)


func _show_chest_modal(chest_id: String, rewards: Array) -> void:
	for c in _modal_layer.get_children():
		c.queue_free()
	_modal_layer.visible = true

	var bg := ColorRect.new()
	bg.color = Color(0.01, 0.02, 0.04, 0.86)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_layer.add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_layer.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(640, 640)
	panel.pivot_offset = Vector2(320, 320)
	panel.scale = Vector2(0.75, 0.75)
	FortressStyle.main_panel_square(panel, 54.0)
	center.add_child(panel)

	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 14)
	panel.add_child(v)

	var ch: Dictionary = DataDB.get_chest(chest_id)
	var rarity: String = str(ch.get("rarity", "legendary"))
	var glow_col: Color = FortressStyle.rarity_color(rarity)

	var title := FortressStyle.label(str(ch.get("name", "Sandık")).to_upper(), 24, glow_col.lightened(0.2), false, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)

	# Chest stage with dramatic particle burst
	var stage_holder := Control.new()
	stage_holder.custom_minimum_size = Vector2(210, 195)
	stage_holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(stage_holder)

	var burst := CPUParticles2D.new()
	burst.position = Vector2(105, 96)
	burst.emitting = false
	burst.one_shot = true
	burst.amount = 48
	burst.lifetime = 0.9
	burst.explosiveness = 0.92
	burst.spread = 180.0
	burst.initial_velocity_min = 120.0
	burst.initial_velocity_max = 310.0
	burst.gravity = Vector2(0, 160)
	burst.scale_amount_min = 4.0
	burst.scale_amount_max = 9.0
	burst.color = glow_col.lightened(0.25)
	stage_holder.add_child(burst)

	var chest_pic := FortressStyle.icon("res://assets/icons/chests/%s.png" % chest_id, Vector2(186, 186), chest_id == "legendary_chest")
	chest_pic.position = Vector2(12, 4)
	chest_pic.pivot_offset = Vector2(93, 93)
	stage_holder.add_child(chest_pic)

	var row := HFlowContainer.new()
	row.alignment = FlowContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("h_separation", 12)
	row.add_theme_constant_override("v_separation", 10)
	v.add_child(row)

	var reward_nodes: Array[Control] = []
	for rw in rewards:
		var rtype: String = str(rw.get("type", ""))
		var rid: String = str(rw.get("id", ""))
		var ramt: int = int(rw.get("amount", 1))
		var icon_p: String = "res://assets/icons/materials/currency_gems.png"
		var name_t: String = "Elmas"
		var r_col: Color = Color(1.0, 0.82, 0.34)
		if rtype == "relic":
			var rel: Dictionary = DataDB.get_relic(rid)
			icon_p = "res://assets/icons/relics/%s.png" % rid
			name_t = str(rel.get("name", rid))
			r_col = FortressStyle.rarity_color(str(rel.get("rarity", "epic")))
		elif rtype == "material":
			icon_p = "res://assets/icons/materials/%s.png" % rid
			name_t = str(DataDB.get_material(rid).get("name", rid))
			r_col = Color(0.55, 0.85, 1.0)
		var rcard := PanelContainer.new()
		rcard.custom_minimum_size = Vector2(146, 128)
		rcard.pivot_offset = Vector2(73, 64)
		rcard.scale = Vector2.ZERO
		FortressStyle.iron_strip(rcard, 10.0, 8.0, r_col)
		var rv := VBoxContainer.new()
		rv.alignment = BoxContainer.ALIGNMENT_CENTER
		rv.add_theme_constant_override("separation", 4)
		rcard.add_child(rv)
		rv.add_child(FortressStyle.icon(icon_p, Vector2(58, 58)))
		var rl := FortressStyle.label("%s\n×%d" % [name_t, ramt], 14, Color(1.0, 0.95, 0.80), true)
		rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rv.add_child(rl)
		row.add_child(rcard)
		reward_nodes.append(rcard)

	var ok_btn := Button.new()
	ok_btn.text = "Topla ve Kapat"
	ok_btn.visible = false
	FortressStyle.button(ok_btn, true, Vector2(236, 56), 17)
	ok_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ok_btn.pressed.connect(func() -> void: _modal_layer.visible = false)
	v.add_child(ok_btn)

	# Full-screen golden flash overlay for dramatic burst
	var flash := ColorRect.new()
	flash.color = Color(glow_col.r, glow_col.g, glow_col.b, 0.0)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_layer.add_child(flash)

	# 3-Stage Spectacular Chest Opening: Escalating Shake -> Golden Flash & Spark Explosion -> Staggered Pop!
	var tw := create_tween()
	tw.tween_property(panel, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(chest_pic, "scale", Vector2(1.12, 0.90), 0.10)
	tw.tween_property(chest_pic, "rotation_degrees", -11.0, 0.06)
	tw.tween_property(chest_pic, "rotation_degrees", 11.0, 0.06)
	tw.tween_property(chest_pic, "rotation_degrees", -14.0, 0.05)
	tw.tween_property(chest_pic, "rotation_degrees", 14.0, 0.05)
	tw.tween_property(chest_pic, "scale", Vector2(1.26, 0.82), 0.08)
	tw.tween_callback(func() -> void:
		chest_pic.rotation_degrees = 0.0
		chest_pic.texture = load("res://assets/icons/chests/%s_open.png" % chest_id) as Texture2D
		chest_pic.modulate = Color(2.4, 2.2, 1.6)
		flash.color.a = 0.55
		burst.emitting = true
		ok_btn.visible = true
	)
	tw.parallel().tween_property(chest_pic, "scale", Vector2(1.0, 1.0), 0.28).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(chest_pic, "modulate", Color.WHITE, 0.35)
	tw.parallel().tween_property(flash, "color:a", 0.0, 0.40)
	for rn in reward_nodes:
		tw.tween_property(rn, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

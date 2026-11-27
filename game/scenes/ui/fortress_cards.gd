extends RefCounted
class_name FortressCards


static func build_research(parent: Control, research_cat: String, on_cat: Callable, on_action: Callable) -> void:
	var root := VBoxContainer.new()
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_theme_constant_override("separation", 12)
	parent.add_child(root)

	var sub_row := HBoxContainer.new()
	sub_row.alignment = BoxContainer.ALIGNMENT_CENTER
	sub_row.add_theme_constant_override("separation", 12)
	root.add_child(sub_row)
	for pair in [["bow", "Nişancılık"], ["wall", "Kale Mühendisliği"], ["magic", "Büyü & Ekonomi"]]:
		var btn := Button.new()
		btn.text = str(pair[1])
		FortressStyle.button(btn, research_cat == str(pair[0]), Vector2(220, 52), 18)
		btn.pressed.connect(on_cat.bind(str(pair[0])))
		sub_row.add_child(btn)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 14)
	scroll.add_child(grid)

	for entry in DataDB.get_all_upgrades(research_cat):
		grid.add_child(_make_research_row(entry, on_action))


static func _make_research_row(e: Dictionary, on_action: Callable) -> PanelContainer:
	var id: String = str(e["id"])
	var level: int = GameState.get_upgrade_level(id)
	var max_level: int = int(e.get("max_level", 10))
	var cost: int = DataDB.get_upgrade_cost(e, level)
	var cur: String = str(e.get("currency", "gold"))
	var base_v: float = float(e.get("base_value", 0.0))
	var growth_v: float = float(e.get("value_growth", 1.0))
	var current_v: float = base_v + growth_v * float(level)
	var next_v: float = base_v + growth_v * float(level + 1)

	var icon_path: String = "res://assets/sprites/weapons/hunter_bow.png"
	match str(e.get("category", "")):
		"wall": icon_path = "res://assets/sprites/fortress/stone_wall.png"
		"magic": icon_path = "res://assets/icons/skills/lightning_strike.png"

	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.custom_minimum_size = Vector2(0, 126)
	FortressStyle.sub_panel(panel, 18.0, 14.0)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	panel.add_child(row)

	row.add_child(FortressStyle.icon(icon_path, Vector2(72, 72)))

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.add_theme_constant_override("separation", 4)
	row.add_child(info)

	info.add_child(FortressStyle.label("%s  (Sv. %d / %d)" % [str(e.get("name", id)), level, max_level], 19, Color(1.0, 0.92, 0.62)))
	info.add_child(FortressStyle.label(str(e.get("desc", "")), 14, Color(0.82, 0.84, 0.88), true))
	var unit: String = str(e.get("unit", ""))
	var val_txt: String = "Değer: %.1f %s (MAKS)" % [current_v, unit] if level >= max_level else "Mevcut: %.1f %s  →  Sonraki: %.1f %s" % [current_v, unit, next_v, unit]
	info.add_child(FortressStyle.label(val_txt, 15, Color(0.52, 0.92, 0.68)))

	var bar := ProgressBar.new()
	bar.max_value = float(max_level)
	bar.value = float(level)
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 8)
	info.add_child(bar)

	var btn := Button.new()
	btn.text = "MAKS" if level >= max_level else "Yükselt\n%d %s" % [cost, "Elmas" if cur == "gems" else "Altın"]
	btn.disabled = level >= max_level or not GameState.can_afford(cur, cost)
	FortressStyle.button(btn, cur == "gold" and not btn.disabled, Vector2(180, 62), 16)
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	btn.pressed.connect(on_action.bind("research", id, -1))
	row.add_child(btn)
	return panel


static func build_merchant(parent: Control, on_open_chest: Callable, on_action: Callable) -> void:
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(scroll)

	var root := VBoxContainer.new()
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_theme_constant_override("separation", 18)
	scroll.add_child(root)

	var chest_hdr := FortressStyle.label("GANİMET SANDIKLARI  (%100 Oyun İçi — Gerçek Para Yok)", 21, Color(1.0, 0.88, 0.46))
	chest_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(chest_hdr)

	var chests_row := HBoxContainer.new()
	chests_row.alignment = BoxContainer.ALIGNMENT_CENTER
	chests_row.add_theme_constant_override("separation", 28)
	root.add_child(chests_row)
	for c in DataDB.get_all_chests():
		chests_row.add_child(_make_chest_card(c, on_open_chest))

	var market_hdr := FortressStyle.label("MALZEME TEZGÂHI", 20, Color(0.68, 0.86, 1.0))
	market_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(market_hdr)

	var market_panel := PanelContainer.new()
	market_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	FortressStyle.sub_panel(market_panel, 18.0, 16.0)
	root.add_child(market_panel)

	var flow := HFlowContainer.new()
	flow.alignment = FlowContainer.ALIGNMENT_CENTER
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow.add_theme_constant_override("h_separation", 14)
	flow.add_theme_constant_override("v_separation", 14)
	market_panel.add_child(flow)
	for entry in DataDB.get_all_market_items():
		flow.add_child(_make_market_card(entry, on_action))


static func _make_chest_card(c: Dictionary, on_open_chest: Callable) -> PanelContainer:
	var id: String = str(c["id"])
	var card := FortressStyle.card_frame(str(c.get("rarity", "rare")), false, Vector2(288, 360))
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 8)
	card.add_child(v)

	v.add_child(FortressStyle.icon("res://assets/icons/chests/%s.png" % id, Vector2(142, 142)))

	var nm := FortressStyle.label(str(c["name"]), 18, FortressStyle.rarity_color(str(c["rarity"])), true)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nm.custom_minimum_size = Vector2(236, 26)
	v.add_child(nm)

	var desc := FortressStyle.label(str(c["desc"]), 13, Color(0.84, 0.86, 0.90), true)
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.custom_minimum_size = Vector2(236, 46)
	v.add_child(desc)

	var cur: String = str(c.get("cost_currency", "gold"))
	var amt: int = int(c.get("cost_amount", 0))
	var open_btn := Button.new()
	open_btn.text = "%d %s ile Aç" % [amt, "Elmas" if cur == "gems" else "Altın"]
	open_btn.disabled = not GameState.can_afford(cur, amt)
	FortressStyle.button(open_btn, true, Vector2(215, 48), 16)
	open_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	open_btn.pressed.connect(on_open_chest.bind(id, false))
	v.add_child(open_btn)

	var alt_mat: String = str(c.get("alt_material", ""))
	if not alt_mat.is_empty():
		var keys: int = GameState.get_material_count(alt_mat)
		var key_btn := Button.new()
		key_btn.text = "Anahtarla Aç (%d)" % keys
		key_btn.disabled = keys < int(c.get("alt_material_amount", 1))
		FortressStyle.button(key_btn, false, Vector2(215, 44), 15)
		key_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		key_btn.pressed.connect(on_open_chest.bind(id, true))
		v.add_child(key_btn)
	return card


static func _make_market_card(entry: Dictionary, on_action: Callable) -> PanelContainer:
	var eid: String = str(entry["id"])
	var mid: String = str(entry["material_id"])
	var cur: String = str(entry.get("cost_currency", "gold"))
	var amt: int = int(entry.get("cost_amount", 0))
	var card := FortressStyle.card_frame("rare" if cur == "gems" else "common", false, Vector2(192, 240))

	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 6)
	card.add_child(v)

	v.add_child(FortressStyle.icon("res://assets/icons/materials/%s.png" % mid, Vector2(78, 78)))

	var nm := FortressStyle.label(str(entry["name"]), 15, Color(1.0, 0.95, 0.86), true)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nm.custom_minimum_size = Vector2(154, 34)
	v.add_child(nm)

	var bag := FortressStyle.label("Çanta: %d" % GameState.get_material_count(mid), 13, Color(0.72, 0.82, 0.94))
	bag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(bag)

	var btn := Button.new()
	btn.text = "%d %s" % [amt, "Elmas" if cur == "gems" else "Altın"]
	btn.disabled = not GameState.can_afford(cur, amt)
	FortressStyle.button(btn, cur == "gold", Vector2(142, 44), 14)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn.pressed.connect(on_action.bind("market", eid, -1))
	v.add_child(btn)
	return card

extends RefCounted
class_name FortressCards

const RESEARCH_ICONS := {
	"bow_damage": "res://assets/sprites/weapons/hunter_bow.png",
	"fire_rate": "res://assets/sprites/weapons/steam_bow.png",
	"multishot": "res://assets/sprites/weapons/storm_bow.png",
	"crit_chance": "res://assets/icons/relics/hawkeye_lens.png",
	"knockback": "res://assets/sprites/weapons/sand_bow.png",
	"bonus_gold": "res://assets/icons/relics/golden_chalice.png",
	"wall_hp": "res://assets/icons/relics/iron_bulwark.png",
	"turret_slots": "res://assets/sprites/turrets/arrow_turret.png",
	"turret_damage": "res://assets/sprites/turrets/flame_turret.png",
	"lava_moat": "res://assets/icons/relics/magma_core.png",
	"lava_damage": "res://assets/icons/skills/fire_rain.png",
	"mana_max": "res://assets/icons/relics/arcane_tome.png",
	"mana_regen": "res://assets/icons/relics/chrono_gear.png",
	"spell_power": "res://assets/icons/skills/chain_tempest.png",
}


static func build_research(parent: Control, research_cat: String, on_cat: Callable, on_action: Callable) -> void:
	var root := VBoxContainer.new()
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_theme_constant_override("separation", 14)
	parent.add_child(root)

	var sub_row := HBoxContainer.new()
	sub_row.alignment = BoxContainer.ALIGNMENT_CENTER
	sub_row.add_theme_constant_override("separation", 14)
	root.add_child(sub_row)
	for pair in [["bow", "Nişancılık"], ["wall", "Kale Mühendisliği"], ["magic", "Büyü & Ekonomi"]]:
		var btn := Button.new()
		btn.text = str(pair[1])
		FortressStyle.button(btn, research_cat == str(pair[0]), Vector2(226, 52), 17)
		btn.pressed.connect(on_cat.bind(str(pair[0])))
		sub_row.add_child(btn)

	var frame := PanelContainer.new()
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	FortressStyle.sub_panel(frame, 38.0, 34.0)
	root.add_child(frame)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	frame.add_child(scroll)

	var vcenter := VBoxContainer.new()
	vcenter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vcenter.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vcenter.alignment = BoxContainer.ALIGNMENT_CENTER
	scroll.add_child(vcenter)

	var flow := HFlowContainer.new()
	flow.alignment = FlowContainer.ALIGNMENT_CENTER
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow.add_theme_constant_override("h_separation", 22)
	flow.add_theme_constant_override("v_separation", 22)
	vcenter.add_child(flow)

	for entry in DataDB.get_all_upgrades(research_cat):
		flow.add_child(_make_research_card(entry, on_action))


static func _make_research_card(e: Dictionary, on_action: Callable) -> PanelContainer:
	var id: String = str(e["id"])
	var level: int = GameState.get_upgrade_level(id)
	var max_level: int = int(e.get("max_level", 10))
	var cost: int = DataDB.get_upgrade_cost(e, level)
	var cur: String = str(e.get("currency", "gold"))
	var base_v: float = float(e.get("base_value", 0.0))
	var growth_v: float = float(e.get("value_growth", 1.0))
	var current_v: float = base_v + growth_v * float(level)
	var next_v: float = base_v + growth_v * float(level + 1)
	var unit: String = str(e.get("unit", ""))

	var rarity: String = "epic" if cur == "gems" else ("rare" if level >= max_level else "common")
	var card := FortressStyle.card_frame(rarity, false, Vector2(272, 342))

	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 7)
	card.add_child(v)

	var icon_path: String = str(RESEARCH_ICONS.get(id, "res://assets/sprites/weapons/hunter_bow.png"))
	v.add_child(FortressStyle.icon(icon_path, Vector2(102, 102)))

	var nm := FortressStyle.label(str(e.get("name", id)), 16, Color(1.0, 0.91, 0.56), true, true)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nm.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	nm.custom_minimum_size = Vector2(196, 36)
	v.add_child(nm)

	var lv_lbl := FortressStyle.label("Sv. %d / %d" % [level, max_level], 14, Color(0.76, 0.84, 0.96), false, true)
	lv_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(lv_lbl)

	var stat_txt: String = "%.1f %s (MAKS)" % [current_v, unit] if level >= max_level else "%.1f → %.1f %s" % [current_v, next_v, unit]
	var stat_lbl := FortressStyle.label(stat_txt, 15, Color(0.52, 0.94, 0.68))
	stat_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(stat_lbl)

	var btn := Button.new()
	btn.text = "MAKS" if level >= max_level else "%s %s" % [FortressStyle.format_int(cost), "Elmas" if cur == "gems" else "Altın"]
	btn.disabled = level >= max_level or not GameState.can_afford(cur, cost)
	FortressStyle.button(btn, cur == "gold" and not btn.disabled, Vector2(174, 46), 14)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn.pressed.connect(on_action.bind("research", id, -1))
	v.add_child(btn)
	return card


static func build_merchant(parent: Control, on_open_chest: Callable, on_action: Callable) -> void:
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	parent.add_child(scroll)

	var root := VBoxContainer.new()
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_theme_constant_override("separation", 12)
	scroll.add_child(root)

	var chest_hdr := FortressStyle.label("GANİMET SANDIKLARI", 21, Color(1.0, 0.88, 0.46), false, true)
	chest_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(chest_hdr)

	var chests_row := HBoxContainer.new()
	chests_row.alignment = BoxContainer.ALIGNMENT_CENTER
	chests_row.add_theme_constant_override("separation", 28)
	root.add_child(chests_row)
	for c in DataDB.get_all_chests():
		chests_row.add_child(_make_chest_card(c, on_open_chest))

	var market_hdr := FortressStyle.label("MALZEME TEZGÂHI", 19, Color(0.72, 0.88, 1.0), false, true)
	market_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(market_hdr)

	var market_panel := PanelContainer.new()
	market_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	FortressStyle.sub_panel(market_panel, 36.0, 28.0)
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
	var rarity: String = str(c.get("rarity", "rare"))
	var card := FortressStyle.card_frame(rarity, false, Vector2(316, 368))
	if rarity == "legendary":
		FortressStyle.attach_glow_pulse(card, Color(0.98, 0.98, 0.98), Color(1.12, 1.08, 1.02), 1.6)

	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 7)
	card.add_child(v)

	var chest_ic := FortressStyle.icon("res://assets/icons/chests/%s.png" % id, Vector2(132, 132), id == "legendary_chest")
	FortressStyle.attach_glow_pulse(chest_ic, Color(0.96, 0.96, 0.96), Color(1.12, 1.10, 1.04), 1.8)
	v.add_child(chest_ic)

	var nm := FortressStyle.label(str(c["name"]), 16, FortressStyle.rarity_color(rarity), true, true)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nm.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	nm.custom_minimum_size = Vector2(246, 26)
	v.add_child(nm)

	var short_desc: String = "Diyar Özü, Evrim Rünü ve Tılsım"
	if id == "realm_chest":
		short_desc = "Bol Diyar Özü, Rün ve Nadir Tılsım"
	elif id == "legendary_chest":
		short_desc = "Garantili Epik/Efsanevi Tılsım + Rün"
	var desc := FortressStyle.label(short_desc, 14, Color(0.86, 0.88, 0.92), true)
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.custom_minimum_size = Vector2(246, 34)
	v.add_child(desc)

	var cur: String = str(c.get("cost_currency", "gold"))
	var amt: int = int(c.get("cost_amount", 0))
	var alt_mat: String = str(c.get("alt_material", ""))
	if not alt_mat.is_empty():
		var pair_row := HBoxContainer.new()
		pair_row.alignment = BoxContainer.ALIGNMENT_CENTER
		pair_row.add_theme_constant_override("separation", 10)
		v.add_child(pair_row)

		var open_btn := Button.new()
		open_btn.text = "%d %s" % [amt, "Elmas" if cur == "gems" else "Altın"]
		open_btn.disabled = not GameState.can_afford(cur, amt)
		FortressStyle.button(open_btn, true, Vector2(114, 44), 13)
		open_btn.pressed.connect(on_open_chest.bind(id, false))
		pair_row.add_child(open_btn)

		var keys: int = GameState.get_material_count(alt_mat)
		var key_btn := Button.new()
		key_btn.text = "Anahtar (%d)" % keys
		key_btn.disabled = keys < int(c.get("alt_material_amount", 1))
		FortressStyle.button(key_btn, false, Vector2(118, 44), 12)
		key_btn.pressed.connect(on_open_chest.bind(id, true))
		pair_row.add_child(key_btn)
	else:
		var open_btn := Button.new()
		open_btn.text = "%s %s ile Aç" % [FortressStyle.format_int(amt), "Elmas" if cur == "gems" else "Altın"]
		open_btn.disabled = not GameState.can_afford(cur, amt)
		FortressStyle.button(open_btn, true, Vector2(214, 46), 14)
		open_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		open_btn.pressed.connect(on_open_chest.bind(id, false))
		v.add_child(open_btn)
	return card


static func _make_market_card(entry: Dictionary, on_action: Callable) -> PanelContainer:
	var eid: String = str(entry["id"])
	var mid: String = str(entry["material_id"])
	var cur: String = str(entry.get("cost_currency", "gold"))
	var amt: int = int(entry.get("cost_amount", 0))
	var card := FortressStyle.card_frame("rare" if cur == "gems" else "common", false, Vector2(196, 242))

	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 5)
	card.add_child(v)

	v.add_child(FortressStyle.icon("res://assets/icons/materials/%s.png" % mid, Vector2(68, 68)))

	var nm := FortressStyle.label(str(entry["name"]), 13, Color(1.0, 0.95, 0.86), true, true)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nm.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	nm.custom_minimum_size = Vector2(142, 42)
	v.add_child(nm)

	var bag := FortressStyle.label("Çanta: %d" % GameState.get_material_count(mid), 13, Color(0.76, 0.84, 0.94))
	bag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(bag)

	var btn := Button.new()
	btn.text = "%s %s" % [FortressStyle.format_int(amt), "Elmas" if cur == "gems" else "Altın"]
	btn.disabled = not GameState.can_afford(cur, amt)
	FortressStyle.button(btn, cur == "gold", Vector2(132, 42), 13)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn.pressed.connect(on_action.bind("market", eid, -1))
	v.add_child(btn)
	return card

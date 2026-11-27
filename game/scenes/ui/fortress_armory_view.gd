extends RefCounted
class_name FortressArmoryView


static func build(parent: Control, category: String, selected_id: String, on_category: Callable, on_select: Callable, on_action: Callable) -> void:
	var root := VBoxContainer.new()
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_theme_constant_override("separation", 12)
	parent.add_child(root)

	var sub_row := HBoxContainer.new()
	sub_row.alignment = BoxContainer.ALIGNMENT_CENTER
	sub_row.add_theme_constant_override("separation", 10)
	root.add_child(sub_row)
	for pair in [["weapon", "Arbaletler"], ["turret", "Sur Kuleleri"], ["wall", "Kale Surları"], ["moat", "Hendekler"], ["skill", "Aktif Büyüler"]]:
		var btn := Button.new()
		btn.text = str(pair[1])
		FortressStyle.button(btn, category == str(pair[0]), Vector2(180, 50), 17)
		btn.pressed.connect(on_category.bind(str(pair[0])))
		sub_row.add_child(btn)

	var entries: Array[Dictionary] = _get_entries(category)
	var active_entry: Dictionary = _resolve_selected(entries, selected_id)
	var active_id: String = str(active_entry.get("id", ""))

	var split := HBoxContainer.new()
	split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 16)
	root.add_child(split)

	var left_panel := PanelContainer.new()
	left_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	FortressStyle.sub_panel(left_panel, 16.0, 14.0)
	split.add_child(left_panel)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left_panel.add_child(scroll)

	var flow := HFlowContainer.new()
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow.add_theme_constant_override("h_separation", 14)
	flow.add_theme_constant_override("v_separation", 14)
	scroll.add_child(flow)

	for e in entries:
		var eid: String = str(e["id"])
		flow.add_child(_make_tile(e, category, eid == active_id, on_select))

	var inspector := PanelContainer.new()
	inspector.custom_minimum_size = Vector2(520, 0)
	inspector.size_flags_vertical = Control.SIZE_EXPAND_FILL
	FortressStyle.sub_panel(inspector, 22.0, 20.0)
	split.add_child(inspector)
	if not active_entry.is_empty():
		_fill_inspector(inspector, active_entry, category, on_action)


static func _make_tile(e: Dictionary, kind: String, selected: bool, on_select: Callable) -> Control:
	var id: String = str(e["id"])
	var owned: bool = _is_owned(kind, id)
	var equipped: bool = _is_equipped(kind, id)
	var card := FortressStyle.card_frame(str(e.get("rarity", "common")), selected, Vector2(204, 255))

	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)

	var pic := FortressStyle.icon(_icon_path(kind, id), Vector2(128, 128))
	if not owned:
		pic.modulate = Color(0.50, 0.52, 0.58, 0.82)
	box.add_child(pic)

	var nm := FortressStyle.label(str(e.get("name", id)), 16, Color(1.0, 0.96, 0.86), true)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nm.custom_minimum_size = Vector2(164, 38)
	box.add_child(nm)

	var status_txt: String = _tile_status(e, kind, owned, equipped)
	var status_col: Color = Color(0.48, 0.94, 0.62) if equipped else (Color(0.74, 0.84, 0.98) if owned else Color(0.72, 0.68, 0.60))
	var st := FortressStyle.label(status_txt, 14, status_col)
	st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(st)

	var click := Button.new()
	click.flat = true
	click.focus_mode = Control.FOCUS_NONE
	click.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	click.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	click.pressed.connect(on_select.bind(id))
	card.add_child(click)
	return card


static func _fill_inspector(host: PanelContainer, e: Dictionary, kind: String, on_action: Callable) -> void:
	var id: String = str(e["id"])
	var owned: bool = _is_owned(kind, id)
	var equipped: bool = _is_equipped(kind, id)
	var rarity: String = str(e.get("rarity", "common"))

	var v := VBoxContainer.new()
	v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 12)
	host.add_child(v)

	var hero := FortressStyle.icon(_icon_path(kind, id), Vector2(200, 200))
	v.add_child(hero)

	var rar := FortressStyle.label(FortressStyle.rarity_name(rarity) + "  •  " + FortressStyle.element_name(str(e.get("element", "none"))), 15, FortressStyle.rarity_color(rarity))
	rar.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(rar)

	var title := FortressStyle.label(str(e.get("name", id)), 26, Color(1.0, 0.90, 0.56), true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)

	var desc := FortressStyle.label(str(e.get("desc", "")), 16, Color(0.88, 0.88, 0.90), true)
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(desc)

	var spec_txt: String = str(e.get("special_desc", ""))
	if not spec_txt.is_empty():
		var spec_box := PanelContainer.new()
		FortressStyle.sub_panel(spec_box, 14.0, 10.0)
		var spec_lbl := FortressStyle.label("Özel Güç: " + spec_txt, 15, Color(0.62, 0.88, 1.0), true)
		spec_box.add_child(spec_lbl)
		v.add_child(spec_box)

	var stat_lbl := FortressStyle.label(_inspector_stats(e, kind, owned), 16, Color(0.95, 0.88, 0.66), true)
	stat_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(stat_lbl)

	if kind == "weapon" and owned:
		var tier: int = int((GameState.owned_weapons[id] as Dictionary).get("tier", 1))
		var req: Dictionary = InventoryService.get_weapon_evolve_req(e, tier)
		if not req.is_empty():
			var mat: Dictionary = DataDB.get_material(str(req["material_id"]))
			var have_m: int = GameState.get_material_count(str(req["material_id"]))
			var have_r: int = GameState.get_material_count("evolve_rune")
			var ev_info := FortressStyle.label(
				"Evrim (K%d→K%d): Sv.%d • %s %d/%d • Rün %d/%d • %d Altın" % [
					tier, tier + 1, int(req["req_level"]),
					str(mat.get("name", req["material_id"])), have_m, int(req["material_count"]),
					have_r, int(req["rune_count"]), int(req["gold"]),
				],
				14, Color(0.88, 0.72, 1.0), true
			)
			ev_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(ev_info)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(spacer)

	var acts := HFlowContainer.new()
	acts.alignment = FlowContainer.ALIGNMENT_CENTER
	acts.add_theme_constant_override("h_separation", 10)
	acts.add_theme_constant_override("v_separation", 10)
	v.add_child(acts)

	if not owned:
		var cur_txt: String = "Elmas" if str(e.get("cost_currency", "gold")) == "gems" else "Altın"
		var b := Button.new()
		b.text = "Satın Al (%d %s)" % [int(e.get("cost_amount", 0)), cur_txt]
		FortressStyle.button(b, true, Vector2(240, 62), 18)
		b.disabled = GameState.highest_unlocked_stage < int(e.get("unlock_stage", 1)) or not GameState.can_afford(str(e.get("cost_currency", "gold")), int(e.get("cost_amount", 0)))
		b.pressed.connect(on_action.bind("unlock_" + kind, id, -1))
		acts.add_child(b)
		return

	if kind == "weapon":
		var st: Dictionary = GameState.owned_weapons[id] as Dictionary
		var lvl: int = int(st.get("level", 1))
		var tier: int = int(st.get("tier", 1))
		_add_btn(acts, "Kuşanıldı" if equipped else "Kuşan", not equipped, Vector2(180, 56), on_action.bind("equip_weapon", id, -1), equipped)
		var lv_cost: int = InventoryService.get_weapon_level_cost(e, lvl)
		var max_lv: bool = lvl >= int(e.get("max_level", 50))
		_add_btn(acts, "MAKS" if max_lv else "Seviye +1 (%d A)" % lv_cost, false, Vector2(220, 56), on_action.bind("level_weapon", id, -1), max_lv or not GameState.can_afford("gold", lv_cost))
		var req: Dictionary = InventoryService.get_weapon_evolve_req(e, tier)
		if not req.is_empty():
			var can_ev: bool = lvl >= int(req["req_level"]) and GameState.get_material_count(str(req["material_id"])) >= int(req["material_count"]) and GameState.get_material_count("evolve_rune") >= int(req["rune_count"]) and GameState.can_afford("gold", int(req["gold"]))
			_add_btn(acts, "Evrimleştir (K%d)" % (tier + 1), true, Vector2(220, 56), on_action.bind("evolve_weapon", id, -1), not can_ev)
	elif kind == "turret":
		var lvl: int = int((GameState.owned_turrets[id] as Dictionary).get("level", 1))
		_add_btn(acts, "Üst Yuva ✓" if GameState.equipped_turrets[0] == id else "Üst Yuvaya Tak", GameState.equipped_turrets[0] != id, Vector2(200, 54), on_action.bind("equip_turret", id, 0), GameState.equipped_turrets[0] == id)
		_add_btn(acts, "Alt Yuva ✓" if GameState.equipped_turrets[1] == id else "Alt Yuvaya Tak", GameState.equipped_turrets[1] != id, Vector2(200, 54), on_action.bind("equip_turret", id, 1), GameState.equipped_turrets[1] == id)
		var t_cost: int = InventoryService.get_turret_level_cost(e, lvl)
		_add_btn(acts, "Seviye +1 (%d A)" % t_cost, false, Vector2(220, 54), on_action.bind("level_turret", id, -1), lvl >= int(e.get("max_level", 40)) or not GameState.can_afford("gold", t_cost))
	elif kind == "skill":
		var lvl: int = int(GameState.owned_skills[id])
		for slot in range(3):
			var here: bool = GameState.equipped_skills[slot] == id
			_add_btn(acts, "Yuva %d ✓" % (slot + 1) if here else "Yuva %d" % (slot + 1), not here, Vector2(138, 52), on_action.bind("equip_skill", id, slot), here)
		var s_cost: int = maxi(50, 80 * lvl)
		_add_btn(acts, "Seviye +1 (%d A)" % s_cost, true, Vector2(220, 54), on_action.bind("level_skill", id, -1), lvl >= int(e.get("max_level", 10)) or not GameState.can_afford("gold", s_cost))
	else:
		_add_btn(acts, "Aktif" if equipped else "Kuşan", not equipped, Vector2(220, 58), on_action.bind("equip_" + kind, id, -1), equipped)


static func _add_btn(row: Container, text: String, gold: bool, size: Vector2, cb: Callable, disabled: bool = false) -> void:
	var b := Button.new()
	b.text = text
	b.disabled = disabled
	FortressStyle.button(b, gold, size, 16)
	b.pressed.connect(cb)
	row.add_child(b)


static func _get_entries(kind: String) -> Array[Dictionary]:
	match kind:
		"weapon": return DataDB.get_all_weapons()
		"turret": return DataDB.get_all_turrets()
		"wall": return DataDB.get_all_walls()
		"moat": return DataDB.get_all_moats()
		_: return DataDB.get_all_skills()


static func _resolve_selected(entries: Array[Dictionary], wanted_id: String) -> Dictionary:
	for e in entries:
		if str(e["id"]) == wanted_id:
			return e
	return entries[0] if not entries.is_empty() else {}


static func _is_owned(kind: String, id: String) -> bool:
	match kind:
		"weapon": return GameState.owned_weapons.has(id)
		"turret": return GameState.owned_turrets.has(id)
		"wall": return GameState.owned_walls.has(id)
		"moat": return GameState.owned_moats.has(id)
		_: return GameState.owned_skills.has(id)


static func _is_equipped(kind: String, id: String) -> bool:
	match kind:
		"weapon": return GameState.equipped_weapon == id
		"turret": return GameState.equipped_turrets.has(id)
		"wall": return GameState.equipped_wall == id
		"moat": return GameState.equipped_moat == id
		_: return GameState.equipped_skills.has(id)


static func _icon_path(kind: String, id: String) -> String:
	match kind:
		"weapon": return "res://assets/sprites/weapons/%s.png" % id
		"turret": return "res://assets/sprites/turrets/%s.png" % id
		"skill": return "res://assets/icons/skills/%s.png" % id
		_: return "res://assets/sprites/fortress/%s.png" % id


static func _tile_status(e: Dictionary, kind: String, owned: bool, equipped: bool) -> String:
	if not owned:
		var cur: String = "E" if str(e.get("cost_currency", "gold")) == "gems" else "A"
		return "B.%d • %d %s" % [int(e.get("unlock_stage", 1)), int(e.get("cost_amount", 0)), cur]
	if equipped:
		return "KUŞANILDI"
	if kind == "weapon":
		var st: Dictionary = GameState.owned_weapons[str(e["id"])] as Dictionary
		return "Sv.%d • K%d" % [int(st["level"]), int(st["tier"])]
	return "Sahip"


static func _inspector_stats(e: Dictionary, kind: String, owned: bool) -> String:
	var id: String = str(e["id"])
	if kind == "weapon":
		var st: Dictionary = GameState.owned_weapons.get(id, {"level": 1, "tier": 1}) as Dictionary
		return "Seviye %d/%d  •  Kademe %d/3  •  Hız ×%.2f" % [int(st["level"]), int(e.get("max_level", 50)), int(st["tier"]), float(e.get("fire_rate_mult", 1.0))]
	if kind == "turret":
		return "Atış Aralığı: %.2f sn  •  Hasar Çarpanı: ×%.2f" % [float(e.get("fire_interval", 1.4)), float(e.get("damage_mult", 1.0))]
	if kind == "skill":
		return "Mana: %d  •  Bekleme: %.1f sn" % [int(e.get("mana", 35)), float(e.get("cooldown", 8.0))]
	if not owned:
		return "Açılma Koşulu: Bölüm %d" % int(e.get("unlock_stage", 1))
	return "Kale Savunma Ekipmanı"

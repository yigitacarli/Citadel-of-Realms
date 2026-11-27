extends RefCounted
class_name FortressRelicsView


static func build(parent: Control, selected_id: String, on_select: Callable, on_action: Callable) -> void:
	var root := VBoxContainer.new()
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_theme_constant_override("separation", 12)
	parent.add_child(root)

	# Clean dark forged-iron Material Bag strip (NO squashed panel_sub!)
	var mat_panel := PanelContainer.new()
	FortressStyle.iron_strip(mat_panel, 18.0, 10.0)
	root.add_child(mat_panel)
	var mat_row := HBoxContainer.new()
	mat_row.alignment = BoxContainer.ALIGNMENT_CENTER
	mat_row.add_theme_constant_override("separation", 20)
	mat_panel.add_child(mat_row)
	for m in DataDB.get_all_materials():
		var mid: String = str(m["id"])
		var cnt: int = GameState.get_material_count(mid)
		var chip := HBoxContainer.new()
		chip.add_theme_constant_override("separation", 6)
		chip.tooltip_text = "%s: %s" % [str(m["name"]), str(m.get("desc", ""))]
		var ic := FortressStyle.icon("res://assets/icons/materials/%s.png" % mid, Vector2(34, 34))
		if cnt == 0:
			ic.modulate = Color(0.55, 0.55, 0.62, 0.72)
		chip.add_child(ic)
		var lbl := FortressStyle.label("×%d" % cnt, 16, Color(1.0, 0.90, 0.54) if cnt > 0 else Color(0.58, 0.60, 0.66), false, true)
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		chip.add_child(lbl)
		mat_row.add_child(chip)

	# 4 Active Relic Slots
	var slots_row := HBoxContainer.new()
	slots_row.alignment = BoxContainer.ALIGNMENT_CENTER
	slots_row.add_theme_constant_override("separation", 14)
	root.add_child(slots_row)
	for i in range(4):
		var rid: String = GameState.equipped_relics[i]
		var btn := Button.new()
		if rid.is_empty():
			btn.text = "Tılsım Yuvası %d: Boş" % (i + 1)
			FortressStyle.button(btn, false, Vector2(280, 52), 15)
			btn.disabled = true
		else:
			var rel: Dictionary = DataDB.get_relic(rid)
			var st: int = int((GameState.relics.get(rid, {}) as Dictionary).get("stars", 1))
			btn.text = "%d: %s (%d★) ×" % [i + 1, str(rel.get("name", rid)), st]
			FortressStyle.button(btn, true, Vector2(280, 52), 15)
			btn.pressed.connect(on_action.bind("equip_relic", "", i))
		slots_row.add_child(btn)

	# Master-Detail Split with generous 38/34px frame padding (zero overflow!)
	var relics: Array[Dictionary] = DataDB.get_all_relics()
	var active: Dictionary = _resolve_selected(relics, selected_id)
	var active_id: String = str(active.get("id", ""))

	var split := HBoxContainer.new()
	split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 18)
	root.add_child(split)

	var left_panel := PanelContainer.new()
	left_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	FortressStyle.sub_panel(left_panel, 38.0, 34.0)
	split.add_child(left_panel)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left_panel.add_child(scroll)

	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_left", 6)
	pad.add_theme_constant_override("margin_right", 6)
	pad.add_theme_constant_override("margin_top", 6)
	pad.add_theme_constant_override("margin_bottom", 6)
	scroll.add_child(pad)

	var flow := HFlowContainer.new()
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow.add_theme_constant_override("h_separation", 16)
	flow.add_theme_constant_override("v_separation", 16)
	pad.add_child(flow)

	for r in relics:
		flow.add_child(_make_relic_tile(r, str(r["id"]) == active_id, on_select))

	var inspector := PanelContainer.new()
	inspector.custom_minimum_size = Vector2(520, 0)
	inspector.size_flags_vertical = Control.SIZE_EXPAND_FILL
	FortressStyle.sub_panel(inspector, 36.0, 32.0)
	split.add_child(inspector)
	if not active.is_empty():
		_fill_inspector(inspector, active, on_action)


static func _make_relic_tile(r: Dictionary, selected: bool, on_select: Callable) -> Control:
	var id: String = str(r["id"])
	var state: Dictionary = GameState.relics.get(id, {"stars": 0, "shards": 0}) as Dictionary
	var stars: int = int(state.get("stars", 0))
	var eq: bool = GameState.equipped_relics.has(id)
	var card := FortressStyle.card_frame(str(r.get("rarity", "common")), selected, Vector2(188, 235))
	if selected:
		FortressStyle.attach_glow_pulse(card, Color(1.04, 1.02, 0.98), Color(1.20, 1.15, 1.04), 1.3)

	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 5)
	card.add_child(box)

	var pic := FortressStyle.icon("res://assets/icons/relics/%s.png" % id, Vector2(100, 100))
	if stars == 0:
		pic.modulate = Color(0.45, 0.46, 0.52, 0.78)
	box.add_child(pic)

	var nm := FortressStyle.label(str(r["name"]), 15, Color(1.0, 0.96, 0.86), true, true)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nm.custom_minimum_size = Vector2(142, 36)
	box.add_child(nm)

	var st_txt: String = "Kilitli" if stars == 0 else ("★".repeat(stars) + (" • Takılı" if eq else ""))
	var st := FortressStyle.label(st_txt, 14, Color(0.48, 0.94, 0.62) if eq else (Color(1.0, 0.82, 0.32) if stars > 0 else Color(0.62, 0.64, 0.70)))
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


static func _fill_inspector(host: PanelContainer, r: Dictionary, on_action: Callable) -> void:
	var id: String = str(r["id"])
	var state: Dictionary = GameState.relics.get(id, {"stars": 0, "shards": 0}) as Dictionary
	var stars: int = int(state.get("stars", 0))
	var shards: int = int(state.get("shards", 0))
	var need: int = InventoryService.get_relic_shards_needed(stars)

	var v := VBoxContainer.new()
	v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 12)
	host.add_child(v)

	var ped := PanelContainer.new()
	ped.custom_minimum_size = Vector2(190, 176)
	ped.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	FortressStyle.iron_strip(ped, 12.0, 12.0, FortressStyle.rarity_color(str(r["rarity"])))
	var hero := FortressStyle.icon("res://assets/icons/relics/%s.png" % id, Vector2(148, 148))
	FortressStyle.attach_glow_pulse(hero, Color(0.96, 0.96, 0.96), Color(1.16, 1.12, 1.04), 1.6)
	ped.add_child(hero)
	v.add_child(ped)

	var rar := FortressStyle.label(FortressStyle.rarity_name(str(r["rarity"])), 15, FortressStyle.rarity_color(str(r["rarity"])), false, true)
	rar.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(rar)

	var title := FortressStyle.label(str(r["name"]), 24, Color(1.0, 0.90, 0.56), true, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)

	var star_lbl := FortressStyle.label("Kilitli (Sandık ve Bosslardan Düşer)" if stars == 0 else ("★".repeat(stars) + "☆".repeat(5 - stars) + "  •  Parça: %d / %d" % [shards, need]), 16, Color(1.0, 0.84, 0.34))
	star_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(star_lbl)

	var desc := FortressStyle.label(str(r.get("desc", "")), 15, Color(0.86, 0.88, 0.92), true)
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(desc)

	var val: float = float(r.get("active_value", 0.0)) + float(r.get("active_per_star", 0.0)) * float(maxi(0, stars - 1))
	var shown: String = str(int(round(val * 100.0))) if val < 1.0 else str(snappedf(val, 0.1))
	var eff_box := PanelContainer.new()
	FortressStyle.iron_strip(eff_box, 14.0, 10.0, Color(0.38, 0.72, 0.92, 0.85))
	eff_box.add_child(FortressStyle.label("Aktif Yuva Etkisi: " + str(r.get("active_desc", "")).replace("{val}", shown), 15, Color(0.72, 0.92, 1.0), true))
	v.add_child(eff_box)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(spacer)

	if stars > 0:
		var acts := HFlowContainer.new()
		acts.alignment = FlowContainer.ALIGNMENT_CENTER
		acts.add_theme_constant_override("h_separation", 8)
		acts.add_theme_constant_override("v_separation", 8)
		v.add_child(acts)
		for slot in range(4):
			var here: bool = GameState.equipped_relics[slot] == id
			var b := Button.new()
			b.text = "Yuva %d ✓" % (slot + 1) if here else "Yuva %d" % (slot + 1)
			b.disabled = here
			FortressStyle.button(b, not here, Vector2(104, 48), 14)
			b.pressed.connect(on_action.bind("equip_relic", id, slot))
			acts.add_child(b)
		if need > 0:
			var up := Button.new()
			up.text = "Yıldız Yükselt (%d/%d Parça)" % [shards, need]
			up.disabled = shards < need
			FortressStyle.button(up, true, Vector2(280, 54), 15)
			up.pressed.connect(on_action.bind("upgrade_relic", id, -1))
			acts.add_child(up)


static func _resolve_selected(relics: Array[Dictionary], wanted_id: String) -> Dictionary:
	for r in relics:
		if str(r["id"]) == wanted_id:
			return r
	return relics[0] if not relics.is_empty() else {}

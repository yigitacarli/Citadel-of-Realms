class_name ShopItemGrid
extends PanelContainer

signal item_selected(item_id: String)
signal castle_slot_selected(slot_kind: String, slot_idx: int)
signal spell_slot_selected(slot_idx: int)
signal stat_upgrade_pressed(upgrade_id: String)
signal stat_hold_started(upgrade_id: String)
signal stat_hold_stopped

var _root: VBoxContainer
var _slot_strip: HBoxContainer
var _scroll: ScrollContainer
var _grid: GridContainer


func _ready() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	FortressStyle.sub_panel(self, 28.0, 24.0)

	_root = VBoxContainer.new()
	_root.add_theme_constant_override("separation", 16)
	_root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_root)

	_slot_strip = HBoxContainer.new()
	_slot_strip.alignment = BoxContainer.ALIGNMENT_CENTER
	_slot_strip.add_theme_constant_override("separation", 14)
	_slot_strip.visible = false
	_root.add_child(_slot_strip)

	_scroll = ScrollContainer.new()
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_root.add_child(_scroll)

	_grid = GridContainer.new()
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 18)
	_grid.add_theme_constant_override("v_separation", 18)
	_scroll.add_child(_grid)


func render(
	category: String,
	selected_id: String,
	castle_slot_kind: String,
	castle_slot_idx: int,
	spell_slot_idx: int,
	gs: Node,
	db: Node
) -> void:
	_clear(_slot_strip)
	_clear(_grid)
	_slot_strip.visible = false

	match category:
		"weapon":
			_grid.columns = 3
			_render_items("weapon", db.get_all_weapons(), selected_id, gs, db, func(id: String) -> bool:
				return gs.equipped_weapon == id
			)
		"skill":
			_slot_strip.visible = true
			_render_spell_slots(spell_slot_idx, gs, db)
			_grid.columns = 3
			_render_items("skill", db.get_all_skills(), selected_id, gs, db, func(id: String) -> bool:
				return id in gs.equipped_skills
			)
		"castle":
			_slot_strip.visible = true
			_render_castle_slots(castle_slot_kind, castle_slot_idx, gs, db)
			if castle_slot_kind == "turret":
				_grid.columns = 3
				_render_items("turret", db.get_all_turrets(), selected_id, gs, db, func(id: String) -> bool:
					return castle_slot_idx < gs.equipped_turrets.size() and gs.equipped_turrets[castle_slot_idx] == id
				)
			elif castle_slot_kind == "moat":
				_grid.columns = 3
				_render_items("moat", db.get_all_moats(), selected_id, gs, db, func(id: String) -> bool:
					return gs.equipped_moat == id
				)
			else:
				_grid.columns = 2
				_render_wall_tiers(selected_id, gs, db)
		"upgrade":
			_grid.columns = 4
			_render_stat_upgrades(gs, db)


func _render_spell_slots(active_slot: int, gs: Node, db: Node) -> void:
	var slot_count: int = maxi(1, UnlockService.get_unlocked_spell_slots(gs, db))
	for i in range(slot_count):
		var sid: String = str(gs.equipped_skills[i]) if i < gs.equipped_skills.size() else ""
		var sdef: Dictionary = db.get_skill(sid)
		var label_txt: String = "YUVA %d: %s" % [i + 1, str(sdef.get("name", "Boş"))]
		var btn := Button.new()
		btn.name = "SpellSlotBtn_%d" % i
		btn.text = label_txt
		FortressStyle.button(btn, i == active_slot, Vector2(268, 58), 16)
		btn.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_click", -5.0, 0.04)
			spell_slot_selected.emit(i)
		)
		_slot_strip.add_child(btn)


func _render_castle_slots(active_kind: String, active_idx: int, gs: Node, db: Node) -> void:
	var top_t: Dictionary = db.get_turret(str(gs.equipped_turrets[0]))
	var bot_t: Dictionary = db.get_turret(str(gs.equipped_turrets[1]))
	var moat: Dictionary = db.get_moat(str(gs.equipped_moat))
	var tier: Dictionary = db.get_wall_tier_for_level(gs.get_upgrade_level("wall_hp"))
	var turret_slots: int = UnlockService.get_unlocked_turret_slots(gs, db)
	var pads: Array[Dictionary] = [
		{"kind": "turret", "idx": 0, "text": "Üst Kule\n%s" % str(top_t.get("name", "Kule"))},
	]
	if turret_slots >= 2:
		pads.append({"kind": "turret", "idx": 1, "text": "Alt Kule\n%s" % str(bot_t.get("name", "Kule"))})
	if UnlockService.is_moat_unlocked(gs, db):
		pads.append({"kind": "moat", "idx": 0, "text": "Hendek\n%s" % str(moat.get("name", "Hendek"))})
	pads.append({"kind": "wall", "idx": 0, "text": "Sur (Sv %d)\n%s" % [gs.get_upgrade_level("wall_hp"), str(tier.get("name", "Sur"))]})
	for p in pads:
		var k: String = str(p["kind"])
		var idx: int = int(p["idx"])
		var is_sel: bool = (k == active_kind and (k != "turret" or idx == active_idx))
		var btn := Button.new()
		btn.name = "CastlePad_%s_%d" % [k, idx]
		btn.text = str(p["text"])
		FortressStyle.button(btn, is_sel, Vector2(215, 72), 15)
		btn.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_click", -5.0, 0.04)
			castle_slot_selected.emit(k, idx)
		)
		_slot_strip.add_child(btn)


func _render_items(kind: String, all_items: Array[Dictionary], selected_id: String, gs: Node, db: Node, is_equipped_fn: Callable) -> void:
	var shown_locked: bool = false
	for item in all_items:
		var id: String = str(item["id"])
		var owned_lvl: int = ShopService.get_owned_level(gs, kind, id)
		var unlock_st: int = int(item.get("unlock_stage", 1))
		var stage_locked: bool = owned_lvl <= 0 and gs.highest_unlocked_stage < unlock_st
		if stage_locked:
			if shown_locked:
				continue
			shown_locked = true
		_grid.add_child(_build_item_card(kind, item, owned_lvl, stage_locked, bool(is_equipped_fn.call(id)), id == selected_id, db))


func _build_item_card(kind: String, item: Dictionary, owned_lvl: int, locked: bool, equipped: bool, selected: bool, db: Node) -> PanelContainer:
	var id: String = str(item["id"])
	var rarity: String = str(item.get("rarity", "common"))
	var card := FortressStyle.card_frame(rarity, selected, Vector2(268, 224))
	card.name = "ItemCard_%s" % id
	ShopTierArt.add_item_glow(card, ShopService.get_visual_tier(item, owned_lvl))
	if locked:
		card.modulate = Color(0.62, 0.64, 0.70, 0.90)

	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 6)
	card.add_child(v)

	var icon_box := CenterContainer.new()
	icon_box.add_child(FortressStyle.preview_icon(kind, id, Vector2(86, 86)))
	v.add_child(icon_box)

	var name_lbl := FortressStyle.label(str(item.get("name", id)), 18, Color(0.98, 0.94, 0.84), true, true)
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(name_lbl)

	var status_txt: String = ""
	var status_col: Color = Color(0.84, 0.88, 0.94)
	if owned_lvl > 0:
		status_txt = ("✓ KUŞANILDI  •  Sv %d" % owned_lvl) if equipped else ("Sv %d" % owned_lvl)
		status_col = Color(0.46, 0.96, 0.62) if equipped else Color(1.0, 0.88, 0.48)
	elif locked:
		status_txt = "🔒 Bölüm %d" % int(item.get("unlock_stage", 1))
		status_col = Color(0.76, 0.78, 0.84)
	else:
		var price: Dictionary = db.get_item_price(item)
		var sym: String = "💎" if str(price["currency"]) == "gems" else "🪙"
		status_txt = "%s %s" % [sym, FortressStyle.format_int(int(price["amount"]))]
		status_col = Color(0.56, 0.90, 1.0) if str(price["currency"]) == "gems" else Color(1.0, 0.88, 0.42)

	var st_lbl := FortressStyle.label(status_txt, 16, status_col, false, true)
	st_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(st_lbl)

	var hit := Button.new()
	hit.name = "SelectBtn_%s" % id
	hit.flat = true
	hit.focus_mode = Control.FOCUS_NONE
	hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	hit.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hit.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -5.0, 0.04)
		item_selected.emit(id)
	)
	card.add_child(hit)
	return card


func _render_wall_tiers(selected_id: String, gs: Node, db: Node) -> void:
	var wall_lvl: int = gs.get_upgrade_level("wall_hp")
	var active_tier: Dictionary = db.get_wall_tier_for_level(wall_lvl)
	var active_id: String = str(active_tier.get("id", "stone_wall"))
	for tier in db.get_wall_tiers():
		var tid: String = str(tier["id"])
		var req: int = int(tier.get("min_level", 0))
		var reached: bool = wall_lvl >= req
		var card := FortressStyle.card_frame("epic" if tid == active_id else "common", tid == selected_id, Vector2(360, 230))
		card.name = "WallTierCard_%s" % tid
		if not reached:
			card.modulate = Color(0.65, 0.68, 0.74, 0.90)
		var v := VBoxContainer.new()
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_theme_constant_override("separation", 6)
		card.add_child(v)
		var ic := CenterContainer.new()
		ic.add_child(FortressStyle.preview_icon("wall", tid, Vector2(112, 96)))
		v.add_child(ic)
		var nm := FortressStyle.label(str(tier.get("name", tid)), 19, Color(0.98, 0.94, 0.82), false, true)
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(nm)
		var st_txt: String = "✓ AKTİF KADEME" if tid == active_id else ("Açık (Sur Sv %d)" % req if reached else "🔒 Sur Canı Sv %d" % req)
		var st := FortressStyle.label(st_txt, 15, Color(0.50, 0.96, 0.64) if tid == active_id else Color(0.86, 0.84, 0.78), false, true)
		st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(st)
		var hit := Button.new()
		hit.flat = true
		hit.focus_mode = Control.FOCUS_NONE
		hit.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		hit.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_click", -5.0, 0.04)
			item_selected.emit(tid)
		)
		card.add_child(hit)
		_grid.add_child(card)


func _render_stat_upgrades(gs: Node, db: Node) -> void:
	for upg in db.get_all_upgrades():
		var uid: String = str(upg["id"])
		if not UnlockService.is_upgrade_unlocked(gs, db, uid):
			continue
		var lvl: int = gs.get_upgrade_level(uid)
		var max_lvl: int = int(upg.get("max_level", 100))
		var at_max: bool = lvl >= max_lvl
		var cost: int = ShopService.get_stat_upgrade_cost(gs, db, uid)
		var can_buy: bool = ShopService.can_buy_stat_upgrade(gs, db, uid)
		var base_v: float = float(upg.get("base_value", 0.0))
		var growth_v: float = float(upg.get("value_growth", 1.0))
		var cur_v: float = base_v + growth_v * float(lvl)
		var nxt_v: float = base_v + growth_v * float(lvl + 1)
		var unit: String = str(upg.get("unit", ""))

		var card := FortressStyle.card_frame("rare" if can_buy else "common", false, Vector2(362, 266))
		card.name = "StatCard_%s" % uid
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 8)
		card.add_child(v)

		var nm := FortressStyle.label(str(upg.get("name", uid)), 21, Color(1.0, 0.92, 0.64), false, true)
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(nm)

		var lv_lbl := FortressStyle.label("Seviye %d / %d" % [lvl, max_lvl], 17, Color(0.84, 0.88, 0.94))
		lv_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(lv_lbl)

		var val_str: String = _fmt_val(cur_v) if at_max else ("%s → %s %s" % [_fmt_val(cur_v), _fmt_val(nxt_v), unit])
		var val_lbl := FortressStyle.label(val_str, 19, Color(0.58, 0.96, 0.70), false, true)
		val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(val_lbl)

		var desc := FortressStyle.label(str(upg.get("desc", "")), 16, Color(0.86, 0.84, 0.80), true)
		desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		v.add_child(desc)

		var btn := Button.new()
		btn.name = "UpgradeStatBtn_%s" % uid
		btn.text = "MAKSİMUM ✓" if at_max else ("YÜKSELT  🪙 %s" % FortressStyle.format_int(cost))
		btn.disabled = at_max or not can_buy
		FortressStyle.button(btn, can_buy and not at_max, Vector2(280, 60), 17)
		btn.button_down.connect(func() -> void:
			if not btn.disabled:
				stat_upgrade_pressed.emit(uid)
				stat_hold_started.emit(uid)
		)
		btn.button_up.connect(func() -> void: stat_hold_stopped.emit())
		btn.mouse_exited.connect(func() -> void: stat_hold_stopped.emit())
		v.add_child(btn)
		_grid.add_child(card)

	if not UnlockService.is_unlocked(gs, db, "upgrades_full"):
		var teaser := FortressStyle.card_frame("common", false, Vector2(362, 266))
		teaser.name = "StatTeaserLocked"
		teaser.modulate = Color(0.70, 0.72, 0.78, 0.90)
		var tv := VBoxContainer.new()
		tv.alignment = BoxContainer.ALIGNMENT_CENTER
		tv.add_theme_constant_override("separation", 10)
		teaser.add_child(tv)
		var tl := FortressStyle.label("🔒 Yeni Güçlendirmeler", 21, Color(0.92, 0.86, 0.68), false, true)
		tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tv.add_child(tl)
		var td := FortressStyle.label("Bölüm 4'ü geçince Çoklu Ok, Kritik, Mana ve Altın güçlendirmeleri açılır.", 16, Color(0.84, 0.84, 0.88), true)
		td.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tv.add_child(td)
		_grid.add_child(teaser)


static func _fmt_val(v: float) -> String:
	return str(int(round(v))) if is_equal_approx(v, round(v)) else ("%.2f" % v)


static func _clear(node: Node) -> void:
	for c in node.get_children():
		node.remove_child(c)
		c.queue_free()

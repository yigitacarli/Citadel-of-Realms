class_name ShopDetailPanel
extends PanelContainer

signal buy_requested(category: String, item_id: String)
signal upgrade_requested(category: String, item_id: String)
signal upgrade_hold_started(category: String, item_id: String)
signal upgrade_hold_stopped
signal equip_requested(category: String, item_id: String)
signal wall_upgrade_requested

var _vbox: VBoxContainer
var _gem_confirm_key: String = ""


func _ready() -> void:
	custom_minimum_size = Vector2(500, 0)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	FortressStyle.iron_strip(self, 30.0, 26.0, Color("524538"))

	_vbox = VBoxContainer.new()
	_vbox.add_theme_constant_override("separation", 14)
	_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_vbox)


func reset_confirm() -> void:
	_gem_confirm_key = ""


func render_item(kind: String, item_id: String, is_equipped: bool, slot_label: String, gs: Node, db: Node) -> void:
	_clear()
	var item: Dictionary = ShopService.get_item_def(db, kind, item_id)
	if item.is_empty():
		_vbox.add_child(FortressStyle.label("Bir eşya seç.", 22, Color(0.84, 0.84, 0.84)))
		return

	var key: String = "%s:%s" % [kind, item_id]
	if _gem_confirm_key != key:
		_gem_confirm_key = ""

	var lvl: int = ShopService.get_owned_level(gs, kind, item_id)
	var owned: bool = lvl > 0
	var max_lvl: int = int(item.get("max_level", 100))
	var rarity: String = str(item.get("rarity", "common"))

	var title := FortressStyle.label(str(item.get("name", item_id)), 32, FortressStyle.rarity_color(rarity), true, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_vbox.add_child(title)

	var tier: int = ShopService.get_visual_tier(item, maxi(1, lvl))
	var sub_txt: String = ("Seviye %d / %d  •  Kademe %d" % [lvl, max_lvl, tier]) if owned else ("Kilitli • Bölüm %d" % int(item.get("unlock_stage", 1)) if gs.highest_unlocked_stage < int(item.get("unlock_stage", 1)) else "Satın Alınabilir")
	var sub := FortressStyle.label(sub_txt, 23, Color(0.86, 0.88, 0.94))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_vbox.add_child(sub)

	var icon_wrap := CenterContainer.new()
	var frame := ShopTierArt.item_card(rarity, owned and is_equipped, Vector2(176, 176))
	ShopTierArt.add_item_glow(frame, tier)
	var c_in := CenterContainer.new()
	c_in.add_child(FortressStyle.preview_icon(kind, item_id, Vector2(124, 124)))
	frame.add_child(c_in)
	icon_wrap.add_child(frame)
	_vbox.add_child(icon_wrap)

	var desc_txt: String = str(item.get("special_desc", item.get("desc", "")))
	var desc := FortressStyle.label(desc_txt, 25, Color(0.95, 0.93, 0.88), true)
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_vbox.add_child(desc)

	_add_stats_box(kind, item, maxi(1, lvl), max_lvl)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_vbox.add_child(spacer)

	_add_action_buttons(kind, item, owned, lvl, max_lvl, is_equipped, slot_label, gs, db)


func render_wall_tier(tier_id: String, gs: Node, db: Node) -> void:
	_clear()
	var wall_lvl: int = gs.get_upgrade_level("wall_hp")
	var tier: Dictionary = db.get_wall(tier_id)
	if tier.is_empty():
		return

	var title := FortressStyle.label(str(tier.get("name", "Sur")), 32, Color(1.0, 0.90, 0.56), true, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_vbox.add_child(title)

	var req: int = int(tier.get("min_level", 0))
	var sub := FortressStyle.label("Sur Canı %d  •  Gereken seviye %d" % [wall_lvl, req], 23, Color(0.84, 0.90, 0.96), true)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_vbox.add_child(sub)

	var ic := CenterContainer.new()
	var frame := ShopTierArt.item_card("epic" if wall_lvl >= req else "common", wall_lvl >= req, Vector2(160, 152))
	var c_in := CenterContainer.new()
	c_in.add_child(FortressStyle.preview_icon("wall", tier_id, Vector2(114, 96)))
	frame.add_child(c_in)
	ic.add_child(frame)
	_vbox.add_child(ic)

	var desc := FortressStyle.label(str(tier.get("desc", "")), 25, Color(0.95, 0.93, 0.88), true)
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_vbox.add_child(desc)

	var strip := PanelContainer.new()
	FortressStyle.iron_strip(strip, 16.0, 12.0)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 6)
	strip.add_child(sv)
	sv.add_child(FortressStyle.label("Can Çarpanı: ×%.2f" % float(tier.get("hp_mult", 1.0)), 22, Color(0.62, 0.96, 0.72), true))
	sv.add_child(FortressStyle.label("Zırh: +%d   •   Yansıtma: %%%d" % [int(tier.get("armor_flat", 0)), int(round(float(tier.get("reflect", 0.0)) * 100.0))], 22, Color(0.92, 0.88, 0.76), true))
	sv.add_child(FortressStyle.label("Mana: +%.1f/sn   •   Kalkan: %%%d" % [float(tier.get("mana_regen", 0.0)), int(round(float(tier.get("wave_shield", 0.0)) * 100.0))], 22, Color(0.62, 0.88, 1.0), true))
	_vbox.add_child(strip)

	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_vbox.add_child(sp)

	var cost: int = ShopService.get_stat_upgrade_cost(gs, db, "wall_hp")
	var can_upg: bool = ShopService.can_buy_stat_upgrade(gs, db, "wall_hp")
	var btn := Button.new()
	btn.name = "WallUpgradeShortcutButton"
	btn.text = "SUR CANI YÜKSELT\n🪙 %s" % FortressStyle.format_int(cost)
	btn.disabled = not can_upg
	FortressStyle.touch_button(btn, can_upg, 0.0, 25)
	btn.pressed.connect(func() -> void: wall_upgrade_requested.emit())
	_vbox.add_child(btn)


func _add_stats_box(kind: String, item: Dictionary, lvl: int, max_lvl: int) -> void:
	var strip := PanelContainer.new()
	FortressStyle.iron_strip(strip, 16.0, 12.0)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 6)
	strip.add_child(sv)

	var elem: String = FortressStyle.element_name(str(item.get("element", "none")))
	sv.add_child(FortressStyle.label("Element: %s" % elem, 18, Color(0.76, 0.90, 1.0)))

	var at_max: bool = lvl >= max_lvl
	match kind:
		"weapon":
			var cur_d: float = float(item.get("base_dmg_bonus", 0.0)) + float(item.get("dmg_per_level", 2.5)) * float(lvl - 1)
			var nxt_d: float = cur_d + float(item.get("dmg_per_level", 2.5))
			sv.add_child(FortressStyle.label("Bonus Hasar: +%d" % int(round(cur_d)) if at_max else "Bonus Hasar: +%d → +%d" % [int(round(cur_d)), int(round(nxt_d))], 19, Color(0.58, 0.96, 0.70), false, true))
			sv.add_child(FortressStyle.label("Atış Hızı: ×%.2f   •   Kritik: +%%%d" % [float(item.get("fire_rate_mult", 1.0)), int(round(float(item.get("crit_bonus", 0.0)) * 100.0))], 18, Color(0.94, 0.90, 0.78)))
		"turret":
			var cur_m: float = float(item.get("damage_mult", 1.0)) * (1.0 + 0.10 * float(lvl - 1))
			var nxt_m: float = float(item.get("damage_mult", 1.0)) * (1.0 + 0.10 * float(lvl))
			sv.add_child(FortressStyle.label("Güç Çarpanı: ×%.2f" % cur_m if at_max else "Güç Çarpanı: ×%.2f → ×%.2f" % [cur_m, nxt_m], 19, Color(0.58, 0.96, 0.70), false, true))
			sv.add_child(FortressStyle.label("Atış Aralığı: %.2f sn" % float(item.get("fire_interval", 1.3)), 18, Color(0.94, 0.90, 0.78)))
		"skill":
			var params: Dictionary = item.get("params", {}) as Dictionary
			var base_dmg: float = float(params.get("damage", 40.0))
			var cur_sd: int = int(round(base_dmg * (1.0 + 0.12 * float(lvl - 1))))
			var nxt_sd: int = int(round(base_dmg * (1.0 + 0.12 * float(lvl))))
			sv.add_child(FortressStyle.label("Hasar: %d" % cur_sd if at_max else "Hasar: %d → %d" % [cur_sd, nxt_sd], 19, Color(0.58, 0.96, 0.70), false, true))
			sv.add_child(FortressStyle.label("Mana: %d   •   Soğuma: %.1f sn" % [int(item.get("mana", 30)), float(item.get("cooldown", 8.0))], 18, Color(0.94, 0.90, 0.78)))
		"moat":
			var base_dps: float = float(item.get("base_dps", 12.0)) * float(item.get("dps_mult", 1.0))
			var cur_dps: int = int(round(base_dps * (1.0 + 0.10 * float(lvl - 1))))
			var nxt_dps: int = int(round(base_dps * (1.0 + 0.10 * float(lvl))))
			sv.add_child(FortressStyle.label("Saniye Hasarı: %d" % cur_dps if at_max else "Saniye Hasarı: %d → %d" % [cur_dps, nxt_dps], 19, Color(0.58, 0.96, 0.70), false, true))
			sv.add_child(FortressStyle.label("Yavaşlatma: %%%d" % int(round(float(item.get("slow_ratio", 0.35)) * 100.0)), 18, Color(0.94, 0.90, 0.78)))
	_vbox.add_child(strip)


func _add_action_buttons(kind: String, item: Dictionary, owned: bool, lvl: int, max_lvl: int, is_equipped: bool, slot_label: String, gs: Node, db: Node) -> void:
	var id: String = str(item["id"])
	if not owned:
		var req_st: int = int(item.get("unlock_stage", 1))
		var price: Dictionary = db.get_item_price(item)
		var cur: String = str(price["currency"])
		var amt: int = int(price["amount"])
		var buy_btn := Button.new()
		buy_btn.name = "DetailBuyButton"
		if gs.highest_unlocked_stage < req_st:
			buy_btn.text = "🔒 Bölüm %d'te Açılır" % req_st
			buy_btn.disabled = true
			FortressStyle.touch_button(buy_btn, false, 0.0, 25)
		else:
			var key: String = "%s:%s" % [kind, id]
			var sym: String = "💎" if cur == "gems" else "🪙"
			var can_buy: bool = ShopService.can_buy_item(gs, db, kind, id)
			buy_btn.text = ("EMİN MİSİN?  %s %s" % [sym, FortressStyle.format_int(amt)]) if (_gem_confirm_key == key) else ("SATIN AL  %s %s" % [sym, FortressStyle.format_int(amt)])
			buy_btn.disabled = not can_buy
			FortressStyle.touch_button(buy_btn, can_buy, 0.0, 25)
			buy_btn.pressed.connect(func() -> void:
				if cur == "gems" and _gem_confirm_key != key:
					_gem_confirm_key = key
					buy_btn.text = "EMİN MİSİN?  💎 %s" % FortressStyle.format_int(amt)
					AudioManager.play_sfx("ui_click", -4.0, 0.04)
					return
				_gem_confirm_key = ""
				buy_requested.emit(kind, id)
			)
		_vbox.add_child(buy_btn)
		return

	var at_max: bool = lvl >= max_lvl
	var upg_cost: int = ShopService.get_item_upgrade_cost(db, kind, id, lvl)
	var can_upg: bool = ShopService.can_upgrade_item(gs, db, kind, id)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 12)
	_vbox.add_child(actions)
	var upg_btn := Button.new()
	upg_btn.name = "DetailUpgradeButton"
	upg_btn.text = "MAKSİMUM\nSEVİYE ✓" if at_max else ("YÜKSELT\n🪙 %s" % FortressStyle.format_int(upg_cost))
	upg_btn.disabled = at_max or not can_upg
	upg_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	FortressStyle.touch_button(upg_btn, can_upg and not at_max, 0.0, 23)
	upg_btn.button_down.connect(func() -> void:
		if not upg_btn.disabled:
			upgrade_requested.emit(kind, id)
			upgrade_hold_started.emit(kind, id)
	)
	upg_btn.button_up.connect(func() -> void: upgrade_hold_stopped.emit())
	upg_btn.mouse_exited.connect(func() -> void: upgrade_hold_stopped.emit())
	actions.add_child(upg_btn)

	var eq_btn := Button.new()
	eq_btn.name = "DetailEquipButton"
	eq_btn.text = "✓ KUŞANILDI" if is_equipped else ("KUŞAN\n%s" % slot_label if not slot_label.is_empty() else "KUŞAN")
	eq_btn.disabled = is_equipped
	eq_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	FortressStyle.touch_button(eq_btn, not is_equipped, 0.0, 23)
	eq_btn.pressed.connect(func() -> void: equip_requested.emit(kind, id))
	actions.add_child(eq_btn)


func _clear() -> void:
	for c in _vbox.get_children():
		_vbox.remove_child(c)
		c.queue_free()

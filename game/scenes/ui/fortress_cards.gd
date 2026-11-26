extends RefCounted

static func _row(entry: Dictionary, path: String) -> Array:
	var panel := FortressStyle.card(str(entry.get("rarity", "common")))
	panel.custom_minimum_size = Vector2(475, 520)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 5)
	panel.add_child(column)
	var pic := FortressStyle.icon(path, Vector2(245, 245))
	column.add_child(pic)
	var info := VBoxContainer.new()
	info.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(info)
	info.add_child(FortressStyle.label(str(entry.get("name", entry.get("id", ""))), 23))
	var desc := FortressStyle.label(str(entry.get("desc", "")), 17)
	desc.clip_text = false
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size.x = 390
	info.add_child(desc)
	var actions := HFlowContainer.new()
	actions.custom_minimum_size.y = 70
	actions.add_theme_constant_override("h_separation", 4)
	actions.add_theme_constant_override("v_separation", 4)
	column.add_child(actions)
	return [panel, actions, info, pic]

static func _button(row: Container, text: String, action: Callable, gold: bool = false) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size.x = 130
	FortressStyle.button(b, gold)
	b.pressed.connect(action)
	row.add_child(b)
	return b

static func equipment(e: Dictionary, kind: String, callback: Callable) -> PanelContainer:
	var id: String = str(e.id)
	var dir: String = "sprites/weapons" if kind == "weapon" else ("sprites/turrets" if kind == "turret" else ("icons/skills" if kind == "skill" else "sprites/fortress"))
	var parts: Array = _row(e, "res://assets/%s/%s.png" % [dir, id])
	var panel: PanelContainer = parts[0]
	var row: Container = parts[1]
	var info: VBoxContainer = parts[2]
	var description: Label = info.get_child(1) as Label
	description.visible = false
	_button(row, "Detay", func() -> void: description.visible = not description.visible)
	var owned: bool = false
	match kind:
		"weapon": owned = GameState.owned_weapons.has(id)
		"turret": owned = GameState.owned_turrets.has(id)
		"wall": owned = GameState.owned_walls.has(id)
		"moat": owned = GameState.owned_moats.has(id)
		"skill": owned = GameState.owned_skills.has(id)
	if not owned:
		info.add_child(FortressStyle.label("Bölüm %d • %d %s" % [int(e.get("unlock_stage", 1)), int(e.get("cost_amount", 0)), _currency(str(e.get("cost_currency", "gold")))], 17))
		_button(row, "Aç", callback.bind("unlock_" + kind, id, -1), true)
		return panel
	if kind == "weapon":
		var state: Dictionary = GameState.owned_weapons[id]
		var level: int = int(state.get("level", 1))
		var tier: int = int(state.get("tier", 1))
		info.add_child(FortressStyle.label("Seviye %d • Kademe %d%s" % [level, tier, " • Kuşanıldı" if GameState.equipped_weapon == id else ""], 17))
		var req: Dictionary = InventoryService.get_weapon_evolve_req(e, tier)
		if not req.is_empty():
			var mat: Dictionary = DataDB.get_material(str(req.material_id))
			info.add_child(FortressStyle.label("Evrim: Sv.%d, %d %s, %d rün, %d altın" % [int(req.req_level), int(req.material_count), str(mat.get("name", req.material_id)), int(req.rune_count), int(req.gold)], 16))
		_button(row, "Kuşan", callback.bind("equip_weapon", id, -1))
		_button(row, "Seviye +\n%d Altın" % InventoryService.get_weapon_level_cost(e, level), callback.bind("level_weapon", id, -1))
		if not req.is_empty(): _button(row, "Evrimleştir", callback.bind("evolve_weapon", id, -1), true)
	elif kind == "turret" or kind == "skill":
		var equipped: Array = GameState.equipped_turrets if kind == "turret" else GameState.equipped_skills
		var level: int = int((GameState.owned_turrets[id] as Dictionary).get("level", 1)) if kind == "turret" else int(GameState.owned_skills[id])
		var slots: Array[String] = []
		for i in range(equipped.size()):
			if equipped[i] == id: slots.append(str(i + 1))
		info.add_child(FortressStyle.label("Seviye %d%s" % [level, " • Yuva: " + ", ".join(slots) if not slots.is_empty() else ""], 16))
		for i in range(2 if kind == "turret" else 3):
			_button(row, "Yuva %d" % (i + 1), callback.bind("equip_" + kind, id, i))
		var cost: int = InventoryService.get_turret_level_cost(e, level) if kind == "turret" else maxi(50, 80 * level)
		_button(row, "Seviye +\n%d Altın" % cost, callback.bind("level_" + kind, id, -1), true)
	else:
		var equipped_id: String = GameState.equipped_wall if kind == "wall" else GameState.equipped_moat
		info.add_child(FortressStyle.label("Kuşanıldı" if equipped_id == id else "Sahip", 17))
		_button(row, "Kuşan", callback.bind("equip_" + kind, id, -1), true)
	return panel

static func research(e: Dictionary, callback: Callable) -> PanelContainer:
	var icon_path: String = "res://assets/sprites/weapons/hunter_bow.png"
	match str(e.get("category", "")):
		"wall": icon_path = "res://assets/sprites/fortress/stone_wall.png"
		"magic": icon_path = "res://assets/icons/skills/lightning_strike.png"
	var parts: Array = _row(e, icon_path)
	var level: int = GameState.get_upgrade_level(str(e.id))
	var max_level: int = int(e.get("max_level", 10))
	var cost: int = DataDB.get_upgrade_cost(e, level)
	var current: float = float(e.get("base_value", 0)) + float(e.get("value_growth", 0)) * level
	(parts[2] as VBoxContainer).add_child(FortressStyle.label("Seviye %d / %d • Değer: %.1f %s" % [level, max_level, current, str(e.get("unit", ""))], 17))
	var b: Button = _button(parts[1], "Maksimum" if level >= max_level else "%d %s" % [cost, _currency(str(e.get("currency", "gold")))], callback.bind("research", str(e.id), -1), true)
	b.disabled = level >= max_level
	return parts[0]

static func material(e: Dictionary) -> PanelContainer:
	var panel := FortressStyle.card("common")
	panel.custom_minimum_size = Vector2(230, 170)
	var col := VBoxContainer.new()
	panel.add_child(col)
	col.add_child(FortressStyle.icon("res://assets/icons/materials/%s.png" % str(e.id), Vector2(72, 72)))
	var l := FortressStyle.label("%s ×%d" % [str(e.get("name", e.id)), GameState.get_material_count(str(e.id))], 16)
	l.clip_text = false
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 190
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(l)
	return panel

static func relic(e: Dictionary, callback: Callable) -> PanelContainer:
	var id: String = str(e.id)
	var parts: Array = _row(e, "res://assets/icons/relics/%s.png" % id)
	var state: Dictionary = GameState.relics.get(id, {})
	var stars: int = int(state.get("stars", 0))
	var shards: int = int(state.get("shards", 0))
	(parts[2] as VBoxContainer).add_child(FortressStyle.label("Yıldız: %d / 5 • Parça: %d • %s" % [stars, shards, str(e.get("active_desc", "")).replace("{val}", str(int(round((float(e.get("active_value", 0.0)) + float(e.get("active_per_star", 0.0)) * maxi(0, stars - 1)) * 100.0))))], 16))
	if stars > 0:
		for i in range(4): _button(parts[1], "%d" % (i + 1), callback.bind("equip_relic", id, i))
		_button(parts[1], "Yıldız +\n%d parça" % InventoryService.get_relic_shards_needed(stars), callback.bind("upgrade_relic", id, -1), true)
	return parts[0]

static func chest(e: Dictionary, callback: Callable) -> PanelContainer:
	var id: String = str(e.id)
	var parts: Array = _row(e, "res://assets/icons/chests/%s.png" % id)
	var pic: TextureRect = parts[3]
	_button(parts[1], "%d %s ile aç" % [int(e.get("cost_amount", 0)), _currency(str(e.get("cost_currency", "gold")))], callback.bind(id, false, pic), true)
	if int(e.get("alt_material_amount", 0)) > 0:
		_button(parts[1], "Anahtarla aç", callback.bind(id, true, pic))
	return parts[0]

static func market(e: Dictionary, callback: Callable) -> PanelContainer:
	var parts: Array = _row(e, "res://assets/icons/materials/%s.png" % str(e.get("material_id", "")))
	_button(parts[1], "%d %s" % [int(e.get("cost_amount", 0)), _currency(str(e.get("cost_currency", "gold")))], callback.bind("market", str(e.id), -1), true)
	return parts[0]

static func _currency(id: String) -> String:
	return "Elmas" if id == "gems" else "Altın"

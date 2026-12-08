class_name StageCardPopup
extends CanvasLayer

signal battle_requested(stage_id: int)
signal shop_requested
signal closed

const PERSONALITY_BADGES: Dictionary = {
	"barrier": "🛡 Boss: Bariyer (Büyüyle Kır)",
	"dasher": "⚡ Boss: Atılgan (Buz/Rüzgâr)",
	"summoner": "☠ Boss: Çağırıcı (Alan Büyüsü)",
	"barrage": "💣 Boss: Topçu (Salvo Kes)",
}

var active_stage_id: int = 1
var _title_lbl: Label
var _badges_lbl: Label
var _hint_lbl: Label
var _stars_lbl: Label
var _enemies_row: HBoxContainer
var _threat_tags_lbl: Label
var _reward_lbl: Label
var _start_btn: Button


func _ready() -> void:
	layer = 25
	visible = false
	_build_ui()


func open_stage(stage_id: int) -> void:
	active_stage_id = maxi(1, stage_id)
	var st: Dictionary = DataDB.get_stage(active_stage_id)
	var realm_name: String = str(st.get("world_name", "Karanlık Orman"))
	var cycle: int = int(st.get("cycle", 1))
	var cycle_name: String = str(st.get("cycle_name", "Gündüz"))
	var role_name: String = str(st.get("role_name", "Karışım"))

	var st_title: String = str(st.get("stage_title", ""))
	if not st_title.is_empty():
		_title_lbl.text = "BÖLÜM %d — %s" % [active_stage_id, st_title.to_upper()]
	else:
		_title_lbl.text = "BÖLÜM %d  •  %s" % [active_stage_id, realm_name.to_upper()]
	var tags: PackedStringArray = [realm_name, role_name] if not st_title.is_empty() else [role_name]
	if bool(st.get("is_siege", false)):
		tags = PackedStringArray(["KALE KUŞATMASI"])
	elif bool(st.get("is_big_boss", false)):
		tags = PackedStringArray(["BÜYÜK BOSS"])
	if cycle > 1:
		tags.append("Döngü %d (%s)" % [cycle, cycle_name])
	_badges_lbl.text = "  •  ".join(tags)
	var rules: Array = st.get("cycle_rules", []) as Array
	if cycle >= StageGenerator.HIGH_CYCLE_START and not rules.is_empty():
		_badges_lbl.text += "\n" + CampaignArt.cycle_rule_text(rules)
	var hint_txt: String = str(st.get("tactical_hint", ""))
	_hint_lbl.text = hint_txt
	_hint_lbl.visible = not hint_txt.is_empty()

	var stars: int = GameState.get_stage_stars(active_stage_id)
	var star_str: String = ""
	for i in range(3):
		star_str += "★ " if i < stars else "☆ "
	_stars_lbl.text = star_str.strip_edges()

	_populate_enemy_preview(st)
	_populate_reward_preview(active_stage_id, st)
	visible = true


func close() -> void:
	visible = false
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event is InputEventKey:
		var k: InputEventKey = event as InputEventKey
		if k.pressed and k.keycode == KEY_ESCAPE:
			close()
			get_viewport().set_input_as_handled()


func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.06, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)

	var panel := PanelContainer.new()
	panel.name = "StageCardPanel"
	panel.custom_minimum_size = Vector2(990, 0)
	FortressStyle.iron_strip(panel, 40.0, 34.0, Color("78604a"))
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	panel.add_child(vbox)

	_title_lbl = FortressStyle.label("BÖLÜM 1", 43, Color(1.0, 0.90, 0.56), true, true)
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(_title_lbl)

	_badges_lbl = FortressStyle.label("", 25, Color(0.76, 0.88, 1.0), true)
	_badges_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(_badges_lbl)

	_hint_lbl = FortressStyle.label("", 22, Color(0.92, 0.88, 0.78), true)
	_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_lbl.visible = false
	vbox.add_child(_hint_lbl)

	_stars_lbl = FortressStyle.label("☆ ☆ ☆", 36, Color(1.0, 0.84, 0.28), false, true)
	_stars_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(_stars_lbl)

	var enemy_box := PanelContainer.new()
	FortressStyle.iron_strip(enemy_box, 18.0, 14.0)
	var ev := VBoxContainer.new()
	ev.add_theme_constant_override("separation", 10)
	enemy_box.add_child(ev)
	var eh := FortressStyle.label("TEHDİTLER", 23, Color(0.92, 0.84, 0.64), false, true)
	eh.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ev.add_child(eh)
	_enemies_row = HBoxContainer.new()
	_enemies_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_enemies_row.add_theme_constant_override("separation", 14)
	ev.add_child(_enemies_row)
	_threat_tags_lbl = FortressStyle.label("", 20, Color(1.0, 0.84, 0.46), true)
	_threat_tags_lbl.name = "ThreatTagsLabel"
	_threat_tags_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_threat_tags_lbl.visible = false
	ev.add_child(_threat_tags_lbl)
	vbox.add_child(enemy_box)

	_reward_lbl = FortressStyle.label("", 27, Color(0.96, 0.92, 0.78), true)
	_reward_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(_reward_lbl)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 16)
	vbox.add_child(btn_row)

	var close_btn := Button.new()
	close_btn.name = "ClosePopupButton"
	close_btn.text = "← Geri"
	FortressStyle.touch_button(close_btn, false, 192.0, 27)
	close_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -4.0, 0.04)
		close()
	)
	btn_row.add_child(close_btn)

	var shop_btn := Button.new()
	shop_btn.name = "GoShopButton"
	shop_btn.text = "Mağaza"
	FortressStyle.touch_button(shop_btn, false, 218.0, 27)
	shop_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -3.0, 0.04)
		close()
		shop_requested.emit()
	)
	btn_row.add_child(shop_btn)

	_start_btn = Button.new()
	_start_btn.name = "StartBattleButton"
	_start_btn.text = "SAVAŞ! ▶"
	FortressStyle.touch_button(_start_btn, true, 294.0, 31)
	_start_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -3.0, 0.04)
		var sid: int = active_stage_id
		close()
		battle_requested.emit(sid)
	)
	btn_row.add_child(_start_btn)


func _populate_enemy_preview(st: Dictionary) -> void:
	for c in _enemies_row.get_children():
		_enemies_row.remove_child(c)
		c.queue_free()

	var seen: Array[String] = []
	var boss_id: Variant = st.get("boss", null)
	if boss_id != null and not str(boss_id).is_empty():
		seen.append(str(boss_id))
	for w in (st.get("waves", []) as Array):
		for sp in ((w as Dictionary).get("timed_spawns", []) as Array):
			var eid: String = str((sp as Dictionary).get("enemy", ""))
			if not eid.is_empty() and not (eid in seen):
				seen.append(eid)
			if seen.size() >= 3:
				break
		if seen.size() >= 3:
			break

	for eid in seen:
		var edef: Dictionary = DataDB.get_enemy(eid)
		var chip := PanelContainer.new()
		var is_b: bool = eid.begins_with("boss_")
		FortressStyle.iron_strip(chip, 14.0, 8.0, Color(0.95, 0.36, 0.28, 0.95) if is_b else Color(0.56, 0.48, 0.32, 0.85))
		var lbl := FortressStyle.label(("☠ " if is_b else "• ") + str(edef.get("name", eid)), 22, Color(1.0, 0.72, 0.52) if is_b else Color(0.94, 0.92, 0.86))
		chip.add_child(lbl)
		_enemies_row.add_child(chip)

	_populate_threat_badges(st)


func _populate_threat_badges(st: Dictionary) -> void:
	if _threat_tags_lbl == null:
		return
	var tags: PackedStringArray = []
	var bcfg: Dictionary = st.get("boss_config", {}) as Dictionary if st.get("boss_config") is Dictionary else {}
	var pers: String = str(bcfg.get("personality", ""))
	if not pers.is_empty() and PERSONALITY_BADGES.has(pers):
		tags.append(str(PERSONALITY_BADGES[pers]))
	if st.get("escort_boss", null) != null and not str(st.get("escort_boss", "")).is_empty():
		tags.append("⚔ Çift Boss")

	var has_siege: bool = bool(st.get("is_siege", false))
	var has_hopper: bool = false
	var has_seed: bool = false
	var has_elite: bool = false
	for w in (st.get("waves", []) as Array):
		for sp in ((w as Dictionary).get("timed_spawns", []) as Array):
			var d: Dictionary = sp as Dictionary
			if bool(d.get("is_siege_engine", false)):
				has_siege = true
			if bool(d.get("elite", false)):
				has_elite = true
			var arch: String = str(d.get("archetype", ""))
			if arch == "hopper":
				has_hopper = true
			elif arch == "seed_turret":
				has_seed = true
	if has_siege:
		tags.append("⚙ Mancınık")
	if has_hopper:
		tags.append("⤴ Zıplayan")
	if has_seed:
		tags.append("◉ Kule-Tohum")
	if has_elite:
		tags.append("★ Elit")

	_threat_tags_lbl.text = "   •   ".join(tags)
	_threat_tags_lbl.visible = not tags.is_empty()


func _populate_reward_preview(stage_id: int, _st: Dictionary) -> void:
	var rew: Dictionary = RewardService.compute_stage_reward(GameState, DataDB, stage_id, 3, 0, true)
	var parts: PackedStringArray = ["🪙 %s Altın%s" % [FortressStyle.format_int(int(rew["stage_gold"])), "" if bool(rew["is_first_clear"]) else " (Tekrar)"]]
	if int(rew["gems"]) > 0:
		parts.append("💎 +%d Elmas" % int(rew["gems"]))
	var tid: String = str(rew.get("trophy_id", ""))
	if not tid.is_empty():
		var tdef: Dictionary = DataDB.get_trophy(tid)
		parts.append("🏆 %s" % str(tdef.get("name", tid)))
	_reward_lbl.text = "Ödül:  " + "   •   ".join(parts)

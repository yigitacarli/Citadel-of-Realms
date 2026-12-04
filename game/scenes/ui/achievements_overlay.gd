class_name AchievementsOverlay
extends CanvasLayer

signal closed
signal start_endless_requested

const AchievementSvc = preload("res://scripts/achievement_service.gd")

var _tab_index: int = 0
var _tab_ach_btn: Button = null
var _tab_endless_btn: Button = null
var _content_box: VBoxContainer = null
var _summary_label: Label = null


func _ready() -> void:
	layer = 30
	_build_ui()
	_refresh()


func open_tab(tab_idx: int = 0) -> void:
	_tab_index = clampi(tab_idx, 0, 1)
	visible = true
	_refresh()


func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)

	var dimmer := ColorRect.new()
	dimmer.color = Color(0.02, 0.02, 0.04, 0.78)
	dimmer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(dimmer)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(1140, 780)
	_style_panel(panel, Color(0.11, 0.09, 0.08, 0.98), Color(0.68, 0.54, 0.28), 3, 24.0)
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	panel.add_child(vbox)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	vbox.add_child(header)

	_tab_ach_btn = Button.new()
	_tab_ach_btn.text = "Başarımlar & Görevler"
	FortressStyle.button(_tab_ach_btn, true, Vector2(310, 56), 20)
	_tab_ach_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -4.0, 0.04)
		_tab_index = 0
		_refresh()
	)
	header.add_child(_tab_ach_btn)

	_tab_endless_btn = Button.new()
	_tab_endless_btn.text = "Sonsuz Mod Rekorları"
	FortressStyle.button(_tab_endless_btn, false, Vector2(310, 56), 20)
	_tab_endless_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -4.0, 0.04)
		_tab_index = 1
		_refresh()
	)
	header.add_child(_tab_endless_btn)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)

	var close_btn := Button.new()
	close_btn.text = "Kapat"
	FortressStyle.button(close_btn, false, Vector2(150, 56), 19)
	close_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -4.0, 0.04)
		visible = false
		closed.emit()
	)
	header.add_child(close_btn)

	_summary_label = Label.new()
	_summary_label.add_theme_font_size_override("font_size", 18)
	_summary_label.add_theme_color_override("font_color", Color(0.95, 0.87, 0.66))
	vbox.add_child(_summary_label)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)

	_content_box = VBoxContainer.new()
	_content_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_box.add_theme_constant_override("separation", 10)
	scroll.add_child(_content_box)


func _refresh() -> void:
	if _content_box == null:
		return
	for child in _content_box.get_children():
		_content_box.remove_child(child)
		child.queue_free()
	FortressStyle.button(_tab_ach_btn, _tab_index == 0, Vector2(310, 56), 20)
	FortressStyle.button(_tab_endless_btn, _tab_index == 1, Vector2(310, 56), 20)
	if _tab_index == 0:
		_build_achievements_tab()
	else:
		_build_endless_tab()


func _build_achievements_tab() -> void:
	_build_trophy_shelf()
	var all_ach: Array[Dictionary] = DataDB.get_all_achievements()
	var claimed_count: int = 0
	var claimable_count: int = 0
	for a in all_ach:
		if AchievementSvc.is_claimed(GameState, str(a.get("id", ""))):
			claimed_count += 1
		elif AchievementSvc.can_claim(GameState, a):
			claimable_count += 1
	_summary_label.text = "Tamamlanan: %d / %d   •   Alınabilir Ödül: %d" % [claimed_count, all_ach.size(), claimable_count]

	# Sort: claimable first, then in-progress, then claimed
	all_ach.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var pa: int = 0 if AchievementSvc.can_claim(GameState, a) else (2 if AchievementSvc.is_claimed(GameState, str(a.get("id", ""))) else 1)
		var pb: int = 0 if AchievementSvc.can_claim(GameState, b) else (2 if AchievementSvc.is_claimed(GameState, str(b.get("id", ""))) else 1)
		return pa < pb
	)

	for ach in all_ach:
		_content_box.add_child(_make_achievement_row(ach))


func _build_trophy_shelf() -> void:
	var trophies: Array[Dictionary] = DataDB.get_all_trophies()
	if trophies.is_empty():
		return
	var shelf := PanelContainer.new()
	shelf.name = "TrophyShelf"
	_style_panel(shelf, Color(0.14, 0.11, 0.08, 0.96), Color(0.76, 0.60, 0.28), 2, 12.0)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	shelf.add_child(vbox)
	vbox.add_child(FortressStyle.label("BOSS KUPALARI (%d / %d) — Kalıcı Pasif Bonuslar" % [GameState.trophies.size(), trophies.size()], 18, Color(1.0, 0.88, 0.46), false, true))
	var grid := HBoxContainer.new()
	grid.add_theme_constant_override("separation", 10)
	grid.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(grid)
	for t in trophies:
		var tid: String = str(t["id"])
		var owned: bool = tid in GameState.trophies
		var slot := PanelContainer.new()
		slot.custom_minimum_size = Vector2(118, 92)
		slot.tooltip_text = "%s\n%s" % [str(t.get("name", tid)), str(t.get("desc", ""))]
		_style_panel(slot, Color(0.18, 0.14, 0.09, 0.96) if owned else Color(0.08, 0.08, 0.10, 0.80), Color(0.95, 0.78, 0.30) if owned else Color(0.32, 0.32, 0.36), 2, 6.0)
		var sv := VBoxContainer.new()
		sv.alignment = BoxContainer.ALIGNMENT_CENTER
		sv.add_theme_constant_override("separation", 2)
		slot.add_child(sv)
		var ic := FortressStyle.icon(str(t.get("icon", "")), Vector2(46, 46))
		if not owned:
			ic.modulate = Color(0.25, 0.25, 0.30, 0.55)
		var ic_c := CenterContainer.new()
		ic_c.add_child(ic)
		sv.add_child(ic_c)
		var nm := Label.new()
		nm.text = str(t.get("name", tid)).split(" ")[0] if owned else "???"
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm.add_theme_font_size_override("font_size", 13)
		nm.add_theme_color_override("font_color", Color(1.0, 0.90, 0.56) if owned else Color(0.55, 0.56, 0.60))
		sv.add_child(nm)
		grid.add_child(slot)
	_content_box.add_child(shelf)


func _make_achievement_row(ach: Dictionary) -> PanelContainer:
	var ach_id: String = str(ach.get("id", ""))
	var target: int = maxi(1, int(ach.get("target", 1)))
	var current: int = mini(target, AchievementSvc.get_stat_value(GameState, str(ach.get("stat", ""))))
	var claimed: bool = AchievementSvc.is_claimed(GameState, ach_id)
	var claimable: bool = AchievementSvc.can_claim(GameState, ach)

	var card := PanelContainer.new()
	var border_col: Color = Color(0.95, 0.78, 0.30) if claimable else (Color(0.32, 0.56, 0.36) if claimed else Color(0.40, 0.34, 0.28))
	_style_panel(card, Color(0.16, 0.13, 0.11, 0.94), border_col, 2, 14.0)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	card.add_child(row)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 4)
	row.add_child(info)

	var title := Label.new()
	title.text = str(ach.get("title", ach_id))
	title.add_theme_font_size_override("font_size", 21)
	title.add_theme_color_override("font_color", Color(0.98, 0.90, 0.68))
	info.add_child(title)

	var desc := Label.new()
	desc.text = "%s  (%d / %d)" % [str(ach.get("description", "")), current, target]
	desc.add_theme_font_size_override("font_size", 16)
	desc.add_theme_color_override("font_color", Color(0.84, 0.80, 0.72))
	info.add_child(desc)

	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(0, 14)
	bar.max_value = float(target)
	bar.value = float(current)
	bar.show_percentage = false
	info.add_child(bar)

	var reward_parts: Array[String] = []
	var rg: int = int(ach.get("reward_gold", 0))
	var rem: int = int(ach.get("reward_gems", 0))
	if rg > 0:
		reward_parts.append("+%d Altın" % rg)
	if rem > 0:
		reward_parts.append("+%d Elmas" % rem)

	var reward_lbl := Label.new()
	reward_lbl.text = "Ödül: " + ", ".join(reward_parts)
	reward_lbl.add_theme_font_size_override("font_size", 15)
	reward_lbl.add_theme_color_override("font_color", Color(0.75, 0.90, 0.62))
	info.add_child(reward_lbl)

	var btn := Button.new()
	btn.text = "Alındı ✓" if claimed else ("Ödülü Al" if claimable else "Kilitli")
	btn.disabled = not claimable
	FortressStyle.button(btn, claimable, Vector2(170, 56), 18)
	btn.pressed.connect(func() -> void:
		var res: Dictionary = AchievementSvc.claim_achievement(GameState, DataDB, ach_id)
		if bool(res.get("ok", false)):
			SaveManager.save_game()
			AudioManager.play_sfx("victory", -4.0, 0.05)
			_refresh()
	)
	row.add_child(btn)
	return card


func _build_endless_tab() -> void:
	_summary_label.text = "En İyi Dalga: %d   •   Toplam Öldürme: %d   •   Boss: %d" % [
		GameState.endless_best_wave,
		int(GameState.stats.get("total_kills", 0)),
		int(GameState.stats.get("bosses_killed", 0)),
	]

	var start_btn := Button.new()
	start_btn.text = "Sonsuz Moda Başla (Rekor: Dalga %d)" % GameState.endless_best_wave
	FortressStyle.button(start_btn, true, Vector2(460, 66), 22)
	start_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -3.0, 0.04)
		visible = false
		start_endless_requested.emit()
	)
	_content_box.add_child(start_btn)

	if GameState.endless_high_scores.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "Henüz yerel Sonsuz Mod rekorun yok. İlk kuşatmaya başlayarak rekorunu kır!"
		empty_lbl.add_theme_font_size_override("font_size", 18)
		empty_lbl.add_theme_color_override("font_color", Color(0.84, 0.80, 0.72))
		_content_box.add_child(empty_lbl)
		return

	var rank: int = 1
	for entry in GameState.endless_high_scores:
		var card := PanelContainer.new()
		_style_panel(card, Color(0.15, 0.13, 0.12, 0.94), Color(0.62, 0.50, 0.28) if rank == 1 else Color(0.36, 0.32, 0.28), 2, 14.0)
		var lbl := Label.new()
		lbl.text = "#%d   •   Dalga %d   •   %d Öldürme   •   %d Altın   •   Puan: %d   (%s)" % [
			rank,
			int(entry.get("wave", 0)),
			int(entry.get("kills", 0)),
			int(entry.get("gold", 0)),
			int(entry.get("score", 0)),
			str(entry.get("date", "")),
		]
		lbl.add_theme_font_size_override("font_size", 19)
		lbl.add_theme_color_override("font_color", Color(0.98, 0.88, 0.56) if rank == 1 else Color(0.90, 0.86, 0.78))
		card.add_child(lbl)
		_content_box.add_child(card)
		rank += 1


func _style_panel(panel: PanelContainer, bg: Color, border: Color, border_w: int, pad: float) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = pad
	sb.content_margin_right = pad
	sb.content_margin_top = pad * 0.75
	sb.content_margin_bottom = pad * 0.75
	panel.add_theme_stylebox_override("panel", sb)

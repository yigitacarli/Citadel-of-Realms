class_name ResultScreen
extends Control

signal restart_requested
signal next_stage_requested
signal stage_select_requested
signal fortress_hub_requested

@onready var _panel: PanelContainer = $CenterBox/Panel
@onready var _vbox: VBoxContainer = $CenterBox/Panel/VBox
@onready var _title_label: Label = $CenterBox/Panel/VBox/TitleLabel
@onready var _stars_banner: CenterContainer = $CenterBox/Panel/VBox/StarsBanner
@onready var _rewards: PanelContainer = $CenterBox/Panel/VBox/Rewards
@onready var _stats_label: Label = $CenterBox/Panel/VBox/Rewards/StatsLabel
@onready var _next_btn: Button = $CenterBox/Panel/VBox/Buttons/NextButton
@onready var _restart_btn: Button = $CenterBox/Panel/VBox/Buttons/RestartButton
@onready var _menu_btn: Button = $CenterBox/Panel/VBox/Buttons/MenuButton
@onready var _buttons_box: HBoxContainer = $CenterBox/Panel/VBox/Buttons

var _hub_btn: Button = null
var _loot_box: PanelContainer = null
var _loot_label: Label = null
var _hint_label: Label = null
var last_shown_gold: int = 0
var last_shown_gems: int = 0
var last_card_title: String = ""
var last_card_text: String = ""
var last_defeat_hint: String = ""
var last_damage_summary: String = ""


func _ready() -> void:
	visible = false
	_apply_fortress_style()
	_next_btn.pressed.connect(func() -> void: next_stage_requested.emit())
	_restart_btn.pressed.connect(func() -> void: restart_requested.emit())
	_menu_btn.pressed.connect(func() -> void: stage_select_requested.emit())


func _apply_fortress_style() -> void:
	var dimmer: ColorRect = get_node_or_null("Dimmer") as ColorRect
	if dimmer != null:
		dimmer.color = Color(0.02, 0.03, 0.05, 0.76)

	_panel.custom_minimum_size = Vector2(1120, 620)
	FortressStyle.iron_strip(_panel, 48.0, 40.0, Color("78604a"))
	_vbox.add_theme_constant_override("separation", 16)

	_title_label.add_theme_font_override("font", FortressStyle.title_font())
	_title_label.add_theme_font_size_override("font_size", 64)
	_title_label.add_theme_color_override("font_outline_color", Color(0.06, 0.03, 0.01, 0.96))
	_title_label.add_theme_constant_override("outline_size", 6)

	FortressStyle.iron_strip(_rewards, 28.0, 22.0)
	_stats_label.add_theme_font_override("font", FortressStyle.body_font())
	_stats_label.add_theme_font_size_override("font_size", 32)
	_stats_label.add_theme_color_override("font_color", Color(0.95, 0.93, 0.88, 1.0))
	_stats_label.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.01, 0.92))
	_stats_label.add_theme_constant_override("outline_size", 3)
	_stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	_loot_box = PanelContainer.new()
	_loot_box.name = "NewUnlockCard"
	_loot_box.visible = false
	FortressStyle.iron_strip(_loot_box, 20.0, 12.0, Color(0.76, 0.60, 0.28, 0.94))
	_loot_label = FortressStyle.label("", 27, Color(1.0, 0.92, 0.68), true)
	_loot_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_loot_label.custom_minimum_size = Vector2(740, 0)
	_loot_box.add_child(_loot_label)
	var btn_idx: int = _buttons_box.get_index()
	_vbox.add_child(_loot_box)
	_vbox.move_child(_loot_box, btn_idx)

	_hint_label = FortressStyle.label("", 29, Color(1.0, 0.84, 0.56), true)
	_hint_label.name = "DefeatHintLabel"
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_label.custom_minimum_size = Vector2(760, 0)
	_hint_label.visible = false
	_vbox.add_child(_hint_label)
	_vbox.move_child(_hint_label, _buttons_box.get_index())

	_buttons_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_buttons_box.add_theme_constant_override("separation", 16)

	_hub_btn = Button.new()
	_hub_btn.name = "HubButton"
	_hub_btn.text = "Mağaza"
	_hub_btn.pressed.connect(func() -> void: fortress_hub_requested.emit())
	_buttons_box.add_child(_hub_btn)


func show_result(
	won: bool,
	stars: int,
	kills: int,
	gold: int,
	has_next_stage: bool = false,
	gems: int = 0,
	loot: Dictionary = {}
) -> void:
	visible = true
	last_shown_gold = gold
	last_shown_gems = gems
	_next_btn.visible = won and has_next_stage
	_stars_banner.visible = won
	for child in _stars_banner.get_children():
		_stars_banner.remove_child(child)
		child.queue_free()

	if won:
		_title_label.text = "ZAFER!"
		_title_label.add_theme_color_override("font_color", Color(1.0, 0.86, 0.34, 1.0))
		_stars_banner.add_child(CampaignArt.stars(clampi(stars, 1, 3), 62.0))
	else:
		_title_label.text = "YENİLGİ"
		_title_label.add_theme_color_override("font_color", Color(0.96, 0.36, 0.32, 1.0))

	_stats_label.text = _build_reward_lines(kills, gold, gems, loot)
	_apply_button_hierarchy(won, has_next_stage)
	_apply_feature_card(loot)
	_apply_defeat_hint(won, loot)


func _build_reward_lines(kills: int, gold: int, gems: int, loot: Dictionary) -> String:
	var lines: PackedStringArray = ["Öldürülen Düşman: %s" % FortressStyle.format_int(kills)]
	var kill_gold: int = int(loot.get("kill_gold", -1))
	var stage_gold: int = int(loot.get("stage_gold", 0))
	if kill_gold >= 0 and stage_gold > 0:
		var stage_tag: String = "bölüm" if bool(loot.get("is_first_clear", true)) else "tekrar bölümü"
		lines.append("🪙 +%s  (öldürme %s + %s %s)" % [
			FortressStyle.format_int(gold),
			FortressStyle.format_int(kill_gold),
			stage_tag,
			FortressStyle.format_int(stage_gold),
		])
	else:
		lines.append("🪙 +%s Altın" % FortressStyle.format_int(gold))

	if gems > 0:
		var reasons: Array = loot.get("gem_reasons", []) as Array
		if not reasons.is_empty():
			lines.append("💎 +%s  (%s)" % [FortressStyle.format_int(gems), " + ".join(reasons)])
		else:
			lines.append("💎 +%s Elmas" % FortressStyle.format_int(gems))

	last_damage_summary = _format_damage_breakdown(loot)
	if not last_damage_summary.is_empty():
		lines.append(last_damage_summary)
	return "\n".join(lines)


func _format_damage_breakdown(loot: Dictionary) -> String:
	var raw_stats: Variant = loot.get("damage_stats", {})
	var best_streak: int = int(loot.get("best_streak", 0))
	var parts: PackedStringArray = []
	if raw_stats is Dictionary:
		var ds: Dictionary = raw_stats as Dictionary
		var bow_d: int = maxi(0, int(ds.get("bow", 0)))
		var tur_d: int = maxi(0, int(ds.get("turret", 0)))
		var spl_d: int = maxi(0, int(ds.get("spell", 0)))
		var moat_d: int = maxi(0, int(ds.get("moat", 0)))
		var total: int = bow_d + tur_d + spl_d + moat_d
		if total > 0:
			var pairs: Array = [
				["Arbalet", bow_d],
				["Kule", tur_d],
				["Büyü", spl_d],
				["Hendek", moat_d],
			]
			for item in pairs:
				var amt: int = int(item[1])
				if amt > 0:
					var pct: int = maxi(1, int(round(float(amt) * 100.0 / float(total))))
					parts.append("%s %%%d" % [str(item[0]), pct])
	var prefix: String = ("Hasar: " + " • ".join(parts)) if not parts.is_empty() else ""
	if best_streak >= 5:
		var streak_part: String = "En İyi Seri: ×%d" % best_streak
		prefix = (prefix + "  |  " + streak_part) if not prefix.is_empty() else streak_part
	return prefix


func _apply_button_hierarchy(won: bool, has_next_stage: bool) -> void:
	var shop_open: bool = UnlockService.is_unlocked(GameState, DataDB, "shop_upgrades")
	var map_open: bool = UnlockService.is_unlocked(GameState, DataDB, "campaign_map")
	_hub_btn.visible = shop_open
	_menu_btn.text = "Harita" if map_open else "Ana Menü"

	if won and has_next_stage:
		_restart_btn.text = "Tekrar"
		_next_btn.text = "SONRAKİ ▶"
		FortressStyle.touch_button(_restart_btn, false, 200.0, 27)
		FortressStyle.touch_button(_hub_btn, false, 200.0, 27)
		FortressStyle.touch_button(_menu_btn, false, 200.0, 27)
		FortressStyle.touch_button(_next_btn, true, 284.0, 31)
		_buttons_box.move_child(_restart_btn, 0)
		_buttons_box.move_child(_hub_btn, 1)
		_buttons_box.move_child(_menu_btn, 2)
		_buttons_box.move_child(_next_btn, 3)
	else:
		_restart_btn.text = "TEKRAR ↻"
		FortressStyle.touch_button(_hub_btn, false, 200.0, 27)
		FortressStyle.touch_button(_menu_btn, false, 200.0, 27)
		FortressStyle.touch_button(_restart_btn, true, 284.0, 31)
		_buttons_box.move_child(_hub_btn, 0)
		_buttons_box.move_child(_menu_btn, 1)
		_buttons_box.move_child(_restart_btn, 2)


func _apply_feature_card(loot: Dictionary) -> void:
	# Max 1 feature card (UX_FLOW §3.5): Trophy takes priority over "YENİ AÇILDI!"
	last_card_title = ""
	last_card_text = ""
	var trophy_id: String = str(loot.get("trophy_id", ""))
	var unlock_entry: Dictionary = loot.get("unlock", {}) as Dictionary if loot.get("unlock") is Dictionary else {}
	if not trophy_id.is_empty():
		var tdef: Dictionary = DataDB.get_trophy(trophy_id)
		last_card_title = "YENİ KUPA"
		last_card_text = "🏆 YENİ KUPA: %s — %s" % [str(tdef.get("name", trophy_id)), str(tdef.get("desc", ""))]
		_loot_label.text = last_card_text
		_loot_box.visible = true
	elif not unlock_entry.is_empty():
		last_card_title = "YENİ AÇILDI"
		last_card_text = "✨ YENİ AÇILDI: %s" % str(unlock_entry.get("label", ""))
		_loot_label.text = last_card_text
		_loot_box.visible = true
	else:
		_loot_box.visible = false


func _apply_defeat_hint(won: bool, loot: Dictionary) -> void:
	last_defeat_hint = "" if won else str(loot.get("defeat_hint", ""))
	if _hint_label != null:
		_hint_label.text = last_defeat_hint
		_hint_label.visible = not last_defeat_hint.is_empty()


func has_new_unlock_card() -> bool:
	return _loot_box != null and _loot_box.visible and not last_card_title.is_empty()
